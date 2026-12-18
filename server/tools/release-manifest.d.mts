/** The server's part of a release: update-server.json and the two build files. */
export const MIN_SERVER: string;
export const FILES: { manifest: string; cloudflare: string; docker: string };
export function serverVersion(): string;
export function manifest(): Record<string, unknown>;
export function write(out: string): Record<string, unknown>;
