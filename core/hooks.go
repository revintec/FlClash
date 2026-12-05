package core

import (
	"sync"
	"time"

	"github.com/metacubex/mihomo/adapter"
	mihomoHttp "github.com/metacubex/mihomo/component/http"
	"github.com/metacubex/mihomo/component/proxydialer"
	"github.com/metacubex/mihomo/component/updater"
	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/dns"
	"github.com/metacubex/mihomo/hub/executor"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

func init() {
	mihomoHttp.TLSConfigHook = relaxCertVerify
	adapter.UrlTestHook = func(url string, name string, delay uint16, timedOut bool) {
		sendMessage(DelayMessage, &Delay{Url: url, Name: name, Value: delayValue(delay, timedOut)})
	}
	statistic.DefaultRequestNotify = func(c statistic.Tracker) {
		notifyProbeRoute(c)
		if j := journal.Load(); j != nil {
			info := c.Info()
			j.add(&usageEntry{info: info, record: makeUsageRecord(c.ID(), info.Start, info.Metadata, info.Chain.Last(), info.Rule)})
		}
		if hasEventListener() {
			sendMessage(RequestMessage, newRequestInfo(c))
			watchRequestTraffic(c)
		}
	}
	tunnel.DefaultDialFailureNotify = func(metadata *C.Metadata, rule C.Rule, proxy C.Proxy, err error) {
		j := journal.Load()
		if j == nil && !hasEventListener() {
			return
		}
		f := newFailedRequest(metadata, rule, proxy, err, time.Now())
		if j != nil {
			r := makeUsageRecord(f.Id, f.Start, metadata, C.Chain(f.Chains).Last(), f.Rule)
			r.Closed, r.Failure = true, f.Failure.Kind
			j.add(&usageEntry{record: r})
		}
		if hasEventListener() {
			sendMessage(RequestMessage, f)
		}
	}
	dns.DefaultQueryNotify = func(record dns.QueryRecord) {
		if hasEventListener() {
			query := newDnsQuery(record)
			query.Id = currentDnsTrail.note(record)
			sendMessage(DnsMessage, query)
		}
	}
	executor.DefaultProviderLoadedHook = func(providerName string) {
		scheduleReclaimOwnership()
		scheduleLoadMemoryRelease()
		sendMessage(LoadedMessage, providerName)
	}
	updater.GeoUpdateHook = onGeoUpdate
	proxydialer.DefaultLoopNotify = reportDialerLoop
}

// Every dial through a looping dialer fails; one report stands for the burst.
const dialerLoopReportInterval = 3 * time.Second

var dialerLoopReports sync.Map

func reportDialerLoop(proxyName string) {
	now := time.Now()
	if last, ok := dialerLoopReports.Load(proxyName); ok && now.Sub(last.(time.Time)) < dialerLoopReportInterval {
		return
	}
	dialerLoopReports.Store(proxyName, now)
	sendMessage(DialerLoopMessage, proxyName)
}
