part of 'current_outbound_test.dart';

class _HeldFlags extends CachingAssetBundle {
  var release = Completer<void>();

  @override
  Future<ByteData> load(String key) async {
    if (key.startsWith('packages/circle_flags/')) await release.future;
    return rootBundle.load(key);
  }
}

class _SphereFlags extends CachingAssetBundle {
  var release = Completer<void>()..complete();
  String? missing;
  var loads = 0;

  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    loads++;
    await release.future;
    if (key.endsWith('/$missing.svg')) throw FlutterError('no asset $key');
    return rootBundle.loadString(key, cache: false);
  }
}
