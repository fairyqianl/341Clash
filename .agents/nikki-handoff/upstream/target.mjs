import { readFileSync } from 'node:fs';

const sha = value => typeof value === 'string' && /^(?!0{40}$)[0-9a-f]{40}$/.test(value);
const release = /^v\d+\.\d+\.\d+(?:-[\w-]+(?:\.[\w-]+)*)?(?:\+[\w-]+(?:\.[\w-]+)*)?$/;

export function previewTarget(args, file = new URL('./candidate.json', import.meta.url)) {
  const ci = args.length === 1 && args[0] === '--ci';
  const pinned = ci || !args.length;
  if (!pinned && args.length !== 2) throw Error('Expected <tag> <full commit SHA>');
  const target = pinned ? JSON.parse(readFileSync(file, 'utf8')) : { tag: args[0], commit: args[1] };
  if (typeof target?.tag !== 'string' || !release.test(target.tag) ||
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
