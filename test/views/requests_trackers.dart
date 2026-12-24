part of 'requests_test.dart';

TrackerInfo _tracker({
  required int id,
  String host = 'example.com',
  String network = 'tcp',
  String process = 'curl',
  List<String> chains = const ['Proxy'],
  int download = 0,
}) {
  return TrackerInfo(
    id: id,
    download: download,
    start: DateTime.utc(2026),
    metadata: Metadata(
      network: network,
      host: host,
      destinationIP: '1.1.1.1',
      destinationPort: '443',
      process: process,
    ),
    chains: chains,
    rule: 'DOMAIN',
    rulePayload: host,
  );
}

TrackerInfo _failed({
  required int id,
  String host = 'example.com',
  List<String> chains = const ['Proxy'],
  int second = 0,
}) {
  final start = DateTime.utc(2026, 1, 1, 0, 0, second);
  return _tracker(id: id, host: host, chains: chains).copyWith(
    start: start,
    closedAt: start,
    failure: const ConnectionFailure(kind: ConnectionFailureKind.timeout),
  );
}
