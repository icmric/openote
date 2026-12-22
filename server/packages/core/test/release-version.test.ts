// The same server version must never mean different code (an update check compares only the number,
// so changed code under an old number never reaches a server). tools/fingerprint.mjs keeps a
// fingerprint of each released version; release-manifest.mjs also refuses an unrecorded one.
import { describe, expect, it } from 'vitest';
// @ts-expect-error a plain script, no types
import { currentVersion, fingerprint, recorded } from '../../../tools/fingerprint.mjs';
import { SERVER_VERSION, compareVersions } from '../src/index.js';

describe('server version', () => {
  it('is the number the release tool reads', () => {
    expect(currentVersion()).toBe(SERVER_VERSION);
  });

  it('a version that was released has the code it was released with', () => {
    const kept = (recorded() as Record<string, string>)[SERVER_VERSION];
    if (kept !== undefined) {
      expect(fingerprint(), `The server code changed but is still ${SERVER_VERSION}, which was released. Give it a new version in packages/core/src/version.ts.`).toBe(kept);
    }
  });

  it('is newer than every version released before it', () => {
    for (const v of Object.keys(recorded() as Record<string, string>)) {
      if (v !== SERVER_VERSION) expect(compareVersions(SERVER_VERSION, v), `${SERVER_VERSION} must be newer than the released ${v}`).toBe(1);
    }
  });
});
