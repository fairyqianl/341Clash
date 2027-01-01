function table(source, name) {
  const declarations = [...source.matchAll(new RegExp('\\b' + name + '\\s*=\\s*(?:<[^;{}]+>)?\\{([^{}]*)\\}\\s*;', 'g'))];
  if (declarations.length !== 1) return null;
  const entries = declarations[0][1].replace(/\/\/[^\n]*/g, '').split(',').map(v => v.trim());
  if (entries.at(-1) === '') entries.pop();
  const steps = {};
  let spread = false;
  for (const entry of entries) {
    if (name === '_upgrades' && entry === '...nikkiUpgrades' && !spread) {
      spread = true;
      continue;
    }
    const match = /^([1-9]\d*)\s*:\s*([a-zA-Z_]\w*)$/.exec(entry);
    if (!match || Object.hasOwn(steps, match[1])) return null;
    steps[match[1]] = match[2];
  }
  return { steps, spread };
}

function rustMigrations(path, source) {
  const code = source.replace(/\/\/[^\n]*/g, '');
  const latest = [...code.matchAll(/\bconst\s+LATEST\s*:\s*i64\s*=\s*STEPS\.len\(\)\s+as\s+i64\s*;/g)];
  const tables = [...code.matchAll(/\bconst\s+STEPS\s*:\s*\[fn\(&mut Json\);\s*(\d+)\]\s*=\s*\[([^\[\]]+)\]\s*;/g)];
  if (latest.length !== 1 || tables.length !== 1 || (code.match(/\bconst\s+STEPS\b/g) ?? []).length !== 1) return null;
  const version = Number(tables[0][1]);
  const names = tables[0][2].split(',').map(s => s.trim());
  if (names.at(-1) === '') names.pop();
  if (!version || version !== names.length || names.some(name => !/^[a-z_]\w*$/.test(name))) return null;
  const steps = Object.fromEntries(names.map((name, index) => [index + 1, name]));
  const nikki = names.flatMap((name, index) => name.startsWith('nikki_') ? [index + 1] : []);
  return { path, version, steps, nikki };
}

export function migrationInfo(read) {
  const matches = ['lib/common/migration.dart', 'lib/database/migration.dart']
    .map(path => ({ path, source: read(path) }))
    .filter(({ source }) => /\bupgradeVersion\s*=/.test(source));
  const rustPath = 'services/host/src/settings/upgrades.rs';
  const rust = read(rustPath);
  if (rust) return matches.length ? null : rustMigrations(rustPath, rust);
  if (matches.length !== 1) return null;
  const { path, source } = matches[0];
  const versions = [...source.matchAll(/\bupgradeVersion\s*=\s*(\d+)\s*;/g)];
  const main = table(source, '_upgrades');
  if (versions.length !== 1 || !main) return null;
  const version = Number(versions[0][1]);
  const ours = main.spread ? table(read('lib/nikki/upgrades.dart'), 'nikkiUpgrades')?.steps : {};
  if (!ours || Object.keys(ours).some(id => Object.hasOwn(main.steps, id))) return null;
  const steps = { ...main.steps, ...ours };
  const ids = Object.keys(steps).map(Number);
  if (ids.length !== version || ids.some((id, i) => id !== i + 1)) return null;
  return { path, version, steps, nikki: Object.keys(ours).map(Number) };
}

export function migrationReview(base, head, target) {
  const previous = base?.version ?? null;
  const incoming = target?.version ?? null;
  const local = head?.version ?? null;
  const nikki = head?.nikki ?? [];
  const valid = Boolean(base && head && target && nikki.length && !base.nikki.length && !target.nikki.length);
  const overlap = valid ? nikki.filter(id => previous < id && id <= incoming) : null;
  const conflict = id => ({ id, local: head.steps[id], incoming: target.steps[id] });
  const conflicts = overlap?.map(conflict) ?? null;
  const reused = valid ? nikki.filter(id => id <= previous && id <= incoming &&
    head.steps[id] !== target.steps[id]).map(conflict) : [];
  const changed = valid ? Object.keys(target.steps).map(Number)
    .filter(id => base.steps[id] !== target.steps[id])
    .map(id => ({ id, previous: base.steps[id] ?? null, incoming: target.steps[id] })) : [];
  const needsReview = !valid || previous !== incoming || changed.length > 0 || reused.length > 0;
  return { previous, incoming, local, nikki, overlap, conflicts, reused, changed,
    incomingPath: target?.path ?? null, needsReview };
}
