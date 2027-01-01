import assert from 'node:assert/strict';
import test from 'node:test';
import { migrationInfo, migrationReview } from './migrations.mjs';

const path = 'lib/database/migration.dart';
const first = '1: a, 2: b, 3: c, 4: d, 5: e,';
const source = (n, tail = '') =>
  'static const upgradeVersion = ' + n + '; static const _upgrades = {' + first + tail + '};';
const ours = 'const nikkiUpgrades = <int, Config Function(Config)>{6: _primary, 7: installDefaults,};';
const parse = (text, localSource = ours) => migrationInfo(file => file === path
  ? text : file.endsWith('/upgrades.dart') ? localSource : '');
const previous = parse(source(5));
const local = parse(source(7, '...nikkiUpgrades,'));
const incoming = source(7, '6: _color, 7: _card,');

test('finds moved migrations and both implementations of each reused step', () => {
  const upstream = migrationInfo(file => file === path ? incoming : '');
  const report = migrationReview(previous, local, upstream);
  assert.equal(report.incomingPath, path);
  assert.deepEqual(report.overlap, [6, 7]);
  assert.deepEqual(report.conflicts, [
    { id: 6, local: '_primary', incoming: '_color' },
    { id: 7, local: 'installDefaults', incoming: '_card' },
  ]);
  assert.equal(report.needsReview, true);
});

test('an absent or ambiguous version never reports a clean comparison', () => {
  for (const result of [migrationInfo(() => ''), migrationInfo(() => incoming)]) {
    const report = migrationReview(previous, local, result);
    assert.equal(report.overlap, null);
    assert.equal(report.needsReview, true);
  }
});

test('unchanged upstream steps stay clear of fork-only migrations', () => {
  const base = migrationInfo(file => file.includes('/common/') ? source(5) : '');
  const report = migrationReview(base, local, base);
  assert.deepEqual(report.overlap, []);
  assert.equal(report.needsReview, false);
});

test('previously reused IDs stay visible alongside new theme steps', () => {
  const next = parse(source(9, '6: _color, 7: _card, 8: _followIconColor, 9: _dropSystemRed,'));
  const report = migrationReview(parse(incoming), local, next);
  assert.deepEqual(report.overlap, []);
  assert.deepEqual(report.reused.map(item => item.id), [6, 7]);
  assert.deepEqual(report.changed.map(item => item.incoming), ['_followIconColor', '_dropSystemRed']);
  assert.equal(report.needsReview, true);
  const renamed = migrationReview(previous, local, parse(source(5).replace('4: d', '4: _renamed')));
  assert.equal(renamed.needsReview, true);
});

test('missing rows, duplicate IDs, opaque tables or unknown spreads stop a preview', () => {
  for (const tail of ['', '6: x, 6: y, 7: z,', '...more,', '6: fn(), 7: y,', '6: x, ...nikkiUpgrades,']) {
    assert.equal(parse(source(7, tail)), null);
  }
  assert.equal(parse(source(7, '...nikkiUpgrades,'), ''), null);
  assert.equal(parse(source(7, '...nikkiUpgrades,'), ours.replace('7:', '6:')), null);
  assert.equal(migrationReview(previous, null, previous).overlap, null);
});

const rustPath = 'services/host/src/settings/upgrades.rs';
const rust = (steps, length = 2) =>
  'pub(crate) const LATEST: i64 = STEPS.len() as i64;\n' +
  'const STEPS: [fn(&mut Json); ' + length + '] = [' + steps + '];';
const fromRust = text => migrationInfo(file => file === rustPath ? text : '');

test('compares Dart to Rust and tracks numbered overrides in the host', () => {
  const host = fromRust(rust('a, b, c, d, e, f, g,', 7));
  assert.deepEqual(migrationReview(previous, local, host).overlap, [6, 7]);
  const variant = fromRust(rust('a, b, c, d, e, nikki_color, nikki_channel,', 7));
  assert.deepEqual(migrationReview(host, variant, host).reused.map(s => s.id), [6, 7]);
  assert.equal(host.path, rustPath);
});

test('stops on mixed sources, a missing step, expressions or an unknown version', () => {
  const good = rust('a, b,');
  for (const s of [good + good, rust('a,'), rust('a,,b'), rust('a, b()'), good.replace('STEPS.len()', '3')]) {
    assert.equal(fromRust(s), null);
  }
  assert.equal(migrationInfo(file => file === path ? incoming : file === rustPath ? good : ''), null);
});
