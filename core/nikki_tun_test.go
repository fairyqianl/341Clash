package core

import (
	"net/netip"
	"os"
	"reflect"
	"strings"
	"testing"

	"github.com/metacubex/mihomo/config"
	LC "github.com/metacubex/mihomo/listener/config"
	singtun "github.com/metacubex/sing-tun"
)

func TestWindowsTunMatchesAndroid(t *testing.T) {
	defaults, err := os.ReadFile("../android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt")
	if err != nil {
		t.Fatal(err)
	}
	tun := LC.Tun{
		Inet4Address: []netip.Prefix{netip.MustParsePrefix("198.18.0.1/30")},
		Inet6Address: config.DefaultRawConfig().Tun.Inet6Address,
	}
	applyWindowsTunAddresses(&tun)
	options := singtun.Options{Inet4Address: tun.Inet4Address, Inet6Address: tun.Inet6Address}
	dns4, err := options.Inet4DNSAddress()
	if err != nil {
		t.Fatal(err)
	}
	dns6, err := options.Inet6DNSAddress()
	if err != nil {
		t.Fatal(err)
	}
	if len(dns4) != 1 || len(dns6) != 1 {
		t.Fatalf("unexpected DNS servers: %v, %v", dns4, dns6)
	}
	for key, value := range map[string]string{
		"IPV4_ADDRESS": tun.Inet4Address[0].String(),
		"IPV6_ADDRESS": tun.Inet6Address[0].String(),
		"DNS":          dns4[0].String(),
		"DNS6":         dns6[0].String(),
	} {
		if !strings.Contains(string(defaults), `const val `+key+` = "`+value+`"`) {
			t.Errorf("%s = %s does not match Android", key, value)
		}
	}
}

func TestWindowsTunPreservesProfile(t *testing.T) {
	for _, addresses := range [][]netip.Prefix{
		nil,
		{},
		{netip.MustParsePrefix("fd01::1/126")},
		{netip.MustParsePrefix("fdfe:dcba:9876::1/126"), netip.MustParsePrefix("fd01::1/126")},
	} {
		tun := LC.Tun{
			Inet6Address:        addresses,
			DNSMode:             "disabled",
			RouteExcludeAddress: []netip.Prefix{netip.MustParsePrefix("192.168.0.0/16")},
		}
		want := tun
		want.Inet4Address = []netip.Prefix{netip.MustParsePrefix("192.168.174.101/30")}
		applyWindowsTunAddresses(&tun)
		applyWindowsTunAddresses(&tun)
		if !reflect.DeepEqual(tun, want) {
			t.Errorf("unexpected TUN changes for %v: %+v", addresses, tun)
		}
	}
}
