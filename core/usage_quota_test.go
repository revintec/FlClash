package core

import (
	"os"
	"path/filepath"
	"sync"
	"testing"
	"time"

	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

type quotaDatagram struct {
	C.PacketConn
	closed chan struct{}
	once   sync.Once
}

func (*quotaDatagram) Chains() C.Chain           { return C.Chain{"node"} }
func (*quotaDatagram) ProviderChains() C.Chain   { return nil }
func (*quotaDatagram) RemoteDestination() string { return "" }
func (p *quotaDatagram) Close() error            { p.once.Do(func() { close(p.closed) }); return nil }

func TestQuotaCutsLiveTCPAndUDPAndSurvivesRestarts(t *testing.T) {
	config, running := currentConfig, isRunning.Load()
	currentConfig = nil
	t.Cleanup(func() { currentConfig = config; setRunning(running) })
	previous := activeQuota.Swap(nil)
	t.Cleanup(func() { activeQuota.Store(previous) })
	home := t.TempDir()
	start := func() {
		t.Helper()
		if err := openUsageQuota(home); err != nil {
			t.Fatal(err)
		}
	}
	change := func(p quotaChange, used, limit int64, blocked bool) {
		t.Helper()
		got, err := handleUsageQuota(p)
		if err != nil || got != (quotaState{Used: used, Limit: limit, Blocked: blocked}) || statistic.IsTrafficBlocked() != blocked {
			t.Fatalf("change %+v: got %+v, blocked=%v, error=%v", p, got, statistic.IsTrafficBlocked(), err)
		}
	}
	ptr := func(n int64) *int64 { return &n }
	start()
	change(quotaChange{Limit: ptr(10)}, 0, 10, false)
	manager := statistic.DefaultManager
	tcp := newPipeTracker(t)
	udp := &quotaDatagram{closed: make(chan struct{})}
	datagram := statistic.NewUDPTracker(udp, manager, &C.Metadata{NetWork: C.UDP}, nil, 0, 0, true)
	defer datagram.Close()
	manager.PushUploaded(true, 200)
	manager.PushUploaded(false, 4)
	change(quotaChange{}, 4, 10, false)
	handleStopListener()
	activeQuota.Store(nil)
	start()
	handleStartListener()
	change(quotaChange{}, 4, 10, false)
	handleResetTraffic()
	manager.PushDownloaded(false, 6)
	change(quotaChange{}, 10, 10, true)
	select {
	case <-udp.closed:
	case <-time.After(time.Second):
		t.Fatal("live UDP session stayed open")
	}
	deadline := time.Now().Add(time.Second)
	for manager.Get(tcp.ID()) != nil && time.Now().Before(deadline) {
		time.Sleep(time.Millisecond)
	}
	if _, err := tcp.Write([]byte("closed")); err == nil {
		t.Fatal("live TCP session survived cutoff")
	}
	late := newPipeTracker(t)
	if manager.Get(late.ID()) != nil {
		t.Fatal("connection that finished dialing during cutoff survived")
	}
	handleStopListener()
	handleStartListener()
	change(quotaChange{}, 10, 10, true)
	activeQuota.Store(nil)
	start()
	change(quotaChange{}, 10, 10, true)
	change(quotaChange{Limit: ptr(9)}, 10, 9, true)
	change(quotaChange{Limit: ptr(10)}, 10, 10, true)
	change(quotaChange{Limit: ptr(11)}, 10, 11, false)
	if _, err := newPipeTracker(t).Write([]byte("open")); err != nil {
		t.Fatal(err)
	}
	manager.PushUploaded(false, 1)
	change(quotaChange{}, 11, 11, true)
	change(quotaChange{Reset: true}, 0, 11, false)
	manager.PushDownloaded(false, 7)
	change(quotaChange{Limit: ptr(6)}, 7, 6, true)
	change(quotaChange{Limit: ptr(0)}, 7, 0, false)
	checkpointUsageQuota()
	activeQuota.Store(nil)
	start()
	change(quotaChange{}, 7, 0, false)
}

func TestQuotaImportsLegacyMeterOnlyOnce(t *testing.T) {
	previous := activeQuota.Swap(nil)
	t.Cleanup(func() { activeQuota.Store(previous) })
	home := t.TempDir()
	if err := os.WriteFile(filepath.Join(home, "usage.sqlite"), nil, 0600); err != nil {
		t.Fatal(err)
	}
	if err := openUsageQuota(home); err != nil {
		t.Fatal(err)
	}
	initial, err := handleUsageQuota(quotaChange{})
	if err != nil || !initial.Pending || !statistic.IsTrafficBlocked() {
		t.Fatal(initial, err)
	}
	seed := &quotaState{Used: 44, Limit: 40}
	first, err := handleUsageQuota(quotaChange{Seed: seed})
	if err != nil || first != (quotaState{Used: 44, Limit: 40, Blocked: true}) {
		t.Fatal(first, err)
	}
	clear, err := handleUsageQuota(quotaChange{Reset: true})
	if err != nil || clear.Blocked || clear.Used != 0 {
		t.Fatal(clear, err)
	}
	again, err := handleUsageQuota(quotaChange{Seed: seed})
	if err != nil || again != clear {
		t.Fatal(again, err)
	}
}

func TestLocalWarningEditsAreDurableAndNeverCutTraffic(t *testing.T) {
	previous := activeQuota.Swap(nil)
	t.Cleanup(func() { activeQuota.Store(previous) })
	home := t.TempDir()
	if err := os.WriteFile(filepath.Join(home, quotaFile), []byte(`{"used":82,"limit":100}`), 0600); err != nil {
		t.Fatal(err)
	}
	if err := openUsageQuota(home); err != nil {
		t.Fatal(err)
	}
	warning, limit := int64(80), int64(120)
	got, err := handleUsageQuota(quotaChange{Warning: &warning, Limit: &limit})
	want := quotaState{Used: 82, Warning: 80, Limit: 120}
	if err != nil || got != want || statistic.IsTrafficBlocked() {
		t.Fatal(got, err)
	}
	warning = -1
	if _, err := handleUsageQuota(quotaChange{Warning: &warning, Limit: new(int64)}); err == nil {
		t.Fatal("negative warning accepted")
	}
	activeQuota.Store(nil)
	if err := openUsageQuota(home); err != nil {
		t.Fatal(err)
	}
	got, err = handleUsageQuota(quotaChange{})
	if err != nil || got != want {
		t.Fatal(got, err)
	}
	got, err = handleUsageQuota(quotaChange{Reset: true})
	if err != nil || got.Warning != 80 || got.Limit != 120 || got.Used != 0 {
		t.Fatal(got, err)
	}
	got, err = handleUsageQuota(quotaChange{Warning: new(int64)})
	if err != nil || got.Warning != 0 || got.Limit != 120 {
		t.Fatal(got, err)
	}
}
