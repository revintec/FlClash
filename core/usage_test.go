package core

import (
	"encoding/json"
	"os"
	"path/filepath"
	"testing"
	"time"

	C "github.com/metacubex/mihomo/constant"
)

func TestUsageJournalRetainsShortTransferWithoutUI(t *testing.T) {
	home := t.TempDir()
	previous := journal.Swap(nil)
	openUsageJournal(home)
	t.Cleanup(func() {
		closeUsageJournal()
		journal.Store(previous)
	})
	tracker := newPipeTracker(t)
	if _, err := tracker.Write([]byte("tiny transfer")); err != nil {
		t.Fatal(err)
	}
	if err := tracker.Close(); err != nil {
		t.Fatal(err)
	}
	j := journal.Load()
	j.mu.Lock()
	if j.timer == nil {
		j.mu.Unlock()
		t.Fatal("opening the tracker did not start the journal")
	}
	j.timer.Stop()
	j.mu.Unlock()
	j.flush(false)
	closeUsageJournal()
	files, err := filepath.Glob(filepath.Join(home, "usage-inbox", "*.json"))
	if err != nil || len(files) != 2 {
		t.Fatalf("batch: %v, %v", files, err)
	}
	for i, file := range files {
		data, err := os.ReadFile(file)
		if err != nil {
			t.Fatal(err)
		}
		var saved []usageRecord
		if err = json.Unmarshal(data, &saved); err != nil {
			t.Fatal(err)
		}
		if len(saved) != 1 || saved[0].ID != tracker.ID() || saved[0].Up != 13 || saved[0].Down != 0 || saved[0].Closed != (i == 1) || saved[0].Proxied {
			t.Fatalf("saved: %+v", saved)
		}
	}
}

func TestUsageAccountsForOneHopOfChainedTraffic(t *testing.T) {
	for _, m := range []C.Metadata{{Type: C.TUN}, {Type: C.INNER, Process: C.MihomoName}, {Type: C.INNER}} {
		r := makeUsageRecord("test", time.Now(), &m, "node", "")
		if !r.Proxied || r.Auxiliary != (m.Type == C.INNER && m.Process == "") || (r.Auxiliary && r.App != C.MihomoName) {
			t.Fatalf("metadata %+v: %+v", m, r)
		}
	}
}

func TestUnwritableUsageBatchIsRetried(t *testing.T) {
	home := t.TempDir()
	path := filepath.Join(home, "usage-inbox")
	if err := os.WriteFile(path, []byte{}, 0600); err != nil {
		t.Fatal(err)
	}
	r := usageRecord{ID: "short", Closed: true, Down: 19}
	j := &usageJournal{home: home, entries: map[string]*usageEntry{r.ID: {record: r}}, stopped: true}
	j.flush(true)
	if len(j.entries) != 1 {
		t.Fatal("lost record before commit")
	}
	if err := os.Remove(path); err != nil {
		t.Fatal(err)
	}
	j.flush(true)
	if len(j.entries) != 0 {
		t.Fatal("did not recover")
	}
}
