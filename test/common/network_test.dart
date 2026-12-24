import 'dart:io';

import 'package:fl_clash/common/link_receiver.dart';
import 'package:fl_clash/common/network.dart';
import 'package:fl_clash/common/nikki_identity.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/network_interfaces.dart';

void main() {
  tearDown(() {
    listNetworkInterfaces = ({bool includeLoopback = false}) =>
        NetworkInterface.list(includeLoopback: includeLoopback);
  });

  void listing(List<NetworkInterface> interfaces) {
    listNetworkInterfaces = ({bool includeLoopback = false}) async =>
        interfaces;
  }

  group('isWifi', () {
    test('recognises the usual wireless interface names', () {
      for (final name in ['wlan0', 'Wi-Fi', 'WLAN1', 'en0', 'eth0', 'ETH0']) {
        expect(FakeInterface(name, const []).isWifi, isTrue, reason: name);
      }
    });

    test('does not match an unrelated or suffixed interface', () {
      for (final name in ['en1', 'eth1', 'utun3', 'lo0', '']) {
        expect(FakeInterface(name, const []).isWifi, isFalse, reason: name);
      }
    });
  });

  test('includesIPv4 only counts IPv4 addresses', () {
    expect(FakeInterface('en1', [fakeV4('10.0.0.2')]).includesIPv4, isTrue);
    expect(FakeInterface('en1', [fakeV6('fe80::1')]).includesIPv4, isFalse);
    expect(FakeInterface('en1', const []).includesIPv4, isFalse);
  });

  test('isIPv4 reads the address type', () {
    expect(fakeV4('10.0.0.2').isIPv4, isTrue);
    expect(fakeV6('fe80::1').isIPv4, isFalse);
  });

  for (final name in ['tun0', 'tun12', NikkiIdentity.name]) {
    test('LAN display and link sharing skip $name', () async {
      final tunnel = FakeInterface(name, [fakeV4('192.168.174.101')]);
      listing([tunnel]);
      expect(await getLocalIpAddress(), isEmpty);
      expect(LinkReceiver.lanAddress([tunnel]), isNull);

      final lan = FakeInterface('LAN', [fakeV4('192.168.174.20')]);
      listing([tunnel, lan]);
      expect(await getLocalIpAddress(), '192.168.174.20');
      expect(LinkReceiver.lanAddress([tunnel, lan]), '192.168.174.20');
    });
  }

  group('getLocalIpAddress', () {
    test('prefers a wireless interface over a wired one', () async {
      listing([
        FakeInterface('utun0', [fakeV4('10.9.0.1')]),
        FakeInterface('wlan0', [fakeV4('192.168.1.20')]),
      ]);

      expect(await getLocalIpAddress(), '192.168.1.20');
    });

    test(
      'prefers an IPv4-carrying interface when neither is wireless',
      () async {
        listing([
          FakeInterface('utun0', [fakeV6('fe80::1')]),
          FakeInterface('utun1', [fakeV4('10.9.0.1')]),
        ]);

        expect(await getLocalIpAddress(), '10.9.0.1');
      },
    );

    test('prefers the IPv4 address inside the chosen interface', () async {
      listing([
        FakeInterface('wlan0', [fakeV6('fe80::1'), fakeV4('192.168.1.20')]),
      ]);

      expect(await getLocalIpAddress(), '192.168.1.20');
    });

    test('skips an interface that carries no address at all', () async {
      listing([
        FakeInterface('wlan0', const []),
        FakeInterface('utun0', [fakeV4('10.9.0.1')]),
      ]);

      expect(await getLocalIpAddress(), '10.9.0.1');
    });

    test('returns an empty string when nothing is listed', () async {
      listing([]);

      expect(await getLocalIpAddress(), '');
    });

    test('never asks for the loopback interface', () async {
      bool? asked;
      listNetworkInterfaces = ({bool includeLoopback = false}) async {
        asked = includeLoopback;
        return [];
      };

      await getLocalIpAddress();

      expect(asked, isFalse);
    });
  });
}
