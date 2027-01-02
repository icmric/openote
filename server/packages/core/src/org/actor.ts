// The Org actor: one per server (02 §1). Identity (step 2): setup, recovery, sessions, joining,
// devices, codes, and the management that goes with them.
import type { ActorEnv } from '../ports.js';
import { Router, type Route } from '../http/router.js';
import { ApiError, fail } from '../http/errors.js';
import { errorResponse, finish, json } from '../http/respond.js';
import { migrate } from '../util/migrate.js';
import { ORG_MIGRATIONS } from './schema.js';
import { Q } from './queries.js';
import { gate, requireAdmin, type Call } from './gate.js';
import { setting } from './settings.js';
import type { DeviceRow, PersonRow } from './rows.js';
import { FEATURES, MIN_APP, PROTOCOL_MAX, PROTOCOL_MIN, SERVER_VERSION } from '../version.js';
import * as signin from './signin.js';
import * as collections from './collections.js';
import * as held from './held.js';
import * as layouts from './layouts.js';
import * as keptState from './kept.js';
import * as handouts from './handouts.js';
import * as feedback from './feedback.js';
import * as discover from './discover.js';
import * as identity from './identity.js';
import * as manage from './manage.js';
import * as devices from './devices.js';
import * as pages from './pages.js';
import * as spaces from './spaces.js';
import * as roles from './roles.js';
import * as sharing from './sharing.js';
import * as usage from './usage.js';
import { flush, retryUnpushed } from './access.js';
import * as rollback from './rollback.js';
import * as linkends from './linkends.js';
import * as offsite from '../offsite/run.js';
import * as mail from '../mail/alerts.js';
import * as update from './update.js';
import { orgPublicKey, prove } from './orgkey.js';
import * as archive from '../archive/org.js';
import * as auditLog from './audit.js';
import * as approvals from './approvals.js';
import { gated } from './approvals.js';
import * as panel from './panel.js';
import * as passkeys from './passkeys.js';
import { DEVICE_BLOCK_MS, guesserKey } from './guessers.js';
import { append as appendAudit } from './audit.js';

export interface OrgRow {
  [k: string]: string | number | null;
  id: string;
  name: string;
  kind: 'organisation' | 'personal';
  time_zone: string;
  locale: string;
  state: 'setup' | 'active' | 'moving' | 'moved';
  moved_to: string | null;
  generation: number;
}

type R = Route<OrgActor, Call>;

/** What a request to delete a notebook names, for the admins who are asked. */
const notebookTarget = (a: OrgActor, id: string): string => a.env.sql.one<{ title: string }>('SELECT title FROM notebook WHERE id = ?', id)?.title ?? '';
/** Lowering a limit and opening the server to browsers wait for approval; the other settings are everyday work. */
const touchesLimits = (c: Call): boolean => {
  try {
    const keys = Object.keys(c.json<{ values?: Record<string, unknown> }>().values ?? c.json());
    return keys.some((k) => k === 'storage.limit.member' || k === 'devices.max' || k === 'panel.allowed');
  } catch {
    return false;
  }
};
/** Every route of the organisation. A new one that needs a session also goes in the list in org/panel.ts. */
export const routes: R[] = [
  { method: 'GET', path: '/.well-known/openote', auth: 'open', handle: async (a) => json(await a.wellKnown()) },
  { method: 'GET', path: '/status', auth: 'open', handle: (a, r) => pages.status(a, r) },
  // The bare address, typed into a browser, shows the status page rather than the API's "no route".
  { method: 'GET', path: '/', auth: 'open', handle: () => new Response(null, { status: 302, headers: { Location: '/status' } }) },
  { method: 'GET', path: '/web-off', auth: 'open', handle: (a, r) => pages.webOff(a, r) },
  { method: 'GET', path: '/setup', auth: 'setup', handle: (a, r, _p, c) => pages.setupForm(a, r, c) },
  { method: 'POST', path: '/setup', auth: 'setup', handle: (a, r, _p, c) => pages.setupFinish(a, r, c) },
  { method: 'GET', path: '/recover', auth: 'recovery', handle: (a, r, _p, c) => pages.recoverForm(a, r, c) },
  { method: 'POST', path: '/recover', auth: 'recovery', handle: (a, r, _p, c) => pages.recoverFinish(a, r, c) },
  { method: 'GET', path: '/auth/callback', auth: 'open', handle: (a, r, _p, c) => signin.callback(a, r, c) },
  { method: 'POST', path: '/auth/confirm', auth: 'open', handle: (a, r, _p, c) => signin.confirm(a, r, c) },
  { method: 'GET', path: '/auth/done', auth: 'open', handle: (a, r) => pages.signinResult(a, r, true) },
  { method: 'GET', path: '/api/v1/signin/app/options', auth: 'open', handle: (a) => signin.appOptions(a) },
  { method: 'POST', path: '/api/v1/signin/app/start', auth: 'signed', handle: (a, _r, _p, c) => signin.appStart(a, c) },
  { method: 'POST', path: '/api/v1/signin/app/finish', auth: 'signed', handle: (a, _r, _p, c) => signin.appFinish(a, c) },
  { method: 'POST', path: '/api/v1/org/sign-in/orgs/start', auth: 'session+signed', handle: (a, _r, _p, c) => signin.orgStart(a, c) },
  { method: 'POST', path: '/api/v1/org/sign-in/orgs/verify', auth: 'session+signed', handle: (a, _r, _p, c) => signin.orgVerify(a, c) },
  gated({ method: 'POST', path: '/api/v1/org/sign-in/orgs/add', auth: 'session+signed', handle: (a, _r, _p, c) => signin.orgAdd(a, c) }, 'signin.orgs'),
  { method: 'GET', path: '/api/v1/org/sign-in/custom', auth: 'session+signed', handle: (a) => signin.customGet(a) },
  gated({ method: 'PUT', path: '/api/v1/org/sign-in/custom', auth: 'session+signed', handle: (a, _r, _p, c) => signin.customPut(a, c) }, 'signin.custom'),
  gated({ method: 'DELETE', path: '/api/v1/org/sign-in/custom', auth: 'session+signed', handle: (a, _r, _p, c) => signin.customDelete(a, c) }, 'signin.custom.off'),
  { method: 'GET', path: '/api/v1/org/sign-in/orgs', auth: 'session+signed', handle: (a) => signin.orgsGet(a) },
  gated({ method: 'PUT', path: '/api/v1/org/sign-in/orgs', auth: 'session+signed', handle: (a, _r, _p, c) => signin.orgsPut(a, c) }, 'signin.orgs'),
  { method: 'GET', path: '/api/v1/signin/options', auth: 'open', handle: (a) => signin.options(a) },
  { method: 'POST', path: '/api/v1/signin/start', auth: 'signed', handle: (a, _r, _p, c) => signin.start(a, c) },
  { method: 'GET', path: '/api/v1/signin/:id', auth: 'signed', handle: (a, _r, p, c) => signin.poll(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/org/sign-in', auth: 'session+signed', handle: (a, _r, _p, c) => signin.configGet(a, c) },
  gated({ method: 'PUT', path: '/api/v1/org/sign-in', auth: 'session+signed', handle: (a, _r, _p, c) => signin.configPut(a, c) }, 'signin.config'),
  gated({ method: 'DELETE', path: '/api/v1/org/sign-in', auth: 'session+signed', handle: (a, _r, _p, c) => signin.configDelete(a, c) }, 'signin.off'),
  { method: 'POST', path: '/api/v1/me/sign-in/link', auth: 'session+signed', handle: (a, _r, _p, c) => signin.startLink(a, c) },
  { method: 'DELETE', path: '/api/v1/me/sign-in/:provider', auth: 'session+signed', handle: (a, _r, p, c) => signin.unlink(a, c, p.provider!) },
  { method: 'GET', path: '/j/:token', auth: 'open', handle: (a, r, p, c) => pages.joinLink(a, r, c, p.token!) },

  { method: 'POST', path: '/api/v1/org/prove', auth: 'open', handle: (a, _r, _p, c) => prove(a, c) },
  { method: 'POST', path: '/api/v1/session/challenge', auth: 'open', handle: (a, _r, _p, c) => identity.challenge(a, c) },
  { method: 'POST', path: '/api/v1/session', auth: 'open', handle: (a, _r, _p, c) => identity.session(a, c) },

  { method: 'POST', path: '/api/v1/join/lookup', auth: 'open+signed', handle: (a, _r, _p, c) => identity.lookup(a, c) },
  { method: 'POST', path: '/api/v1/join', auth: 'signed', handle: (a, r, _p, c) => identity.join(a, r, c) },
  { method: 'GET', path: '/api/v1/join/:id', auth: 'signed', handle: (a, _r, p, c) => identity.wait(a, c, p.id!) },
  { method: 'DELETE', path: '/api/v1/join/:id', auth: 'signed', handle: (a, _r, p, c) => identity.withdraw(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/join/:id/confirm', auth: 'signed', handle: (a, _r, p, c) => identity.confirm(a, c, p.id!) },

  { method: 'GET', path: '/api/v1/org/waiting', auth: 'session', handle: (a, _r, _p, c) => manage.waiting(a, c) },
  { method: 'GET', path: '/api/v1/org/requests', auth: 'session+signed', handle: (a, _r, _p, c) => manage.requests(a, c) },
  { method: 'POST', path: '/api/v1/org/requests/:id/approve', auth: 'session+signed', handle: (a, _r, p, c) => manage.decide(a, c, p.id!, true) },
  { method: 'POST', path: '/api/v1/org/requests/:id/decline', auth: 'session+signed', handle: (a, _r, p, c) => manage.decide(a, c, p.id!, false) },
  { method: 'GET', path: '/api/v1/org/codes', auth: 'session+signed', handle: (a, _r, _p, c) => manage.codes(a, c) },
  { method: 'POST', path: '/api/v1/org/codes', auth: 'session+signed', handle: (a, _r, _p, c) => manage.makeCode(a, c) },
  { method: 'POST', path: '/api/v1/org/codes/:id/pause', auth: 'session+signed', handle: (a, _r, p, c) => manage.codeState(a, c, p.id!, 'pause') },
  { method: 'POST', path: '/api/v1/org/codes/:id/resume', auth: 'session+signed', handle: (a, _r, p, c) => manage.codeState(a, c, p.id!, 'resume') },
  { method: 'POST', path: '/api/v1/org/codes/:id/replace', auth: 'session+signed', handle: (a, _r, p, c) => manage.codeState(a, c, p.id!, 'replace') },
  { method: 'GET', path: '/api/v1/org/settings', auth: 'session+signed', handle: (a, _r, _p, c) => manage.settingsGet(a, c) },
  gated({ method: 'PATCH', path: '/api/v1/org/settings', auth: 'session+signed', handle: (a, _r, _p, c) => manage.settingsPatch(a, c) }, 'limits', { when: (_a, c) => touchesLimits(c) }),
  { method: 'GET', path: '/api/v1/org/people', auth: 'session+signed', handle: (a, _r, _p, c) => manage.people(a, c) },
  { method: 'GET', path: '/api/v1/org/people/:id', auth: 'session+signed', handle: (a, _r, p, c) => manage.person(a, c, p.id!) },
  { method: 'PATCH', path: '/api/v1/org/people/:id', auth: 'session+signed', handle: (a, _r, p, c) => manage.patchPerson(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/org/roles', auth: 'session+signed', handle: (a, _r, _p, c) => roles.rolesList(a, c) },
  gated({ method: 'POST', path: '/api/v1/org/roles', auth: 'session+signed', handle: (a, _r, _p, c) => roles.roleCreate(a, c) }, 'roles'),
  gated({ method: 'PUT', path: '/api/v1/org/roles/default', auth: 'session+signed', handle: (a, _r, _p, c) => roles.defaultPut(a, c) }, 'roles'),
  gated({ method: 'PATCH', path: '/api/v1/org/roles/:id', auth: 'session+signed', handle: (a, _r, p, c) => roles.rolePatch(a, c, p.id!) }, 'roles'),
  gated({ method: 'DELETE', path: '/api/v1/org/roles/:id', auth: 'session+signed', handle: (a, _r, p, c) => roles.roleDelete(a, c, p.id!) }, 'roles'),
  gated({ method: 'PUT', path: '/api/v1/org/people/:id/roles', auth: 'session+signed', handle: (a, _r, p, c) => roles.personRolesPut(a, c, p.id!) }, 'roles'),
  { method: 'GET', path: '/api/v1/org/sign-in/rules', auth: 'session+signed', handle: (a, _r, _p, c) => roles.rulesGet(a, c) },
  gated({ method: 'PUT', path: '/api/v1/org/sign-in/rules', auth: 'session+signed', handle: (a, _r, _p, c) => roles.rulesPut(a, c) }, 'roles'),
  { method: 'PUT', path: '/api/v1/notebooks/:id/collection/agree', auth: 'session+signed', handle: (a, _r, p, c) => roles.agreePut(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/org/proposals', auth: 'session+signed', handle: (a, _r, _p, c) => manage.proposals(a, c) },
  { method: 'POST', path: '/api/v1/org/proposals/:id/agree', auth: 'session+signed', handle: (a, _r, p, c) => manage.agreeProposal(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/org/proposals/:id/decline', auth: 'session+signed', handle: (a, _r, p, c) => manage.declineProposal(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/org/people/:id/suspend', auth: 'session+signed', handle: (a, _r, p, c) => manage.setStatus(a, c, p.id!, 'suspended') },
  { method: 'POST', path: '/api/v1/org/people/:id/resume', auth: 'session+signed', handle: (a, _r, p, c) => manage.setStatus(a, c, p.id!, 'active') },
  { method: 'DELETE', path: '/api/v1/org/people/:id/devices/:device', auth: 'session+signed', handle: (a, _r, p, c) => manage.revoke(a, c, p.id!, p.device!) },
  { method: 'POST', path: '/api/v1/org/people/:id/sign-in-code', auth: 'session+signed', handle: (a, _r, p, c) => manage.signInCode(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/org/sessions/end-all', auth: 'session+signed', handle: (a, _r, _p, c) => manage.endAll(a, c) },
  { method: 'GET', path: '/api/v1/org/audit', auth: 'session+signed', handle: (a, _r, _p, c) => manage.audit(a, c) },
  { method: 'GET', path: '/api/v1/org/approvals', auth: 'session+signed', handle: (a, _r, _p, c) => approvals.list(a, c) },
  { method: 'POST', path: '/api/v1/org/approvals/:id/approve', auth: 'session+signed', handle: (a, r, p, c) => approvals.approve(a, c, p.id!, r) },
  { method: 'POST', path: '/api/v1/org/approvals/:id/decline', auth: 'session+signed', handle: (a, _r, p, c) => approvals.decline(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/org/people/:id/trust', auth: 'session+signed', handle: (a, _r, p, c) => approvals.trust(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/org/audit/chain', auth: 'session+signed', handle: (a, _r, _p, c) => auditLog.chain(a, c) },
  { method: 'POST', path: '/api/v1/notebooks', auth: 'session+signed', handle: (a, _r, _p, c) => spaces.notebookCreate(a, c) },
  { method: 'PATCH', path: '/api/v1/notebooks/:id', auth: 'session+signed', handle: (a, _r, p, c) => spaces.notebookPatch(a, c, p.id!) },
  gated({ method: 'DELETE', path: '/api/v1/notebooks/:id', auth: 'session+signed', handle: (a, _r, p, c) => spaces.notebookDelete(a, c, p.id!) }, 'notebook.delete', { when: (a, c, p) => a.env.sql.one<{ owner_id: string | null }>('SELECT owner_id FROM notebook WHERE id = ?', p.id!)?.owner_id !== c.who!.person.id, target: (a, _c, p) => notebookTarget(a, p.id!) }),
  { method: 'GET', path: '/api/v1/notebooks/:id/grants', auth: 'session+signed', handle: (a, _r, p, c) => spaces.grantsGet(a, c, p.id!) },
  { method: 'PUT', path: '/api/v1/notebooks/:id/grants', auth: 'session+signed', handle: (a, _r, p, c) => spaces.grantsPut(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/notebooks/:id/sharing', auth: 'session+signed', handle: (a, _r, p, c) => sharing.sharing(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/notebooks/:id/codes', auth: 'session+signed', handle: (a, _r, p, c) => sharing.shareCode(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/notebooks/:id/people/find', auth: 'session+signed', handle: (a, _r, p, c) => sharing.peopleFind(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/notebooks/:id/people', auth: 'session+signed', handle: (a, _r, p, c) => sharing.personAdd(a, c, p.id!) },
  { method: 'PATCH', path: '/api/v1/notebooks/:id/people/:person', auth: 'session+signed', handle: (a, _r, p, c) => sharing.personPatch(a, c, p.id!, p.person!) },
  { method: 'DELETE', path: '/api/v1/notebooks/:id/people/:person', auth: 'session+signed', handle: (a, _r, p, c) => sharing.personRemove(a, c, p.id!, p.person!) },
  { method: 'POST', path: '/api/v1/notebooks/:id/stop-sharing', auth: 'session+signed', handle: (a, _r, p, c) => sharing.stopSharing(a, c, p.id!) },
  { method: 'PUT', path: '/api/v1/notebooks/:id/link', auth: 'session+signed', handle: (a, _r, p, c) => sharing.linkPut(a, c, p.id!) },
  { method: 'PUT', path: '/api/v1/notebooks/:id/web', auth: 'session+signed', handle: (a, _r, p, c) => sharing.webPut(a, c, p.id!) },
  { method: 'PUT', path: '/api/v1/notebooks/:id/discover', auth: 'session+signed', handle: (a, _r, p, c) => discover.discoverPut(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/notebooks/:id/join', auth: 'session+signed', handle: (a, _r, p, c) => discover.discoverJoin(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/discover', auth: 'session+signed', handle: (a, _r, _p, c) => discover.discoverList(a, c) },
  { method: 'GET', path: '/api/v1/collections', auth: 'session+signed', handle: (a, _r, _p, c) => collections.collectionsList(a, c) },
  { method: 'POST', path: '/api/v1/collections', auth: 'session+signed', handle: (a, _r, _p, c) => collections.collectionCreate(a, c) },
  { method: 'PATCH', path: '/api/v1/collections/:id', auth: 'session+signed', handle: (a, _r, p, c) => collections.collectionPatch(a, c, p.id!) },
  { method: 'DELETE', path: '/api/v1/collections/:id', auth: 'session+signed', handle: (a, _r, p, c) => collections.collectionDelete(a, c, p.id!) },
  { method: 'PUT', path: '/api/v1/notebooks/:id/collection', auth: 'session+signed', handle: (a, _r, p, c) => collections.notebookCollectionPut(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/layouts', auth: 'session+signed', handle: (a, _r, _p, c) => layouts.layoutsList(a, c) },
  { method: 'POST', path: '/api/v1/layouts', auth: 'session+signed', handle: (a, _r, _p, c) => layouts.layoutCreate(a, c) },
  { method: 'DELETE', path: '/api/v1/layouts/:id', auth: 'session+signed', handle: (a, _r, p, c) => layouts.layoutDelete(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/notebooks/:id/held', auth: 'session+signed', handle: (a, _r, p, c) => held.heldCreate(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/spaces/:id/held', auth: 'session+signed', handle: (a, _r, p, c) => held.heldList(a, c, p.id!) },
  { method: 'PUT', path: '/api/v1/notebooks/:id/held/match', auth: 'session+signed', handle: (a, _r, p, c) => held.heldMatch(a, c, p.id!) },
  { method: 'DELETE', path: '/api/v1/notebooks/:id/held/match', auth: 'session+signed', handle: (a, _r, p, c) => held.heldUnmatch(a, c, p.id!) },
  { method: 'PUT', path: '/api/v1/notebooks/:id/held/collected', auth: 'session+signed', handle: (a, _r, p, c) => held.heldCollected(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/spaces/:id/handouts', auth: 'session+signed', handle: (a, _r, p, c) => handouts.handoutsList(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/spaces/:id/handouts', auth: 'session+signed', handle: (a, _r, p, c) => handouts.handoutCreate(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/handouts/:id/update', auth: 'session+signed', handle: (a, _r, p, c) => handouts.handoutUpdate(a, c, p.id!) },
  { method: 'DELETE', path: '/api/v1/handouts/:id', auth: 'session+signed', handle: (a, _r, p, c) => handouts.handoutWithdraw(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/spaces/:id/feedback/:person', auth: 'session+signed', handle: (a, _r, p, c) => feedback.feedbackEnsure(a, c!, p.id!, p.person!) },
  { method: 'PUT', path: '/api/v1/handouts/:id/copy', auth: 'session+signed', handle: (a, _r, p, c) => handouts.copyReport(a, c, p.id!) },
  { method: 'PUT', path: '/api/v1/handouts/:id/people/:person', auth: 'session+signed', handle: (a, _r, p, c) => handouts.copyReturn(a, c, p.id!, p.person!) },
  { method: 'PUT', path: '/api/v1/spaces/:id/collection', auth: 'session+signed', handle: (a, _r, p, c) => collections.spaceCollectionPut(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/spaces', auth: 'session+signed', handle: (a, _r, _p, c) => spaces.spacesList(a, c) },
  { method: 'POST', path: '/api/v1/spaces', auth: 'session+signed', handle: (a, _r, _p, c) => spaces.spaceCreate(a, c) },
  { method: 'GET', path: '/api/v1/spaces/:id', auth: 'session+signed', handle: (a, _r, p, c) => spaces.spaceGet(a, c, p.id!) },
  { method: 'PATCH', path: '/api/v1/spaces/:id', auth: 'session+signed', handle: (a, _r, p, c) => spaces.spacePatch(a, c, p.id!) },
  { method: 'DELETE', path: '/api/v1/spaces/:id', auth: 'session+signed', handle: (a, _r, p, c) => spaces.spaceState(a, c, p.id!, 'deleted') },
  gated({ method: 'POST', path: '/api/v1/spaces/:id/archive', auth: 'session+signed', handle: (a, _r, p, c) => spaces.spaceState(a, c, p.id!, 'archived') }, 'space.archive'),
  { method: 'POST', path: '/api/v1/spaces/:id/restore', auth: 'session+signed', handle: (a, _r, p, c) => spaces.spaceState(a, c, p.id!, 'active') },
  { method: 'POST', path: '/api/v1/spaces/:id/handover', auth: 'session+signed', handle: (a, _r, p, c) => spaces.handover(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/spaces/:id/members', auth: 'session+signed', handle: (a, _r, p, c) => spaces.members(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/spaces/:id/members', auth: 'session+signed', handle: (a, _r, p, c) => spaces.memberAdd(a, c, p.id!) },
  { method: 'PATCH', path: '/api/v1/spaces/:id/members/:person', auth: 'session+signed', handle: (a, _r, p, c) => spaces.memberPatch(a, c, p.id!, p.person!) },
  { method: 'DELETE', path: '/api/v1/spaces/:id/members/:person', auth: 'session+signed', handle: (a, _r, p, c) => spaces.memberRemove(a, c, p.id!, p.person!) },
  { method: 'GET', path: '/api/v1/org/_quota', auth: 'internal', handle: (a, _r, _p, c) => usage.quota(a, c) },
  { method: 'PUT', path: '/api/v1/org/_usage', auth: 'internal', handle: (a, _r, _p, c) => usage.report(a, c) },
  { method: 'GET', path: '/api/v1/org/updates', auth: 'session+signed', handle: (a, _r, _p, c) => update.updatesGet(a, c) },
  { method: 'POST', path: '/api/v1/org/updates/check', auth: 'session+signed', handle: (a, _r, _p, c) => update.updatesCheck(a, c) },
  gated({ method: 'POST', path: '/api/v1/org/updates/install', auth: 'session+signed', handle: (a, _r, _p, c) => update.updatesInstall(a, c) }, 'server.update'),
  gated({ method: 'PATCH', path: '/api/v1/org/updates', auth: 'session+signed', handle: (a, _r, _p, c) => update.updatesPatch(a, c) }, 'server.updates-settings'),
  { method: 'GET', path: '/api/v1/org/backups', auth: 'session+signed', handle: (a, _r, _p, c) => update.backupsGet(a, c) },
  { method: 'POST', path: '/api/v1/org/backups/now', auth: 'session+signed', handle: (a, _r, _p, c) => update.backupsNow(a, c) },
  gated({ method: 'POST', path: '/api/v1/org/backups/restore', auth: 'session+signed', handle: (a, _r, _p, c) => update.backupsRestore(a, c) }, 'backup.restore'),
  { method: 'GET', path: '/api/v1/org/offsite', auth: 'session+signed', handle: (a, _r, _p, c) => offsite.offsiteGet(a, c) },
  gated({ method: 'PUT', path: '/api/v1/org/offsite', auth: 'session+signed', handle: (a, _r, _p, c) => offsite.offsitePut(a, c) }, 'offsite.set'),
  gated({ method: 'POST', path: '/api/v1/org/offsite/sign-in', auth: 'session+signed', handle: (a, _r, _p, c) => offsite.offsiteSignIn(a, c) }, 'offsite.set', { when: (a, c) => !approvals.wasApproved(a, c.who!, 'POST /api/v1/org/offsite/sign-in') }),
  { method: 'GET', path: '/api/v1/org/offsite/sign-in', auth: 'session+signed', handle: (a, _r, _p, c) => offsite.offsiteSignInGet(a, c) },
  gated({ method: 'DELETE', path: '/api/v1/org/offsite', auth: 'session+signed', handle: (a, _r, _p, c) => offsite.offsiteDelete(a, c) }, 'offsite.off'),
  { method: 'POST', path: '/api/v1/org/offsite/now', auth: 'session+signed', handle: (a, _r, _p, c) => offsite.offsiteNow(a, c) },
  { method: 'GET', path: '/api/v1/org/mail', auth: 'session+signed', handle: (a, _r, _p, c) => mail.mailGet(a, c) },
  gated({ method: 'PUT', path: '/api/v1/org/mail', auth: 'session+signed', handle: (a, _r, _p, c) => mail.mailPut(a, c) }, 'mail.config'),
  gated({ method: 'DELETE', path: '/api/v1/org/mail', auth: 'session+signed', handle: (a, _r, _p, c) => mail.mailDelete(a, c) }, 'mail.off'),
  { method: 'GET', path: '/api/v1/org/limits', auth: 'session+signed', handle: (a, _r, _p, c) => joinBlocks(a, c) },
  { method: 'POST', path: '/api/v1/org/limits/clear', auth: 'session+signed', handle: (a, _r, _p, c) => clearJoinBlocks(a, c) },
  { method: 'GET', path: '/api/v1/org/rollback', auth: 'session+signed', handle: (a, _r, _p, c) => rollback.rollbackGet(a, c) },
  gated({ method: 'POST', path: '/api/v1/org/rollback', auth: 'session+signed', handle: (a, _r, _p, c) => rollback.rollbackStart(a, c) }, 'server.rollback'),
  { method: 'POST', path: '/api/v1/org/rollback/undo', auth: 'open', handle: (a, _r, _p, c) => rollback.rollbackUndo(a, c) },
  gated({ method: 'POST', path: '/api/v1/org/backups/key', auth: 'session+signed', handle: (a, _r, _p, c) => update.backupsKey(a, c) }, 'backup.key'),
  gated({ method: 'POST', path: '/api/v1/org/archive', auth: 'session+signed', handle: (a, _r, _p, c) => archive.archiveExport(a, c) }, 'server.export'),
  { method: 'POST', path: '/api/v1/org/archive/import', auth: 'setup', handle: (a, _r, _p, c) => archive.archiveImport(a, c) },
  { method: 'PATCH', path: '/api/v1/me', auth: 'session+signed', handle: (a, r, _p, c) => manage.renameMe(a, c) },
  { method: 'POST', path: '/api/v1/me/panel', auth: 'session+signed', handle: (a, _r, _p, c) => panel.openLink(a, c) },
  { method: 'DELETE', path: '/api/v1/me/panel', auth: 'session+signed', handle: (a, _r, _p, c) => panel.signOut(a, c) },
  { method: 'POST', path: '/api/v1/me/passkeys/start', auth: 'session+signed', handle: (a, _r, _p, c) => passkeys.start(a, c) },
  { method: 'POST', path: '/api/v1/me/passkeys', auth: 'session+signed', handle: (a, _r, _p, c) => passkeys.save(a, c) },
  { method: 'DELETE', path: '/api/v1/org/people/:id/passkeys/:key', auth: 'session+signed', handle: (a, _r, p, c) => passkeys.remove(a, c, p.id!, p.key!) },
  { method: 'GET', path: '/api/v1/org/panels', auth: 'session+signed', handle: (a, _r, _p, c) => panel.list(a, c) },
  { method: 'GET', path: '/api/v1/me/devices', auth: 'session+signed', handle: (a, _r, _p, c) => manage.myDevices(a, c) },
  { method: 'POST', path: '/api/v1/me/devices', auth: 'session+signed', handle: (a, _r, _p, c) => manage.addDevice(a, c) },
  { method: 'POST', path: '/api/v1/me/grants', auth: 'session+signed', handle: (a, _r, _p, c) => devices.grant(a, c) },
  { method: 'POST', path: '/api/v1/me/pairings', auth: 'session+signed', handle: (a, _r, _p, c) => devices.open(a, c) },
  { method: 'GET', path: '/api/v1/me/pairings/:id', auth: 'session+signed', handle: (a, _r, p, c) => devices.oldRead(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/me/pairings/:id', auth: 'session+signed', handle: (a, _r, p, c) => devices.oldSend(a, c, p.id!) },
  { method: 'DELETE', path: '/api/v1/me/pairings/:id', auth: 'session+signed', handle: (a, _r, p, c) => devices.close(a, c, p.id!) },
  { method: 'GET', path: '/api/v1/me/mail', auth: 'session+signed', handle: (a, _r, _p, c) => devices.mailRead(a, c) },
  { method: 'POST', path: '/api/v1/me/mail', auth: 'session+signed', handle: (a, _r, _p, c) => devices.mailSend(a, c) },
  { method: 'DELETE', path: '/api/v1/me/mail/:id', auth: 'session+signed', handle: (a, _r, p, c) => devices.mailTake(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/pair', auth: 'signed', handle: (a, _r, _p, c) => devices.begin(a, c) },
  { method: 'GET', path: '/api/v1/pair/:id', auth: 'signed', handle: (a, _r, p, c) => devices.newRead(a, c, p.id!) },
  { method: 'POST', path: '/api/v1/pair/:id', auth: 'signed', handle: (a, _r, p, c) => devices.newSend(a, c, p.id!) },
  { method: 'DELETE', path: '/api/v1/pair/:id', auth: 'signed', handle: (a, _r, p, c) => devices.giveUp(a, c, p.id!) },
  { method: 'DELETE', path: '/api/v1/me/devices/:device', auth: 'session+signed', handle: (a, _r, p, c) => manage.revoke(a, c, c.who!.person.id, p.device!) },
];
const router = new Router<OrgActor, Call>(routes, gate);

const DAY = 86_400_000;

/**
 * The organisation: its people, devices, codes, teams and settings. There is one per server, and it answers
 * every request that is not about what is inside a notebook.
 */
export class OrgActor {
  /** Notebooks whose access copy must be sent before this request answers (04 §5). */
  readonly dirty = new Set<string>();
  /** Join requests being waited on (spec §5.3): woken when decided. */
  readonly waiters = new Map<string, Set<() => void>>();

  /** Set when this build could not open the database just after an update installed it. */
  private badStart: { previous: string | null; error: string } | null = null;

  constructor(readonly env: ActorEnv) {
    try {
      migrate(env.sql, ORG_MIGRATIONS);
    } catch (e) {
      // Just installed by an update and cannot open the data: go back (docs/server/20-updates.md).
      const r = this.installing();
      if (!r) throw e;
      this.badStart = { previous: r.previous, error: String(e) };
      return;
    }
    this.ensureOrg();
    // After a restore: the log the older copy lacks is put back (docs/server/23 §9).
    const carried = this.env.backups?.takeAudit();
    if (carried) {
      keptState.carryBack(this, carried);
      this.env.backups?.clearAudit?.();
    }
  }

  /** The install under way that put this very build in place, read without the usual helpers. */
  private installing(): { previous: string | null } | null {
    try {
      const r = this.env.sql.one<{ phase: string; to_version: string | null; previous: string | null }>('SELECT phase, to_version, previous FROM server_update WHERE id = 1');
      return r && r.phase === 'installing' && r.to_version === SERVER_VERSION ? { previous: r.previous } : null;
    } catch {
      return null;
    }
  }

  private rolledBack = false;
  /** In a bad start, goes back once, and answers nothing else until the previous build is in place. */
  private async refuseBadStart(): Promise<void> {
    const b = this.badStart!;
    if (!this.rolledBack) {
      this.rolledBack = true;
      await update.rollBackAfterBadStart(this, b.previous, b.error).catch((e: unknown) => this.env.log.event('update.rollback-failed', { error: String(e) }));
    }
    fail('maintenance', 'going back to the previous version', { retryAfter: 60 });
  }

  /** The first time the server starts, it is an organisation in `setup` until the setup page is finished (05 §3). */
  ensureOrg(): void {
    if (this.env.sql.one(Q.orgGet)) return;
    const now = this.env.clock.now();
    this.env.sql.run(Q.orgInsertSetup, crypto.randomUUID(), 'New Openote server', 'organisation', 'UTC', 'en-AU', now, now);
    this.env.log.event('org.created', {});
  }

  org(): OrgRow {
    return this.env.sql.one<OrgRow>(Q.orgGet)!;
  }

  setting<T extends string | number | boolean | null>(key: string): T {
    return setting<T>(this.env.sql, this.org().kind, key);
  }

  async fetch(req: Request): Promise<Response> {
    if (this.badStart) {
      try {
        await this.refuseBadStart();
      } catch (e) {
        if (e instanceof ApiError) return finish(errorResponse(e));
        throw e;
      }
    }
    await this.ensureAlarm();
    const res = await router.handle(this, req, (e) => this.env.log.event('org.error', { error: String(e), stack: e instanceof Error ? e.stack : undefined }));
    // A server set up just now has its first update time once setup has finished.
    if (!this.updateArmed) this.updateArmed = await update.ensureUpdateAlarm(this);
    // Changes to who may use a notebook are in force before the answer (04 §5).
    if (this.dirty.size) await flush(this);
    if (this.mailWaiting) {
      this.mailWaiting = false;
      await mail.arm(this);
    }
    return res;
  }

  /** The daily clean-up (build plan 12 §5): expired codes, challenges, requests, rate counters, old audit. */
  async alarm(): Promise<void> {
    if (this.badStart) return this.refuseBadStart().catch(() => undefined);
    if (!this.alarmChecked) await this.ensureAlarm();
    else await rollback.onAlarm(this);
    if (this.dirty.size) await flush(this);
    linkends.onAlarm(this);
    await update.onUpdateAlarm(this);
    await mail.onAlarm(this);
    await offsite.onAlarm(this);
    await this.daily();
    await update.ensureUpdateAlarm(this);
    await offsite.arm(this);
    await mail.arm(this);
    await rollback.arm(this);
    await linkends.arm(this);
  }

  private async daily(): Promise<void> {
    const now = this.env.clock.now();
    const sql = this.env.sql;
    // A retry of unsent access copies can wake this before the daily run; it then only retries.
    if (!(await retryUnpushed(this))) return;
    if (sql.one(Q.notebookUnpushed)) return this.env.scheduler.setAlarm(now + 1000); // many: a hundred at a time
    if (this.lastDaily !== null && now - this.lastDaily < DAY - 60_000) {
      await this.env.scheduler.setAlarm(this.lastDaily + DAY);
      return;
    }
    this.lastDaily = now;
    sql.tx(() => {
      sql.run(Q.codePrune, now);
      sql.run(Q.challengePrune, now);
      devices.prune(this);
      panel.prune(this);
      sql.run(Q.joinExpire, now, now - 14 * DAY);
      sql.run(Q.ratePrune, now - DAY); // a blocked device's row starts at its block, so it lasts the day
      sql.run(Q.signaturePrune, now - 120_000);
    });
    await this.env.scheduler.setAlarm(now + DAY);
  }
  private lastDaily: number | null = null;

  private alarmChecked = false;
  private async ensureAlarm(): Promise<void> {
    if (this.alarmChecked) return;
    this.alarmChecked = true;
    // The first request after a start settles an update that put this build in place.
    await update.afterStart(this);
    await rollback.afterStart(this);
    if ((await this.env.scheduler.getAlarm()) === null) await this.env.scheduler.setAlarm(this.env.clock.now() + DAY);
    this.updateArmed = await update.ensureUpdateAlarm(this);
  }
  private updateArmed = false;

  audit(actor: PersonRow | null, device: string | null, action: string, target: string, detail: Record<string, unknown> = {}): void {
    appendAudit(this, actor?.id ?? null, device, action, target, JSON.stringify(detail));
    if (mail.notice(this, actor?.id ?? null, action, target, detail)) this.mailWaiting = true;
  }
  /** An alert is waiting to be emailed: `fetch` sets the alarm once the answer is made. */
  private mailWaiting = false;

  /**
   * Counts a failure for a purpose and client address; refuses with `rate_limited` once there have
   * been `max` in the hour (10 §3.4). `check` only tests; `hit` also counts.
   */
  rate(purpose: string, ip: string, mode: 'check' | 'hit', max = 10): void {
    const key = `${purpose}:${networkOf(ip)}`;
    const now = this.env.clock.now();
    const row = this.env.sql.one<{ window_start: number; count: number }>(Q.rateGet, key);
    const fresh = !row || now - row.window_start >= 3_600_000;
    const count = fresh ? 0 : row!.count;
    const start = fresh ? now : row!.window_start;
    if (count >= max) fail('rate_limited', 'too many tries', { retryAfter: Math.ceil((start + 3_600_000 - now) / 1000), ...(GUESSES.includes(purpose) ? { reason: 'guesses' } : {}) });
    if (mode !== 'hit') return;
    this.env.sql.run(Q.ratePut, key, start, count + 1);
    // The try that uses up the limit is what an admin is told about, once for each block.
    if (count + 1 === max && GUESSES.includes(purpose)) {
      this.audit(null, null, 'join.blocked', `org:${this.org().id}`, { what: purpose === 'recover' ? 'recovery' : 'codes', network: ip === '*' ? null : networkOf(ip), tries: max, until: start + 3_600_000 });
    }
  }

  /**
   * The limit on wrong code guesses: per client network, and for the whole server, so a guesser with
   * many addresses still runs out (a code is one in a million, so this is what keeps them safe). Only a
   * well-formed code counts: the check digit has already turned back nearly every typing mistake.
   * `ip` is null for a device that is signed in here: it has a limit of its own (guessers.ts).
   */
  lookupRate(ip: string | null, mode: 'check' | 'hit'): void {
    if (ip !== null) this.rate('lookup', ip, mode, LOOKUP_PER_NETWORK_HOUR);
    this.rate('lookup-all', '*', mode, LOOKUP_ALL_PER_HOUR);
  }

  /** Waits for `wake(key)`, for up to the `wait` seconds the caller asked for. False when it asked for none. */
  async waitFor(key: string, call: Call): Promise<boolean> {
    const seconds = Math.min(25, Math.max(0, Number(call.url.searchParams.get('wait') ?? '0') || 0));
    if (seconds <= 0) return false;
    await new Promise<void>((resolve) => {
      const set = this.waiters.get(key) ?? new Set();
      const done = () => {
        clearTimeout(timer);
        set.delete(done);
        if (set.size === 0 && this.waiters.get(key) === set) this.waiters.delete(key);
        resolve();
      };
      const timer = setTimeout(done, seconds * 1000);
      set.add(done);
      this.waiters.set(key, set);
    });
    return true;
  }

  wake(requestId: string): void {
    const set = this.waiters.get(requestId);
    if (!set) return;
    this.waiters.delete(requestId);
    for (const f of set) f();
  }

  async wellKnown() {
    const o = this.org();
    const key = await orgPublicKey(this);
    return {
      ...(key ? { key } : {}),
      org: o.id,
      name: o.name,
      kind: o.kind,
      server: SERVER_VERSION,
      protocol: { min: PROTOCOL_MIN, max: PROTOCOL_MAX },
      minApp: MIN_APP,
      state: o.state === 'moving' ? 'active' : o.state,
      movedTo: o.state === 'moved' ? o.moved_to : null,
      features: [...FEATURES],
    };
  }

  requireActive(): void {
    const o = this.org();
    if (o.state === 'setup') fail('maintenance', 'not set up yet', { retryAfter: 60 });
    if (o.state === 'moved') fail('org_moved', 'moved', { to: o.moved_to });
  }
}

/** Wrong guesses an hour for the whole server, across every address. */
export const LOOKUP_ALL_PER_HOUR = 200;
/** Wrong guesses an hour from one network. A whole school is often one network, so this leaves room for it. */
export const LOOKUP_PER_NETWORK_HOUR = 40;
/** Recovery-code guesses an hour from one network. */
export const RECOVER_PER_NETWORK_HOUR = 10;
/** The limits that mean someone is guessing a secret, as `rate`'s purposes. */
const GUESSES = ['lookup', 'lookup-all', 'recover'];

/**
 * What a limit counts a client as. One home connection owns a whole IPv6 /64 (billions of addresses),
 * so an IPv6 address counts as its /64; an IPv4-mapped one counts as the IPv4 address.
 */
export function networkOf(ip: string): string {
  const a = ip.trim().toLowerCase().replace(/^\[|\]$/g, '').replace(/%.*$/, '');
  if (!a.includes(':')) return a;
  const mapped = /^(?:0*:)*:?ffff:(\d+\.\d+\.\d+\.\d+)$/.exec(a);
  if (mapped) return mapped[1]!;
  const [head, tail, ...more] = a.split('::');
  if (more.length) return a;
  const first = head ? head.split(':') : [];
  const last = tail ? tail.split(':') : [];
  if (tail === undefined && first.length !== 8) return a;
  const groups = tail === undefined ? first : [...first, ...Array<string>(Math.max(0, 8 - first.length - last.length)).fill('0'), ...last];
  if (groups.length !== 8 || !groups.every((g) => /^[0-9a-f]{1,4}$/.test(g))) return a;
  return groups.slice(0, 4).map((g) => g.replace(/^0+(?=.)/, '')).join(':') + '::/64';
}

/**
 * `POST /api/v1/org/limits/clear`: an admin lifts the wrong-code blocks on every network, e.g. a school
 * where one class's typos blocked the rest. The server-wide count stays, so guessing is no easier:
 * the same number of wrong guesses is still all the server will take in an hour. With `{device}` (the
 * `key` of a block) it lifts that one device's block and nothing else.
 */
function clearJoinBlocks(a: OrgActor, call: Call): Response {
  requireAdmin(call.who!);
  const device = call.body.length ? call.json<{ device?: unknown }>().device : undefined;
  if (device !== undefined && (typeof device !== 'string' || !/^[0-9a-f]{32}$/.test(device))) fail('bad_request', 'device', { field: 'device' });
  if (typeof device === 'string') a.env.sql.run(Q.rateClear, guesserKey(device));
  else a.env.sql.run(Q.rateClearLookups);
  a.audit(call.who!.person, call.who!.device.id, 'server.limits-cleared', `org:${a.org().id}`, typeof device === 'string' ? { device } : {});
  return json({ ok: true });
}

/**
 * `GET /api/v1/org/limits` (admins): the last week's blocks for guessing, newest first, from the log that
 * cannot be edited, so an admin who was away still hears of one; `active` while it still holds.
 * A wrong code matches nothing, so the server cannot say which class it was meant for. It says instead
 * which codes let a person straight in with no one approving, since only those are at risk.
 */
function joinBlocks(a: OrgActor, call: Call): Response {
  requireAdmin(call.who!);
  const blocks = blocksNow(a, call.ip);
  return json({ blocks, open: blocks.some((b) => b.what !== 'recovery') ? openCodes(a) : [] });
}

/** The week's blocks, newest first, for an admin at `ip`. */
export function blocksNow(a: OrgActor, ip: string) {
  const now = a.env.clock.now();
  const here = networkOf(ip);
  return a.env.sql.all<{ at: number; detail: string }>(Q.auditBlocks, now - 7 * DAY).map((r) => {
    const d = JSON.parse(r.detail) as Block;
    const key = d.what === 'device' ? guesserKey(d.key!) : d.what === 'recovery' ? `recover:${d.network}` : d.network === null ? 'lookup-all:*' : `lookup:${d.network}`;
    const row = a.env.sql.one<{ window_start: number; count: number }>(Q.rateGet, key);
    const { device, ...rest } = d;
    return {
      ...rest,
      ...(d.what === 'device' ? { person: personOfDevice(a, device) } : {}),
      at: r.at,
      here: d.network === here,
      active: d.until > now && row?.window_start === d.until - (d.what === 'device' ? DEVICE_BLOCK_MS : 3_600_000) && row.count >= d.tries,
    };
  });
}

/** What a `join.blocked` entry says. */
export interface Block {
  what: 'codes' | 'recovery' | 'device';
  /** Null when the whole server reached its limit. */
  network: string | null;
  tries: number;
  until: number;
  /** A device's block only (guessers.ts). */
  key?: string;
  device?: string | null;
  label?: string;
  platform?: string | null;
}

/** The name of the person signed in on a device, or null. */
export function personOfDevice(a: OrgActor, device: string | null | undefined): string | null {
  const d = device ? a.env.sql.one<DeviceRow>(Q.deviceGet, device) : undefined;
  return (d && a.env.sql.one<PersonRow>(Q.personGet, d.person_id)?.name) || null;
}

/** The codes that let a person straight in with no one approving; an empty name is the staff code's. */
export const openCodes = (a: OrgActor): { scope: string; name: string }[] =>
  a.env.sql
    .all<{ scope: string; space: string | null; notebook: string | null }>(Q.codesOpen, a.env.clock.now(), a.setting<boolean>('join.staffApproval') ? 0 : 1)
    .map((c) => ({ scope: c.scope, name: c.space ?? c.notebook ?? '' }));
