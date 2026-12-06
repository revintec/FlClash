package tunnel

import (
	"testing"

	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

func TestUsageAdmissionKeepsTunnelRunning(t *testing.T) {
	oldStatus, oldGate := Status(), statistic.TrafficBlocked
	t.Cleanup(func() { status.Store(oldStatus); statistic.TrafficBlocked = oldGate })
	blocked := false
	statistic.TrafficBlocked = func() bool { return blocked }
	OnRunning()
	for _, reached := range []bool{false, true, false} {
		blocked = reached
		for _, inbound := range []C.Type{C.HTTP, C.SOCKS5, C.TUN, C.INNER} {
			if isHandle(inbound) == blocked || Status() != Running {
				t.Fatalf("blocked=%v, inbound=%v, tunnel=%v", blocked, inbound, Status())
			}
		}
	}
	OnSuspend()
	if isHandle(C.TUN) {
		t.Fatal("clearing the quota resumed a suspended tunnel")
	}
}
