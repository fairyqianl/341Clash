import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/common/release_version.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:url_launcher/url_launcher.dart';

import 'nikki_android.dart';
import 'release_asset.dart';
import 'system.dart';

@visibleForTesting
Future<bool> Function(Uri uri) launchReleasePage = (uri) =>
    system.isAndroid
        ? NikkiAndroid.openReleaseInBrowser(uri)
        : launchUrl(uri, mode: LaunchMode.externalApplication);

const _builtReleaseTag = String.fromEnvironment('RELEASE_TAG');

/// A prerelease build carries only `X.Y.Z` as its version name, so the tag
/// tool/package.dart writes into env.json is what tells it apart.
ReleaseVersion installedReleaseVersion(
  String packageVersion, {
  String builtTag = _builtReleaseTag,
}) {
  return ReleaseVersion.tryParse(builtTag) ??
      ReleaseVersion.tryParse(packageVersion) ??
      const ReleaseVersion(0, 0, 0);
}

/// About names a prerelease by its tag, which its version name leaves out.
String installedVersionLabel(
  String packageVersion, {
  String builtTag = _builtReleaseTag,
}) => ReleaseVersion.tryParse(builtTag)?.toString() ?? 'v$packageVersion';

/// The installed version as the update card sets it beside a tag without its
/// leading `v`.
String installedVersionName(
  String packageVersion, {
  String builtTag = _builtReleaseTag,
}) => installedVersionLabel(
  packageVersion,
  builtTag: builtTag,
).replaceFirst(RegExp('^v'), '');

Uri releasePageUri(String tag) =>
    Uri.https('github.com', '/$repository/releases/tag/$tag');

Future<bool> openReleasePage(String tag) => launchReleasePage(releasePageUri(tag));

Future<bool> openUpdateLink(Uri uri) => launchReleasePage(uri);

Uri releaseAssetUri(String tag, String name) =>
    Uri.https('github.com', '/$repository/releases/download/$tag/$name');

Uri browserUpdateUri(String tag, {required bool installed, Abi? abi}) {
  final platform = abi ?? Abi.current();
  if (!namesReleaseFiles(tag)) return releasePageUri(tag);
  final SelfUpdateAsset? asset = platform == Abi.windowsX64 && !installed
      ? (
          os: ReleaseOs.windows,
          arch: ReleaseArch.amd64,
          form: ReleaseForm.portable,
          extension: 'zip',
        )
      : selfUpdateAssetFor(platform, replaceable: installed);
  if (asset == null) return releasePageUri(tag);
  return releaseAssetUri(tag, updateAssetName(tag, asset));
}

Future<Uri> browserDownload(
  String tag, {
  required bool installed,
  Abi? abi,
}) async {
  final fallback = releasePageUri(tag);
  final uri = browserUpdateUri(tag, installed: installed, abi: abi);
  if (uri == fallback) return fallback;
  final client = HttpClient();
  Future<bool> available() async {
    final request = await client.headUrl(uri);
    request.followRedirects = false;
    final response = await request.close();
    return response.statusCode == HttpStatus.ok || response.isRedirect;
  }

  try {
    if (await available().timeout(const Duration(seconds: 3))) return uri;
  } on Exception {
    return fallback;
  } finally {
    client.close(force: true);
  }
  return fallback;
}
