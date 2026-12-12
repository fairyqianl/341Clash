import { spawnSync } from 'node:child_process';
import { mkdtempSync, realpathSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const repo = fileURLToPath(new URL('../../', import.meta.url));
const upstream = 'https://github.com/concord-net/FlClash.git';
const [tag, expected] = process.argv.slice(2);
if (!/^v\d+\.\d+\.\d+[-+.\w]*$/.test(tag ?? '') ||
    (expected && !/^[a-f0-9]{40}$/.test(expected))) {
  throw Error('Usage: node .agents/nikki-handoff/preview-upstream.mjs <tag> [expected SHA]');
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

function migrationReview(base, head, target) {
  const source = (rev, path) => git(['show', rev + ':' + path], null, [0, 128]).toString();
  const version = rev => {
    const match = /\bupgradeVersion\s*=\s*(\d+)\s*;/.exec(source(rev, 'lib/common/migration.dart'));
    return match ? Number(match[1]) : null;
  };
  const previous = version(base);
  const incoming = version(target);
  const local = version(head);
  const nikki = [...source(head, 'lib/nikki/upgrades.dart').matchAll(/^\s*(\d+):/gm)]
    .map(m => Number(m[1]));
  const overlap = previous === null || incoming === null ? null :
    nikki.filter(id => previous < id && id <= incoming);
  const needsReview = previous === null || incoming !== previous || local === null || !nikki.length;
  return { previous, incoming, local, nikki, overlap, needsReview };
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
  const head = read('rev-parse', 'FETCH_HEAD^{commit}');
  const base = read('merge-base', head, target);
  const changes = read('diff', '--name-only', base, target).split('\n').filter(Boolean);
  const review = changes.filter(f => /^(build_config.yaml|pubspec.yaml|core\/(config|lifecycle)\.go|lib\/common\/(constant|path|migration|network|link_receiver|release_asset|release_version)\.dart|lib\/pages\/home\.dart|lib\/manager\/app_manager\.dart|tool\/src\/package\/(windows|release_contract)\.dart|windows\/CMakeLists\.txt|plugins\/rust_api\/rust\/src\/(proxy|launch)\/windows\.rs)$/.test(f)
    || /\/(VpnService|ServiceStateMachine|State|AppPlugin|MainActivity)\.kt$/.test(f));
  const migrations = migrationReview(base, head, target);
  const direct = preview(base, head, target);
  const mapped = preview(mapAndroid(base, 'mapped-base'), head, mapAndroid(target, 'mapped-target'));
  console.log(JSON.stringify({ tag, target, head, base, changed: changes.length, migrations, review, direct, mapped }, null, 2));
} finally {
  const resolved = realpathSync(scratch);
  if (dirname(resolved) !== parent || !basename(resolved).startsWith('nikki-merge-')) {
    throw Error('Unexpected temporary directory');
  }
  rmSync(resolved, { recursive: true, force: true, maxRetries: 3 });
}
