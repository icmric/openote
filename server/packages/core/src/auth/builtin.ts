// The accounts Openote is registered with once for everybody (docs/server/ sign-in with existing accounts).
// These are public client ids, not secrets: the person signs in on their own device with PKCE, and the
// server checks the signed token it is given. An empty id means Openote has not registered yet, and that
// provider is simply not offered.
import type { Provider } from './oidc.js';

export type BuiltInProvider = 'microsoft';

export const BUILT_IN: Record<BuiltInProvider, { clientId: string }> = {
  microsoft: { clientId: '' },
};

export const isBuiltIn = (p: unknown): p is BuiltInProvider => p === 'microsoft';
export type { Provider };
