export function migrationInfo(read) {
  const matches = ['lib/common/migration.dart', 'lib/database/migration.dart']
    .map(path => ({ path, source: read(path) }))
    .filter(({ source }) => /\bupgradeVersion\s*=/.test(source));
  if (matches.length !== 1) return null;
  const { path, source } = matches[0];
  const version = /\bupgradeVersion\s*=\s*(\d+)\s*;/.exec(source);
  if (!version) return null;
  return { path, version: Number(version[1]), steps: steps(source) };
}

function steps(source) {
  return Object.fromEntries([...source.matchAll(/^\s*(\d+):\s*(\w+),/gm)]
    .map(([, id, name]) => [id, name]));
}

export function migrationReview(base, head, target, localSource) {
  const previous = base?.version ?? null;
  const incoming = target?.version ?? null;
  const local = head?.version ?? null;
  const ours = steps(localSource);
  const nikki = Object.keys(ours).map(Number);
  const overlap = previous === null || incoming === null ? null :
    nikki.filter(id => previous < id && id <= incoming);
  const conflicts = overlap?.map(id => ({ id, local: ours[id], incoming: target.steps[id] ?? null })) ?? null;
  const needsReview = previous === null || incoming !== previous || local === null ||
    !nikki.length || Math.max(...nikki) !== local;
  return { previous, incoming, local, nikki, overlap, conflicts, incomingPath: target?.path ?? null, needsReview };
}
