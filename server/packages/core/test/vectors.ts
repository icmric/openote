import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../../../docs/specs/vectors/15');
// eslint-disable-next-line @typescript-eslint/no-explicit-any
export const vectors = (name: string): any => JSON.parse(fs.readFileSync(path.join(dir, name), 'utf8'));
