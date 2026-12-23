/** A name somebody else chose, as one short line: nothing that can break the page or pose as an instruction. */
export const oneLine = (s: string | null | undefined): string =>
  (s ?? '').replace(/[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u2028-\u202e\u2066-\u2069]/g, ' ').replace(/\s+/g, ' ').trim().slice(0, 40);
