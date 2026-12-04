// Step 3: spaces, members, notebooks and access copies (build plan 12 §10; 04 §2, §3, §5; 01 §4).
import { describe, expect, it } from 'vitest';
import { TestServer, type TestDevice } from '@openote/testkit';
import { validate } from '@openote/protocol';

const j = async (r: Response) => ({ status: r.status, body: (await r.json()) as Record<string, any> });

interface Class {
  s: TestServer;
  admin: TestDevice;
  teacher: TestDevice;
  space: Record<string, any>;
  student: (name: string, memberId?: string) => Promise<TestDevice>;
}

async function aClass(): Promise<Class> {
  const s = new TestServer();
  const { admin } = await s.setUp();
  const staff = await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
  const teacher = await s.device();
  const asked = await j(await teacher.join(staff.body.short, 'Ms Patel'));
  await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
  await teacher.signIn();
  const space = await j(await teacher.req('POST', '/api/v1/spaces', { name: 'Year 10 Physics', color: 'teal', layout: 'class' }));
  expect(space.status).toBe(201);
  const student = async (name: string, memberId?: string) => {
    const d = await s.device();
    const r = await j(await d.join(space.body.code.short, name, memberId ? { memberId } : {}));
    expect(r.body.state).toBe('pending');
    s.clock.advance(1);
    expect((await teacher.req('POST', `/api/v1/org/requests/${r.body.request}/approve`, {})).status).toBe(200);
    expect((await d.signIn()).status).toBe(200);
    return d;
  };
  return { s, admin, teacher, space: space.body, student };
}

const notebooks = async (d: TestDevice) => (await j(await d.signIn())).body.notebooks as { id: string; title: string; kind: string; level: string; state: string }[];

describe('making a space (01 §4)', () => {
  it('makes the lead, Class material and Shared, and a join code', async () => {
    const { space, teacher } = await aClass();
    expect(validate('management', 'space', { ...space, code: undefined })).toEqual([]);
    expect(space.code.short).toMatch(/^[A-Z2-9]{4}-[A-Z2-9]{4}$/);
    const nbs = await notebooks(teacher);
    expect(nbs.map((n) => [n.title, n.kind, n.level])).toEqual([
      ['Class material', 'material', 'manage'],
      ['Shared', 'shared', 'manage'],
    ]);
  });

  it('who may make a space follows spaces.whoCreates (default: leads and admins)', async () => {
    const { student, s } = await aClass();
    const st = await student('Sam Lee');
    s.clock.advance(1);
    expect((await j(await st.req('POST', '/api/v1/spaces', { name: 'X', color: 'red', layout: 'class' }))).body.error).toBe('forbidden');
  });
});

describe('a student joins a class (04 §2, §3)', () => {
  it('gets Class material to read, Shared to write, and their own My work; sees nothing of others', async () => {
    const { student, teacher, s } = await aClass();
    const sam = await student('Sam Lee');
    const kim = await student('Kim Ng');
    const samNbs = await notebooks(sam);
    expect(samNbs.map((n) => [n.kind, n.level]).sort()).toEqual([
      ['material', 'read'],
      ['part', 'write'],
      ['shared', 'write'],
    ]);
    const kimPart = (await notebooks(kim)).find((n) => n.kind === 'part')!;
    expect(samNbs.find((n) => n.id === kimPart.id)).toBeUndefined();
    // The teacher manages both students' work.
    const tNbs = await notebooks(teacher);
    expect(tNbs.filter((n) => n.kind === 'part').map((n) => n.level)).toEqual(['manage', 'manage']);
    // And the notebooks' own copies agree (02 §4.2).
    const copy = s.accessCopy(kimPart.id);
    expect(copy.people[kim.person!.id]).toBe('write');
    expect(copy.people[teacher.person!.id]).toBe('manage');
    expect(copy.people[sam.person!.id]).toBeUndefined();
    expect(copy.devices).toContain(kim.id);
    expect(copy.devices).not.toContain(sam.id);
  });

  it('members do not see each other in the member list (school default); leads do', async () => {
    const { student, teacher, s } = await aClass();
    const sam = await student('Sam Lee', '204518');
    await student('Kim Ng');
    s.clock.advance(1);
    const space = (await j(await teacher.req('GET', '/api/v1/spaces'))).body.items[0];
    const forSam = await j(await sam.req('GET', `/api/v1/spaces/${space.id}/members`));
    expect(forSam.body.items.map((m: { name: string }) => m.name).sort()).toEqual(['Ms Patel', 'Sam Lee']);
    expect(forSam.body.items.every((m: { memberId: unknown }) => m.memberId === null)).toBe(true);
    const forTeacher = await j(await teacher.req('GET', `/api/v1/spaces/${space.id}/members`));
    expect(forTeacher.body.items).toHaveLength(3);
    expect(forTeacher.body.items.find((m: { name: string }) => m.name === 'Sam Lee').memberId).toBe('204518');
  });

  it('an open class lets students in at once', async () => {
    const { teacher, space, s } = await aClass();
    await teacher.req('PATCH', `/api/v1/spaces/${space.id}`, { joinMode: 'open' });
    const d = await s.device();
    expect((await j(await d.join(space.code.short, 'Quick'))).body.state).toBe('approved');
    expect((await notebooks(d)).map((n) => n.kind).sort()).toEqual(['material', 'part', 'shared']);
  });

  it('an open class closes when full or past its time', async () => {
    const { teacher, space, s } = await aClass();
    await teacher.req('PATCH', `/api/v1/spaces/${space.id}`, { joinMode: 'open', joinLimit: 1 });
    expect((await j(await (await s.device()).join(space.code.short, 'One'))).body.state).toBe('approved');
    expect((await j(await (await s.device()).join(space.code.short, 'Two'))).body).toMatchObject({ error: 'code_closed', reason: 'full' });
    s.clock.advance(1);
    await teacher.req('PATCH', `/api/v1/spaces/${space.id}`, { joinLimit: null, joinClosesAt: s.clock.now() });
    expect((await j(await (await s.device()).join(space.code.short, 'Three'))).body).toMatchObject({ error: 'code_closed', reason: 'closed' });
  });

  it('a student already in the class asking again with their session is already_member', async () => {
    const { student, space, s } = await aClass();
    const sam = await student('Sam Lee');
    s.clock.advance(1);
    expect((await j(await sam.join(space.code.short, 'Sam Lee'))).body.error).toBe('already_member');
  });
});

describe('access changes are in force before the answer (04 §5)', () => {
  it('revoking a device removes it from every notebook copy at once', async () => {
    const { student, admin, s } = await aClass();
    const sam = await student('Sam Lee');
    const part = (await notebooks(sam)).find((n) => n.kind === 'part')!;
    expect(s.accessCopy(part.id).devices).toContain(sam.id);
    s.clock.advance(1);
    await admin.req('DELETE', `/api/v1/org/people/${sam.person!.id}/devices/${sam.id}`, {});
    expect(s.accessCopy(part.id).devices).not.toContain(sam.id);
  });

  it('suspending removes the person; resuming brings them back', async () => {
    const { student, admin, s } = await aClass();
    const sam = await student('Sam Lee');
    const part = (await notebooks(sam)).find((n) => n.kind === 'part')!;
    s.clock.advance(1);
    await admin.req('POST', `/api/v1/org/people/${sam.person!.id}/suspend`, {});
    expect(s.accessCopy(part.id).people[sam.person!.id]).toBeUndefined();
    s.clock.advance(1);
    await admin.req('POST', `/api/v1/org/people/${sam.person!.id}/resume`, {});
    expect(s.accessCopy(part.id).people[sam.person!.id]).toBe('write');
  });

  it('removing a student: they keep read of their own work, and lose the class', async () => {
    const { student, teacher, space, s } = await aClass();
    const sam = await student('Sam Lee');
    s.clock.advance(1);
    await teacher.req('DELETE', `/api/v1/spaces/${space.id}/members/${sam.person!.id}`, {});
    const nbs = await notebooks(sam);
    expect(nbs.map((n) => [n.kind, n.level])).toEqual([['part', 'read']]);
  });

  it('pausing Shared makes it read-only for students, not the teacher', async () => {
    const { student, teacher, s } = await aClass();
    const sam = await student('Sam Lee');
    const shared = (await notebooks(teacher)).find((n) => n.kind === 'shared')!;
    s.clock.advance(1);
    expect((await teacher.req('PATCH', `/api/v1/notebooks/${shared.id}`, { state: 'paused' })).status).toBe(200);
    expect(s.accessCopy(shared.id).people[sam.person!.id]).toBe('read');
    expect(s.accessCopy(shared.id).people[teacher.person!.id]).toBe('manage');
  });

  it('archiving the class makes everything read-only; deleting removes all access', async () => {
    const { student, teacher, space, s } = await aClass();
    const sam = await student('Sam Lee');
    const part = (await notebooks(sam)).find((n) => n.kind === 'part')!;
    s.clock.advance(1);
    await teacher.req('POST', `/api/v1/spaces/${space.id}/archive`, {});
    expect(Object.values(s.accessCopy(part.id).people)).toEqual(['read', 'read']);
    s.clock.advance(1);
    await teacher.req('POST', `/api/v1/spaces/${space.id}/restore`, {});
    s.clock.advance(1);
    await teacher.req('DELETE', `/api/v1/spaces/${space.id}`, {});
    expect(s.accessCopy(part.id).people).toEqual({});
  });

  it('a copy that could not be sent is sent by the retry, and the notebook keeps its old copy meanwhile', async () => {
    const { student, admin, s } = await aClass();
    const sam = await student('Sam Lee');
    const part = (await notebooks(sam)).find((n) => n.kind === 'part')!;
    const before = s.accessCopy(part.id);
    s.notebooksDown = true;
    s.clock.advance(1);
    await admin.req('POST', `/api/v1/org/people/${sam.person!.id}/suspend`, {});
    s.notebooksDown = false;
    expect(s.accessCopy(part.id)).toEqual(before);
    s.clock.advance(10_000);
    await s.runAlarms();
    expect(s.accessCopy(part.id).people[sam.person!.id]).toBeUndefined();
    expect(s.accessCopy(part.id).version).toBeGreaterThan(before.version);
  });

  it('an older copy never replaces a newer one', async () => {
    const { student, s } = await aClass();
    const sam = await student('Sam Lee');
    const part = (await notebooks(sam)).find((n) => n.kind === 'part')!;
    const v = s.accessCopy(part.id).version;
    const res = await s.call('notebook', part.id, new Request(`https://internal/api/v1/n/${part.id}/_access`, {
      method: 'PUT',
      headers: { 'openote-internal-caller': 'org' },
      body: JSON.stringify({ aclVersion: v - 1, kind: 'part', state: 'active', people: [{ id: 'evil', level: 'manage' }], devices: [] }),
    }));
    expect((await res.json() as { applied: boolean }).applied).toBe(false);
    expect(s.accessCopy(part.id).people.evil).toBeUndefined();
  });

  it('a client cannot reach the internal access route', async () => {
    const { student, s } = await aClass();
    const sam = await student('Sam Lee');
    const part = (await notebooks(sam)).find((n) => n.kind === 'part')!;
    const r = await s.fetch(`/api/v1/n/${part.id}/_access`, { method: 'PUT', headers: { 'Openote-Internal-Caller': 'org' }, body: JSON.stringify({ aclVersion: 999, kind: 'part', state: 'active', people: [{ id: 'evil', level: 'manage' }], devices: [] }) });
    expect(r.status).toBe(403);
    expect(s.accessCopy(part.id).people.evil).toBeUndefined();
  });
});

describe('grants and the fixed rules of each kind (04 §3)', () => {
  it('a student’s own work: nobody else may be added, whatever a manager asks', async () => {
    const { student, teacher, s } = await aClass();
    const sam = await student('Sam Lee');
    const kim = await student('Kim Ng');
    const part = (await notebooks(sam)).find((n) => n.kind === 'part')!;
    s.clock.advance(1);
    const grants = (await j(await teacher.req('GET', `/api/v1/notebooks/${part.id}/grants`))).body.grants;
    s.clock.advance(1);
    const r = await j(await teacher.req('PUT', `/api/v1/notebooks/${part.id}/grants`, { grants: [...grants, { subject: `person:${kim.person!.id}`, level: 'read' }] }));
    expect(r.body.error).toBe('forbidden');
    // Students cannot see the grants of their own work (they do not manage it).
    expect((await j(await sam.req('GET', `/api/v1/notebooks/${part.id}/grants`))).body.error).toBe('forbidden');
  });

  it('Class material: members get read at most', async () => {
    const { teacher, space, s } = await aClass();
    const material = (await notebooks(teacher)).find((n) => n.kind === 'material')!;
    s.clock.advance(1);
    const r = await j(await teacher.req('PUT', `/api/v1/notebooks/${material.id}/grants`, { grants: [{ subject: `space:${space.id}:lead`, level: 'manage' }, { subject: `space:${space.id}:member`, level: 'write' }] }));
    expect(r.body.error).toBe('forbidden');
  });

  it('personal notebooks: the owner manages; can be switched off by the admin', async () => {
    const { student, s, admin } = await aClass();
    const sam = await student('Sam Lee');
    s.clock.advance(1);
    const id = crypto.randomUUID();
    const made = await j(await sam.req('POST', '/api/v1/notebooks', { id, title: 'My notes', kind: 'personal' }));
    expect(made.status).toBe(201);
    expect(s.accessCopy(id).people[sam.person!.id]).toBe('manage');
    // The admin does not see it.
    expect((await notebooks(admin)).find((n) => n.id === id)).toBeUndefined();
    // Members may not share by default (school).
    s.clock.advance(1);
    const share = await j(await sam.req('PUT', `/api/v1/notebooks/${id}/grants`, { grants: [{ subject: `person:${sam.person!.id}`, level: 'manage' }, { subject: `person:${admin.person!.id}`, level: 'read' }] }));
    expect(share.body.error).toBe('forbidden');
  });

  it('an admin sees a space’s settings and members but not its pages (04 §2)', async () => {
    const { admin, space, student } = await aClass();
    await student('Sam Lee');
    expect((await j(await admin.req('GET', `/api/v1/spaces/${space.id}`))).status).toBe(200);
    expect((await j(await admin.req('GET', `/api/v1/spaces/${space.id}/members`))).body.items).toHaveLength(2);
    expect(await notebooks(admin)).toEqual([]);
  });

  it('the last lead cannot leave or be demoted; hand-over needs the class name', async () => {
    const { teacher, space, admin, s } = await aClass();
    s.clock.advance(1);
    expect((await j(await teacher.req('DELETE', `/api/v1/spaces/${space.id}/members/${teacher.person!.id}`, {}))).body.error).toBe('forbidden');
    const staff = await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
    const t2 = await s.device();
    const asked = await j(await t2.join(staff.body.short, 'Mr Jones'));
    s.clock.advance(1);
    await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
    await t2.signIn();
    s.clock.advance(1);
    expect((await j(await teacher.req('POST', `/api/v1/spaces/${space.id}/handover`, { to: t2.person!.id, confirm: 'wrong' }))).body.error).toBe('confirm_required');
    s.clock.advance(1);
    expect((await teacher.req('POST', `/api/v1/spaces/${space.id}/handover`, { to: t2.person!.id, confirm: 'Year 10 Physics' })).status).toBe(200);
    expect((await notebooks(t2)).map((n) => n.level)).toEqual(['manage', 'manage']);
    expect(await notebooks(teacher)).toEqual([]);
  });
});
