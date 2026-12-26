// A server update, as a release carries it (docs/server/20-updates.md). The server trusts a download
// only when the release's SHA256SUMS carries a valid Ed25519 signature from one of the release keys,
// and the file's SHA-256 is listed in it: the same check as the app's own updater (#89), with the
// same keys (packaging/signing/; a test fails the build if these drift from the files). The trust is
// in the key, not in GitHub.
import { sha256 } from '../auth/bytes.js';

/** Where a server looks: the newest release's files, by their fixed names. A plain download, not GitHub's API. */
export const RELEASES = 'https://github.com/icmric/openote/releases/latest/download/';
export const SUMS = 'SHA256SUMS';
export const SUMS_SIG = 'SHA256SUMS.sig';
export const MANIFEST = 'update-server.json';

/** The raw public keys: the main release key and the spare (packaging/signing/*.pub.pem). */
export const RELEASE_KEYS: readonly string[] = [
  'b0895f599996aa70cc5173df5b841a8886c0541621fbd000749863b1742814a1',
  'f23fc56fe826957ceab0fdd662e938c5182a007b355180e9e32f5fa3c6d9f89a',
];

/** The largest server file a release may carry (today about 1 MB); anything bigger is refused unread. */
export const MAX_FILE = 25_000_000;

/** What `update-server.json` says. */
export interface ReleaseManifest {
  /** The server version in this release. */
  server: string;
  /** The oldest server that may update straight to it; older ones need a manual step first. */
  minServer: string;
  /** A security fix: installed as soon as it is found, not at the update time. */
  urgent?: boolean;
  /** What it fixes, in a line, for the admin. */
  notes?: string;
  /** The day this release was made, as `YYYY-MM-DD`: shown to admins so they know how old an update is. */
  released?: string;
  cloudflare: {
    file: string;
    compatibilityDate: string;
    /** Every Durable Object migration in order, as wrangler.jsonc lists them. */
    migrations: { tag: string; [step: string]: unknown }[];
    /** Bindings this build needs. Any the Worker lacks are added; the ones it has are kept as they are. */
    bindings: { type: string; name: string; [k: string]: unknown }[];
  };
  docker: { file: string };
}

/** 1.2.10 > 1.2.9. Only the numbers before any `-` count. */
export function compareVersions(a: string, b: string): number {
  const pa = a.split('-')[0]!.split('.').map(Number);
  const pb = b.split('-')[0]!.split('.').map(Number);
  for (let i = 0; i < Math.max(pa.length, pb.length); i++) {
    const d = (pa[i] ?? 0) - (pb[i] ?? 0);
    if (d) return Math.sign(d);
  }
  return 0;
}

const VERSION = /^\d+\.\d+\.\d+$/;
const FILE = /^[A-Za-z0-9._-]+$/;

const hex = (s: string) => new Uint8Array(s.match(/../g)!.map((h) => parseInt(h, 16)));
export const toHex = (b: ArrayBuffer | Uint8Array) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, '0')).join('');

/** True only when `signature` is a valid Ed25519 signature over exactly `sums` from one of `keys`. Never throws. */
export async function verifySums(sums: Uint8Array, signature: Uint8Array, keys: readonly string[] = RELEASE_KEYS): Promise<boolean> {
  if (signature.byteLength !== 64) return false;
  for (const k of keys) {
    try {
      const key = await crypto.subtle.importKey('raw', hex(k), { name: 'Ed25519' }, false, ['verify']);
      if (await crypto.subtle.verify({ name: 'Ed25519' }, key, signature as Uint8Array<ArrayBuffer>, sums as Uint8Array<ArrayBuffer>)) return true;
    } catch {
      /* a malformed key: try the next */
    }
  }
  return false;
}

/** The SHA-256 listed for `name` in a sha256sum-format file, or null (also when listed twice differently). */
export function listedDigest(sums: string, name: string): string | null {
  let found: string | null = null;
  for (const line of sums.split('\n')) {
    const m = /^([0-9a-fA-F]{64}) [ *](.+)$/.exec(line.trimEnd());
    if (!m || m[2] !== name) continue;
    const d = m[1]!.toLowerCase();
    if (found !== null && found !== d) return null;
    found = d;
  }
  return found;
}

/** The manifest, or null when anything in it is not what a release writes. */
export function parseManifest(text: string): ReleaseManifest | null {
  let m: unknown;
  try {
    m = JSON.parse(text);
  } catch {
    return null;
  }
  const o = m as Partial<ReleaseManifest>;
  const cf = o?.cloudflare;
  if (
    typeof o?.server !== 'string' ||
    !VERSION.test(o.server) ||
    typeof o.minServer !== 'string' ||
    !VERSION.test(o.minServer) ||
    typeof cf?.file !== 'string' ||
    !FILE.test(cf.file) ||
    typeof cf.compatibilityDate !== 'string' ||
    !/^\d{4}-\d{2}-\d{2}$/.test(cf.compatibilityDate) ||
    !Array.isArray(cf.migrations) ||
    !cf.migrations.every((x) => typeof x?.tag === 'string') ||
    !Array.isArray(cf.bindings) ||
    !cf.bindings.every((x) => typeof x?.type === 'string' && typeof x?.name === 'string') ||
    (o.urgent !== undefined && typeof o.urgent !== 'boolean') ||
    (o.released !== undefined && (typeof o.released !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(o.released))) ||
    (o.notes !== undefined && (typeof o.notes !== 'string' || o.notes.length > 2000)) ||
    typeof o.docker?.file !== 'string' ||
    !FILE.test(o.docker.file)
  )
    return null;
  return o as ReleaseManifest;
}

export type Fetch = (url: string) => Promise<Response>;

/** A file of at most `max` bytes, or null (not found, too big, or the network failed). */
export async function download(fetch: Fetch, url: string, max: number): Promise<Uint8Array | null> {
  let res: Response;
  try {
    res = await fetch(url);
  } catch {
    return null;
  }
  if (!res.ok || !res.body) return null;
  const said = Number(res.headers.get('content-length') ?? '0');
  if (said > max) {
    await res.body.cancel();
    return null;
  }
  const parts: Uint8Array[] = [];
  let size = 0;
  const reader = res.body.getReader();
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    size += value.byteLength;
    if (size > max) {
      await reader.cancel();
      return null;
    }
    parts.push(value);
  }
  const out = new Uint8Array(size);
  let at = 0;
  for (const p of parts) {
    out.set(p, at);
    at += p.byteLength;
  }
  return out;
}

/** The newest release, checked: its signed sums and its manifest. Throws an `UpdateProblem` saying why not. */
export interface CheckedRelease {
  manifest: ReleaseManifest;
  sums: string;
}

/** Why an update could not be checked or installed. */
export class UpdateProblem extends Error {
  constructor(readonly code: 'offline' | 'not_signed' | 'bad_release' | 'too_old' | 'bad_file' | 'blocked' | 'install_failed', detail = '') {
    super(detail ? `${code}: ${detail}` : code);
  }
}

/** Fetches the newest release and checks its signature before anything in it is believed. */
export async function newestRelease(fetch: Fetch, base: string, keys: readonly string[]): Promise<CheckedRelease> {
  const [sums, sig] = await Promise.all([download(fetch, base + SUMS, 100_000), download(fetch, base + SUMS_SIG, 1000)]);
  if (!sums || !sig) throw new UpdateProblem('offline', 'no signed sums');
  if (!(await verifySums(sums, sig, keys))) throw new UpdateProblem('not_signed');
  const text = new TextDecoder().decode(sums);
  const want = listedDigest(text, MANIFEST);
  if (!want) throw new UpdateProblem('bad_release', 'no server in this release');
  const raw = await download(fetch, base + MANIFEST, 100_000);
  if (!raw) throw new UpdateProblem('offline', 'no manifest');
  if (toHex(await sha256(raw)) !== want) throw new UpdateProblem('bad_file', MANIFEST);
  const manifest = parseManifest(new TextDecoder().decode(raw));
  if (!manifest) throw new UpdateProblem('bad_release', 'manifest');
  return { manifest, sums: text };
}

/** One of the release's server files, checked against the signed sums. */
export async function releaseFile(fetch: Fetch, base: string, r: CheckedRelease, name: string): Promise<Uint8Array> {
  const want = listedDigest(r.sums, name);
  if (!want) throw new UpdateProblem('bad_release', `${name} not listed`);
  const file = await download(fetch, base + name, MAX_FILE);
  if (!file) throw new UpdateProblem('offline', name);
  if (toHex(await sha256(file)) !== want) throw new UpdateProblem('bad_file', name);
  return file;
}
