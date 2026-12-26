// The protocol's schemas as compiled validators (spec 15 §12, §17).
import * as V from './validators.generated.js';
import type { CompiledValidator } from './types.js';
export type { CompiledValidator, ValidationError } from './types.js';

export type SchemaFile = 'common' | 'http' | 'live' | 'management' | 'archive';

const table = V as unknown as Record<string, CompiledValidator>;

/** Returns [] when `value` matches `schema#/$defs/def`, otherwise short messages for logs. */
export function validate(schema: SchemaFile, def: string, value: unknown): string[] {
  const fn = table[`${schema}_${def}`];
  if (!fn) throw new Error(`no schema ${schema}#${def}`);
  if (fn(value)) return [];
  return (fn.errors ?? []).map((e) => `${e.instancePath || '/'} ${e.message ?? 'invalid'}`);
}

/** Whether a value fits a definition in the schemas. */
export function isValid(schema: SchemaFile, def: string, value: unknown): boolean {
  return validate(schema, def, value).length === 0;
}
