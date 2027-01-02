// The front: the stateless part every request passes first (build plan 12 §4). It removes headers a
// client must not set, adds the client's address for rate limits, and sends the request to its actor.
// It holds no rule that needs state: the actors decide who may do what.
import type { ActorKind, FrontEnv } from './ports.js';
import { Router, type Route } from './http/router.js';
import { ApiError } from './http/errors.js';
import { errorResponse } from './http/respond.js';
import { INTERNAL_PREFIX } from './internal.js';
export { INTERNAL_PREFIX };

/**
 * Whether a request may build an actor that has no storage yet. The org always; a notebook only on
 * the org's own call, which is how a notebook is first made. So an id a client made up creates
 * nothing on the host (a cost and abuse risk on a free plan).
 */
export function mayStart(kind: ActorKind, req: Request): boolean {
  return kind === 'org' || req.headers.get(`${INTERNAL_PREFIX}caller`) === 'org';
}

/** What a host answers for a notebook that was never made: what the notebook answers a stranger. */
export function notStarted(req?: Request): Response {
  // A real notebook asks a caller with no token for one before anything else, so this does too: an id
  // that exists and one that does not look the same from outside.
  if (req && !req.headers.get('Authorization')?.startsWith('Bearer ') && !/\/(live|_[a-z]+)$/.test(new URL(req.url).pathname)) return errorResponse(new ApiError('unauthorised', 'no token'));
  return errorResponse(new ApiError('not_found'));
}

const routes: Route<FrontEnv>[] = [
  {
    method: 'GET',
    path: '/.well-known/security.txt',
    auth: 'open',
    handle: () =>
      new Response(
        'Contact: https://github.com/icmric/openote/security/advisories/new\nPolicy: https://github.com/icmric/openote/security/policy\nExpires: 2027-12-31T00:00:00.000Z\n',
        { headers: { 'Content-Type': 'text/plain; charset=utf-8' } },
      ),
  },
];
const router = new Router(routes);

/** Notebook paths go to that notebook's actor; everything else to the Org actor. */
const NOTEBOOK_PATH = /^\/api\/v1\/n\/([0-9a-f-]{36})(\/|$)/;

/** The notebook a path belongs to, or null for the organisation's own paths. */
export function notebookOf(pathname: string): string | null {
  return NOTEBOOK_PATH.exec(pathname)?.[1] ?? null;
}

/** Strips internal headers a client might have sent, and adds the host's facts. */
export function cleanRequest(req: Request, facts: Record<string, string> = {}): Request {
  const headers = new Headers();
  req.headers.forEach((v, k) => {
    if (!k.toLowerCase().startsWith(INTERNAL_PREFIX)) headers.set(k, v);
  });
  for (const [k, v] of Object.entries(facts)) headers.set(INTERNAL_PREFIX + k, v);
  return new Request(req, { headers });
}

export interface FrontFacts {
  /** The client's address as the host knows it (Cloudflare: CF-Connecting-IP). */
  ip?: string;
  /**
   * Test on a home or school network: plain http is allowed for private network addresses too. Only
   * the local test run (`npm run local -- --lan`) sets this; a deployed server never does.
   */
  lanTest?: boolean;
  /** The visitor's time zone as the host knows it (Cloudflare: request.cf.timezone), to fill in setup. */
  timeZone?: string;
}

/** This computer, or (for a LAN test) a private network address. */
function plainHttpAllowed(host: string, lanTest: boolean): boolean {
  if (host === 'localhost' || host === '127.0.0.1') return true;
  if (!lanTest) return false;
  return /^10\./.test(host) || /^192\.168\./.test(host) || /^172\.(1[6-9]|2[0-9]|3[01])\./.test(host) || host.endsWith('.local');
}

/** Every request comes in here: it is cleaned, then goes to the organisation or to its notebook. */
export async function handleFront(env: FrontEnv, req: Request, facts: FrontFacts = {}): Promise<Response> {
  const url = new URL(req.url);
  // Plain HTTP only redirects (spec 15 §2.3). Hosts in front of us normally do this already.
  if (url.protocol === 'http:' && !plainHttpAllowed(url.hostname, facts.lanTest === true)) {
    url.protocol = 'https:';
    return Response.redirect(url.toString(), 308);
  }
  // /manage is the same page, which then shows the server instead of a notebook (docs/server/31).
  const manage = url.pathname === '/manage';
  if (manage || url.pathname === '/web' || url.pathname.startsWith('/web/')) {
    const served = await serveWeb(env, req, manage ? new URL('/web/', url) : url);
    // Nothing that opened this page, or that it opens, can reach into it.
    if (served && manage) served.headers.set('Cross-Origin-Opener-Policy', 'same-origin');
    if (served) return served;
    // A server with no viewer says so on a page, not as the API's "no route".
    if (!env.web) {
      if (req.method !== 'GET' && req.method !== 'HEAD') return new Response(null, { status: 405, headers: { Allow: 'GET, HEAD' } });
      const off = new URL(url);
      off.pathname = '/web-off';
      off.search = '';
      return env.actors.call('org', 'org', cleanRequest(new Request(off, { method: 'GET', headers: req.headers }), { ...(facts.ip ? { ip: facts.ip } : {}), ...(facts.timeZone ? { tz: facts.timeZone } : {}) }));
    }
  }
  const clean = cleanRequest(req, { ...(facts.ip ? { ip: facts.ip } : {}), ...(facts.timeZone ? { tz: facts.timeZone } : {}) });
  if (router.match(req.method, url.pathname)) return router.handle(env, clean);
  const nb = notebookOf(url.pathname);
  if (nb) return env.actors.call('notebook', nb, clean);
  return env.actors.call('org', 'org', clean);
}

/**
 * The web viewer's own files (docs/server/27). Nothing here can be reached except what the host put in its
 * web folder: the path is checked to hold no dot-segments, backslashes or odd bytes, and the host's lookup
 * stays inside its folder as well. The viewer is code, not data: it never sees anyone's notebook except
 * through the API, with a session of its own.
 */
async function serveWeb(env: FrontEnv, req: Request, url: URL): Promise<Response | null> {
  if (!env.web) return null;
  if (req.method !== 'GET' && req.method !== 'HEAD') return new Response(null, { status: 405, headers: { Allow: 'GET, HEAD' } });
  if (url.pathname === '/web') return new Response(null, { status: 308, headers: { Location: '/web/' + url.search } });
  let rel: string;
  try {
    rel = decodeURIComponent(url.pathname.slice('/web/'.length));
  } catch {
    return notFoundWeb();
  }
  if (rel === '') rel = 'index.html';
  if (rel.length > 300 || rel.startsWith('/') || /[\\\u0000-\u001f]/.test(rel) || rel.split('/').some((s) => s === '' || s === '.' || s === '..')) return notFoundWeb();
  const accept = req.headers.get('Accept-Encoding') ?? undefined;
  const ifNoneMatch = req.headers.get('If-None-Match') ?? undefined;
  const file = await env.web.get(rel, { ...(accept ? { accept } : {}), ...(ifNoneMatch ? { ifNoneMatch } : {}) });
  if (!file) return notFoundWeb();
  const headers: Record<string, string> = {
    // The fonts are named by what they hold, so a browser may keep them for good. Everything else is asked about
    // each time and answered 304 (a few hundred bytes) while it has not changed.
    'Cache-Control': rel.startsWith('fonts/') ? 'public, max-age=31536000, immutable' : 'no-cache',
    'Vary': 'Accept-Encoding',
    'X-Content-Type-Options': 'nosniff',
    'Referrer-Policy': 'no-referrer',
    'Strict-Transport-Security': 'max-age=31536000',
    'Content-Security-Policy': WEB_CSP,
  };
  if ('notModified' in file) return new Response(null, { status: 304, headers: { ...headers, ETag: file.etag } });
  headers['Content-Type'] = file.type;
  headers['Content-Length'] = String(file.body.length);
  if (file.etag) headers['ETag'] = file.etag;
  if (file.encoding) headers['Content-Encoding'] = file.encoding;
  return new Response(req.method === 'HEAD' ? null : (file.body as BodyInit), { status: 200, headers });
}

const notFoundWeb = (): Response => new Response('Not found', { status: 404, headers: { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'no-store' } });

/** What the viewer may do: run its own script and its WebAssembly, draw, and talk to this server only. */
const WEB_CSP =
  "default-src 'none'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; font-src 'self' data:; " +
  "connect-src 'self'; worker-src 'self' blob:; manifest-src 'self'; base-uri 'self'; form-action 'none'; frame-ancestors 'none'";
