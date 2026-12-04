# 08. Questions for the owner

Asked and answered 4 December 2026.

**Answers (Eric, 4 Dec):**
1. A heading with several notebooks under it. **The sidebar for a class gets its own design round before
   it is built**, since a class holds several notebooks and must be easy to manage.
2. Yes, private notebooks sync with their history, **within limits the school sets**
   (`storage.limit.personal`), and an admin can **switch personal notebooks off entirely**
   (`personal.allowed`).
3. **Everyone can use 2 devices at once** for now (`devices.max`), to grow when phones are supported.
4. **Erasing offers both:** *Everything* (the usual case) or *Name only*, which may be enough for some
   requests (07 B6, 02 §6.2).

The questions as asked:

1. **How should a class show in the sidebar?**
   - *A heading with a few notebooks under it* (Class material, My work, Shared, groups). Uses what
     the sidebar already does. **Recommended.**
   - *One notebook that combines them*. Looks neater, but the app reads "the current notebook" in about
     620 places, so it is a large app change.
   Changes: 01 §4, 06 §6, 07 A6.

2. **Can a person sync their own private notebooks through the server, just for themselves?**
   - *Yes, with their full history*, so a school can replace Google Drive for students' own notes.
     **Recommended.**
   - *No, only notebooks shared with others go on the server.*
   Changes: 03 §6 (import), 02 `personal` kind, README change 5.

3. **How many devices can each person use in the first version?**
   - *Everyone can add a second device* with a one-time code from a device already signed in, no new
     approval. **Recommended**: teachers often have a laptop and a desktop.
   - *Students one device, teachers several.*
   - *One device each*, as the plan says now.
   Changes: 02 §3.2, 03 §13 (`/me/devices`), 07 Settings ▸ Connections.

4. **When a person is erased, does their writing in shared pages go too?**
   - *Yes, all of it.* What privacy law asks; boxes only they made go, with anything others wrote
     inside them. **Recommended.**
   - *No, keep it and remove only their name.* Nobody else loses anything, but it may not meet an
     erasure request.
   Changes: 02 §6.2, 06 §4, 07 B6.

Still open from the plan, not for now: agreement with benschi11 (plan §13.1), and the measurements
before building (plan §3, "To review before building").
