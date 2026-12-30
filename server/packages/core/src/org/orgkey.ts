// The organisation's own signing key (docs/server/05 §8.2a). It lets a device that is told a server has
// moved to a new address check that the server there really holds this organisation's data, which the
// organisation's id cannot show because anyone can read the id. The key is made the first time it is
// asked for, kept in the organisation's database (so every backup and every archive carries it, and a
// restored or moved server can still prove itself), and its public half is published by
// `/.well-known/openote` and in the session answer, where devices remember it. It signs nothing but the
// fixed text below, which names the address that is answering, so a fake server cannot pass on an
// answer it got from the real one.
import { CODE_ALPHABET } from '../auth/codes.js';
import { b64url, fromB64url, sha256, utf8 } from '../auth/bytes.js';
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import type { OrgActor } from './actor.js';
import type { Call } from './gate.js';
import { Q } from './queries.js';

/** The row in `secret_hash` that holds the key (the table is the organisation's small secrets). */
export const ORG_KEY_ROW = 'org-key';

const proofText = (origin: string, nonce: string) => `openote-org-v1\n${origin}\n${nonce}`;

interface Loaded {
  publicKey: string;
  priv: CryptoKey;
}
const cache = new WeakMap<OrgActor, Loaded>();

async function load(a: OrgActor): Promise<Loaded> {
  const have = cache.get(a);
  if (have) return have;
  const row = a.env.sql.one<{ hash: Uint8Array }>('SELECT hash FROM secret_hash WHERE name = ?', ORG_KEY_ROW);
  let pkcs8: Uint8Array;
  if (row && row.hash instanceof Uint8Array) pkcs8 = row.hash;
  else {
    const pair = (await crypto.subtle.generateKey({ name: 'Ed25519' }, true, ['sign', 'verify'])) as CryptoKeyPair;
    pkcs8 = new Uint8Array((await crypto.subtle.exportKey('pkcs8', pair.privateKey)) as ArrayBuffer);
    a.env.sql.run(Q.secretHashPut, ORG_KEY_ROW, pkcs8, a.env.clock.now());
  }
  const priv = await crypto.subtle.importKey('pkcs8', pkcs8 as Uint8Array<ArrayBuffer>, { name: 'Ed25519' }, true, ['sign']);
  const jwk = (await crypto.subtle.exportKey('jwk', priv)) as JsonWebKey;
  const x = fromB64url(jwk.x ?? '');
  if (!x || x.length !== 32) throw new Error('the organisation key cannot be read');
  const loaded = { publicKey: b64url(x), priv };
  cache.set(a, loaded);
  return loaded;
}

/** The public half, made on first use. Null while the server is not an organisation yet. */
export async function orgPublicKey(a: OrgActor): Promise<string | null> {
  if (a.org().state === 'setup') return null;
  return (await load(a)).publicKey;
}

/** `POST /api/v1/org/prove` `{nonce}`: a signature over this address and the nonce. */
export async function prove(a: OrgActor, call: Call): Promise<Response> {
  const nonce = call.json<{ nonce?: unknown }>().nonce;
  if (typeof nonce !== 'string' || !/^[A-Za-z0-9_-]{16,128}$/.test(nonce)) fail('bad_request', 'nonce', { field: 'nonce' });
  if (a.org().state === 'setup') fail('not_found');
  const k = await load(a);
  const sig = new Uint8Array(await crypto.subtle.sign({ name: 'Ed25519' }, k.priv, utf8(proofText(call.origin, nonce as string)) as Uint8Array<ArrayBuffer>));
  return json({ signature: b64url(sig) });
}

/** The secret in a notebook's view link, made from the organisation key and the code's id: the same every
 * time (Ed25519 signs the same text to the same bytes), so the owner's app can show the link whenever it
 * likes while the server keeps only a hash of it. Nobody without the key can work it out. */
export async function linkToken(a: OrgActor, codeId: string): Promise<string> {
  return b64url(await sha256(await signText(a, `openote-link-v1\n${codeId}`)));
}

/** A notebook's link passcode, number `n`: 8 characters of the code alphabet, worked out from the organisation key
 * and the notebook, so the owner's app can show it again while the server stores only which number it is. */
export async function linkPasscode(a: OrgActor, notebookId: string, n: number): Promise<string> {
  const h = await sha256(await signText(a, `openote-passcode-v1\n${notebookId}\n${n}`));
  let out = '';
  for (let i = 0; i < 8; i++) out += CODE_ALPHABET[h[i]! % CODE_ALPHABET.length];
  return out;
}

/** A signature by the organisation key over `text` (the audit head, docs/server/23 §9). */
export async function signText(a: OrgActor, text: string): Promise<string> {
  const k = await load(a);
  return b64url(new Uint8Array(await crypto.subtle.sign({ name: 'Ed25519' }, k.priv, utf8(text) as Uint8Array<ArrayBuffer>)));
}
