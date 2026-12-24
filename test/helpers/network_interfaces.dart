import 'dart:io';
import 'dart:typed_data';

class _FakeAddress implements InterfaceAddress {
  _FakeAddress(this.address, this.type);

  @override
  final String address;

  @override
  final InternetAddressType type;

  @override
  Uint8List get rawAddress => InternetAddress(address).rawAddress;

  @override
  bool get isLoopback => InternetAddress(address).isLoopback;

  @override
  bool get isLinkLocal => InternetAddress(address).isLinkLocal;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeInterface implements NetworkInterface {
  FakeInterface(this.name, this.addresses);

  @override
  final String name;

  @override
  final List<InterfaceAddress> addresses;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

InterfaceAddress fakeV4(String address) =>
    _FakeAddress(address, InternetAddressType.IPv4);

InterfaceAddress fakeV6(String address) =>
    _FakeAddress(address, InternetAddressType.IPv6);
