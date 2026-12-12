import { readFileSync } from 'node:fs';

const lines = readFileSync(process.argv[2], 'utf8').split(/\r?\n/);
const messages = new Set();
const files = new Map();
const last = [];
const clean = text => text.replaceAll('\\', '/').replaceAll(process.cwd() + '/', '')
  .replace(/\s+/g, ' ').trim().slice(0, 400).replaceAll('%', '%25');

for (const [i, line] of lines.entries()) {
  if (/EXCEPTION CAUGHT BY/.test(line)) {
    messages.add(clean(lines.slice(i + 1, i + 7).join(' ')));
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
