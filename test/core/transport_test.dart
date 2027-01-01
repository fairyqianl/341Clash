import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Windows Core pipe uses a 128-bit random suffix', () {
    const desktop = 'services/host/src/desktop';
    final pipe = File('$desktop/system/windows.rs').readAsStringSync();
    final token = File('$desktop/session.rs').readAsStringSync();
    expect(pipe, contains('format!("{}{id}", env!("HELPER_CORE_PIPE"))'));
    expect(token, contains('format!("{:032x}", rand::rng().random::<u128>())'));
    expect(token, contains('respond(&mut stream, token).await?'));
    expect(
      File('services/helper/names.txt').readAsLinesSync(),
      contains(r'HELPER_CORE_PIPE=\\.\pipe\NikkiClashCore_'),
    );
  });
}
