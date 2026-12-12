import 'package:fl_clash/common/common.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Caps Flutter's decoded image cache so theme artwork stays crisp in the
/// foreground without hoarding 100 MB of stale bitmaps.
void configureNikkiImageCacheLimits() {
  final cache = PaintingBinding.instance.imageCache;
  final maxBytes = system.isDesktop ? (64 << 20) : (24 << 20);
  final maxEntries = system.isDesktop ? 160 : 80;
  if (cache.maximumSizeBytes > maxBytes) {
    cache.maximumSizeBytes = maxBytes;
  }
  if (cache.maximumSize > maxEntries) {
    cache.maximumSize = maxEntries;
  }
}

/// Drops decoded raster images, live image handles, and cached vector SVGs.
/// Safe to invoke whenever the app moves to the background; assets decode
/// cleanly on demand when the user reopens the UI, with zero effect on the
/// background VPN / Clash core.
void clearNonCoreUiCaches() {
  final imageCache = PaintingBinding.instance.imageCache;
  imageCache.clear();
  imageCache.clearLiveImages();
  svg.cache.clear();
}
