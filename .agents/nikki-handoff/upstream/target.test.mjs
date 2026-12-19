import assert from 'node:assert/strict';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { previewTarget, verifyTarget } from './target.mjs';

const tag = 'v0.9.7-pre.1+1';
const commit = 'a'.repeat(40);
const concord = 'b'.repeat(40);

test('local and CI previews require the same complete candidate', t => {
  const dir = mkdtempSync(join(tmpdir(), 'nikki-candidate-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  const file = join(dir, 'candidate.json');
  assert.throws(() => previewTarget([], file), { code: 'ENOENT' });
  for (const ci of [true, false]) {
    const read = () => previewTarget(ci ? ['--ci'] : [], file);
    for (const pin of [null, {}, { tag, commit }, { tag, commit: '', concord },
      { tag, commit, concord: 'bad' }, { tag: 'main', commit, concord }]) {
      writeFileSync(file, JSON.stringify(pin));
      assert.throws(read, /Invalid preview/);
    }
    writeFileSync(file, JSON.stringify({ tag, commit, concord }));
    assert.deepEqual(read(), { ci, tag, commit, concord });
    assert.throws(() => verifyTarget(read(), concord, commit), /upstream commit/);
    assert.throws(() => verifyTarget(read(), commit, commit), /gitlink/);
    verifyTarget(read(), commit, concord);
  }
});

test('ad hoc inspection requires a tag and full SHA and checks the gitlink', () => {
  for (const args of [[tag], [tag, ''], [tag, 'abc'], [tag, '0'.repeat(40)],
    ['main', commit], ['--ci', commit], [tag, commit, concord]]) {
    assert.throws(() => previewTarget(args));
  }
  const manual = previewTarget([tag, commit]);
  assert.throws(() => verifyTarget(manual, commit, null), /gitlink/);
  verifyTarget(manual, commit, concord);
});
