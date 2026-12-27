# Class features: parked for launch

**Decision (Eric, 27 December 2026):** the class notebook is not helpful enough on its own and still needs testing and improving, so it is parked for launch. Everything is behind one switch that is **off in releases**. Nothing was deleted.

## What is parked

- The **Class** notebook layout (the starter sections in New notebook and in New team).
- **Class teams**: a new team can no longer be made with the class layout. On a school server every new team is now a plain team.
- **Hand-outs, hand-in, marking, feedback, notes, suggestions and decisions**, including the Marking and Feedback side panels, the marks beside a question, "Worth" on a box, the hand-in chip and tags, and the "your marks are back" message.
- **Send for review** (on its own branch only; not in v1.0.4).
- **Class import**: the OneNote class notebook offer ("send to a team") after an import, and the sidebar item that does the same.
- The teacher's **student strip** (previous and next student).

## What stays

- Ordinary sharing, plain project teams (`team` and `team-private`), their Shared notebooks, roles and codes.
- A OneNote class notebook still imports. It comes in as an ordinary notebook.
- **Existing data opens as before.** A class team that already exists on a server keeps its members, its Class material, My work and Shared notebooks, and its hand-out rows. They are neither hidden nor changed. On a device, pages with a worth, feedback notebooks and held student work stay as they are and open as ordinary pages and notebooks. The People fold under a class heading still lists a teacher's students' notebooks so they can still be read.
- Joining an existing class team still gives the person their My work notebook, as before.

## The switch

| Where | How to turn it on |
|---|---|
| App | `Features.classes` in `app/lib/features.dart`. Build or run with `--dart-define=OPENOTE_CLASS_FEATURES=true`. Tests turn it on in `app/test/flutter_test_config.dart`. |
| Node and Docker server | environment variable `OPENOTE_CLASS_FEATURES=1` |
| Cloudflare server | Worker variable `OPENOTE_CLASS_FEATURES` set to `1` |
| Server tests | `TestServer` has it on; `s.setClasses(false)` turns it off for a test |

Both switches have to be on for a class to work end to end. The e2e scripts (`server/tools/live-server-tests.sh`, `app/tool/android_server_tests.sh`, `app/test/support/e2e_cut_server.sh`) start their server with it on.

## Every place a class feature can be reached

**Server (`server/packages/core`)**
- `POST /api/v1/spaces` with `layout: class`: refused with a 400 when off (`org/spaces.ts`).
- `GET` and `POST /api/v1/spaces/:id/handouts`, `POST /api/v1/spaces/:id/reviews`, `POST /api/v1/handouts/:id/update`, `DELETE /api/v1/handouts/:id`, `PUT /api/v1/handouts/:id/copy`, `PUT /api/v1/handouts/:id/people/:person` and `POST /api/v1/spaces/:id/feedback/:person`: answer 404 when off, as if absent (`org/classes.ts`, called first in `org/handouts.ts` and `org/feedback.ts`).
- Not gated on purpose: members, notebooks and sign-in for an existing class team; the setting `permissions.lead.editMemberPages` (it only caps a lead's level on a member's notebook); the `handout` tables and `notebook.purpose` column.
- Hosts: `host-node` (`OPENOTE_CLASS_FEATURES`), `host-cloudflare` (Worker variable), `testkit` (`classes`).

**App (`app/lib`)**
- `ui/new_notebook_dialog.dart`: the Class layout.
- `ui/server_team_page.dart`: the layout sent when making a team, and the Hand-outs board on a team page.
- `ui/sidebar.dart`: the page menu items Hand out, Hand in and Send for review.
- `ui/context_menus.dart`: Worth and Remove worth on a box.
- `state/app_state/handouts.dart`: `collectHandouts` (nothing is collected) and `handoutOfPage`.
- `state/app_state/feedback.dart`: `feedbackSourceFor` (no feedback is shown), `openMarking`, `pullFeedbackNotebooks`, `showFeedbackPanel`.
- `ui/app_shell.dart`: the Marking and Feedback panels.
- `state/app_state/class_split.dart` and `ui/onenote_cloud_dialog.dart`: class notebook detection after an import. `ui/student_strip.dart`: the strip.
- **No class feature** in the MCP tools (`api/mcp_*.dart`), the web viewer, the website guides or the hosts' own screens. I searched for hand-outs, marking, feedback, worth, material and class in each.

## Which way it went

- **"Class team" versus "team".** The sidebar groups every server team under a heading with the same code. I did not touch that, because it is also how plain teams show. Only the things that are specific to a class are off.
- **The People fold and the student strip.** The fold stays so a teacher can still reach a student's notebook in an existing class. The strip (next and previous student) is a marking aid, so it is off.
- **School servers.** A school server used to make every new team a class. Now it makes a plain team.
- **Joining an existing class team** still makes the member's My work notebook, so that a person who joins one is not left without a notebook.

## Current state of the parked work

Built and merged into v1.0.4 before it was parked: layouts and class import (Eric's "held work" and "send to team"), hand-outs with hand-in snapshots, marking with per-question marks, the Feedback panel and list, notes and suggestions with "Use this", Changes needed, delivery that survives a lost connection, the edited-after-hand-in view, and the migration set 24 and 26. Their pictures are in `/mnt/project-files/team-work/feedback/`.

Built but not merged: **Send for review** (`docs/planning/send-for-review.md`), one reviewer working, several designed.

## What is left before it can come back

1. A real test with a class of real people on a real server, with the switch on both sides.
2. Eric's answers in `send-for-review.md` (everyone or any one must approve; whether reviewers see each other's notes), and building several reviewers.
3. The Class layout's starter sections and the class import need Eric's review of the wording.
4. Decide whether the floating "add note" button on a selection is needed, and whether the panel and the page should both hold the marking buttons.
5. A hand-test of a handed-in page being edited after hand-in on two devices.
6. Then remove the switch, or leave it as a setting an organisation can turn on.
