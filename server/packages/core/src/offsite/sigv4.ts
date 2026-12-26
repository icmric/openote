// AWS Signature Version 4 with Web Crypto only (works on Cloudflare and Node alike). Used for any
// S3-compatible store: Amazon S3, Cloudflare R2, Backblaze B2, Wasabi, MinIO.

const enc = new TextEncoder();
const hex = (b: ArrayBuffer | Uint8Array) => [...new Uint8Array(b instanceof Uint8Array ? b.buffer.slice(b.byteOffset, b.byteOffset + b.byteLength) : b)].map((x) => x.toString(16).padStart(2, '0')).join('');

/** SHA-256 in hex, as the S3 signature wants it. */
export async function sha256Hex(data: Uint8Array | string): Promise<string> {
  const bytes = typeof data === 'string' ? enc.encode(data) : data;
  return hex(await crypto.subtle.digest('SHA-256', bytes as Uint8Array<ArrayBuffer>));
}

async function hmac(key: Uint8Array | string, data: string): Promise<Uint8Array> {
  const raw = typeof key === 'string' ? enc.encode(key) : key;
  const k = await crypto.subtle.importKey('raw', raw as Uint8Array<ArrayBuffer>, { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  return new Uint8Array(await crypto.subtle.sign('HMAC', k, enc.encode(data)));
}

/** RFC 3986 encoding of one path segment or query part, as S3 wants it. */
export const uriEncode = (s: string): string => encodeURIComponent(s).replace(/[!'()*]/g, (c) => `%${c.charCodeAt(0).toString(16).toUpperCase()}`);

export interface SignInput {
  method: string;
  /** The full URL, already path-encoded. */
  url: string;
  headers: Record<string, string>;
  /** Hex SHA-256 of the body ("UNSIGNED" never used here). */
  payloadHash: string;
  accessKey: string;
  secretKey: string;
  region: string;
  service: string;
  /** `20150830T123600Z` */
  amzDate: string;
}

/** The headers to send: the given ones plus `x-amz-date` and `Authorization`. */
export async function signV4(i: SignInput): Promise<Record<string, string>> {
  const u = new URL(i.url);
  const date = i.amzDate.slice(0, 8);
  const headers: Record<string, string> = { ...i.headers, host: u.host, 'x-amz-date': i.amzDate };
  const names = Object.keys(headers).map((k) => k.toLowerCase()).sort();
  const lower = Object.fromEntries(Object.entries(headers).map(([k, v]) => [k.toLowerCase(), v.trim().replace(/\s+/g, ' ')]));
  const canonicalHeaders = names.map((n) => `${n}:${lower[n]}\n`).join('');
  const query = [...u.searchParams.entries()].map(([k, v]) => [uriEncode(k), uriEncode(v)] as const).sort((a, b) => (a[0] === b[0] ? (a[1] < b[1] ? -1 : 1) : a[0] < b[0] ? -1 : 1)).map(([k, v]) => `${k}=${v}`).join('&');
  const canonical = [i.method, u.pathname || '/', query, canonicalHeaders, names.join(';'), i.payloadHash].join('\n');
  const scope = `${date}/${i.region}/${i.service}/aws4_request`;
  const toSign = ['AWS4-HMAC-SHA256', i.amzDate, scope, await sha256Hex(canonical)].join('\n');
  let k = await hmac(`AWS4${i.secretKey}`, date);
  for (const part of [i.region, i.service, 'aws4_request']) k = await hmac(k, part);
  const signature = hex(await hmac(k, toSign));
  return { ...headers, Authorization: `AWS4-HMAC-SHA256 Credential=${i.accessKey}/${scope}, SignedHeaders=${names.join(';')}, Signature=${signature}` };
}
