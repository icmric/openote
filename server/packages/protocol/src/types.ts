// The shape of the generated validators (validators.generated.js), which are built from schemas/.
export interface ValidationError {
  instancePath: string;
  message?: string;
}
export interface CompiledValidator {
  (value: unknown): boolean;
  errors?: ValidationError[] | null;
}
