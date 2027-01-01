import { spawnSync } from 'node:child_process';
import { appendFileSync, mkdtempSync, realpathSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { migrationInfo, migrationReview } from './upstream/migrations.mjs';
import { brandAssets, keepBrand, mapAndroidSource } from './upstream/mapping.mjs';
import { checkBase, dependencyFile, previewTarget, resolvePreview, verifyTarget } from './upstream/target.mjs';

const repo = fileURLToPath(new URL('../../', import.meta.url));
const upstream = 'https://github.com/concord-net/FlClash.git';
const expected = await resolvePreview(process.argv.slice(2));
const pin = previewTarget([], new URL('./upstream/pin.json', import.meta.url));
const { ci, tag } = expected;

const parent = realpathSync(tmpdir());
const scratch = mkdtempSync(join(parent, 'nikki-merge-'));

function git(args, input, allowed = [0], cwd = scratch) {
  const result = spawnSync('git', args, { cwd, input, windowsHide: true, maxBuffer: 32 * 1024 * 1024 });
  if (result.error) throw result.error;
  if (!allowed.includes(result.status)) throw Error(result.stderr.toString() || args[0] + ' failed');
  return result.stdout;
}

const read = (...args) => git(args).toString().trim();

function gitlink(rev, path) {
  const value = read('ls-tree', rev, '--', path);
  const match = /^160000 commit ([a-f0-9]{40})\t(.+)$/.exec(value);
  if (match?.[2] !== path) throw Error('Missing gitlink: ' + path);
  return match[1];
}

function preview(base, left, right) {
  const args = ['merge-tree', '--write-tree', '--name-only', '--no-messages', '--merge-base=' + base, left, right];
  const [, ...files] = git(args, null, [0, 1]).toString().trimEnd().split('\n');
  return { total: files.length, android: files.filter(f => f.startsWith('android/')).length, files };
}

function migrationAt(rev) {
  return migrationInfo(path => git(['show', rev + ':' + path], null, [0, 128]).toString());
}

function reportToActions({
  tag, target, base, concord, dependencies, direct, mapped, kept, manual, migrations, identityReview,
}) {
  appendFileSync(process.env.GITHUB_OUTPUT, 'app=' + target + '\nconcord=' + concord + '\n');
  const summary = [
    '## FlClash ' + tag + ' (' + target + ')',
    'Verified merge base ' + base,
    'Concord ' + dependencies.concord.from + ' → ' + concord,
    'Prism UI ' + dependencies.prismUi.from + ' → ' + dependencies.prismUi.to,
    'Changed dependency files ' + dependencies.files.length + ' (see dependencies.files).',
    'Customization checks passed on the working tree. Run them again after integration.',
    'Conflict paths after Android mapping: ' + direct.total + ' → ' + mapped.total +
      ' (Android ' + direct.android + ' → ' + mapped.android + ').',
    'Known brand images preserved in a temporary tree: ' + kept.length + '; manual paths: ' + manual.total + '.',
    'New step collisions: ' + (migrations.overlap.join(', ') || 'none') + '.',
    'Previously reused IDs: ' + (migrations.reused.map(step => step.id).join(', ') || 'none') + '.',
    'New or renamed steps: ' + (migrations.changed.map(step => step.id + ' ' + step.incoming).join(', ') || 'none') + '.',
    'Identity paths outside the mapped conflict list: ' + identityReview.length + ' (see identityReview).',
    'The probe tests interfaces in isolation. Merge conflicts still need manual review.',
  ];
  appendFileSync(process.env.GITHUB_STEP_SUMMARY, summary.join('\n\n') + '\n');
}

function identityPaths(rev) {
  const names = [
    'FlClash(Core|HelperService|[.]exe)', 'com[./]follow[./]clash', 'coreFileName',
    'core_bundle_id', 'CORE_(NAME|LIBRARY|PIPE_PREFIX)', 'helperProtocolVersion',
  ];
  const matches = git(['grep', '-l', '-I', '-E', names.join('|'), rev, '--',
    'build_config.yaml', 'lib/common', 'lib/core', 'windows', 'services/helper',
    'plugins/setup/setup_hooks/lib', 'plugins/native/rust/src', 'tool/src/package',
    'android/core/jni'], null, [0, 1]);
  return new Set(matches.toString().trimEnd().split('\n').filter(Boolean)
    .map(line => line.slice(line.indexOf(':') + 1)));
}

function brandBlobs(rev) {
  const data = read('ls-tree', '-r', rev, '--', ...Object.keys(brandAssets));
  return new Map(data.split('\n').flatMap(line => {
    const match = /^100644 blob ([a-f0-9]{40})\t(.+)$/.exec(line);
    return match ? [[match[2], match[1]]] : [];
  }));
}

function mapAndroid(rev, branch) {
  const paths = read('ls-tree', '-r', rev, '--', 'android', 'plugins/system/android/src').split('\n')
    .map(line => /^(\d+) blob ([0-9a-f]+)\t(.+\.(?:kt|kts|pro|rs))$/.exec(line))
    .filter(Boolean);
  const names = new Set(paths.map(match => match[3]));
  const blobs = git(['cat-file', '--batch'], paths.map(m => m[2] + '\n').join(''));
  const records = [];
  const edits = [];
  let offset = 0;
  for (const [, mode, , src] of paths) {
    const end = blobs.indexOf(10, offset);
    const length = Number(blobs.toString('ascii', offset, end).split(' ').at(-1));
    const source = blobs.toString('utf8', end + 1, end + 1 + length);
    offset = end + length + 2;
    const { dest, mapped } = mapAndroidSource(src, source, names);
    if (dest === src && source === mapped) continue;
    const id = records.length + 1;
    records.push(`blob\nmark :${id}\ndata ${Buffer.byteLength(mapped)}\n${mapped}\n`);
    if (src !== dest) edits.push('D ' + src);
    edits.push(`M ${mode} :${id} ${dest}`);
  }
  return overlay(rev, branch, edits, records);
}

function overlay(rev, branch, edits, records = []) {
  if (!edits.length) return rev;
  records.push(`commit refs/heads/${branch}\ncommitter Preview <preview@example.invalid> 1600000000 +0000\n` +
    `data 7\npreview\nfrom ${rev}\n${edits.join('\n')}\n\ndone\n`);
  git(['fast-import', '--quiet'], records.join(''));
  return branch;
}

try {
  const branch = git(['branch', '--show-current'], null, [0], repo).toString().trim();
  const trial = git(['show', 'HEAD:.github/workflows/build-android-arm64.yml'], null, [0], repo).toString().match(/&trial (codex\/nikki-[\w-]+)/)?.[1];
  if (ci ? !['codex/nikki-clash', trial].includes(branch) : !branch.startsWith('codex/nikki-')) {
    throw Error('Run on a NikkiClash development or trial branch');
  }
  git(['init', '-q', '--bare']);
  git(['fetch', '-q', '--no-tags', '--no-recurse-submodules', '--depth=256', upstream, 'refs/tags/' + tag]);
  const target = read('rev-parse', 'FETCH_HEAD^{commit}');
  git(['fetch', '-q', '--no-tags', '--no-recurse-submodules', '--update-shallow', repo, 'HEAD']);
  const concord = gitlink(target, 'concord');
  verifyTarget(expected, target, concord);
  const head = read('rev-parse', 'FETCH_HEAD^{commit}');
  const bases = git(['merge-base', '--all', head, target], null, [0, 1])
    .toString().trim().split('\n').filter(Boolean);
  checkBase(bases, pin, bases.length === 1 ? gitlink(bases[0], 'concord') : null);
  const [base] = bases;
  const changes = read('diff', '--name-only', base, target).split('\n').filter(Boolean);
  const identity = identityPaths(target);
  const review = changes.filter(f => identity.has(f)
    || /^(build_config.yaml|pubspec.yaml|core\/(config|lifecycle)\.go|lib\/common\/(constant|path|migration|network|link_receiver|release_asset|release_version)\.dart|lib\/pages\/home\.dart|lib\/manager\/app_manager\.dart|tool\/src\/package\/(windows|release_contract)\.dart|windows\/CMakeLists\.txt|plugins\/native\/rust\/src\/(proxy|launch)\/windows\.rs)$/.test(f)
    || /^(concord|lib\/database\/migration\.dart|lib\/core\/(desktop\/ipc_auth|api\/channels\/ffi_channel)\.dart|android\/core\/jni\/src\/(glue|concord)\.rs|plugins\/setup\/setup_hooks\/lib\/src\/(artifact_set|core_builder|rust_builder)\.dart)$/.test(f)
    || /^(services\/helper\/(build\.rs|names\.txt|src\/service\/(core|protocol|windows)\.rs)|tool\/src\/package\/tsnet_pin\.dart|android\/core\/(build\.gradle\.kts|consumer-rules\.pro))$/.test(f)
    || /\/(ServiceController|ServiceState|ServiceStateHost|VpnService|NativeCore|Mobile|CoreClient|ServiceStateMachine|State|AppPlugin|MainActivity)\.kt$/.test(f));
  const migrations = migrationReview(migrationAt(base), migrationAt(head), migrationAt(target));
  if (migrations.overlap === null) {
    throw Error('Cannot verify complete migration tables at the base, local head or upstream target');
  }
  const direct = preview(base, head, target);
  const mappedBase = mapAndroid(base, 'mapped-base');
  const mappedTarget = mapAndroid(target, 'mapped-target');
  const mapped = preview(mappedBase, head, mappedTarget);
  const local = brandBlobs(head);
  const kept = keepBrand(mapped.files, brandBlobs(base), local, brandBlobs(target));
  const branded = overlay(mappedTarget, 'branded-target',
    kept.map(path => 'M 100644 ' + local.get(path) + ' ' + path));
  const manual = kept.length ? preview(mappedBase, head, branded) : mapped;
  const expectedManual = mapped.files.filter(path => !kept.includes(path));
  if (JSON.stringify(manual.files) !== JSON.stringify(expectedManual)) {
    throw Error('Unexpected change to conflicts outside approved brand images');
  }
  const conflicts = new Set(mapped.files);
  const identityReview = review.filter(f => identity.has(f) && !conflicts.has(f));
  const dependencies = {
    concord: { from: pin.concord, to: concord },
    prismUi: { from: gitlink(base, 'plugins/prism_ui'), to: gitlink(target, 'plugins/prism_ui') },
    files: changes.filter(dependencyFile),
  };
  const checks = spawnSync(process.execPath, ['--test', '.agents/nikki-handoff/upstream/customizations.test.mjs'],
    { cwd: repo, windowsHide: true, encoding: 'utf8' });
  if (checks.status !== 0) throw checks.error ?? Error(checks.stdout + checks.stderr);
  const report = {
    channel: expected.channel ?? 'fixed', tag, target, concord, head, base,
    changed: changes.length, dependencies, workingTreeChecks: 'passed',
    migrations, review, identityReview, direct, mapped, kept, manual,
  };
  console.log(JSON.stringify(report, null, 2));
  if (ci) reportToActions(report);
} finally {
  const resolved = realpathSync(scratch);
  if (dirname(resolved) !== parent || !basename(resolved).startsWith('nikki-merge-')) {
    throw Error('Unexpected temporary directory');
  }
  rmSync(resolved, { recursive: true, force: true, maxRetries: 3 });
}
