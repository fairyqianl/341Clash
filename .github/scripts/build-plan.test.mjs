import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { buildPlan } from './build-plan.mjs';

const workflow = readFileSync(new URL('../workflows/build-android-arm64.yml', import.meta.url), 'utf8');
const trial = /^ +-[ ]&trial (\S+)/m.exec(workflow)?.[1];
const baseVersion = '1.2.3';
const env = {
  GITHUB_REF: 'refs/heads/codex/nikki-clash',
  TRIAL_BRANCH: trial,
  UPGRADE_FROM: baseVersion + '.11',
  GITHUB_EVENT_NAME: 'push',
  GITHUB_SHA: 'a'.repeat(40),
};
const manual = { GITHUB_EVENT_NAME: 'workflow_dispatch', INPUT_PUBLISH: 'true' };
const trialRef = 'refs/heads/' + trial;
const tags = ['v1.2.3.2', 'v1.2.3.11', 'v1.2.3.33-pre', 'v1.2.4.1'];
const plan = (options, commit = env.GITHUB_SHA) =>
  buildPlan({ ...env, ...options }, baseVersion, tags, () => commit);

test('only an approved branch reaches a plan, only development can publish', () => {
  assert.ok(trial && workflow.includes("github.ref == '" + trialRef + "'"));
  assert.match(workflow, /TRIAL_BRANCH: \*trial/);
  assert.equal((workflow.match(/TRIAL_BUILD: \$\{\{ needs.meta.outputs.trial \}\}/g) || []).length, 2);
  assert.throws(() => plan({ GITHUB_REF: 'refs/heads/codex/nikki-other' }), /branch/);
  assert.throws(() => plan({ GITHUB_REF: 'refs/tags/' + trial }), /branch/);
  assert.throws(() => plan({ GITHUB_EVENT_NAME: 'pull_request' }), /event/);
  for (const GITHUB_REF of [trialRef, 'refs/heads/main']) {
    assert.equal(plan({ ...manual, GITHUB_REF }).should_publish, false);
  }
  assert.equal(plan({ ...manual, INPUT_PUBLISH: 'false' }).should_publish, false);
  assert.equal(plan({}).should_publish, true);
  assert.equal(plan({}).release_tag, 'v1.2.3.12');
});

test('a dual-platform trial never publishes or repairs an existing release', () => {
  for (const options of [{}, { ...manual, INPUT_TAG: 'v1.2.3.11' }]) {
    const result = plan({ ...options, GITHUB_REF: trialRef });
    assert.ok(result.trial && result.build_android && result.build_windows);
    assert.equal(result.should_publish, false);
    assert.equal(result.repair, false);
  }
});

test('the actual trial builds the pinned app against the recorded upgrade baseline', () => {
  const read = path => readFileSync(new URL('../../' + path, import.meta.url), 'utf8');
  const pin = JSON.parse(read('.agents/nikki-handoff/upstream/pin.json'));
  const base = /^version: (\d+\.\d+\.\d+)\+/m.exec(read('pubspec.yaml'))?.[1];
  const pinned = /^v(\d+\.\d+\.\d+)(?:-pre\.\d+(?:\+\d+)?)?$/.exec(pin.tag);
  assert.equal(pinned?.[1], base);
  assert.equal(trialRef, 'refs/heads/codex/nikki-concord-' + base.replaceAll('.', ''));
  const previous = /^  UPGRADE_FROM: '(\d+\.\d+\.\d+\.\d+)'\s*$/m.exec(workflow)?.[1];
  assert.ok(previous);
  assert.match(workflow, /^  UPGRADE_VERSION_CODE: '\d+'\s*$/m);
  for (const asset of ['APK', 'SETUP']) {
    assert.match(workflow, new RegExp('^  UPGRADE_' + asset + '_SHA256: [a-f0-9]{64}\\s*$', 'm'));
  }
  const result = buildPlan(
    { ...env, GITHUB_REF: trialRef, UPGRADE_FROM: previous }, base, ['v' + previous], () => null,
  );
  assert.ok(result.trial && result.build_android && result.build_windows);
  assert.equal(result.should_publish, false);
  assert.equal(result.repair, false);
  assert.notEqual(result.release_tag, 'v' + previous);
});

test('a shallow tag list cannot silently reuse the previous release number', () => {
  assert.throws(() => buildPlan(env, '1.2.3', [], () => null), /Missing upgrade baseline/);
  assert.equal(plan({}).release_tag, 'v1.2.3.12');
});

test('single-platform markers only apply to trial pushes, tests cannot sign', () => {
  const options = { GITHUB_REF: trialRef, COMMIT_MESSAGE: '[android only]' };
  const android = plan(options);
  assert.ok(android.trial && android.build_android && !android.build_windows && !android.should_publish);
  const windows = plan({ ...options, COMMIT_MESSAGE: '[windows only]' });
  assert.ok(!windows.build_android && windows.build_windows);
  assert.ok(plan({ ...options, ...manual }).build_windows);
  assert.ok(plan({ COMMIT_MESSAGE: '[android only]' }).build_windows);
  assert.throws(() => plan({ ...options, COMMIT_MESSAGE: '[windows only] [android only]' }));
  for (const tests of [{ TEST_ONLY: 'true' }, { ...manual, INPUT_PLATFORMS: 'tests' }]) {
    const result = plan(tests);
    assert.ok(!result.build_android && !result.build_windows && !result.should_publish);
  }
});

test('a new single-platform build saves artifacts, a repair requires the tagged commit', () => {
  const single = { ...manual, INPUT_PLATFORMS: 'windows' };
  assert.equal(plan(single).should_publish, false);
  const repair = { ...single, INPUT_TAG: env.UPGRADE_FROM };
  const result = plan(repair);
  assert.ok(result.should_publish && result.repair && result.build_windows && !result.build_android);
  assert.throws(() => plan(repair, 'b'.repeat(40)), /different commit/);
  const other = 'v1.2.4.5';
  for (const INPUT_TAG of ['v1.2.3.0', baseVersion + '.1000', other, other.slice(1), baseVersion + '.7\nextra']) {
    assert.throws(() => plan({ ...manual, INPUT_TAG }), /Expected/);
  }
});
