// The server's own lint rules (09 §1.1, 10 §4, build plan 12 §3). Fails the build on:
//  1. a `node:` or `cloudflare:` import (or require) in packages/core: the core uses web-standard APIs only;
//  2. a route with no `auth`: every route says who may call it (deny by default);
//  3. SQL built from strings: every query passed to sql.all/one/run/script is a `Q.` constant, a
//     migration step, or a plain string literal with no `${`.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const problems = [];

function* files(dir) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) yield* files(p);
    else if (/\.(ts|mts|js|mjs)$/.test(e.name) && !e.name.endsWith('.d.ts') && !e.name.includes('.generated.')) yield p;
  }
}

const coreSrc = path.join(root, 'packages/core/src');
for (const f of files(coreSrc)) {
  const text = fs.readFileSync(f, 'utf8');
  const rel = path.relative(root, f);
  const lines = text.split('\n');
  lines.forEach((line, i) => {
    if (/(from\s+|import\s*\(\s*|require\s*\(\s*)['"](node:|cloudflare:)/.test(line)) problems.push(`${rel}:${i + 1}: host API import in core`);
  });

  // Routes: any object literal that has `method:` and `path:` must also have `auth:`.
  const routeRe = /\{\s*method:\s*'[A-Z]+',\s*path:\s*'[^']*',([\s\S]*?)handle:/g;
  for (const m of text.matchAll(routeRe)) {
    if (!/\bauth:\s*'[a-z+]+'/.test(m[1])) problems.push(`${rel}:${text.slice(0, m.index).split('\n').length}: route without auth`);
  }
  const looseRoutes = (text.match(/\bmethod:\s*'(GET|POST|PUT|PATCH|DELETE)',\s*path:/g) ?? []).length;
  const checkedRoutes = [...text.matchAll(routeRe)].length;
  if (looseRoutes !== checkedRoutes) problems.push(`${rel}: route not written as { method, path, auth, handle } (${looseRoutes} vs ${checkedRoutes})`);

  // SQL: the first argument of a query call.
  // The archive reads and writes every table, so its table names are built; they come only from the
  // database's own list of tables (archive/pages.ts `tablesOf`) and are quoted.
  const callRe = /\bsql\.(all|one|run|script)(?:<[^>]*>)?\(\s*('(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*"|`(?:[^`\\]|\\.)*`|[^,)]+)\s*([,)]?)/g;
  for (const m of rel.endsWith('archive/pages.ts') ? [] : text.matchAll(callRe)) {
    const arg = m[2].trim();
    const ok = m[3] !== '' && (/^Q\.[A-Za-z0-9_]+$/.test(arg) || /^steps\[/.test(arg) || /^'[^'$]*'$/.test(arg) || /^"[^"$]*"$/.test(arg) || /^`[^`$]*`$/.test(arg));
    if (!ok) problems.push(`${rel}:${text.slice(0, m.index).split('\n').length}: query is not a constant (${arg.slice(0, 40)})`);
  }
}

// Query files must hold constants only: no `${` inside them.
for (const f of files(coreSrc)) {
  if (!/queries\.ts$/.test(f)) continue;
  if (fs.readFileSync(f, 'utf8').includes('${')) problems.push(`${path.relative(root, f)}: interpolation in a query file`);
}

if (problems.length) {
  console.error(problems.join('\n'));
  process.exit(1);
}
console.log('lint: ok');
