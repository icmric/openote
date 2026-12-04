// The Notebook actor: one per server notebook (02 §1, §4). Built in step 4.
import type { ActorEnv } from '../ports.js';
import { Router, type Route } from '../http/router.js';

const routes: Route<NotebookActor>[] = [];
const router = new Router(routes);

export class NotebookActor {
  constructor(readonly env: ActorEnv) {}
  fetch(req: Request): Promise<Response> {
    return router.handle(this, req, (e) => this.env.log.event('notebook.error', { error: String(e) }));
  }
}
