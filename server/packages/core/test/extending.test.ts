// What is easy to forget when something is added to the server (docs/server/29). Each list here is short on purpose:
// a new name has to be put somewhere by a person, in a change a reviewer can see.
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { BUILT_IN } from '../src/auth/builtin.js';
import { PROVIDERS } from '../src/auth/oidc.js';
import { MANAGER, PERMISSIONS } from '../src/org/permissions.js';
import { EDITABLE, SETTINGS, TOGETHER } from '../src/org/settings.js';

const packages = new URL('../../', import.meta.url);
function sources(dir: URL): { file: string; text: string }[] {
  return readdirSync(dir).flatMap((f) => {
    const at = new URL(f, dir);
    if (statSync(at).isDirectory()) return sources(new URL(`${f}/`, dir));
    return f.endsWith('.ts') ? [{ file: f, text: readFileSync(at, 'utf8') }] : [];
  });
}
const code = ['core/src/', 'host-node/src/', 'host-cloudflare/src/'].flatMap((d) => sources(new URL(d, packages)));
const quoted = (text: string, name: string) => text.includes(`'${name}'`);

describe('a permission', () => {
  it('is asked for somewhere, or it would be a tick that does nothing', () => {
    const asked = code.filter((c) => c.file !== 'permissions.ts');
    const inside = code.find((c) => c.file === 'permissions.ts')!.text;
    // `members.edit` is asked for by `editsMemberPages`, beside the list.
    expect(PERMISSIONS.filter((p) => !asked.some((c) => new RegExp(`(can|requireCan)\\([^)]*'${p}'`).test(c.text)) && !inside.includes(`.has('${p}')`))).toEqual([]);
  });

  it('is on the Manager role only when somebody put it there', () => {
    expect(MANAGER).toEqual(['notebooks.make', 'notebooks.share', 'teams.make', 'teams.run', 'collections.arrange', 'layouts.shared', 'people.see', 'people.letIn', 'people.manage', 'activity.see']);
  });
});

describe('a setting', () => {
  /** Kept for later: stored and listed, and nothing reads them. An admin is never offered one. */
  const NOT_READ_YET = ['ai.allowedByDefault', 'keepCopiesOnDelete', 'links.allowed', 'retention.deletedDays', 'retention.inactiveSpaceDays', 'spaces.cursors', 'spaces.submitting'];
  // `webAllowed` and `panelAllowed` read theirs in settings.ts itself.
  // kept-rules.ts names every setting, to say what going back does to it, which is not using it.
  const reads = (k: string) => code.filter((c) => c.file !== 'kept-rules.ts').some((c) => (c.file === 'settings.ts' ? c.text.includes(`a.setting('${k}')`) : quoted(c.text, k)));

  it('is read by something, or is on the list of those that are not yet', () => {
    expect(Object.keys(SETTINGS).filter((k) => !reads(k)).sort()).toEqual(NOT_READ_YET);
  });

  it('that an admin can change exists, does something and takes its own default', () => {
    for (const [k, ok] of Object.entries(EDITABLE)) {
      expect(SETTINGS[k], k).toBeDefined();
      expect(NOT_READ_YET, k).not.toContain(k);
      for (const v of Object.values(SETTINGS[k]!)) expect(ok(v), `${k} = ${v}`).toBe(true);
    }
    expect(Object.keys(TOGETHER).filter((k) => !SETTINGS[k])).toEqual([]);
  });
});

describe('a way to sign in', () => {
  const schema = (f: string) => JSON.parse(readFileSync(new URL(`protocol/schemas/${f}.schema.json`, packages), 'utf8')) as unknown;
  /** Every list of providers in a schema. */
  const lists = (v: unknown): string[][] => {
    if (typeof v !== 'object' || v === null) return [];
    const e = (v as { enum?: unknown }).enum;
    return [...(Array.isArray(e) && e.includes('microsoft') ? [e as string[]] : []), ...Object.values(v).flatMap(lists)];
  };

  it('has the same names in the messages as in the code', () => {
    const http = lists(schema('http'));
    // What an app on its own device can finish: those Openote is registered with, and an organisation's own.
    expect(http.length).toBeGreaterThan(0);
    for (const l of http) expect([...l].sort()).toEqual([...Object.keys(BUILT_IN), 'oidc'].sort());
    for (const l of lists(schema('management'))) expect(l.filter((p) => !(PROVIDERS as readonly string[]).includes(p))).toEqual([]);
  });

  it('makes a new person in one place, so nobody misses the role new people get', () => {
    const made = code.flatMap((c) => [...c.text.matchAll(/run\(Q\.personInsert/g)].map(() => c.file)).sort();
    // identity.ts: someone let in with a code, and the stand-in for a share link's viewers, who holds no role.
    // pages.ts: the first admin. signin.ts: `newcomer`, for every provider.
    expect(made).toEqual(['identity.ts', 'identity.ts', 'pages.ts', 'signin.ts']);
  });
});
