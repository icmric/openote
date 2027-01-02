// Passkeys use the host's own cryptography, so they are checked inside workerd as well (docs/server/31).
import { expect, it } from 'vitest';
import { SoftPasskey } from '../../testkit/src/passkey.js';
import { fromB64url } from '../../core/src/auth/bytes.js';
import { readCreated, verifyAssertion } from '../../core/src/auth/passkey.js';

for (const kind of ['es256', 'rs256'] as const)
  it(`saves and checks a passkey in workerd (${kind})`, async () => {
    const origin = 'https://notes.example.workers.dev';
    const k = await SoftPasskey.make(origin, kind);
    const made = await readCreated(origin, 'AAAA', await k.create('AAAA'));
    expect(made?.id).toBe(k.id);
    for (let i = 0; i < 20; i++) expect(await verifyAssertion(origin, 'BBBB', made!, await k.get('BBBB'))).toBe(0);
    const wrong = await k.get('BBBB');
    const sig = fromB64url(wrong.signature)!;
    expect(await verifyAssertion(origin, 'CCCC', made!, wrong)).toBeNull();
    expect(await verifyAssertion(origin, 'BBBB', made!, { ...(await k.get('BBBB')), signature: wrong.signature.slice(0, -4) + 'AAAA' })).toBeNull();
    expect(sig.length).toBeGreaterThan(60);
  });
