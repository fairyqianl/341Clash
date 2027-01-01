import assert from 'node:assert/strict';
import test from 'node:test';
import { brandAssets, keepBrand, mapAndroidSource } from './mapping.mjs';

test('an Android mapping is idempotent and does not capture a sibling package', () => {
  const src = 'android/main/com/follow/clash/Entry.kt';
  const text = 'com.follow.clash.foo com/follow/clash/foo Lcom/follow/clash/Foo; com.follow.clashx';
  const { dest, mapped } = mapAndroidSource(src, text, new Set([src]));
  assert.equal(dest, 'android/main/com/sqlpxc/clash341/Entry.kt');
  assert.equal(mapped,
    'com.sqlpxc.clash341.foo com/sqlpxc/clash341/foo Lcom/sqlpxc/clash341/Foo; com.follow.clashx');
  assert.deepEqual(mapAndroidSource(dest, mapped, new Set([dest])), { dest, mapped });
  assert.throws(() => mapAndroidSource(src, text, new Set([src, dest])), /overwrite/);
});

test('only reviewed binary edits at existing paths may keep the local image', () => {
  const tv = 'android/app/src/main/res/mipmap-television-hdpi/ic_launcher.webp';
  const ours = new Map(Object.entries(brandAssets));
  const paths = [...ours.keys(), 'new.webp', 'backup_rules.xml', 'lib/main.dart'];
  const base = new Map(paths.map(path => [path, 'before']));
  const incoming = new Map(paths.map(path => [path, 'after']));
  for (const path of paths) if (!ours.has(path)) ours.set(path, 'unknown');
  assert.deepEqual(keepBrand(paths, base, ours, incoming), Object.keys(brandAssets));
  assert.ok(keepBrand([tv], base, ours, incoming).includes(tv));
  for (const missing of [base, ours, incoming]) {
    const saved = missing.get(tv);
    missing.delete(tv);
    assert.deepEqual(keepBrand([tv], base, ours, incoming), []);
    missing.set(tv, saved);
  }
  ours.set(tv, 'changed');
  assert.deepEqual(keepBrand([tv], base, ours, incoming), []);
});

test('the shared system plugin stays in its own namespace', () => {
  const text = 'import com.follow.clash.system.PermissionAnswer\nLcom/follow/clash/system/SystemPlugin;';
  assert.equal(mapAndroidSource('android/A.kt', text, new Set()).mapped, text);
});

test('the system plugin imports the fork common module without moving its generated bindings', () => {
  const path = 'plugins/system/android/src/main/kotlin/com/follow/clash/system/Device.kt';
  const source = [
    'package com.follow.clash.system',
    'import com.follow.clash.common.quickIntent',
    'import com.follow.clash.system.generated.DeviceApi',
  ].join('\n');
  const mapped = source.replace('com.follow.clash.common.', 'com.sqlpxc.clash341.common.');
  const paths = new Set([path]);
  assert.deepEqual(mapAndroidSource(path, source, paths), { dest: path, mapped });
  assert.deepEqual(mapAndroidSource(path, mapped, paths), { dest: path, mapped });
});
