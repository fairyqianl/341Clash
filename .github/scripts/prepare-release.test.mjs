import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

const script = fileURLToPath(new URL('prepare-release.mjs', import.meta.url));
const version = '0.9.5.12';
const commit = 'a'.repeat(40);
const prefix = 'NikkiClash-' + version + '-';
const checksums = prefix + 'SHA256SUMS';
const android = 'android-arm64';
const windows = 'windows-amd64';
const hash = data => createHash('sha256').update(data).digest('hex');

function fixture(t, { omit, repair = false, corrupt, wrongCommit } = {}) {
  const root = mkdtempSync(join(tmpdir(), 'nikki-release-'));
  t.after(() => {
    assert.equal(dirname(root), dirname(join(tmpdir(), 'nikki-release-')));
    rmSync(root, { recursive: true });
  });
  const assets = [];
  const expected = [];
  for (const [platform, suffixes] of [
    [android, ['.apk']],
    [windows, ['-setup.exe', '-portable.zip']],
  ]) {
    const dir = join(root, 'artifacts', 'artifact-' + platform);
    const artifacts = [];
    if (omit !== platform) mkdirSync(dir, { recursive: true });
    for (const suffix of suffixes) {
      const name = prefix + platform + suffix;
      const sha256 = hash(name);
      expected.push([name, sha256]);
      if (omit === platform) {
        assets.push({ name, digest: 'sha256:' + sha256, state: 'uploaded' });
        continue;
      }
      writeFileSync(join(dir, name), corrupt === suffix ? name.toUpperCase() : name);
      artifacts.push({ name, sha256, version, size: name.length,
        commit: wrongCommit === platform ? 'b'.repeat(40) : commit });
    }
    if (artifacts.length) {
      writeFileSync(join(dir, 'manifest.json'), JSON.stringify({ checksums, artifacts }));
    }
  }
  if (repair) {
    writeFileSync(join(root, 'previous.json'), JSON.stringify({
      tag_name: 'v' + version, draft: false, prerelease: true, assets,
    }));
  }
  const result = spawnSync(process.execPath, [script], {
    cwd: root,
    encoding: 'utf8',
    env: {
      GITHUB_SHA: commit,
      VERSION_NO_V: version,
      BUILD_ANDROID: String(omit !== android),
      BUILD_WINDOWS: String(omit !== windows),
      REPAIR: String(repair),
    },
  });
  assert.ifError(result.error);
  return { result, expected, output: join(root, 'release_dist') };
}

for (const omit of [undefined, android, windows]) {
  test('complete checksums for ' + (omit ? 'repair retaining ' + omit : 'both builds'), t => {
    const { result, expected, output } = fixture(t, { omit, repair: !!omit });
    assert.equal(result.status, 0, result.stderr);
    const lines = expected.sort().map(([name, sha]) => sha + '  ' + name + '\n');
    assert.equal(readFileSync(join(output, checksums), 'utf8'), lines.join(''));
    for (const [name] of expected) {
      if (!omit || !name.includes(omit)) assert.equal(readFileSync(join(output, name), 'utf8'), name);
    }
  });
}

for (const [reason, options, message] of [
  ['a new release missing one platform', { omit: android }, /Missing release asset/],
  ['wrong commit', { wrongCommit: windows }, /bbbbbbbb/],
  ['modified installer', { corrupt: '-setup.exe' }, /windows-amd64-setup\.exe/],
]) {
  test('refuses ' + reason, t => {
    const { result } = fixture(t, options);
    assert.notEqual(result.status, 0);
    assert.match(result.stderr, message);
  });
}
