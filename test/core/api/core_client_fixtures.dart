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
