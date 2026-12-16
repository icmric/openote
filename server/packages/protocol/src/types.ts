export interface ValidationError {
  instancePath: string;
  message?: string;
}
export interface CompiledValidator {
  (value: unknown): boolean;
  errors?: ValidationError[] | null;
}
