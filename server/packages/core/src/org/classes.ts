// Class features are parked for launch (Eric, 27 Dec 2026). They are one switch, `env.classes`, off unless the host turns it
// on (`OPENOTE_CLASS_FEATURES`). Off, the server refuses to make a class team and the routes below answer "not found",
// as if they did not exist. Nothing already stored is touched, deleted or hidden: class teams, their notebooks and every
// hand-out row stay exactly as they were and open as before. The way back is to turn the switch on.
//
// What the switch covers: `POST /spaces` with layout `class`, hand-outs (list, create, update, withdraw, copy, return),
// sending a page for review, and a member's feedback notebook (`/spaces/:id/feedback/:person`).
import { fail } from '../http/errors.js';
import type { OrgActor } from './actor.js';

export const classesOn = (a: OrgActor): boolean => a.env.classes === true;

/** Refuses with "not found" when class features are off, so the route reads as absent. */
export function classesOr404(a: OrgActor): void {
  if (!classesOn(a)) fail('not_found');
}
