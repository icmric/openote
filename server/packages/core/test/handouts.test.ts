// Hand-outs: a lead hands a page of the team's material out; each member's own device reports on its copy.
import nodeCrypto from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { TestServer, type TestDevice } from '@openote/testkit';

const j = async (r: Response) => ({ status: r.status, body: (await r.json()) as Record<string, any> });

async function school() {
  const s = new TestServer();
  const { admin } = await s.setUp();
  const as = async (d: TestDevice, method: string, path: string, body?: unknown) => {
    s.clock.advance(1);
    return j(await d.req(method, path, body));
  };
  const sp = (await as(admin, 'POST', '/api/v1/spaces', { name: 'Physics', color: 'sky', layout: 'class', joinMode: 'open' })).body;
  const code = (await as(admin, 'POST', '/api/v1/org/codes', { scope: 'space', space: sp.id })).body.short as string;
  const person = async (name: string) => {
    const d = await s.device();
    expect((await j(await d.join(code, name))).body.state).toBe('approved');
    expect((await d.signIn()).status).toBe(200);
    return d;
  };
  const material = ((await j(await admin.signIn())).body.notebooks as { id: string; kind: string; space: string }[]).find((n) => n.kind === 'material' && n.space === sp.id)!.id;
  return { s, admin, as, person, space: sp.id as string, material };
}

describe('hand-outs', () => {
  it('a lead hands a page out; people report on their own copies; waiting is not "not started"', async () => {
    const { admin, as, person, space, material } = await school();
    const kim = await person('Kim');
    const sam = await person('Sam');
    const h = (await as(admin, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p1', title: 'Lab 1' })).body;
    expect(h).toMatchObject({ title: 'Lab 1', version: 1, handIn: true, lock: false, audience: null });
    // Nobody has reported: both are waiting.
    const lead = (await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0];
    expect(lead.people.map((p: any) => p.state)).toEqual(['waiting', 'waiting']);
    // A member's device collects, works, hands in; it cannot go back once handed in.
    expect((await as(kim, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].mine).toBeNull();
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'collected', version: 1, page: 'k1' })).status).toBe(200);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'working', version: 1 })).status).toBe(200);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1, snapshot: { b1: 'aa', b2: 'bb' } })).body.locked).toBe(false);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1, snapshot: [1] })).status).toBe(400);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'working', version: 1 })).status).toBe(400);
    // Edits after hand-in show as changed; handing in again clears it.
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'changed', version: 1 })).status).toBe(200);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1 })).status).toBe(200);
    expect((await as(sam, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'changed', version: 1 })).status).toBe(400);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'returned', version: 1 })).status).toBe(400);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'working', version: 9 })).status).toBe(400);
    const states = Object.fromEntries((await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].people.map((p: any) => [p.name, p.state]));
    expect(states).toEqual({ Kim: 'handed_in', Sam: 'waiting' });
    expect((await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].people.find((p: any) => p.name === 'Kim').snapshot).toEqual({ b1: 'aa', b2: 'bb' });
    // The lead returns it; a member cannot return, make or update anything.
    const kimPerson = (await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].people.find((p: any) => p.name === 'Kim').person;
    expect((await as(sam, 'PUT', `/api/v1/handouts/${h.id}/people/${kimPerson}`, { })).status).toBe(403);
    expect((await as(admin, 'PUT', `/api/v1/handouts/${h.id}/people/${kimPerson}`, {})).body.state).toBe('returned');
    expect((await as(admin, 'PUT', `/api/v1/handouts/${h.id}/people/${kimPerson}`, {})).status).toBe(400);
    expect((await as(sam, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p2', title: 'x' })).status).toBe(403);
    expect((await as(sam, 'POST', `/api/v1/handouts/${h.id}/update`)).status).toBe(403);
    expect((await as(sam, 'DELETE', `/api/v1/handouts/${h.id}`)).status).toBe(403);
  });

  it('can be aimed at chosen people, updated, locked on hand-in, and withdrawn', async () => {
    const { admin, as, person, space, material } = await school();
    const kim = await person('Kim');
    const sam = await person('Sam');
    const people = (await as(admin, 'GET', `/api/v1/spaces/${space}/members`)).body.items as { person: string; name: string }[];
    const kimId = people.find((p) => p.name === 'Kim')!.person;
    const h = (await as(admin, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p1', title: 'Quiz', audience: [kimId], lock: true })).body;
    expect(h.lock).toBe(true);
    expect((await as(sam, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items).toEqual([]);
    expect((await as(sam, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'collected', version: 1 })).status).toBe(403);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1 })).body.locked).toBe(true);
    expect((await as(admin, 'POST', `/api/v1/handouts/${h.id}/update`)).body.version).toBe(2);
    expect((await as(kim, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].version).toBe(2);
    // bad input: not material, locking without hand-in, naming a stranger
    expect((await as(admin, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: 'nope', page: 'p', title: 't' })).status).toBe(400);
    expect((await as(admin, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p', title: 't', handIn: false, lock: true })).status).toBe(400);
    expect((await as(admin, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p', title: 't', audience: ['stranger'] })).status).toBe(400);
    expect((await as(admin, 'DELETE', `/api/v1/handouts/${h.id}`)).status).toBe(200);
    expect((await as(kim, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items).toEqual([]);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'working', version: 1 })).status).toBe(404);
  });
});

describe('what a hand-in held', () => {
  const sha = (b: Uint8Array) => nodeCrypto.createHash('sha256').update(b).digest('hex');
  const page = (text: string) => new TextEncoder().encode(JSON.stringify({ blocks: [{ id: 'b1', content: { text } }] }));

  it('the page as handed in is a file the server keeps: one per hand-in, never let go, readable by the lead', async () => {
    const { s, admin, as, person, space, material } = await school();
    const kim = await person('Kim');
    const h = (await as(admin, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p1', title: 'Lab 1' })).body;
    const mine = ((await j(await kim.signIn())).body.notebooks as { id: string; kind: string }[]).find((n) => n.kind === 'part')!.id;
    await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'collected', version: 1, page: 'k1' });
    const first = page('3 Hz');
    const id1 = sha(first);
    // A file that is not stored cannot be what was handed in, and the hand-in does not happen.
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1, submission: { file: id1 } })).status).toBe(400);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1, submission: { file: 'nope' } })).status).toBe(400);
    expect((await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].people[0].state).toBe('collected');
    expect((await kim.putFile(mine, id1, first)).status).toBe(201);
    const done = (await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1, submission: { file: id1 } })).body;
    expect(done).toMatchObject({ state: 'handed_in', submission: 1 });
    // A second hand-in adds the next one; the first stays.
    const second = page('30 Hz');
    expect((await kim.putFile(mine, sha(second), second)).status).toBe(201);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1, submission: { file: sha(second) } })).body.submission).toBe(2);
    const subs = (await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].people[0].submissions;
    expect(subs.map((x: any) => [x.n, x.file, x.notebook])).toEqual([[1, id1, mine], [2, sha(second), mine]]);
    // The member cannot let it go afterwards, however long they wait; the lead can still read it.
    const spare = page('not handed in');
    expect((await kim.putFile(mine, sha(spare), spare)).status).toBe(201);
    s.clock.advance(31 * 86_400_000);
    await s.runAlarms();
    await kim.signIn();
    await admin.signIn();
    const m = s.sqlOf('notebook', mine).one<{ epoch: string; last_pos: number }>('SELECT epoch, last_pos FROM meta')!;
    const gone = await j(await kim.nb('POST', `/api/v1/n/${mine}/files/let-go`, { ids: [id1, sha(spare)], epoch: m.epoch, pos: m.last_pos }));
    // Control: a file nobody handed in is let go. The one handed in is not.
    expect(gone.body.letGo).toEqual([sha(spare)]);
    const got = await admin.getFile(mine, id1);
    expect(got.status).toBe(200);
    expect(sha(new Uint8Array(await got.arrayBuffer()))).toBe(id1);
    // Someone else's file id in someone else's notebook is not accepted.
    const sam = await person('Sam');
    await as(sam, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'collected', version: 1, page: 's1' });
    expect((await as(sam, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1, submission: { file: id1 } })).status).toBe(400);
  });
});

describe('where feedback lives', () => {
  it("each member has a Feedback notebook they read and leads write; the team's Drafts are for leads only", async () => {
    const { admin, as, person, space } = await school();
    const kim = await person('Kim');
    const sam = await person('Sam');
    const made = (await as(admin, 'POST', `/api/v1/spaces/${space}/feedback/${(await personId(as, admin, space, 'Kim'))}`)).body;
    expect(made.feedback).toBeTruthy();
    expect(made.drafts).toBeTruthy();
    // Safe to ask again: the same ones.
    expect((await as(admin, 'POST', `/api/v1/spaces/${space}/feedback/${(await personId(as, admin, space, 'Kim'))}`)).body).toEqual(made);
    const levels = async (d: TestDevice) => Object.fromEntries(((await j(await d.signIn())).body.notebooks as { id: string; level: string; purpose: string | null }[]).filter((n) => n.purpose).map((n) => [n.purpose, n.level]));
    expect(await levels(admin)).toEqual({ feedback: 'manage', drafts: 'manage' });
    expect(await levels(kim)).toEqual({ feedback: 'read' });
    expect(await levels(sam)).toEqual({});
    // Members cannot make them, or ask for someone else's.
    expect((await as(kim, 'POST', `/api/v1/spaces/${space}/feedback/${(await personId(as, admin, space, 'Kim'))}`)).status).toBe(403);
    // Not a member of this team: refused.
    expect((await as(admin, 'POST', `/api/v1/spaces/${space}/feedback/${crypto.randomUUID()}`)).status).toBe(400);
  });
});

async function personId(as: (d: TestDevice, m: string, p: string) => Promise<{ body: any }>, admin: TestDevice, space: string, name: string): Promise<string> {
  const members = (await as(admin, 'GET', `/api/v1/spaces/${space}/members`)).body.items as { name: string; personId?: string; person?: string; id?: string }[];
  const m = members.find((x) => x.name === name)!;
  return (m.personId ?? m.person ?? m.id)!;
}

describe('a page sent to a reviewer', () => {
  it('a member picks a lead of their team; only that lead sees and decides it', async () => {
    const { admin, as, person, space } = await school();
    const kim = await person('Kim');
    const sam = await person('Sam');
    const members = (await as(admin, 'GET', `/api/v1/spaces/${space}/members`)).body.items as { person: string; name: string; spaceRole: string }[];
    const lead = members.find((m) => m.spaceRole === 'lead')!;
    const kimId = members.find((m) => m.name === 'Kim')!.person;
    const samId = members.find((m) => m.name === 'Sam')!.person;
    const send = (d: TestDevice, body: Record<string, unknown>) => as(d, 'POST', `/api/v1/spaces/${space}/reviews`, body);

    // Only a member of the team, naming a lead of it. Not themselves, not another member, not a stranger.
    expect((await send(kim, { page: 'k1', title: 'Plan', reviewer: samId })).status).toBe(400);
    expect((await send(kim, { page: 'k1', title: 'Plan', reviewer: kimId })).status).toBe(400);
    expect((await send(kim, { page: 'k1', title: 'Plan', reviewer: crypto.randomUUID() })).status).toBe(400);
    expect((await send(kim, { page: '', title: 'Plan', reviewer: lead.person })).status).toBe(400);
    expect((await send(kim, { page: 'k1', title: '', reviewer: lead.person })).status).toBe(400);
    expect((await send(admin, { page: 'a1', title: 'Plan', reviewer: lead.person })).status).toBe(403);

    const made = (await send(kim, { page: 'k1', title: 'Plan', reviewer: lead.person })).body;
    expect(made).toMatchObject({ title: 'Plan', handIn: true, reviewer: lead.person, audience: [kimId] });
    // Kim sees it as hers, already collected on her page. Sam sees nothing.
    const mine = (await as(kim, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items;
    expect(mine).toHaveLength(1);
    expect(mine[0].mine).toMatchObject({ state: 'collected', page: 'k1' });
    expect((await as(sam, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items).toEqual([]);
    // The reviewer sees it with only Kim on it.
    const board = (await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items;
    expect(board).toHaveLength(1);
    expect(board[0].people.map((p: any) => p.name)).toEqual(['Kim']);

    // Hand in, then the reviewer decides. Nobody else can.
    expect((await as(kim, 'PUT', `/api/v1/handouts/${made.id}/copy`, { state: 'handed_in', version: 1 })).status).toBe(200);
    expect((await as(sam, 'PUT', `/api/v1/handouts/${made.id}/people/${kimId}`, {})).status).toBe(403);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${made.id}/people/${kimId}`, {})).status).toBe(403);
    expect((await as(admin, 'PUT', `/api/v1/handouts/${made.id}/people/${kimId}`, {})).body.state).toBe('returned');
    // Sam cannot hand it in or take it back; Kim can take her own back.
    expect((await as(sam, 'PUT', `/api/v1/handouts/${made.id}/copy`, { state: 'handed_in', version: 1 })).status).toBe(403);
    expect((await as(sam, 'DELETE', `/api/v1/handouts/${made.id}`)).status).toBe(403);
    expect((await as(kim, 'DELETE', `/api/v1/handouts/${made.id}`)).status).toBe(200);
    expect((await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items).toEqual([]);
  });
});

describe('class features switched off', () => {
  it('refuses new class teams and every hand-out route, and leaves what was already there open', async () => {
    const { s, admin, as, person, space, material } = await school();
    const kim = await person('Kim');
    const members = (await as(admin, 'GET', `/api/v1/spaces/${space}/members`)).body.items as { person: string; name: string }[];
    const kimId = members.find((m) => m.name === 'Kim')!.person;
    const h = (await as(admin, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p1', title: 'Lab 1' })).body;
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'collected', version: 1, page: 'k1' })).status).toBe(200);

    // The host is restarted with the switch off.
    s.setClasses(false);
    const refused = async (method: string, path: string, body?: unknown) => expect((await as(admin, method, path, body)).status, `${method} ${path}`).toBe(404);
    await refused('GET', `/api/v1/spaces/${space}/handouts`);
    await refused('POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p2', title: 'x' });
    await refused('POST', `/api/v1/spaces/${space}/reviews`, { page: 'p', title: 't', reviewer: kimId });
    await refused('POST', `/api/v1/handouts/${h.id}/update`);
    await refused('DELETE', `/api/v1/handouts/${h.id}`);
    await refused('POST', `/api/v1/spaces/${space}/feedback/${kimId}`);
    await refused('PUT', `/api/v1/handouts/${h.id}/people/${kimId}`, {});
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'working', version: 1 })).status).toBe(404);

    // A new class team is refused. An ordinary team is not.
    expect((await as(admin, 'POST', '/api/v1/spaces', { name: 'Chem', color: 'sky', layout: 'class', joinMode: 'open' })).status).toBe(400);
    expect((await as(admin, 'POST', '/api/v1/spaces', { name: 'Project', color: 'sky', layout: 'team', joinMode: 'open' })).status).toBe(201);

    // What was already there still opens: the class team, its people and its notebooks.
    expect((await as(admin, 'GET', `/api/v1/spaces/${space}/members`)).status).toBe(200);
    const nbs = ((await j(await kim.signIn())).body.notebooks as { id: string; kind: string; space: string }[]).filter((n) => n.space === space);
    expect(nbs.map((n) => n.kind).sort()).toEqual(['material', 'part', 'shared']);

    // Switched back on, the hand-out is as it was.
    s.setClasses(true);
    expect((await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].people[0].state).toBe('collected');
  });
});
