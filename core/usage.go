package core

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"sync"
	"sync/atomic"
	"time"

	"github.com/metacubex/mihomo/common/utils"
	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

const usageInterval = 5 * time.Second
const usageBatchSize = 512

type usageRecord struct {
	ID        string      `json:"id"`
	Start     int64       `json:"start"`
	At        int64       `json:"at"`
	App       string      `json:"app"`
	Host      string      `json:"host"`
	Source    string      `json:"source"`
	Port      uint16      `json:"port"`
	Network   string      `json:"network"`
	Outbound  string      `json:"outbound"`
	Rule      string      `json:"rule"`
	Profile   string      `json:"profile"`
	Proxied   bool        `json:"proxied"`
	Auxiliary bool        `json:"auxiliary,omitempty"`
	Up        int64       `json:"up"`
	Down      int64       `json:"down"`
	Closed    bool        `json:"closed"`
	Failure   FailureKind `json:"failure,omitempty"`
}

type usageEntry struct {
	info    *statistic.TrackerInfo
	record  usageRecord
	written bool
}

type usageJournal struct {
	mu      sync.Mutex
	writer  sync.Mutex
	home    string
	entries map[string]*usageEntry
	timer   *time.Timer
	stopped bool
}

var journal atomic.Pointer[usageJournal]
var usageProfile atomic.Pointer[string]

func openUsageJournal(home string) {
	if old := journal.Load(); old != nil && old.home == home {
		return
	}
	closeUsageJournal()
	journal.Store(&usageJournal{home: home, entries: make(map[string]*usageEntry)})
}

func closeUsageJournal() {
	if old := journal.Swap(nil); old != nil {
		old.mu.Lock()
		old.stopped = true
		if old.timer != nil {
			old.timer.Stop()
		}
		old.mu.Unlock()
		old.flush(true)
	}
}

func makeUsageRecord(id string, start time.Time, m *C.Metadata, exit, rule string) usageRecord {
	r := usageRecord{ID: id, Start: start.UnixMilli(), Outbound: exit, Rule: rule, Proxied: exit != "" && exit != "DIRECT" && !statistic.IsDirect(exit)}
	if name := usageProfile.Load(); name != nil {
		r.Profile = *name
	}
	if m != nil {
		r.App = m.Process
		if r.App == "" && m.ProcessPath != "" {
			r.App = filepath.Base(m.ProcessPath)
		}
		// The core's nested dialers open unnamed Inner trackers; its own top-level requests already name mihomo.
		if m.Type == C.INNER && r.App == "" {
			r.Auxiliary = true
			r.App = C.MihomoName
		}
		r.Host = m.Host
		if r.Host == "" && m.DstIP.IsValid() {
			r.Host = m.DstIP.String()
		}
		if m.SrcIP.IsValid() {
			r.Source = m.SrcIP.String()
		}
		r.Port = m.DstPort
		r.Network = m.NetWork.String()
	}
	return r
}

func (j *usageJournal) add(e *usageEntry) {
	j.mu.Lock()
	defer j.mu.Unlock()
	if j.stopped {
		return
	}
	j.entries[e.record.ID] = e
	if j.timer == nil {
		j.timer = time.AfterFunc(usageInterval, func() { j.flush(false) })
	}
}

func (j *usageJournal) flush(last bool) {
	checkpointUsageQuota()
	j.writer.Lock()
	defer j.writer.Unlock()
	j.mu.Lock()
	if j.stopped && !last {
		j.mu.Unlock()
		return
	}
	entries := make([]*usageEntry, 0, len(j.entries))
	for _, e := range j.entries {
		entries = append(entries, e)
	}
	j.mu.Unlock()
	at := time.Now().UnixMilli()
	records := make([]usageRecord, 0, usageBatchSize)
	saved := false
	commit := func() bool {
		if len(records) == 0 {
			return true
		}
		if err := writeUsageBatch(j.home, records); err != nil {
			logError("save usage history: %v", err)
			return false
		}
		saved = true
		j.mu.Lock()
		for _, r := range records {
			e := j.entries[r.ID]
			if r.Closed {
				delete(j.entries, r.ID)
			} else {
				e.record = r
				e.written = true
			}
		}
		j.mu.Unlock()
		records = records[:0]
		return true
	}
	for _, e := range entries {
		r := e.record
		if info := e.info; info != nil {
			// Join notifies us just before inserting the tracker into the manager.
			r.Closed = last || (e.written && statistic.DefaultManager.Get(r.ID) == nil)
			r.Up, r.Down = info.UploadTotal.Load(), info.DownloadTotal.Load()
		}
		if !e.written || r.Up != e.record.Up || r.Down != e.record.Down || r.Closed {
			r.At = at
			records = append(records, r)
			if len(records) == usageBatchSize && !commit() {
				break
			}
		}
	}
	if len(records) < usageBatchSize {
		commit()
	}
	if saved {
		sendMessage(UsageHistorySavedMessage, nil)
	}
	j.mu.Lock()
	defer j.mu.Unlock()
	j.timer = nil
	if !j.stopped && len(j.entries) != 0 {
		j.timer = time.AfterFunc(usageInterval, func() { j.flush(false) })
	}
}

func writeUsageBatch(home string, records []usageRecord) error {
	root, err := os.OpenRoot(home)
	if err != nil {
		return err
	}
	defer root.Close()
	const dir = "usage-inbox"
	if err := root.Mkdir(dir, 0700); err != nil && !errors.Is(err, os.ErrExist) {
		return err
	}
	info, err := root.Lstat(dir)
	if err != nil {
		return err
	}
	if !info.IsDir() {
		return fmt.Errorf("%s is not a directory", dir)
	}
	reclaimDirOwnership(filepath.Join(home, dir))
	inbox, err := root.OpenRoot(dir)
	if err != nil {
		return err
	}
	defer inbox.Close()
	name := fmt.Sprintf("%019d-%s", time.Now().UnixNano(), utils.NewUUIDV4().String())
	return writeUsageJSON(inbox, name+".json", records)
}

func writeUsageJSON(root *os.Root, name string, value any) error {
	temp := utils.NewUUIDV4().String() + ".tmp"
	file, err := root.OpenFile(temp, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0600)
	if err != nil {
		return err
	}
	defer root.Remove(temp)
	err = json.NewEncoder(file).Encode(value)
	if err == nil {
		err = file.Sync()
	}
	if err == nil {
		err = shareUsageFile(file)
	}
	if e := file.Close(); err == nil {
		err = e
	}
	if err != nil {
		return err
	}
	return root.Rename(temp, name)
}
