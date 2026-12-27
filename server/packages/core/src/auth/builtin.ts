// The accounts Openote is registered with once for everybody (docs/server/ sign-in with existing accounts).
// These are public client ids, not secrets: the person signs in on their own device with PKCE, and the
// server checks the signed token it is given. An empty id means Openote has not registered yet, and that
// provider is simply not offered.
//
// Microsoft: the same registration the app already uses to import from OneNote (app/lib/onenote/graph_auth.dart,
// kGraphClientId): any work or school directory and personal accounts, a public client, loopback redirect.
import type { Provider } from './oidc.js';

export type BuiltInProvider = 'microsoft';

export const BUILT_IN: Record<BuiltInProvider, { clientId: string }> = {
  microsoft: { clientId: 'b63c56e3-9438-4917-9bc1-76ceda9fc23f' },
};

export const isBuiltIn = (p: unknown): p is BuiltInProvider => p === 'microsoft';
export type { Provider };
