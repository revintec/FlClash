package core

import (
	"context"
	"errors"
	"net"
	"net/netip"
	"testing"

	"github.com/metacubex/mihomo/adapter"
	"github.com/metacubex/mihomo/adapter/outbound"
	"github.com/metacubex/mihomo/component/dialer"
	"github.com/metacubex/mihomo/component/resolver"
	"github.com/metacubex/mihomo/component/trie"
	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
)

func withLocalBlock(t *testing.T, block bool) {
	t.Helper()
	old := dialer.BlockLocalDestinations()
	dialer.SetBlockLocalDestinations(block)
	t.Cleanup(func() { dialer.SetBlockLocalDestinations(old) })
}

func TestLocalDestinationsAcrossModes(t *testing.T) {
	withLocalBlock(t, true)
	mode := tunnel.Mode()
	t.Cleanup(func() { tunnel.SetMode(mode) })
	for _, m := range []tunnel.TunnelMode{tunnel.Rule, tunnel.Global, tunnel.Direct} {
		tunnel.SetMode(m)
		for _, forced := range []string{"", "DIRECT"} {
			_, err := tunnel.ResolveRoute(&C.Metadata{DstIP: netip.MustParseAddr("192.168.1.1"), DstPort: 443, SpecialProxy: forced})
			if !errors.Is(err, dialer.ErrLocalDestination) {
				t.Fatalf("mode %v, forced %q: %v", m, forced, err)
			}
		}
	}
	for _, s := range []string{"10.1.2.3", "172.31.255.255", "192.168.2.1", "127.2.3.4", "169.254.1.2", "::1", "fd00::1", "fe80::1%test0", "::ffff:192.168.1.2", "64:ff9b::c0a8:102", "0.1.2.3", "::", "224.0.0.1", "ff02::1", "255.255.255.255", "100.64.0.1"} {
		if !errors.Is(dialer.CheckDestination(netip.MustParseAddr(s)), dialer.ErrLocalDestination) {
			t.Errorf("allowed %s", s)
		}
	}
	for _, s := range []string{"172.32.0.1", "1.1.1.1", "2606:4700:4700::1111", "64:ff9b::101:101"} {
		if err := dialer.CheckDestination(netip.MustParseAddr(s)); err != nil {
			t.Error(err)
		}
	}
}

type recordedDestination struct {
	*outbound.Base
	called *C.Metadata
}

func (r *recordedDestination) DialContext(_ context.Context, m *C.Metadata) (C.Conn, error) {
	r.called = m
	return nil, nil
}
func (r *recordedDestination) ListenPacketContext(_ context.Context, m *C.Metadata) (C.PacketConn, error) {
	r.called = m
	return nil, nil
}

func TestLocalDestinationAdapterPinsResolvedIP(t *testing.T) {
	withLocalBlock(t, true)
	hosts := trie.New[resolver.HostValue]()
	old := resolver.DefaultHosts
	resolver.DefaultHosts = resolver.NewHosts(hosts)
	t.Cleanup(func() { resolver.DefaultHosts = old })
	for name, ips := range map[string][]string{"private.example": {"192.168.1.1"}, "mixed.example": {"1.1.1.1", "::1"}, "public.example": {"1.1.1.1"}} {
		value, err := resolver.NewHostValue(ips)
		if err != nil {
			t.Fatal(err)
		}
		if err := hosts.Insert(name, value); err != nil {
			t.Fatal(err)
		}
	}
	reached := &recordedDestination{Base: outbound.NewBase(outbound.BaseOption{Type: C.Socks5})}
	proxy := adapter.NewProxy(reached)
	for _, udp := range []bool{false, true} {
		for _, host := range []string{"private.example", "mixed.example", "public.example"} {
			reached.called = nil
			m := &C.Metadata{Host: host, DstPort: 443}
			var err error
			if udp {
				_, err = proxy.ListenPacketContext(context.Background(), m)
			} else {
				_, err = proxy.DialContext(context.Background(), m)
			}
			if host != "public.example" {
				if !errors.Is(err, dialer.ErrLocalDestination) || reached.called != nil {
					t.Fatalf("udp=%v %s: %v, reached %v", udp, host, err, reached.called)
				}
			} else if err != nil || reached.called == nil || reached.called.Host != "" || reached.called.DstIP.String() != "1.1.1.1" || m.Host != host {
				t.Fatalf("udp=%v %s: %v, reached %v", udp, host, err, reached.called)
			}
		}
	}
}

func TestLocalDestinationsOnCoreSockets(t *testing.T) {
	withLocalBlock(t, false)
	ctx := context.Background()
	listener, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer listener.Close()
	conn, err := dialer.DialContext(ctx, "tcp4", listener.Addr().String())
	if err != nil {
		t.Fatal(err)
	}
	defer conn.Close()
	pending, err := dialer.DialContext(ctx, "tcp4", listener.Addr().String(), dialer.WithTFO(true))
	if err != nil {
		t.Fatal(err)
	}
	defer pending.Close()
	old, err := dialer.ListenPacket(ctx, "udp4", "127.0.0.1:0", netip.AddrPort{})
	if err != nil {
		t.Fatal(err)
	}
	defer old.Close()
	dialer.SetBlockLocalDestinations(true)
	if _, err := pending.Write([]byte{1}); !errors.Is(err, dialer.ErrLocalDestination) && !errors.Is(err, net.ErrClosed) {
		t.Fatalf("TCP fast open admitted before protection: %v", err)
	}
	if _, err := conn.Write([]byte{1}); !errors.Is(err, net.ErrClosed) {
		t.Fatalf("existing TCP connection: %v", err)
	}
	peer, err := net.ListenUDP("udp4", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	defer peer.Close()
	dest := peer.LocalAddr().(*net.UDPAddr).AddrPort()
	if _, err := old.WriteTo([]byte{1}, net.UDPAddrFromAddrPort(dest)); !errors.Is(err, net.ErrClosed) {
		t.Fatalf("existing UDP socket: %v", err)
	}
	for _, network := range []string{"tcp4", "udp4"} {
		if _, err := dialer.DialContext(ctx, network, listener.Addr().String()); !errors.Is(err, dialer.ErrLocalDestination) {
			t.Fatalf("new %s connection: %v", network, err)
		}
	}
	if _, err := dialer.ListenPacket(ctx, "udp4", "", dest); !errors.Is(err, dialer.ErrLocalDestination) {
		t.Fatalf("UDP peer: %v", err)
	}
	pc, err := dialer.ListenPacket(ctx, "udp4", "127.0.0.1:0", netip.AddrPort{})
	if err != nil {
		t.Fatal(err)
	}
	defer pc.Close()
	if _, err := pc.WriteTo([]byte{1}, net.UDPAddrFromAddrPort(dest)); !errors.Is(err, dialer.ErrLocalDestination) {
		t.Fatalf("UDP peer at send time: %v", err)
	}
}
