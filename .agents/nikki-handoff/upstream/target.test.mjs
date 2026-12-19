import assert from 'node:assert/strict';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { checkBase, dependencyFile, previewTarget, resolvePreview, verifyTarget } from './target.mjs';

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
      { tag, commit, concord, unexpected: true },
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

test('dependency review includes Android modules and upstream SDK pins', () => {
  const inputs = [
    '.github/workflows/build.yaml', 'android/observer/build.gradle.kts',
    'android/settings.gradle.kts', 'android/gradle/wrapper/gradle-wrapper.properties',
    'plugins/rust_api/rust/Cargo.lock', 'pubspec.yaml', '.gitmodules',
  ];
  assert.deepEqual([...inputs, 'test/pubspec.yaml.txt', 'lib/app.dart'].filter(dependencyFile), inputs);
});

const api = 'https://api.github.com/repos/concord-net/FlClash';
const stable = {
  tag_name: 'v0.9.6', draft: false, prerelease: false, published_at: '2026-01-01T00:00:00Z',
  id: 1, url: api + '/releases/1',
};
const preview = { ...stable, tag_name: tag, prerelease: true, published_at: '2026-02-01T00:00:00Z' };

test('discovery selects only published releases from the configured repository', async () => {
  const calls = [];
  const request = async (url, options) => {
    assert.equal(options.redirect, 'error');
    calls.push(url);
    const data = url.endsWith('/latest') ? stable
      : url.includes('?') ? [stable, { ...preview, draft: true, tag_name: 'v8.0.0' },
        { ...preview, published_at: stable.published_at, tag_name: 'v0.9.6-pre' }, preview]
      : { sha: commit };
    return { ok: true, json: () => data };
  };
  for (const [flag, channel, name] of [
    ['--latest', 'stable', stable.tag_name], ['--preview', 'preview', tag],
  ]) {
    const result = await resolvePreview([flag], request);
    assert.equal(result.tag, name);
    assert.equal(result.channel, channel);
    assert.equal(result.commit, commit);
    assert.equal(result.ci, false);
    assert.equal(calls.at(-1), api + '/commits/' + encodeURIComponent(name));
    assert.throws(() => verifyTarget(result, 'c'.repeat(40), concord), /commit/);
  }
  await assert.rejects(resolvePreview(['--latest', '--ci'], request), /Invalid preview/);
  assert.equal(calls.length, 4);
});

test('discovery reports missing or unverified sources and never falls back to HEAD', async () => {
  for (const data of [null, [], preview, { ...stable, draft: true }, { ...stable, tag_name: 'main' },
    { ...stable, url: 'https://example.com/' }, { ...stable, published_at: '' }]) {
    await assert.rejects(resolvePreview(['--latest'], async () => ({ ok: true, json: () => data })), /verified/);
  }
  await assert.rejects(resolvePreview(['--preview'], async () => ({ ok: true, json: () => [stable] })), /verified/);
  await assert.rejects(resolvePreview(['--latest'], async () => ({ status: 403 })), /HTTP 403/);
});

test('missing, ambiguous and unrelated merge bases cannot certify the pinned history', () => {
  const pin = { commit, concord };
  checkBase([commit], pin, concord);
  for (const bases of [[], [commit, concord], [concord]]) {
    assert.throws(() => checkBase(bases, pin, concord), /merge base/);
  }
  assert.throws(() => checkBase([commit], pin, commit), /gitlinks/);
});
