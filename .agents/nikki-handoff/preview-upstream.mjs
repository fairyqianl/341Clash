import { spawnSync } from 'node:child_process';
import { appendFileSync, mkdtempSync, readFileSync, realpathSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { migrationInfo, migrationReview } from './upstream/migrations.mjs';

const repo = fileURLToPath(new URL('../../', import.meta.url));
const upstream = 'https://github.com/concord-net/FlClash.git';
const args = process.argv.slice(2);
const ci = args.length === 1 && args[0] === '--ci';
const pin = ci || !args.length ?
  JSON.parse(readFileSync(new URL('./upstream/pin.json', import.meta.url))) : null;
const [tag, expected] = pin ? [pin.tag, pin.commit] : args;
if (pin && (!/^[a-f0-9]{40}$/.test(expected) || !/^[a-f0-9]{40}$/.test(pin.concord))) {
  throw Error('Missing pinned FlClash or Concord commit');
}
if (args.length > 2 || !/^v\d+\.\d+\.\d+[-+.\w]*$/.test(tag ?? '') ||
    (expected && !/^[a-f0-9]{40}$/.test(expected))) {
  throw Error('Usage: node .agents/nikki-handoff/preview-upstream.mjs [<tag> [expected SHA]]');
}

const parent = realpathSync(tmpdir());
const scratch = mkdtempSync(join(parent, 'nikki-merge-'));

function git(args, input, allowed = [0], cwd = scratch) {
  const result = spawnSync('git', args, { cwd, input, windowsHide: true, maxBuffer: 32 * 1024 * 1024 });
  if (result.error) throw result.error;
  if (!allowed.includes(result.status)) throw Error(result.stderr.toString() || args[0] + ' failed');
  return result.stdout;
}

const read = (...args) => git(args).toString().trim();

function preview(base, left, right) {
  const args = ['merge-tree', '--write-tree', '--name-only', '--no-messages', '--merge-base=' + base, left, right];
  const [, ...files] = git(args, null, [0, 1]).toString().trimEnd().split('\n');
  return { total: files.length, android: files.filter(f => f.startsWith('android/')).length, files };
}

function migrationAt(rev) {
  return migrationInfo(path => git(['show', rev + ':' + path], null, [0, 128]).toString());
}

function reportToActions({ tag, target, concord, direct, mapped, migrations, identityReview }) {
  if (!migrations.incomingPath || migrations.local === null || migrations.overlap === null ||
      !migrations.nikki.length || migrations.conflicts.some(item => !item.incoming)) {
    throw Error('Unable to identify configuration migrations, check the preview report');
  }
  appendFileSync(process.env.GITHUB_OUTPUT, 'app=' + target + '\nconcord=' + concord + '\n');
  const summary = [
    '## FlClash ' + tag + ' (' + target + ')',
    'Concord ' + concord,
    'Conflict paths after Android mapping: ' + direct.total + ' → ' + mapped.total +
      ' (Android ' + direct.android + ' → ' + mapped.android + ').',
    'Upgrade steps in conflict: ' + (migrations.overlap.join(', ') || 'none') + '.',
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
    'plugins/setup/setup_hooks/lib', 'plugins/rust_api/rust/src', 'tool/src/package',
    'android/core/jni'], null, [0, 1]);
  return new Set(matches.toString().trimEnd().split('\n').filter(Boolean)
    .map(line => line.slice(line.indexOf(':') + 1)));
}

function mapAndroid(rev, branch) {
  const paths = read('ls-tree', '-r', rev, '--', 'android').split('\n')
    .map(line => /^(\d+) blob ([0-9a-f]+)\t(.+\.(?:kt|kts|pro|rs))$/.exec(line))
    .filter(Boolean);
  const blobs = git(['cat-file', '--batch'], paths.map(m => m[2] + '\n').join(''));
  const records = [];
  const edits = [];
  let offset = 0;
  for (const [, mode, , src] of paths) {
    const end = blobs.indexOf(10, offset);
    const length = Number(blobs.toString('ascii', offset, end).split(' ').at(-1));
    const source = blobs.toString('utf8', end + 1, end + 1 + length);
    offset = end + length + 2;
    const dest = src.replace('android/core/src/main/java/com/follow/clash/core/',
      'android/core/src/main/java/com/sqlpxc/clash341/').replace('/com/follow/clash/', '/com/sqlpxc/clash341/');
    const mapped = source.replaceAll('com.follow.clash', 'com.sqlpxc.clash341')
      .replaceAll('com/follow/clash', 'com/sqlpxc/clash341');
    if (dest === src && source === mapped) continue;
    const id = records.length + 1;
    records.push(`blob\nmark :${id}\ndata ${Buffer.byteLength(mapped)}\n${mapped}\n`);
    if (src !== dest) edits.push('D ' + src);
    edits.push(`M ${mode} :${id} ${dest}`);
  }
  if (!records.length) return rev;
  records.push(`commit refs/heads/${branch}\ncommitter Preview <preview@example.invalid> 1600000000 +0000\n` +
    `data 7\npreview\nfrom ${rev}\n${edits.join('\n')}\n\ndone\n`);
  git(['fast-import', '--quiet'], records.join(''));
  return branch;
}

try {
  const branch = git(['branch', '--show-current'], null, [0], repo).toString().trim();
  if (branch !== 'codex/nikki-clash') throw Error('Run on codex/nikki-clash');
  git(['init', '-q', '--bare']);
  git(['fetch', '-q', '--no-tags', '--no-recurse-submodules', '--depth=256', upstream, 'refs/tags/' + tag]);
  const target = read('rev-parse', 'FETCH_HEAD^{commit}');
  if (expected && expected !== target) throw Error('Unexpected upstream commit: ' + target);
  git(['fetch', '-q', '--no-tags', '--no-recurse-submodules', '--update-shallow', repo, 'HEAD']);
  const concord = read('ls-tree', target, 'concord').match(/^160000 commit ([a-f0-9]{40})\tconcord$/)?.[1] ?? null;
  if (pin && concord !== pin.concord) throw Error('Unexpected Concord gitlink: ' + concord);
  const head = read('rev-parse', 'FETCH_HEAD^{commit}');
  const base = read('merge-base', head, target);
  const changes = read('diff', '--name-only', base, target).split('\n').filter(Boolean);
  const identity = identityPaths(target);
  const review = changes.filter(f => identity.has(f)
    || /^(build_config.yaml|pubspec.yaml|core\/(config|lifecycle)\.go|lib\/common\/(constant|path|migration|network|link_receiver|release_asset|release_version)\.dart|lib\/pages\/home\.dart|lib\/manager\/app_manager\.dart|tool\/src\/package\/(windows|release_contract)\.dart|windows\/CMakeLists\.txt|plugins\/rust_api\/rust\/src\/(proxy|launch)\/windows\.rs)$/.test(f)
    || /^(concord|lib\/database\/migration\.dart|lib\/core\/(desktop\/ipc_auth|api\/channels\/ffi_channel)\.dart|android\/core\/jni\/src\/(glue|concord)\.rs|plugins\/setup\/setup_hooks\/lib\/src\/(core_builder|rust_builder)\.dart)$/.test(f)
    || /^(services\/helper\/(build\.rs|names\.txt|src\/service\/(core|protocol|windows)\.rs)|tool\/src\/package\/tsnet_pin\.dart|android\/core\/(build\.gradle\.kts|consumer-rules\.pro))$/.test(f)
    || /\/(ServiceController|ServiceState|ServiceStateHost|VpnService|NativeCore|Mobile|CoreClient|ServiceStateMachine|State|AppPlugin|MainActivity)\.kt$/.test(f));
  const migrations = migrationReview(migrationAt(base), migrationAt(head), migrationAt(target),
    git(['show', head + ':lib/nikki/upgrades.dart'], null, [0, 128]).toString());
  const direct = preview(base, head, target);
  const mapped = preview(mapAndroid(base, 'mapped-base'), head, mapAndroid(target, 'mapped-target'));
  const conflicts = new Set(mapped.files);
  const identityReview = review.filter(f => identity.has(f) && !conflicts.has(f));
  const report = { tag, target, concord, head, base, changed: changes.length, migrations, review, identityReview, direct, mapped };
  console.log(JSON.stringify(report, null, 2));
  if (ci) reportToActions(report);
} finally {
  const resolved = realpathSync(scratch);
  if (dirname(resolved) !== parent || !basename(resolved).startsWith('nikki-merge-')) {
    throw Error('Unexpected temporary directory');
  }
  rmSync(resolved, { recursive: true, force: true, maxRetries: 3 });
}
