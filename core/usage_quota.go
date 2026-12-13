package core

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"sync"
	"sync/atomic"

	"github.com/metacubex/mihomo/tunnel/statistic"
)

const quotaFile = "usage-quota.json"

type quotaState struct {
	Used    int64 `json:"used"`
	Limit   int64 `json:"limit"`
	Warning int64 `json:"warning,omitempty"`
	Blocked bool  `json:"blocked"`
	Pending bool  `json:"pending,omitempty"`
}

func (s quotaState) exhausted() bool { return s.Limit > 0 && s.Used >= s.Limit }

type quotaChange struct {
	Limit   *int64      `json:"limit"`
	Warning *int64      `json:"warning"`
	Reset   bool        `json:"reset"`
	Seed    *quotaState `json:"seed"`
}

type usageQuota struct {
	mu      sync.Mutex
	home    string
	used    atomic.Int64
	limit   atomic.Int64
	warning int64
	blocked atomic.Bool
	pending bool
	saved   quotaState
}

var activeQuota atomic.Pointer[usageQuota]

func init() {
	statistic.TrafficBlocked = func() bool {
		q := activeQuota.Load()
		return q != nil && q.blocked.Load()
	}
	statistic.ProxyBytesNotify = func(n int64) {
		if q := activeQuota.Load(); q != nil && n > 0 {
			total := q.used.Add(n)
			if limit := q.limit.Load(); limit > 0 && total >= limit && !q.blocked.Load() {
				q.trip()
			}
		}
	}
}

func openUsageQuota(home string) error {
	if q := activeQuota.Load(); q != nil && q.home == home {
		return nil
	}
	q, err := loadUsageQuota(home)
	if err != nil {
		return err
	}
	activeQuota.Store(q)
	return nil
}

func loadUsageQuota(home string) (*usageQuota, error) {
	root, err := os.OpenRoot(home)
	if err != nil {
		return nil, err
	}
	defer root.Close()
	q := &usageQuota{home: home}
	data, err := root.ReadFile(quotaFile)
	if errors.Is(err, os.ErrNotExist) {
		for _, legacy := range []string{"usage.sqlite", "usage-inbox"} {
			if _, err := root.Stat(legacy); err == nil {
				q.pending = true
				q.blocked.Store(true)
				return q, nil
			} else if !errors.Is(err, os.ErrNotExist) {
				return nil, err
			}
		}
		return q, q.save(quotaState{})
	}
	if err != nil {
		return nil, err
	}
	var s quotaState
	if err := json.Unmarshal(data, &s); err != nil {
		return nil, err
	}
	if s.Used < 0 || s.Limit < 0 || s.Warning < 0 || s.Pending {
		return nil, errors.New("invalid saved usage quota")
	}
	q.used.Store(s.Used)
	q.limit.Store(s.Limit)
	q.warning = s.Warning
	q.blocked.Store(s.exhausted())
	q.saved = s
	return q, nil
}

func (q *usageQuota) state() quotaState {
	return quotaState{Used: q.used.Load(), Limit: q.limit.Load(), Warning: q.warning, Blocked: q.blocked.Load(), Pending: q.pending}
}

func (q *usageQuota) save(s quotaState) error {
	root, err := os.OpenRoot(q.home)
	if err != nil {
		return err
	}
	defer root.Close()
	if err := writeUsageJSON(root, quotaFile, s); err != nil {
		return err
	}
	q.saved = s
	sendMessage(UsageQuotaSavedMessage, nil)
	return nil
}

func (q *usageQuota) trip() {
	q.mu.Lock()
	defer q.mu.Unlock()
	if q.blocked.Load() || q.limit.Load() == 0 || q.used.Load() < q.limit.Load() {
		return
	}
	q.blocked.Store(true)
	cutQuotaConnections()
	if err := q.save(q.state()); err != nil {
		logError("persist exhausted usage quota: %v", err)
	}
}

func cutQuotaConnections() {
	// Snapshot before a quota change can admit new trackers. Close may wait for the copying goroutine.
	var connections []statistic.Tracker
	statistic.DefaultManager.Range(func(c statistic.Tracker) bool {
		connections = append(connections, c)
		return true
	})
	go func() {
		for _, c := range connections {
			_ = c.Close()
		}
	}()
}

func checkpointUsageQuota() {
	if q := activeQuota.Load(); q != nil {
		q.mu.Lock()
		defer q.mu.Unlock()
		s := q.state()
		if !s.Pending && s != q.saved {
			if err := q.save(s); err != nil {
				logError("save usage quota: %v", err)
			}
		}
	}
}

func handleUsageQuota(p quotaChange) (quotaState, error) {
	q := activeQuota.Load()
	if q == nil {
		return quotaState{}, errors.New("usage quota not initialized")
	}
	q.mu.Lock()
	defer q.mu.Unlock()
	if p.Limit != nil && *p.Limit < 0 {
		return quotaState{}, fmt.Errorf("negative usage limit: %d", *p.Limit)
	}
	if p.Warning != nil && *p.Warning < 0 {
		return quotaState{}, fmt.Errorf("negative usage warning: %d", *p.Warning)
	}
	s := q.state()
	if s.Pending {
		if p.Seed == nil {
			return s, nil
		}
		if p.Seed.Used < 0 || p.Seed.Limit < 0 {
			return quotaState{}, errors.New("invalid previous usage quota")
		}
		s = quotaState{Used: p.Seed.Used, Limit: p.Seed.Limit}
	} else if p.Limit == nil && p.Warning == nil && !p.Reset {
		return s, nil
	}
	if p.Limit != nil {
		s.Limit = *p.Limit
	}
	if p.Warning != nil {
		s.Warning = *p.Warning
	}
	if p.Reset {
		s.Used = 0
	}
	s.Blocked = s.exhausted()
	if err := q.save(s); err != nil {
		return quotaState{}, err
	}
	if q.pending || p.Reset {
		q.used.Store(s.Used)
	}
	q.pending = false
	q.limit.Store(s.Limit)
	q.warning = s.Warning
	wasBlocked := q.blocked.Swap(s.Blocked)
	if !wasBlocked && s.Blocked {
		cutQuotaConnections()
	}
	// A transfer can cross a newly lowered limit while its durable write is in flight.
	if !s.Blocked && s.Limit > 0 && q.used.Load() >= s.Limit {
		q.blocked.Store(true)
		cutQuotaConnections()
		if err := q.save(q.state()); err != nil {
			return quotaState{}, err
		}
	}
	return q.state(), nil
}
