// Spec 15 §13. Every error answer is {error, message, ...extra}. `message` is for logs only.
export const ERROR_STATUS = {
  bad_request: 400,
  too_large: 413,
  unauthorised: 401,
  bad_signature: 401,
  replayed: 401,
  forbidden: 403,
  device_revoked: 403,
  person_suspended: 403,
  person_pending: 403,
  confirm_required: 403,
  not_found: 404,
  unknown_device: 404,
  seq_conflict: 409,
  code_closed: 409,
  already_member: 409,
  member_id_taken: 409,
  member_id_invalid: 422,
  digest_mismatch: 422,
  upgrade_required: 426,
  rate_limited: 429,
  file_too_large: 413,
  over_limit: 507,
  busy: 503,
  maintenance: 503,
  moved: 308,
  org_moved: 308,
  unknown_message: 400,
} as const;
export type ErrorCode = keyof typeof ERROR_STATUS;

/** Thrown anywhere in a handler; the router turns it into the error answer. */
export class ApiError extends Error {
  constructor(
    readonly code: ErrorCode,
    message: string = code,
    readonly extra: Record<string, unknown> = {},
  ) {
    super(message);
  }
  body(): Record<string, unknown> {
    return { error: this.code, message: this.message, ...this.extra };
  }
  get status(): number {
    return ERROR_STATUS[this.code];
  }
}

export const fail = (code: ErrorCode, message?: string, extra?: Record<string, unknown>): never => {
  throw new ApiError(code, message, extra);
};
