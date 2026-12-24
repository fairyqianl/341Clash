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

/// A channel that cannot write to one connection in particular, as the Android ones cannot.
class _Plain implements FrameChannel {
  _Plain(this.inner);

  final FakeFrameChannel inner;

  @override
  Stream<Uint8List> get frames => inner.frames;

  @override
  Stream<ChannelEvent> get events => inner.events;

  @override
  int? get generation => inner.generation;

  @override
  Future<int> waitUntilConnected(Duration timeout) =>
      inner.waitUntilConnected(timeout);

  @override
  void send(List<int> frame) => inner.send(frame);

  @override
  Future<void> close() => inner.close();
}
