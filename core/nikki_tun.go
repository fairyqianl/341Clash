package core

import (
	"net/netip"

	LC "github.com/metacubex/mihomo/listener/config"
)

func applyWindowsTunAddresses(tun *LC.Tun) {
	tun.Inet4Address = []netip.Prefix{netip.MustParsePrefix("192.168.174.101/30")}
	if len(tun.Inet6Address) == 1 && tun.Inet6Address[0] == netip.MustParsePrefix("fdfe:dcba:9876::1/126") {
		tun.Inet6Address = []netip.Prefix{netip.MustParsePrefix("fd7a:3c91:e4b2::101/126")}
	}
}
