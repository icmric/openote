// Step 5 of the v0.17 storage plan: blob bytes are always materialised, and
// coverage is PROVED.
//
// **The hole this closes, measured on the owner's real notebooks.** Blob bytes
// used to be written into `.onotebook/blobs/` only when the notebook "looked
// shared" (`AppState.notebookIsShared`). On the owner's post-Phase-1 import of
// his Honours notebook that left **378 of the 488 blobs its log names with no
// bytes on disk — every one of them an `image/png`, 26,325,596 B**, so a
// rebuild from the log produced a structurally perfect notebook (same=329
// differing=0) with 271 of 271 image blocks broken across 44 pages. Nothing
// said so, because a page references a picture by hash: a page whose bytes are
// gone is byte-identical to the same page with its bytes intact.
//
// **Why a count is not a proof, which is what these tests are really about.**
// `SyncRecorder.missingBlobs()` asks `File.existsSync`, and
// `OpLogStore.writeBlob` skips any hash that already has a file. So a blob that
// a full disk truncated, or that a cloud client copied in half, is reported
// COMPLETE by every check Openote had and is never repaired by re-running
// anything. Step 7 deletes the container's copy on the strength of that answer.
// Hence `proveBlobs`, and hence the negative control below: the proof has to go
// red for a file that is *present with the wrong bytes*, not only for one that
// is absent.

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/state/app_state.dart';
import 'package:openote/store/notebook_writer.dart' show sha256Hex;
import 'package:openote/store/repository.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/sync/sync_recorder.dart';

import 'support/sqlite.dart';
import 'support/wait.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  Future<(Repository, AppState, String)> fixture(String name) async {
    final tmp = Directory.systemTemp.createTempSync(name);
    final repo = await Repository.openAt(tmp);
    late AppState created;
    addTearDown(() async {
      await created.settleBackgroundWork();
      await repo.flushWorkspace();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final nb = await repo.createNotebook('Blobs');
    final app = created = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    return (repo, app, nb.id);
  }

  OpLogStore logOf(Repository repo, String nb) =>
      OpLogStore.forNotebook(repo.notebooks.firstWhere((n) => n.id == nb).file);

  /// A distinct, compressible-looking PNG-ish payload per index. Content, not
  /// shape, is what matters here — every assertion is about bytes.
  Uint8List picture(int i, {int size = 512}) =>
      Uint8List.fromList([for (var b = 0; b < size; b++) (b * 31 + i * 7) & 0xff]);

  group('bytes are materialised whether or not anything syncs', () {
    test('a notebook that syncs nowhere still writes its picture bytes out',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_local_');

      // No mirror, no git remote, no cloud folder: `notebookIsShared` is false,
      // which is the state 378 of the owner's 488 blobs were deferred in.
      expect(app.notebookIsShared(nb), isFalse,
          reason: 'the local-only case is the one Step 5 is about; if this '
              'fixture looked shared the test would prove nothing');

      final bytes = picture(1);
      final hash = app.importBlob(nb, bytes, 'image/png');
      await app.settleBackgroundWork();

      final f = logOf(repo, nb).blobFile(hash)!;
      expect(f.existsSync(), isTrue,
          reason: 'the bytes must be in `blobs/`, not only in the container');
      expect(f.readAsBytesSync(), bytes);
      expect(app.syncMissingBlobs(nb), isEmpty);
      expect(app.saveError, isNull);
    });

    test('a notebook whose bytes are only in the container is healed on open',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_heal_');

      // Honours-4's exact shape, in miniature: pictures in the container that
      // the log has never been told about and that `blobs/` does not hold.
      // Written straight through Repository so no op is recorded either.
      final hashes = [
        for (var i = 0; i < 6; i++)
          repo.putContainerBlobForTest(nb, picture(i), 'image/png')
      ];
      final store = logOf(repo, nb);
      for (final h in hashes) {
        expect(store.hasBlob(h), isFalse);
      }

      // A second session: opening the notebook is what runs the backfill.
      final app2 = AppState(repo)..notebookId = nb;
      addTearDown(app2.settleBackgroundWork);
      await app2.warmRecorder(nb);
      await app2.settleBackgroundWork();

      for (var i = 0; i < hashes.length; i++) {
        expect(store.blobFile(hashes[i])!.readAsBytesSync(), picture(i),
            reason: 'the backfill must copy the real bytes, not merely make a '
                'file of the right name');
      }
      expect(app2.syncMissingBlobs(nb), isEmpty);
      final proof = await app2.proveBlobBytes(nb);
      expect(proof.ok, isTrue, reason: '$proof');
      expect(proof.checked, hashes.length);
    });
  });

  group('the proof re-hashes, so wrong bytes cannot pass as right ones', () {
    test('the Step 5 invariant: every hash the log names re-hashes to its name',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_invariant_');

      final hashes = [
        for (var i = 0; i < 5; i++)
          app.importBlob(nb, picture(i, size: 300 + i), 'image/png')
      ];
      await app.settleBackgroundWork();

      // Stated the way the plan states it, and checked by reading the folder
      // rather than by asking the recorder what it believes.
      final store = logOf(repo, nb);
      for (final h in hashes) {
        final f = store.blobFile(h)!;
        expect(f.existsSync(), isTrue);
        expect(sha256Hex(f.readAsBytesSync()), h);
      }
      expect(app.syncMissingBlobs(nb), isEmpty);
      expect((await app.proveBlobBytes(nb)).ok, isTrue);
    });

    // ── THE NEGATIVE CONTROL ────────────────────────────────────────────
    //
    // Same file name, same file LENGTH, different bytes — the shape a
    // half-finished cloud download or a bad sector leaves. Everything Openote
    // had before this step reports the notebook complete, and Step 7 would then
    // delete the last good copy out of the container.
    test('a blob present with the WRONG bytes fails the proof and is repaired',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_wrongbytes_');

      final good = picture(3, size: 400);
      final hash = app.importBlob(nb, good, 'image/png');
      // The container's copy, put there explicitly. Until v0.17 Step 6 every
      // `importBlob` wrote one as a side effect; now the container takes no
      // blob bytes at all, so the second copy this repair reads from has to be
      // built on purpose. A blob with NO second copy is a different outcome —
      // `damaged`, not `repaired` — and `blob_read_through_test.dart` proves
      // that one.
      repo.putContainerBlobForTest(nb, good, 'image/png');
      await app.settleBackgroundWork();

      final f = logOf(repo, nb).blobFile(hash)!;
      final wrong = Uint8List.fromList([for (final b in good) b ^ 0xff]);
      expect(wrong.length, good.length, reason: 'same length on purpose');
      f.writeAsBytesSync(wrong, flush: true);

      // The old checks are blind to this, and that is the point of the step.
      expect(app.syncMissingBlobs(nb), isEmpty,
          reason: 'an existsSync — and equally a file count, or a length '
              'comparison — passes against a corrupt blob. Only re-hashing '
              'can tell the difference');

      final proof = await app.proveBlobBytes(nb);
      expect(proof.checked, 1, reason: 'the bytes were actually read');
      expect(proof.missing, isEmpty, reason: 'the file was never absent');
      expect(proof.repaired, {hash},
          reason: 'wrong bytes must be caught and put right from the '
              'container, which is still authoritative at Step 5');
      expect(proof.damaged, isEmpty);
      expect(proof.ok, isTrue);
      expect(f.readAsBytesSync(), good,
          reason: 'repaired means byte-identical, not merely present');
    });

    // ── A SECOND NEGATIVE CONTROL: no file at all, not merely a corrupt one ──
    //
    // Reported in the field: a notebook's Advanced diagnostics named one
    // blob "missing" — checked, but with the container never asked — after
    // the notebook had already been open (and its own on-open backfill
    // already run) for a while. An antivirus quarantine, a cloud client
    // evicting a file it thinks it can re-fetch, a person tidying the folder
    // by hand: any of them deletes a file from `blobs/` well after the
    // notebook's own backfill already finished, and nothing re-ran it for
    // just that one hash — `missingBlobs()` used to trust that backfill had
    // already tried and skip straight to reporting a hole a fresh copy
    // would have closed for free.
    test('a blob missing from blobs/ but present in the container is '
        'repaired, not just reported', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_missingfile_');

      final good = picture(4, size: 400);
      final hash = app.importBlob(nb, good, 'image/png');
      repo.putContainerBlobForTest(nb, good, 'image/png');
      await app.settleBackgroundWork();

      final f = logOf(repo, nb).blobFile(hash)!;
      expect(f.existsSync(), isTrue);
      f.deleteSync();

      final proof = await app.proveBlobBytes(nb);
      expect(proof.missing, isEmpty,
          reason: 'the container could still supply it — a hole a fresh '
              'copy closes for free must not be reported as one, and must '
              'not wait for the notebook to be closed and reopened');
      expect(proof.repaired, {hash},
          reason: 'the SAME repair a corrupted file gets, for a file that '
              'is simply not there at all');
      expect(proof.damaged, isEmpty);
      expect(proof.ok, isTrue);
      expect(f.existsSync(), isTrue);
      expect(f.readAsBytesSync(), good,
          reason: 'repaired means the file exists again with the right '
              'bytes, not just a clean report');
      expect(app.saveError, isNull,
          reason: 'a fully repaired notebook must not still show a save '
              'problem — the whole point of self-healing is that the user '
              'never sees this one');
    });

    test('wrong bytes that cannot be repaired are reported, not left looking ok',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_damaged_');

      // A blob the LOG names but the container never held — the state a
      // notebook is in after Step 6 stops writing the table, and the state a
      // joined notebook whose peer never sent the bytes is in today. Recorded
      // through the recorder directly so nothing puts a row in `blobs`.
      final r = (await app.warmRecorder(nb))!;
      final bytes = picture(9, size: 256);
      final hash = sha256Hex(bytes);
      r.blob(hash, 'image/png', bytes.length, bytes);
      final f = logOf(repo, nb).blobFile(hash)!;
      expect(f.existsSync(), isTrue);
      f.writeAsBytesSync(Uint8List(bytes.length), flush: true);

      final proof = await app.proveBlobBytes(nb);
      expect(proof.damaged, {hash});
      expect(proof.repaired, isEmpty);
      expect(proof.ok, isFalse,
          reason: 'this is the answer Step 7 must refuse to proceed through');
      expect(proof.holes, 1);
    });

    test('a blob a cloud client RENAMED is found and put back', () async {
      // The real one, from a real notebook on Google Drive. A blob is named
      // by its hash and nothing else; Drive decided an extensionless file
      // needed an extension, renamed an 861 KB PDF to `<hash>.pdf` and left
      // `<hash> (1).pdf` beside it. Openote looked for `<hash>`, found
      // nothing, could not get the bytes from the container either, and told
      // its owner a picture was missing everywhere on the computer — while
      // the bytes sat in the same folder, perfect, one filename away.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_renamed_');

      final r = (await app.warmRecorder(nb))!;
      final bytes = picture(13, size: 192);
      final hash = sha256Hex(bytes);
      r.blob(hash, 'application/pdf', bytes.length, bytes);
      final f = logOf(repo, nb).blobFile(hash)!;
      expect(f.existsSync(), isTrue, reason: 'precondition');
      // Exactly what Drive did: renamed, plus a duplicate.
      f.renameSync('${f.path}.pdf');
      File('${f.path} (1).pdf').writeAsBytesSync(bytes, flush: true);
      expect(f.existsSync(), isFalse, reason: 'the name Openote looks for');

      final proof = await app.proveBlobBytes(nb);
      expect(proof.ok, isTrue,
          reason: 'the bytes were there the whole time');
      expect(proof.missing, isEmpty);
      expect(proof.salvaged, {hash});
      expect(proof.repaired, contains(hash));
      expect(f.existsSync(), isTrue,
          reason: 'and the name it looks for is back');
      expect(sha256Hex(f.readAsBytesSync()), hash);
      // **This assertion is the reverse of what it was**, and deliberately.
      // It used to require the renamed copy be left alone, on the grounds that
      // deleting a file nobody asked us to delete is how a repair becomes the
      // next incident. That reasoning holds only while the copies are few: in
      // a real notebook they were seen to reach `(7)` and `(8)` of identical
      // bytes, because every launch wrote the canonical name back and Drive
      // renamed it again. The owner asked for them to go, and the safety that
      // makes it defensible is in `tidyRenamedCopies`: good bytes must be
      // verified present under a name Openote looks for, by re-hashing, first.
      expect(File('${f.path}.pdf').existsSync(), isFalse,
          reason: 'the copy Drive renamed is redundant once the real file is '
              'back, and these were accumulating without bound');
      expect(File('${f.path} (1).pdf').existsSync(), isFalse,
          reason: 'all of them, not just the one salvaged from');
      expect(proof.tidied, 2);
    });

// Backlog §1.12: the copies a repair left BEFORE the tidy existed. On the
    // owner's notebook, 17 files — `<hash> (1).pdf` to `(8).pdf` — beside
    // canonical files that were already fine, so no later open had anything
    // to repair and the tidy, which only ran after a repair, never looked.
    test('copies left by an earlier repair are cleared once per notebook',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_leftover_');
      final r = (await app.warmRecorder(nb))!;
      final bytes = picture(17, size: 128);
      final hash = sha256Hex(bytes);
      r.blob(hash, 'application/pdf', bytes.length, bytes);
      // Opening the log started the notebook's own proof in the background,
      // and it tidies too: let it finish before the strays are laid down, or
      // it races this test for them (red on macOS, 17 November).
      await app.settleBackgroundWork();
      // A notebook from before the tidy existed has never had its full look.
      repo.setSetting('blobCopiesTidied', <String>[]);
      final f = logOf(repo, nb).blobFile(hash)!;
      final copy = File('${f.path} (3).pdf')..writeAsBytesSync(bytes);
      // A file that only LOOKS like a copy: the right name, other bytes.
      final impostor = File('${f.path} (4).pdf')
        ..writeAsBytesSync(picture(18, size: 128));

      final plain = await r.proveBlobs();
      expect(plain.repaired, isEmpty, reason: 'nothing needed repairing');
      expect(copy.existsSync(), isTrue,
          reason: 'which is why these were never looked for');

      await app.proveBlobsPatiently(nb);
      expect(copy.existsSync(), isFalse,
          reason: 'the one full look clears a verified duplicate');
      expect(impostor.existsSync(), isTrue,
          reason: 'and never a file whose bytes are not the blob');
      expect(f.existsSync(), isTrue);
      expect(sha256Hex(f.readAsBytesSync()), hash);

      // Once: a healthy notebook does not list its folder on every open.
      final again = File('${f.path} (5).pdf')..writeAsBytesSync(bytes);
      await app.proveBlobsPatiently(nb);
      expect(again.existsSync(), isTrue,
          reason: 'the full look is not repeated; a new stray comes with a '
              'repair, which tidies on its own');
    });

    test('the file is written with the .blob suffix, and found without it',
        () async {
      // The suffix is the fix: Drive renames extensionless files, so the
      // canonical name now carries one. Verified by hand on 2026-10-01 —
      // Drive uploads it, identifies the content as an image, and leaves the
      // name alone.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_suffix_');
      final r = (await app.warmRecorder(nb))!;
      final bytes = picture(21, size: 96);
      final hash = sha256Hex(bytes);
      r.blob(hash, 'image/png', bytes.length, bytes);

      final store = logOf(repo, nb);
      expect(store.blobFileCanonical(hash)!.existsSync(), isTrue,
          reason: 'new blobs are written as <hash>.blob');
      expect(store.blobFileLegacy(hash)!.existsSync(), isFalse);
      expect(store.hasBlob(hash), isTrue);
      expect(store.blobHashes(), contains(hash),
          reason: 'the suffix is stripped back off to name the hash');
      expect(store.readBlob(hash), bytes);
      expect((await app.proveBlobBytes(nb)).ok, isTrue);
    });

    test('a blob under the OLD extensionless name is left exactly where it is',
        () async {
      // **No migration.** To a cloud client a rename is a delete plus a
      // create, so renaming every blob in a notebook would re-upload all of
      // it. A bare file Drive has not touched is not a problem, so it is read
      // where it lies and nothing rewrites it.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_legacy_');
      final r = (await app.warmRecorder(nb))!;
      final bytes = picture(22, size: 96);
      final hash = sha256Hex(bytes);
      r.blob(hash, 'image/png', bytes.length, bytes);

      final store = logOf(repo, nb);
      // Put it back under the old spelling, as an existing notebook has it.
      store.blobFileCanonical(hash)!.renameSync(store.blobFileLegacy(hash)!.path);
      expect(store.blobFileCanonical(hash)!.existsSync(), isFalse);

      expect(store.hasBlob(hash), isTrue, reason: 'still found');
      expect(store.readBlob(hash), bytes);
      expect(store.blobHashes(), contains(hash));
      final proof = await app.proveBlobBytes(nb);
      expect(proof.ok, isTrue);
      expect(proof.repaired, isEmpty, reason: 'nothing was wrong with it');
      expect(store.blobFileLegacy(hash)!.existsSync(), isTrue,
          reason: 'and it was NOT rewritten under the new name — that is a '
              're-upload of the whole notebook for no benefit');
      expect(store.blobFileCanonical(hash)!.existsSync(), isFalse);
    });

    test('a stray copy is kept when the real file cannot be verified',
        () async {
      // The safety rule, stated as a test: `blobs/` is in the shared folder,
      // so a deletion replicates to every other device. A copy is only
      // redundant once good bytes are PROVEN present under a name Openote
      // looks for.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_keepcopy_');
      final r = (await app.warmRecorder(nb))!;
      final bytes = picture(23, size: 96);
      final hash = sha256Hex(bytes);
      r.blob(hash, 'application/pdf', bytes.length, bytes);

      final store = logOf(repo, nb);
      final copy = File('${store.blobFileLegacy(hash)!.path}.pdf');
      copy.writeAsBytesSync(picture(99, size: 96), flush: true);
      expect(store.tidyRenamedCopies([hash]), 0,
          reason: 'the copy holds different bytes, so it is not a copy of '
              'this blob at all and nothing here may delete it');
      expect(copy.existsSync(), isTrue);

      // And with the real file gone, there is nothing to verify against.
      store.discardBlob(hash);
      expect(store.tidyRenamedCopies([hash]), 0);
      expect(copy.existsSync(), isTrue);
    });

    test('a renamed file with the WRONG bytes is not believed', () async {
      // The name is a claim; only the bytes are proof. A half-downloaded
      // file, an interrupted write, or anything else that happens to start
      // with the right 64 characters must not be adopted.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_liar_');

      final r = (await app.warmRecorder(nb))!;
      final bytes = picture(17, size: 128);
      final hash = sha256Hex(bytes);
      r.blob(hash, 'image/png', bytes.length, bytes);
      final f = logOf(repo, nb).blobFile(hash)!;
      f.deleteSync();
      File('${f.path}.pdf').writeAsBytesSync(Uint8List(bytes.length));

      final proof = await app.proveBlobBytes(nb);
      expect(proof.missing, {hash},
          reason: 'still missing, because those bytes are not that hash');
      expect(proof.salvaged, isEmpty);
      expect(f.existsSync(), isFalse,
          reason: 'and nothing was written under the real name');
    });

    test('a renamed copy repairs a file holding the wrong bytes too',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_renamed2_');

      final r = (await app.warmRecorder(nb))!;
      final bytes = picture(19, size: 160);
      final hash = sha256Hex(bytes);
      r.blob(hash, 'image/png', bytes.length, bytes);
      final f = logOf(repo, nb).blobFile(hash)!;
      // Present, but its bytes are a lie; the good copy is the renamed one.
      File('${f.path}.png').writeAsBytesSync(bytes, flush: true);
      f.writeAsBytesSync(Uint8List(bytes.length), flush: true);

      final proof = await app.proveBlobBytes(nb);
      expect(proof.ok, isTrue);
      expect(proof.damaged, isEmpty);
      expect(proof.salvaged, {hash});
      expect(sha256Hex(f.readAsBytesSync()), hash);
    });

    test('bytes that are gone entirely are reported too', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_gone_');

      final r = (await app.warmRecorder(nb))!;
      final bytes = picture(11, size: 128);
      final hash = sha256Hex(bytes);
      r.blob(hash, 'image/png', bytes.length, bytes);
      logOf(repo, nb).blobFile(hash)!.deleteSync();

      final proof = await app.proveBlobBytes(nb);
      expect(proof.missing, {hash});
      expect(proof.ok, isFalse);
    });
  });

  group('what the student is told, and how long the app is frozen for', () {
    test('a hole that fixes itself is never mentioned at all', () async {
      // The commonest "hole" of all: a cloud client that has not finished
      // downloading. Telling somebody their pictures are missing while the
      // file is on its way is the scary-for-no-reason case this patience
      // exists for.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_patient_');
      AppState.blobProofPatience = const [
        Duration(milliseconds: 5),
        Duration(milliseconds: 5),
      ];
      addTearDown(() => AppState.blobProofPatience =
          const [Duration(seconds: 3), Duration(seconds: 15)]);

      final r = (await app.warmRecorder(nb))!;
      final bytes = picture(23, size: 96);
      final hash = sha256Hex(bytes);
      r.blob(hash, 'image/png', bytes.length, bytes);
      final f = logOf(repo, nb).blobFile(hash)!;
      f.deleteSync();

      await app.proveBlobsPatiently(nb);
      expect(app.saveError, isNull,
          reason: 'not a word on the first pass — it is usually not a hole');

      // The file turns up, exactly as a finished download would deliver it.
      f.writeAsBytesSync(bytes, flush: true);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(app.saveError, isNull,
          reason: 'and nothing is ever said, because nothing was ever wrong');
    });

    test('a hole that survives the repairs is reported in the end', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_impatient_');
      AppState.blobProofPatience = const [
        Duration(milliseconds: 5),
        Duration(milliseconds: 5),
      ];
      addTearDown(() => AppState.blobProofPatience =
          const [Duration(seconds: 3), Duration(seconds: 15)]);

      final r = (await app.warmRecorder(nb))!;
      final bytes = picture(29, size: 96);
      final hash = sha256Hex(bytes);
      r.blob(hash, 'image/png', bytes.length, bytes);
      logOf(repo, nb).blobFile(hash)!.deleteSync();

      await app.proveBlobsPatiently(nb);
      expect(app.saveError, isNull, reason: 'quiet while it tries again');

      // Bytes that are really gone still have to be reported: silence here
      // is how 378 blobs went missing unnoticed.
      await eventually(() => app.saveError != null,
          what: 'the missing bytes to be reported after the retries');
    });

    test('the sentence is plain words, with the technical half folded away',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_words_');

      final r = (await app.warmRecorder(nb))!;
      final bytes = picture(5, size: 64);
      final hash = sha256Hex(bytes);
      r.blob(hash, 'image/png', bytes.length, bytes);
      logOf(repo, nb).blobFile(hash)!.deleteSync();
      await app.proveBlobBytes(nb);

      final problem = app.saveError;
      expect(problem, isNotNull,
          reason: 'a hole in the second copy has to reach the status bar; '
              'silence here is exactly how 378 blobs went missing unnoticed');
      // Same bar as `save_problem_dialog.dart` and `open_notice_dialog.dart`:
      // a year-10 student reads this sentence.
      for (final jargon in const [
        'blob',
        'hash',
        'SHA',
        'sha256',
        'materialis',
        'backfill',
        'SQLite',
        'container',
        'op log',
        '.onotebook',
        'Exception',
      ]) {
        expect(problem!.message.toLowerCase(), isNot(contains(jargon.toLowerCase())),
            reason: 'the plain sentence must not contain "$jargon"');
        expect(problem.short.toLowerCase(), isNot(contains(jargon.toLowerCase())));
      }
      expect(problem!.message, contains('picture'));
      expect(problem.message, contains('can’t be found on this device'),
          reason: 'it must say plainly that THIS device does not have '
              'good bytes either — a hash reaches here only once the '
              'container has already been tried and failed, so telling the '
              'reader the picture is "still fine on this device" would be '
              'false reassurance over an actually lost picture');
      expect(problem.message, contains('Check the disk isn’t full'),
          reason: 'and what the reader can actually do');
      expect('$problem', problem.message,
          reason: 'interpolating a problem must not leak the technical detail '
              'onto the status bar');
      expect(problem.short.length, lessThan(40),
          reason: 'the status bar chip has room for a few words');
      // The technical half exists, and only behind Advanced.
      expect(problem.details, isNotNull);
      expect(problem.details, contains(nb));
      expect(problem.details, contains(hash));
    });

    test('proving coverage gives the app turns to paint and type in', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (_, app, nb) = await fixture('onote_blob_paced_');

      for (var i = 0; i < 20; i++) {
        app.importBlob(nb, picture(i, size: 4096), 'image/png');
      }
      // **One big one, and it is the whole cell.** Hashing is CPU, so a
      // per-file yield cannot divide a single large file: on the owner's
      // Honours-4 the worst blob is 1.8 MB of binary ink and re-hashing it on
      // the UI isolate is a 164 ms freeze by itself. Twenty small files would
      // pass whether or not the hashing runs off-thread.
      app.importBlob(nb, picture(99, size: 4 * 1024 * 1024), 'image/png');
      await app.settleBackgroundWork();

      // The measurement commits 7851c3d and 75e0380 established: a real timer,
      // and the longest gap between its ticks is the longest the window was
      // frozen for. `Duration.zero` would make this counter unable to move at
      // all on Windows, where a zero timer is posted work due immediately and
      // the Win32 message loop never goes idle.
      var ticks = 0;
      var worstMs = 0;
      var last = DateTime.now();
      final timer = Timer.periodic(const Duration(milliseconds: 1), (_) {
        final now = DateTime.now();
        final gap = now.difference(last).inMilliseconds;
        if (gap > worstMs) worstMs = gap;
        last = now;
        ticks++;
      });
      addTearDown(timer.cancel);

      final proof = await app.proveBlobBytes(nb);
      timer.cancel();

      expect(proof.checked, 21);
      expect(proof.ok, isTrue);

      // **The window gets turns because the hashing is somewhere else**, and
      // that is checked by asking where it ran rather than by counting how
      // often a 1 ms timer managed to fire.
      //
      // This assertion used to be `ticks > 10`. The tick count is a proxy for
      // "this isolate was free", and on a loaded machine the OS starves the
      // timer with the code entirely correct — observed at 6, 7 and 9 ticks
      // on three consecutive runs, against a threshold of 10, with nothing
      // wrong. Lowering the threshold would only move the flake.
      //
      // Note that 21 blobs is ONE batch (`_proveBatch` is 32), so the ticks
      // were never counting batch boundaries: they were counting the UI
      // isolate being idle while `Isolate.run` hashed. That is exactly the
      // property, and it has a name.
      expect(SyncRecorder.debugHashIsolate, isNotNull,
          reason: 'the hashing must have been handed off at all');
      expect(SyncRecorder.debugHashIsolate,
          isNot(Isolate.current.debugName),
          reason: 'the 4 MB blob must not be hashed on the isolate the app '
              'draws on. Inline the hashing and this reports "main"');
      expect(SyncRecorder.debugHashBatches, 1,
          reason: '21 blobs is one batch of 32');

      expect(worstMs, lessThan(150),
          reason: 'worst single block. Hash the 4 MB blob on this isolate '
              'instead and this is ~360 ms — one visibly dropped frame per '
              'large drawing, at every open');
      // ignore: avoid_print
      print('[step5] proveBlobs 21 blobs (one 4 MB): '
          'hashedOn=${SyncRecorder.debugHashIsolate} '
          'batches=${SyncRecorder.debugHashBatches} ticks=$ticks '
          'worstBlockMs=$worstMs');
      // `retry` is still here for `worstMs`, which is wall-clock by nature and
      // is the backstop for the ways to freeze that the isolate's name cannot
      // see — a long synchronous read before the hand-off, say. On an
      // oversubscribed runner the OS can blow that budget with the code
      // entirely correct.
      //
      // **`worstMs` was NOT catching the regression it claims to**, and this
      // comment used to say it did: "the mutation this test exists for —
      // hashing the 4 MB blob ON this isolate — blocks deterministically on
      // every attempt, so a retry cannot launder it." Checked by making that
      // mutation (`Isolate.run` → `Future.sync`, one word): `worstMs` came in
      // under 150 and did not fire at all, because hashing 4 MB inline is
      // simply fast on a 2026 desktop. The 164 ms measurement behind the
      // number is from the owner's Honours-4 notebook's 1.8 MB ink blob on
      // ITS hardware, and a budget calibrated on the slow machine is no
      // guard at all on the fast one.
      //
      // So the test had it wrong in both directions: `ticks` failed on
      // correct code, and `worstMs` passed on broken code. The isolate name
      // is what makes the claim, and it failed on all three attempts.
    }, retry: 2);

    test('materialising a whole notebook of pictures does not freeze the app',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_backfill_paced_');

      // Honours-4's shape: everything in the container, nothing in `blobs/`,
      // so the open has 40 files to write and then 40 to re-hash. On the real
      // notebook that is 378 files and 26.3 MB, all of it on the UI isolate.
      for (var i = 0; i < 40; i++) {
        repo.putContainerBlobForTest(nb, picture(i, size: 4096), 'image/png');
      }
      await app.settleBackgroundWork();

      var ticks = 0;
      var worstMs = 0;
      var last = DateTime.now();
      final timer = Timer.periodic(const Duration(milliseconds: 1), (_) {
        final now = DateTime.now();
        final gap = now.difference(last).inMilliseconds;
        if (gap > worstMs) worstMs = gap;
        last = now;
        ticks++;
      });
      addTearDown(timer.cancel);

      final app2 = AppState(repo)..notebookId = nb;
      addTearDown(app2.settleBackgroundWork);
      await app2.warmRecorder(nb);
      await app2.settleBackgroundWork();
      timer.cancel();

      expect(app2.syncMissingBlobs(nb), isEmpty);

      // One hand-back per blob copied, counted where it happens. This was
      // `ticks > 20` — the same wall-clock proxy as the test above, and the
      // same latent flake, though it has far more headroom (40 real 1 ms
      // delays rather than one `Isolate.run`) and was never observed
      // failing. The pacing is a property of the loop, so the loop counts it.
      expect(SyncRecorder.debugBackfillYields, 40,
          reason: 'the backfill fsyncs once per blob; unpaced, a real '
              'notebook is hundreds of them in one turn of the event loop');
      // ignore: avoid_print
      print('[step5] backfill+prove 40 blobs: '
          'yields=${SyncRecorder.debugBackfillYields} ticks=$ticks '
          'worstBlockMs=$worstMs');
      // **`worstMs` is measured and no longer asserted, and `retry` went with
      // it.** It read `lessThan(500)` and failed all three attempts in a full
      // suite — 1,248 ms against 81 ms for the same code run alone, which is
      // the wall-clock proxy this file already describes twice: the budget
      // measures spare CPU on the runner, not the app.
      //
      // The sibling test above records the other half of the same lesson,
      // checked by making its regression: `worstMs` PASSED on broken code
      // there. Here the yield count is what makes the claim, and the unpaced
      // mutation takes it from 40 to 0 on every attempt — so a retry had
      // nothing left to launder and would only have hidden an intermittent
      // in the assertion that does work. The number is still printed, because
      // it is useful to read and useless to assert.
    });
  });

  group('the folder Openote writes is the folder it checks', () {
    test('an unreadable blob is not counted as matching', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_unreadable_');

      final hash = app.importBlob(nb, picture(2), 'image/png');
      await app.settleBackgroundWork();
      final store = logOf(repo, nb);
      expect(store.blobBytesMatch(hash), isTrue);

      // A directory where the file belongs: `existsSync()` on a File is false
      // for a directory, so this is the "absent" answer, never "matched".
      store.blobFile(hash)!.deleteSync();
      Directory(p.join(store.blobsDir.path, hash)).createSync();
      expect(store.blobBytesMatch(hash), isFalse,
          reason: '"I could not check" must never read as "it matched"');
    });
  });

  group('the proof is background work, and background work must not throw', () {
    test('a notebook that leaves mid-proof is moot, not a crash', () async {
      // The backfill-then-prove chain `_startBlobBackfill` builds is awaited
      // by NOBODY unless a mirror happens to be waiting on it, and its proof
      // half used to have no handler: an error there was an unhandled async
      // error. Under `flutter test` that fails whichever test is running when
      // it lands — the Windows CI runner is slow enough that the chain lost
      // its race against test teardown on most pushes, turning six unrelated
      // tests red with "no notebook file at …" AFTER they had completed. In
      // the app the same throw is a crash report for background work against
      // a notebook the user had already deleted or moved.
      //
      // This is that race made DETERMINISTIC. The proof's repair read happens
      // strictly after its first `_hashFiles` batch, which is an isolate
      // round-trip away — so everything below the warm runs first, and the
      // container is reliably gone by the time the proof reaches for it.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb) = await fixture('onote_blob_gone_');
      final hash = app.importBlob(nb, picture(7), 'image/png');
      await app.settleBackgroundWork(); // blobs/ holds it; the log knows it

      // Wrong bytes under the right name: the proof MUST reach for the
      // container to repair. (Absent would be `missing`, which never reads.)
      final store = logOf(repo, nb);
      store.blobFile(hash)!.writeAsBytesSync(picture(8), flush: true);

      // A fresh session starts the chain. Its backfill half copies nothing —
      // the file exists — so the container is not touched until the proof.
      final app2 = AppState(repo)..notebookId = nb;
      addTearDown(app2.settleBackgroundWork);
      await app2.warmRecorder(nb);

      // The notebook leaves before the proof's read: handle closed, container
      // gone — a purge, a move in Explorer, or a teardown, mid-chain.
      final file = repo.notebooks.firstWhere((n) => n.id == nb).file;
      repo.closeNotebook(nb);
      File(file).deleteSync();

      // MUTATION: remove the try/catch around the proof stage in
      // `_startBlobBackfill` and the chain's NotebookFileMissing lands in
      // this test's zone as an unhandled error — red exactly as CI was.
      await app2.settleBackgroundWork();
      expect(app2.saveError, isNull,
          reason: 'a notebook that left mid-proof is moot: no report, and '
              'certainly no throw into the void');
    });
  });
}
