import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const repository = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '..',
  '..',
);
const pinPath = '.agents/nikki-handoff/upstream/pin.json';
const patchPath = 'tool/nikki/windows-tun.patch';
const concordDir = 'concord';

class WindowsTunPatchError extends Error {
  constructor(code, message) {
    super(`windows-tun: ${code}: ${message}`);
    this.code = code;
  }
}

function runGit(cwd, args, options = {}) {
  const result = spawnSync('git', args, { cwd, encoding: 'utf8', ...options });
  if (result.error) {
    throw new WindowsTunPatchError(
      'git-unavailable',
      `cannot run git: ${result.error.message}`,
    );
  }
  return result;
}

function gitError(result) {
  return (result.stderr || result.stdout || '').trim();
}

function patchForEol(patch, eol) {
  return patch.replace(/\r\n?/g, '\n').replace(/\n/g, eol);
}

function runApply(root, patch, eol, { reverse = false, check = false } = {}) {
  const args = [
    '-C',
    concordDir,
    '-c',
    'core.autocrlf=false',
    '-c',
    'core.safecrlf=false',
    'apply',
    '--ignore-space-change',
    '--whitespace=nowarn',
  ];
  if (reverse) args.push('--reverse');
  if (check) args.push('--check');
  return runGit(root, args, { input: patchForEol(patch, eol) });
}

function patchLines(patch) {
  const lines = patch.replace(/\r\n?/g, '\n').split('\n');
  const added = [];
  let target;
  for (const line of lines) {
    if (line.startsWith('+++ b/')) {
      target = line.slice('+++ b/'.length).trim();
    } else if (line.startsWith('+') && !line.startsWith('+++')) {
      const signature = line.slice(1).trim();
      if (signature) added.push(signature);
    }
  }
  if (!target || added.length === 0) {
    throw new WindowsTunPatchError(
      'invalid-patch',
      `${patchPath} has no target or added lines`,
    );
  }
  return { target, added };
}

function readPin(root) {
  const file = path.join(root, pinPath);
  if (!existsSync(file)) {
    throw new WindowsTunPatchError('missing-pin', `${pinPath} is missing`);
  }
  let pin;
  try {
    pin = JSON.parse(readFileSync(file, 'utf8'));
  } catch (error) {
    throw new WindowsTunPatchError(
      'invalid-pin',
      `${pinPath} is not valid JSON: ${error.message}`,
    );
  }
  if (!/^[0-9a-f]{40}$/.test(pin?.concord ?? '')) {
    throw new WindowsTunPatchError(
      'invalid-pin',
      `${pinPath} has no full concord commit`,
    );
  }
  return pin;
}

function inspect(root) {
  const pin = readPin(root);
  const concord = path.join(root, concordDir);
  if (!existsSync(path.join(concord, '.git'))) {
    throw new WindowsTunPatchError(
      'missing-concord',
      `${concordDir} is missing or not a git checkout`,
    );
  }
  const headResult = runGit(root, ['-C', concordDir, 'rev-parse', 'HEAD']);
  if (headResult.status !== 0) {
    throw new WindowsTunPatchError(
      'missing-concord',
      `cannot read ${concordDir} HEAD: ${gitError(headResult)}`,
    );
  }
  const head = headResult.stdout.trim();
  if (head !== pin.concord) {
    throw new WindowsTunPatchError(
      'version-mismatch',
      `${concordDir} is at ${head}, expected ${pin.concord}; refusing to touch it`,
    );
  }
  const file = path.join(root, patchPath);
  if (!existsSync(file)) {
    throw new WindowsTunPatchError('invalid-patch', `${patchPath} is missing`);
  }
  const patch = readFileSync(file, 'utf8');
  const { target, added } = patchLines(patch);
  const targetPath = path.join(concord, target);
  if (!existsSync(targetPath)) {
    throw new WindowsTunPatchError(
      'modified',
      `${target} does not exist in the pinned checkout`,
    );
  }
  const rawSource = readFileSync(targetPath, 'utf8');
  const eol = rawSource.includes('\r\n') ? '\r\n' : '\n';
  const forward = runApply(root, patch, eol, { check: true });
  const reverse = runApply(root, patch, eol, { reverse: true, check: true });
  if (reverse.status === 0) {
    return { state: 'applied', pin, targetPath, patch, eol };
  }
  if (forward.status === 0) {
    return { state: 'unapplied', pin, targetPath, patch, eol };
  }
  const source = rawSource.replace(/\r\n?/g, '\n');
  const sourceLines = source.split('\n').map((line) => line.trim());
  const sourceSet = new Set(sourceLines);
  const present = added.filter((line) => sourceSet.has(line)).length;
  const runs = new Array(added.length + 1).fill(0);
  let longestRun = 0;
  for (const line of sourceLines) {
    for (let index = added.length; index > 0; index--) {
      runs[index] = line === added[index - 1] ? runs[index - 1] + 1 : 0;
      longestRun = Math.max(longestRun, runs[index]);
    }
  }
  if (longestRun >= 2 && present < added.length) {
    throw new WindowsTunPatchError(
      'partially-applied',
      `${target} contains a run of ${longestRun}/${added.length} added lines and cannot be patched or reversed`,
    );
  }
  if (present === added.length) {
    throw new WindowsTunPatchError(
      'modified',
      `${target} contains every added line but its context no longer matches; it has local edits`,
    );
  }
  throw new WindowsTunPatchError(
    'modified',
    `${target} matches neither the applied nor the unapplied patch; it has local edits or incompatible content`,
  );
}

export function ensureWindowsTunPatch({
  root = repository,
  dryRun = false,
} = {}) {
  const checked = inspect(root);
  if (checked.state === 'applied') {
    return { state: 'applied', changed: false, pin: checked.pin };
  }
  if (dryRun) {
    return { state: 'unapplied', changed: false, wouldApply: true, pin: checked.pin };
  }
  const applied = runApply(root, checked.patch, checked.eol);
  if (applied.status !== 0) {
    throw new WindowsTunPatchError(
      'apply-failed',
      `${gitError(applied)}; working tree was not reset`,
    );
  }
  if (inspect(root).state !== 'applied') {
    throw new WindowsTunPatchError(
      'apply-failed',
      `${patchPath} did not reach the fully applied state`,
    );
  }
  return { state: 'applied', changed: true, pin: checked.pin };
}

function main(args) {
  const [mode] = args;
  if (args.length > 1 || (mode !== undefined && !['--check', '--dry-run'].includes(mode))) {
    throw new WindowsTunPatchError(
      'usage',
      'usage: node tool/nikki/windows-tun.mjs [--dry-run | --check]',
    );
  }
  const result = ensureWindowsTunPatch({ dryRun: mode !== undefined });
  if (mode === '--check' && result.state !== 'applied') {
    throw new WindowsTunPatchError(
      'unapplied',
      'run node tool/nikki/windows-tun.mjs before building Windows',
    );
  }
  if (result.state === 'applied') {
    console.log(
      result.changed
        ? `windows-tun: applied for concord ${result.pin.concord}`
        : `windows-tun: applied for concord ${result.pin.concord}, already applied`,
    );
  } else {
    console.log(
      `windows-tun: unapplied for concord ${result.pin.concord}, dry run: would apply`,
    );
  }
}

if (
  process.argv[1] &&
  path.relative(process.argv[1], fileURLToPath(import.meta.url)) === ''
) {
  try {
    main(process.argv.slice(2));
  } catch (error) {
    console.error(error instanceof Error ? error.message : String(error));
    process.exitCode = 1;
  }
}
