import { readFileSync } from 'node:fs';

const lines = readFileSync(process.argv[2], 'utf8').split(/\r?\n/);
const rerun = lines.findIndex(line => /^\d+ file\(s\) failed in a shared isolate/.test(line));
const stats = part => part.findLast(line => /^\d+:\d+(?::\d+)? \+\d+/.test(line))
  ?.split(': ')[0] ?? 'no test count';
const clean = text => text.replaceAll('\\', '/').replaceAll(process.cwd() + '/', '')
  .replace(/\s+/g, ' ').trim().slice(0, 400).replaceAll('%', '%25');
if (rerun >= 0) {
  const initial = lines.slice(0, rerun);
  const failed = initial.filter(line => /\[E\]$/.test(line));
  for (const line of failed.slice(0, 5)) {
    console.log('::notice::Before retry - ' + clean(line));
  }
  const problem = initial.findIndex(line => /EXCEPTION CAUGHT BY|^\s*Expected:|^\s*TimeoutException/.test(line));
  if (problem >= 0) {
    console.log('::notice::First failure - ' + clean(initial.slice(problem, problem + 7).join(' ')));
  }
  const isolated = [];
  for (const line of lines.slice(rerun + 1)) {
    if (!/^  test\/[\w/]+_test\.dart$/.test(line)) break;
    isolated.push(line.trim());
  }
  console.log('::notice::Initial run ' + stats(initial) +
    ' | Retested separately ' + isolated.join(', '));
  lines.splice(0, rerun + 1);
}
console.log('::notice::Flutter result ' + stats(lines));
if (process.argv.includes('--passed')) process.exit(0);

const messages = new Set();
const files = new Map();
const last = [];

for (const [i, line] of lines.entries()) {
  if (/EXCEPTION CAUGHT BY/.test(line)) {
    const frame = lines.slice(i + 1, i + 30).join(' ').match(/test\/[\w/]+_test\.dart:\d+:\d+/);
    const reason = lines.slice(i + 1, i + 7).join(' ');
    messages.add(clean([frame?.[0], reason].join(' ')));
  } else if (/^ *(?:lib|android)\/\S+: \d+ lines \(ceiling \d+\)/.test(line)) {
    messages.add(clean(line));
  } else if (/^ +Expected:|_test\.dart:\d+:\d+: Error:/.test(line)) {
    messages.add(clean(lines.slice(i, i + 4).join(' ')));
  }
  const names = [...line.matchAll(/\btest\/[\w/]+_test\.dart/g)];
  if (!names.length) continue;
  const file = names.at(-1)[0];
  if (!last.includes(file)) last.push(file);
  if (line.includes('[E]') && !files.has(file)) files.set(file, clean(line));
}

for (const message of [...messages].slice(0, 10)) console.log('::error::' + message);
for (const failure of [...files.values()].slice(0, 9)) console.log('::warning::' + failure);
console.log('::warning::Last test files - ' + last.slice(-6).join(', '));
console.log('::notice::Failed files - ' + [...files.keys()].join(', '));
