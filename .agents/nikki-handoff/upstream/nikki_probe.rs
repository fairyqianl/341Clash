use super::*;
use concord_tun::testing::nikki::{IfaceInfo, Os, Step, plan_desktop};

const V4: &str = "@IPV4_ADDRESS@";
const V6: &str = "@IPV6_ADDRESS@";
const DNS4: &str = "@DNS@";
const DNS6: &str = "@DNS6@";

#[test]
fn android_inherited_addresses_and_dns() {
    for ipv6 in [false, true] {
        let mut tun = InheritedTun {
            mtu: None,
            address: vec![V4.into()],
            dns: vec![DNS4.into()],
            refuse_ipv6: false,
            congestion_controller: None,
        };
        let mut dns = vec![format!("{DNS4}:53")];
        if ipv6 {
            tun.address.push(V6.into());
            tun.dns.push(DNS6.into());
            dns.push(format!("[{DNS6}]:53"));
        }
        let (options, _) = vpn_options(&tun, &ResourceProfile::default()).unwrap();
        assert!(!options.auto_route);
        assert_eq!(options.inet4_address, [Prefix::parse(V4).unwrap()]);
        assert_eq!(options.inet6_address, Prefix::parse(V6).filter(|_| ipv6).as_slice());
        assert_eq!(options.dns_hijack, dns);
    }
}

fn override_windows(options: &mut TunOptions) {
    options.inet4_address = vec![Prefix::parse(V4).unwrap()];
    if options.inet6_address == [Prefix::parse(DEFAULT_INET6).unwrap()] {
        options.inet6_address = vec![Prefix::parse(V6).unwrap()];
    }
}

#[test]
fn windows_gateways_after_override() {
    let iface = IfaceInfo { name: "NikkiClash".into(), index: 1 };
    for ipv6 in [false, true] {
        for pool in [None, Some(IpCidr::parse("28.0.0.1/8").unwrap())] {
            let inferred = inet4_of(pool);
            assert_ne!(inferred, Prefix::parse(V4));
            let mut options = options_of(&TunConfig::default(), inferred, ipv6, &ResourceProfile::default());
            options.auto_route = true;
            override_windows(&mut options);
            let plan = plan_desktop(Os::Windows, &options, &iface);
            let gateways: Vec<_> = plan.steps.iter().filter_map(|step| match step {
                Step::Route(route) => route.gateway.map(|ip| ip.to_string()),
                _ => None,
            }).collect();
            let mut expected = vec![DNS4];
            if ipv6 {
                expected.push(DNS6);
            }
            assert_eq!(gateways, expected);
            options.auto_route = false;
            assert!(plan_desktop(Os::Windows, &options, &iface).steps.is_empty());
        }
    }
}

#[test]
fn custom_ipv6_is_preserved() {
    let custom = Prefix::parse("2001:db8::1/126").unwrap();
    let mut options = TunOptions::default();
    options.inet6_address = vec![custom];
    override_windows(&mut options);
    assert_eq!(options.inet6_address, [custom]);
}
