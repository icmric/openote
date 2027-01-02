// A small router where every route must say who may call it (security plan 10 §4: deny by default).
// tools/lint.mjs fails the build if a route has no `auth`.
import { ApiError } from './errors.js';
import { errorResponse, finish } from './respond.js';

/** Spec 15 §2.4, plus the server pages' own kinds (05 §3, §7). */
export type Auth = 'open' | 'open+signed' | 'signed' | 'session' | 'session+signed' | 'setup' | 'recovery' | 'internal';

export interface Route<C, W = unknown> {
  method: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE';
  path: string; // "/api/v1/n/:id/live"
  auth: Auth;
  handle: (ctx: C, req: Request, params: Record<string, string>, who: W) => Promise<Response> | Response;
}

/** Runs before every handler with the route's `auth` and its name (`"GET /api/v1/org/people/:id"`); throws ApiError to refuse. Its answer reaches the handler as `who`. */
export type Gate<C, W> = (ctx: C, req: Request, auth: Auth, route: string) => Promise<W> | W;

interface Compiled<C, W> extends Route<C, W> {
  re: RegExp;
  names: string[];
}

/** Finds the route for a method and a path; `:name` in a path matches one part. */
export class Router<C, W = unknown> {
  private readonly routes: Compiled<C, W>[];
  constructor(
    routes: Route<C, W>[],
    private readonly gate?: Gate<C, W>,
  ) {
    this.routes = routes.map((r) => {
      const names: string[] = [];
      const re = new RegExp(
        '^' +
          r.path.replace(/[.*+?^${}()|[\]\\]/g, '\\$&').replace(/:([a-zA-Z]+)/g, (_m, n: string) => {
            names.push(n);
            return '([^/]+)';
          }) +
          '$',
      );
      return { ...r, re, names };
    });
  }

  match(method: string, pathname: string): { route: Compiled<C, W>; params: Record<string, string> } | 'method' | null {
    let pathMatched = false;
    for (const route of this.routes) {
      const m = route.re.exec(pathname);
      if (!m) continue;
      pathMatched = true;
      if (route.method !== method) continue;
      const params: Record<string, string> = {};
      try {
        route.names.forEach((n, i) => {
          params[n] = decodeURIComponent(m[i + 1]!);
        });
      } catch {
        return null; // a path with a broken %-escape names nothing
      }
      return { route, params };
    }
    return pathMatched ? 'method' : null;
  }

  /** Runs the matching route; turns thrown ApiErrors into answers, and anything else into a bare 500. */
  async handle(ctx: C, req: Request, onError?: (e: unknown) => void): Promise<Response> {
    const url = new URL(req.url);
    try {
      const m = this.match(req.method, url.pathname);
      if (m === null) throw new ApiError('not_found', 'no route');
      if (m === 'method') return finish(new Response(null, { status: 405 }));
      // Deny by default: a router with no gate serves open routes only.
      if (!this.gate && m.route.auth !== 'open') throw new ApiError('unauthorised', 'no gate');
      const who = this.gate ? await this.gate(ctx, req, m.route.auth, `${m.route.method} ${m.route.path}`) : (undefined as W);
      return finish(await m.route.handle(ctx, req, m.params, who));
    } catch (e) {
      if (e instanceof ApiError) return finish(errorResponse(e));
      onError?.(e);
      // Never a stack trace to a client (12 §4).
      return finish(new Response(JSON.stringify({ error: 'internal', message: 'internal' }), { status: 500, headers: { 'Content-Type': 'application/json' } }));
    }
  }
}
