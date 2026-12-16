import assert from 'node:assert/strict';
import test from 'node:test';
import { migrationInfo, migrationReview } from './migrations.mjs';

const previous = { version: 5 };
const local = { version: 7 };
const ours = '  6: _primary,\n  7: installDefaults,';
const incoming = 'static const upgradeVersion = 7;\n  6: _color,\n  7: _card,';

test('finds moved migrations and both implementations of each reused step', () => {
  const path = 'lib/database/migration.dart';
  const upstream = migrationInfo(file => file === path ? incoming : '');
  const report = migrationReview(previous, local, upstream, ours);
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
    const report = migrationReview(previous, local, result, ours);
    assert.equal(report.overlap, null);
    assert.equal(report.needsReview, true);
  }
});

test('unchanged upstream steps stay clear of fork-only migrations', () => {
  const base = migrationInfo(file => file.includes('/common/') ? 'const upgradeVersion = 5;' : '');
  const report = migrationReview(base, local, base, ours);
  assert.deepEqual(report.overlap, []);
  assert.equal(report.needsReview, false);
});
