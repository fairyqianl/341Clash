import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import {
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

import { ensureWindowsTunPatch } from './windows-tun.mjs';

const repository = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '..',
  '..',
);
const target = 'crates/engine/src/engine/tun.rs';
const patchText = readFileSync(
  path.join(repository, 'tool/nikki/windows-tun.patch'),
  'utf8',
);
const baseSource = git(repository, ['-C', 'concord', 'show', `HEAD:${target}`]);

function git(cwd, args) {
  const result = spawnSync('git', args, { cwd, encoding: 'utf8' });
  assert.equal(
    result.status,
    0,
    `git ${args.join(' ')}: ${result.stderr || result.stdout}`,
  );
  return result.stdout;
}

function fixture(t, { source = baseSource, pinConcord, autocrlf = 'false' } = {}) {
  const root = mkdtempSync(path.join(tmpdir(), 'nikki-tun-'));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const file = path.join(root, 'concord', target);
  mkdirSync(path.dirname(file), { recursive: true });
  mkdirSync(path.join(root, 'tool/nikki'), { recursive: true });
  mkdirSync(path.join(root, '.agents/nikki-handoff/upstream'), {
    recursive: true,
  });
  writeFileSync(path.join(root, 'tool/nikki/windows-tun.patch'), patchText);
  writeFileSync(file, source);
  git(root, ['-C', 'concord', 'init', '-q']);
  git(root, ['-C', 'concord', 'config', 'core.autocrlf', autocrlf]);
  git(root, ['-C', 'concord', 'add', target]);
  git(root, [
    '-C',
    'concord',
    '-c',
    'user.name=Test',
    '-c',
    'user.email=test@example.invalid',
    'commit',
    '-qm',
    'base',
  ]);
  const commit = git(root, ['-C', 'concord', 'rev-parse', 'HEAD']).trim();
  writeFileSync(
    path.join(root, '.agents/nikki-handoff/upstream/pin.json'),
    JSON.stringify({ tag: 'v0.9.6', commit: '0'.repeat(40), concord: pinConcord ?? commit }),
  );
  return { root, file, commit };
}

function rejectsWith(code) {
  return (error) => {
    assert.equal(error.code, code);
    assert.match(error.message, new RegExp(code));
    return true;
  };
}

test('direct Windows builds check the patch without changing the checkout', (t) => {
  const { root, file } = fixture(t);
  const script = path.join(root, 'tool/nikki/windows-tun.mjs');
  writeFileSync(script, readFileSync(path.join(repository, 'tool/nikki/windows-tun.mjs')));
  const check = () => spawnSync(process.execPath, [script, '--check'], {
    cwd: path.join(root, 'concord'),
    encoding: 'utf8',
  });
  const before = readFileSync(file);
  const missing = check();
  assert.equal(missing.status, 1);
  assert.match(missing.stderr, /run node tool\/nikki\/windows-tun\.mjs/);
  assert.deepEqual(readFileSync(file), before);
  ensureWindowsTunPatch({ root });
  const patched = readFileSync(file);
  const ready = check();
  assert.equal(ready.status, 0, ready.stderr);
  assert.match(ready.stdout, /already applied/);
  assert.deepEqual(readFileSync(file), patched);
});

test('a different preview candidate cannot retarget the build', (t) => {
  const { root, commit } = fixture(t);
  writeFileSync(
    path.join(root, '.agents/nikki-handoff/upstream/candidate.json'),
    JSON.stringify({ tag: 'v1.2.3', commit: 'a'.repeat(40), concord: 'b'.repeat(40) }),
  );
  const result = ensureWindowsTunPatch({ root, dryRun: true });
  assert.equal(result.pin.concord, commit);
  assert.equal(result.wouldApply, true);
});

test('applies once and leaves the second run and commit alone', (t) => {
  const { root, file, commit } = fixture(t);
  const before = readFileSync(file, 'utf8');
  assert.equal(
    git(root, ['-C', 'concord', 'rev-parse', 'HEAD']).trim(),
    commit,
  );

  const first = ensureWindowsTunPatch({ root });
  assert.equal(first.state, 'applied');
  assert.equal(first.changed, true);
  const once = readFileSync(file, 'utf8');
  assert.notEqual(once, before);
  assert.match(once, /inet4_address/);

  const second = ensureWindowsTunPatch({ root });
  assert.equal(second.state, 'applied');
  assert.equal(second.changed, false);
  assert.equal(readFileSync(file, 'utf8'), once);
  assert.equal(
    git(root, ['-C', 'concord', 'rev-parse', 'HEAD']).trim(),
    commit,
  );
  assert.equal(git(root, ['-C', 'concord', 'diff', '--cached', '--name-only']), '');
  assert.equal(
    git(root, ['-C', 'concord', 'status', '--porcelain']).trim(),
    `M ${target}`,
  );
});

test('dry-run reports an unapplied patch without touching the file', (t) => {
  const { root, file } = fixture(t);
  const before = readFileSync(file, 'utf8');

  const result = ensureWindowsTunPatch({ root, dryRun: true });

  assert.equal(result.state, 'unapplied');
  assert.equal(result.wouldApply, true);
  assert.equal(result.changed, false);
  assert.equal(readFileSync(file, 'utf8'), before);
  assert.equal(git(root, ['-C', 'concord', 'status', '--porcelain']), '');
});

test('refuses a checkout whose commit does not match pin.json', (t) => {
  const { root, file } = fixture(t, { pinConcord: 'f'.repeat(40) });
  const before = readFileSync(file, 'utf8');

  assert.throws(() => ensureWindowsTunPatch({ root }), rejectsWith('version-mismatch'));
  assert.equal(readFileSync(file, 'utf8'), before);
  assert.equal(git(root, ['-C', 'concord', 'status', '--porcelain']), '');
});

test('detects a partially applied patch and does not complete it', (t) => {
  const { root, file } = fixture(t);
  ensureWindowsTunPatch({ root });
  const lines = readFileSync(file, 'utf8').split('\n');
  const index = lines.findIndex((line) => line.includes('inet4_address'));
  assert.ok(index >= 0);
  lines.splice(index, 1);
  writeFileSync(file, lines.join('\n'));
  const partial = readFileSync(file, 'utf8');

  assert.throws(
    () => ensureWindowsTunPatch({ root }),
    rejectsWith('partially-applied'),
  );
  assert.equal(readFileSync(file, 'utf8'), partial);
});

test('reports local edits that break patch context without overwriting them', (t) => {
  const marker = 'congestion_of(&applied.tun.congestion_controller)';
  assert.ok(baseSource.includes(marker));
  const { root, file } = fixture(t, {
    source: baseSource.replace(marker, 'congestion_of(&applied.tun.congestion_controller, 0)'),
  });
  const before = readFileSync(file, 'utf8');

  assert.throws(() => ensureWindowsTunPatch({ root }), rejectsWith('modified'));
  assert.equal(readFileSync(file, 'utf8'), before);
});

test('keeps unrelated local edits when the patch is already applied', (t) => {
  const { root, file } = fixture(t);
  ensureWindowsTunPatch({ root });
  writeFileSync(file, `${readFileSync(file, 'utf8')}// local note\n`);

  const result = ensureWindowsTunPatch({ root });

  assert.equal(result.state, 'applied');
  assert.equal(result.changed, false);
  assert.match(readFileSync(file, 'utf8'), /\/\/ local note\n$/);
});

for (const autocrlf of ['true', 'false']) {
  for (const [label, eol] of [
    ['LF', '\n'],
    ['CRLF', '\r\n'],
  ]) {
    test(`preserves ${label} endings with core.autocrlf=${autocrlf}`, (t) => {
      const source = baseSource
        .replace(/\r\n?/g, '\n')
        .replace(/\n/g, eol);
      const { root, file } = fixture(t, { source, autocrlf });

      const first = ensureWindowsTunPatch({ root });
      const text = readFileSync(file, 'utf8');
      assert.equal(first.state, 'applied');
      assert.equal(first.changed, true);
      assert.match(text, /inet4_address/);
      if (eol === '\r\n') {
        assert.equal(/(?<!\r)\n/.test(text), false);
      } else {
        assert.equal(text.includes('\r'), false);
      }

      const second = ensureWindowsTunPatch({ root });
      assert.equal(second.state, 'applied');
      assert.equal(second.changed, false);
      assert.equal(readFileSync(file, 'utf8'), text);
    });
  }
}
