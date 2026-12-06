//go:build go1.24

package dialer

import (
	"errors"
	"fmt"
	"io"
	"net"
	"net/netip"
	"runtime"
	"sync"
	"sync/atomic"
	"weak"
)

var ErrLocalDestination = errors.New("local destination blocked by FlClash")
var blockLocal atomic.Bool
var sharedSpace = netip.MustParsePrefix("100.64.0.0/10")
var nat64 = netip.MustParsePrefix("64:ff9b::/96")
var thisNetwork = netip.MustParsePrefix("0.0.0.0/8")

var oldSockets = struct {
	sync.Mutex
	close map[any]func()
}{close: make(map[any]func())}

func SetBlockLocalDestinations(block bool) bool {
	oldSockets.Lock()
	defer oldSockets.Unlock()
	if blockLocal.Swap(block) == block {
		return false
	}
	if block {
		for _, closeSocket := range oldSockets.close {
			closeSocket()
		}
		clear(oldSockets.close)
	}
	return true
}

func BlockLocalDestinations() bool { return blockLocal.Load() }

func localDestination(ip netip.Addr) bool {
	ip = ip.Unmap().WithZone("")
	if nat64.Contains(ip) {
		raw := ip.As16()
		ip = netip.AddrFrom4([4]byte(raw[12:]))
	}
	return !ip.IsGlobalUnicast() || ip.IsPrivate() || sharedSpace.Contains(ip) || thisNetwork.Contains(ip)
}

func CheckDestination(ip netip.Addr) error {
	if blockLocal.Load() && localDestination(ip) {
		return fmt.Errorf("%w: %s", ErrLocalDestination, ip)
	}
	return nil
}

// Keep the native socket (and its packet fast paths) while protection is off.
// A weak reference lets an abandoned or closed socket be collected as usual.
func rememberSocket[T any, P interface {
	*T
	io.Closer
}](conn P) {
	ref := weak.Make((*T)(conn))
	oldSockets.close[ref] = func() {
		if c := ref.Value(); c != nil {
			_ = P(c).Close()
		}
	}
	runtime.AddCleanup((*T)(conn), func(key weak.Pointer[T]) {
		oldSockets.Lock()
		delete(oldSockets.close, key)
		oldSockets.Unlock()
	}, ref)
}

func admitConnection(conn net.Conn, ip netip.Addr) (net.Conn, error) {
	if !localDestination(ip) {
		return conn, nil
	}
	oldSockets.Lock()
	defer oldSockets.Unlock()
	if err := CheckDestination(ip); err != nil {
		_ = conn.Close()
		return nil, err
	}
	switch c := conn.(type) {
	case *net.TCPConn:
		rememberSocket(c)
	case *net.UDPConn:
		rememberSocket(c)
	}
	return conn, nil
}

func admitPacketSocket(pc net.PacketConn) net.PacketConn {
	oldSockets.Lock()
	defer oldSockets.Unlock()
	if !blockLocal.Load() {
		if c, ok := pc.(*net.UDPConn); ok {
			rememberSocket(c)
			return pc
		}
	}
	return &checkedPacketConn{pc}
}

type checkedPacketConn struct{ net.PacketConn }

func (c *checkedPacketConn) WriteTo(data []byte, addr net.Addr) (int, error) {
	if BlockLocalDestinations() {
		peer, ok := addr.(interface{ AddrPort() netip.AddrPort })
		if !ok {
			return 0, ErrLocalDestination
		}
		if err := CheckDestination(peer.AddrPort().Addr()); err != nil {
			return 0, err
		}
	}
	return c.PacketConn.WriteTo(data, addr)
}
