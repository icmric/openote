// Shared set-ups for the core tests.
import { expect } from 'vitest';
import { TestServer, type TestDevice } from '@openote/testkit';

export const j = async (r: Response) => ({ status: r.status, body: (await r.json()) as Record<string, any> });

export interface Class {
  s: TestServer;
  admin: TestDevice;
  teacher: TestDevice;
  space: Record<string, any>;
  student: (name: string, memberId?: string) => Promise<TestDevice>;
}

export async function aClass(): Promise<Class> {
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

export const notebooks = async (d: TestDevice) => (await j(await d.signIn())).body.notebooks as { id: string; title: string; kind: string; level: string; state: string }[];

