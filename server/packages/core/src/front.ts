// The front: the stateless part every request passes first (build plan 12 §4). It checks what needs
// no database (size, protocol headers, later a token's MAC), then sends the request to its actor.
// It must never hold a rule that needs state.
import type { FrontEnv } from './ports.js';
import { Router, type Route } from './http/router.js';

/** Headers the front sets for actors. Removed from every incoming request so a client cannot forge them. */
export const INTERNAL_PREFIX = 'openote-internal-';

const toOrg = (env: FrontEnv, req: Request) => env.actors.call('org', 'org', req);

const routes: Route<FrontEnv>[] = [
  { method: 'GET', path: '/.well-known/openote', auth: 'open', handle: (env, req) => toOrg(env, req) },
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
  { method: 'GET', path: '/status', auth: 'open', handle: (env, req) => toOrg(env, req) },
];
const router = new Router(routes);

/** Strips internal headers a client might have sent. */
export function cleanRequest(req: Request): Request {
  let dirty = false;
  req.headers.forEach((_v, k) => {
    if (k.toLowerCase().startsWith(INTERNAL_PREFIX)) dirty = true;
  });
  if (!dirty) return req;
  const headers = new Headers();
  req.headers.forEach((v, k) => {
    if (!k.toLowerCase().startsWith(INTERNAL_PREFIX)) headers.set(k, v);
  });
  return new Request(req, { headers });
}

export async function handleFront(env: FrontEnv, req: Request): Promise<Response> {
  const url = new URL(req.url);
  // Plain HTTP only redirects (spec 15 §2.3). Hosts in front of us normally do this already.
  if (url.protocol === 'http:' && url.hostname !== 'localhost' && url.hostname !== '127.0.0.1') {
    url.protocol = 'https:';
    return Response.redirect(url.toString(), 308);
  }
  return router.handle(env, cleanRequest(req), (e) => env.log.event('front.error', { error: String(e) }));
}
