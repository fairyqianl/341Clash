part of 'core_client_test.dart';

Future<void> settle() => Future<void>.delayed(Duration.zero);

JsonMap _object(Object? value) => value as JsonMap;

(int, String?) _eventWithIsolate(JsonMap event) =>
    (event['n'] as int, Isolate.current.debugName);

Map<String, Object?> _limits(int maxMessage) => {
  'limits': {'maxMessage': maxMessage, 'maxBatchBytes': 65536},
};

final _tooLarge = throwsA(
  isA<CoreMethodException>().having(
    (error) => error.code,
    'code',
    'payload_too_large',
  ),
);

/// Lets pending microtasks run but no event, such as an isolate's result.
Future<void> _runMicrotasks() async {
  for (var turn = 0; turn < 20; turn++) {
    await Future<void>.value();
  }
}

Future<void> _checkPausedResync(
  FakeFrameChannel channel,
  Stream<WatchFrame<JsonMap, int>> stream,
  Future<int> Function() answerOpen,
) async {
  final frames = <WatchFrame<JsonMap, int>>[];
  final subscription = stream.listen(frames.add);
  await answerOpen();
  subscription.pause();
  channel.event(7, [
    {'n': 1},
  ]);
  channel.push({
    'jsonrpc': '2.0',
    'method': r'$/event',
    'params': {'sub': 7, 'resync': true},
  });
  await Future<void>.delayed(const Duration(milliseconds: 120));
  expect(channel.calls('traffic.watch'), hasLength(2));
  channel.answer(channel.lastCall('traffic.watch')['id'], {
    'sub': 8,
    'snapshot': {'total': 9},
  });
  await settle();
  expect(frames, hasLength(1));
  expect(channel.calls(r'$/credit'), hasLength(1));
  subscription.resume();
  await settle();
  expect(frames[1].events, [1]);
  expect(frames.last.snapshot, {'total': 9});
  expect(frames.last.resynced, isTrue);
  expect(channel.calls(r'$/credit'), hasLength(2));
  expect(channel.lastCall(r'$/credit')['params'], {'sub': 8, 'n': 4});
  await subscription.cancel();
}
