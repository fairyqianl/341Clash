import 'package:flutter/services.dart';

import 'nikki_identity.dart';

abstract final class NikkiAndroid {
  static const _channel = MethodChannel(
    '${NikkiIdentity.channelNamespace}/nikki',
  );

  static Future<void> setBackgroundUiReleaseAllowed(bool allowed) =>
      _channel.invokeMethod<void>('setBackgroundUiReleaseAllowed', allowed);

  static Future<bool> openReleaseInBrowser(Uri uri) async =>
      await _channel.invokeMethod<bool>('openReleaseInBrowser', uri.toString()) ??
      false;
}
