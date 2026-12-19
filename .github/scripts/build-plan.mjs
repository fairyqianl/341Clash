import { execFileSync } from 'node:child_process';
import { appendFileSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const development = 'refs/heads/codex/nikki-clash';

export function buildPlan(env, base, tags, tagCommit) {
  const trialRef = 'refs/heads/' + env.TRIAL_BRANCH;
  if (!/^codex\/nikki-[\w-]+$/.test(env.TRIAL_BRANCH) || trialRef === development ||
      ![development, trialRef, 'refs/heads/main'].includes(env.GITHUB_REF)) {
    throw Error('Unsupported build branch');
  }
  const manual = env.GITHUB_EVENT_NAME === 'workflow_dispatch';
  if (!manual && env.GITHUB_EVENT_NAME !== 'push') throw Error('Unsupported build event');
  const trial = env.GITHUB_REF === trialRef;
  const platforms = manual ? env.INPUT_PLATFORMS || 'all' : 'all';
  if (env.TEST_ONLY === 'true' || platforms === 'tests') {
    return { trial, build_android: false, build_windows: false, should_publish: false };
  }
  if (!['all', 'windows', 'android'].includes(platforms)) throw Error('Unsupported platform');
  let android = platforms !== 'windows';
  let windows = platforms !== 'android';
  if (trial && !manual) {
    const message = env.COMMIT_MESSAGE || '';
    if (message.includes('[android only]')) windows = false;
    if (message.includes('[windows only]')) android = false;
    if (!android && !windows) throw Error('Conflicting platform markers');
  }

  if (!/^\d+\.\d+\.\d+$/.test(base)) throw Error('Missing pubspec version');
  if (!tags.includes('v' + env.UPGRADE_FROM)) {
    throw Error('Missing upgrade baseline tag v' + env.UPGRADE_FROM + ' after fetching tags');
  }
  const prefix = 'v' + base + '.';
  const revisions = tags.filter(tag => tag.startsWith(prefix))
    .map(tag => tag.slice(prefix.length)).filter(n => /^[1-9]\d*$/.test(n)).map(Number);
  const tag = manual && env.INPUT_TAG
    ? 'v' + env.INPUT_TAG.replace(/^v/, '')
    : prefix + (Math.max(0, ...revisions) + 1);
  if (!tag.startsWith(prefix) || !/^[1-9]\d{0,2}$/.test(tag.slice(prefix.length))) {
    throw Error('Expected ' + prefix + 'N with revision 1 to 999');
  }

  let publish = env.GITHUB_REF === development && (!manual || env.INPUT_PUBLISH === 'true');
  const repair = publish && tags.includes(tag);
  if (repair && tagCommit(tag) !== env.GITHUB_SHA) {
    throw Error('Existing tag belongs to a different commit');
  }
  if (!repair && platforms !== 'all') publish = false;
  return {
    trial, repair, base_version: base, release_tag: tag, version_no_v: tag.slice(1),
    should_publish: publish, build_android: android, build_windows: windows,
  };
}

if (resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const git = (...args) => execFileSync('git', args, { encoding: 'utf8' }).trim();
  const base = /^version:\s*(\d+\.\d+\.\d+)/m.exec(readFileSync('pubspec.yaml', 'utf8'))?.[1];
  const plan = buildPlan(process.env, base, git('tag', '--list').split('\n'),
    tag => git('rev-parse', 'refs/tags/' + tag + '^{commit}'));
  const lines = Object.entries(plan).map(([key, value]) => key + '=' + value);
  appendFileSync(process.env.GITHUB_OUTPUT, lines.join('\n') + '\n');
  console.log('::notice::' + lines.join(' '));
}
