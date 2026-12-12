import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { createReadStream } from 'node:fs';
import { copyFile, mkdir, readFile, stat, writeFile } from 'node:fs/promises';

const { VERSION_NO_V: version, GITHUB_SHA: commit, BUILD_ANDROID, BUILD_WINDOWS } = process.env;
assert.match(version, /^\d+\.\d+\.\d+\.[1-9]\d*$/);
assert.match(commit, /^[0-9a-f]{40}$/);
assert(BUILD_ANDROID === 'true' || BUILD_WINDOWS === 'true');
const prefix = `NikkiClash-${version}-`;
const checksums = prefix + 'SHA256SUMS';
const sums = new Map();

async function readJson(file) {
  return JSON.parse(await readFile(file, 'utf8'));
}

const previous = process.env.REPAIR === 'true' ? await readJson('previous.json') : null;
if (previous) {
  assert.equal(previous.tag_name, 'v' + version);
  assert.equal(previous.prerelease, true);
  assert.equal(previous.draft, false);
}

await mkdir('release_dist');
for (const [platform, built, extensions] of [
  ['android-arm64', BUILD_ANDROID, ['.apk']],
  ['windows-amd64', BUILD_WINDOWS, ['-portable.zip', '-setup.exe']],
]) {
  const names = extensions.map(ext => prefix + platform + ext);
  if (built === 'false') {
    for (const name of names) {
      const asset = previous?.assets.find(item => item.name === name);
      assert.equal(asset?.state, 'uploaded', `Missing release asset: ${name}`);
      assert.match(asset.digest, /^sha256:[a-f0-9]{64}$/);
      sums.set(name, asset.digest.slice('sha256:'.length));
    }
    continue;
  }

  assert.equal(built, 'true');
  const dir = `artifacts/artifact-${platform}`;
  const manifest = await readJson(dir + '/manifest.json');
  assert.equal(manifest.checksums, checksums);
  assert.deepEqual(manifest.artifacts.map(item => item.name).sort(), names);
  for (const entry of manifest.artifacts) {
    const file = dir + '/' + entry.name;
    assert.equal(entry.version, version);
    assert.equal(entry.commit, commit);
    assert.equal((await stat(file)).size, entry.size);
    const hash = createHash('sha256');
    for await (const chunk of createReadStream(file)) hash.update(chunk);
    assert.equal(hash.digest('hex'), entry.sha256, file);
    await copyFile(file, 'release_dist/' + entry.name);
    sums.set(entry.name, entry.sha256);
  }
}

const lines = [...sums.keys()].sort().map(name => `${sums.get(name)}  ${name}\n`);
await writeFile('release_dist/' + checksums, lines.join(''));
