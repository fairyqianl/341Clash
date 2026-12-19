import { readFileSync } from 'node:fs';

const sha = value => typeof value === 'string' && /^(?!0{40}$)[0-9a-f]{40}$/.test(value);
const release = /^v\d+\.\d+\.\d+(?:-[\w-]+(?:\.[\w-]+)*)?(?:\+[\w-]+(?:\.[\w-]+)*)?$/;

export function previewTarget(args, file = new URL('./candidate.json', import.meta.url)) {
  const ci = args.length === 1 && args[0] === '--ci';
  const pinned = ci || !args.length;
  if (!pinned && args.length !== 2) throw Error('Expected <tag> <full commit SHA>');
  const target = pinned ? JSON.parse(readFileSync(file, 'utf8')) : { tag: args[0], commit: args[1] };
  if (typeof target?.tag !== 'string' || !release.test(target.tag) ||
      Object.keys(target).some(key => !['tag', 'commit', 'concord'].includes(key)) ||
      !sha(target.commit) || (pinned && !sha(target.concord))) {
    throw Error('Invalid preview release tag, FlClash commit or Concord commit');
  }
  return { ci, tag: target.tag, commit: target.commit, concord: target.concord };
}

export function verifyTarget(expected, app, concord) {
  if (app !== expected.commit) throw Error('Unexpected upstream commit: ' + app);
  if (!sha(concord) || (expected.concord && concord !== expected.concord)) {
    throw Error('Unexpected Concord gitlink: ' + concord);
  }
}

const api = 'https://api.github.com/repos/concord-net/FlClash';

export async function resolvePreview(args, request = fetch) {
  if (args.length !== 1 || !['--latest', '--preview'].includes(args[0])) {
    return previewTarget(args);
  }
  const preview = args[0] === '--preview';
  async function get(path) {
    const response = await request(api + path, {
      redirect: 'error',
      signal: AbortSignal.timeout(30000),
    });
    if (!response.ok) throw Error('FlClash discovery failed: HTTP ' + response.status);
    return response.json();
  }
  const data = await get(preview ? '/releases?per_page=100' : '/releases/latest');
  const item = preview && Array.isArray(data)
    ? data.filter(r => r?.draft === false && r.prerelease === true)
      .sort((a, b) => Date.parse(b.published_at) - Date.parse(a.published_at))[0]
    : data;
  const tag = item?.tag_name;
  if (typeof tag !== 'string' || !release.test(tag) || item.draft !== false ||
      item.prerelease !== preview || !Number.isFinite(Date.parse(item.published_at)) ||
      item.url !== api + '/releases/' + item.id || !Number.isSafeInteger(item.id)) {
    throw Error('No verified FlClash release for ' + args[0]);
  }
  const commit = await get('/commits/' + encodeURIComponent(tag));
  return { ...previewTarget([tag, commit.sha]), channel: preview ? 'preview' : 'stable' };
}

export function dependencyFile(path) {
  return /(^|\/)(pubspec\.(yaml|lock)|Cargo\.(toml|lock)|go\.(mod|sum)|rust-toolchain\.toml|\.gitmodules|\.fvmrc)$/.test(path)
    || /^android\/(.+\/)?((build|settings)\.gradle(\.kts)?|gradle(-wrapper)?\.properties|libs\.versions\.toml)$/.test(path)
    || /^\.github\/workflows\/build\.ya?ml$/.test(path);
}

export function checkBase(bases, pin, concord) {
  if (bases.length !== 1 || bases[0] !== pin.commit || concord !== pin.concord) {
    throw Error('Cannot verify a unique merge base against pin.json; inspect history and gitlinks');
  }
}
