/// **Keeping a notebook in step with a folder that is not an ordinary folder**
/// (Google Drive, reached through Android's folder picker).
///
/// The notebook's sync files are kept in an ordinary local directory, exactly as
/// for a notebook with a local sync folder, so every part of the app that reads
/// them is untouched. This class only moves files between that directory and the
/// chosen folder:
///
///  * **Pull** copies the other devices' logs (`ops/*.oplog`) and the manifest
///    down. The logs are the notebook's whole text and outline and are small;
///    the pictures are not, so they are **not** pulled with them.
///  * **Pictures arrive on demand.** [want] is asked for a picture the page
///    needs and fetches it in the background; the app is told when it lands
///    (`AppState._bytesMayHaveArrived`), and the picture, which showed a
///    placeholder, redraws. Each is checked against its hash before it is kept.
///
/// **Push** sends this device's own changes the other way, and is the only
/// thing here that writes to the chosen folder. Its rules are the sync design's
/// own, held tightly:
///
///  * It writes exactly three kinds of file: this device's own log
///    (`ops/<this device>.oplog`, replaced whole, and only when it has grown),
///    this device's own name file (`devices/<this device>.json`), and pictures
///    that are not in the folder yet (`blobs/<hash>.blob`, which are named by
///    their contents and so never change; one of the wrong size is sent again).
///  * It **never** replaces or removes a file that is not this device's own log,
///    never touches `manifest.json` or another device's log, and never deletes
///    anything anywhere.
///  * It refuses to replace the folder's copy of this device's log with a
///    SHORTER one: that would mean this phone is behind its own history
///    (a restored backup, a copied install), and the folder's copy is the truth.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../core/off_thread.dart';
import '../store/fs.dart';
import '../store/notebook_writer.dart' show sha256Hex;
import 'op_log.dart';
import 'saf_folder.dart';
import '../store/atomic_write.dart';

/// What one pull did, for the person who is waiting and for the timings we are
/// still learning.
class PullReport {
  PullReport({
    this.logs = 0,
    this.logBytes = 0,
    this.blobsListed = 0,
    this.milliseconds = 0,
  });
  int logs;
  int logBytes;
  int blobsListed;
  int milliseconds;
  @override
  String toString() =>
      // stays-english: a technical line for logs
      '$logs log(s), ${(logBytes / 1024).round()} KB, $blobsListed pictures '
      'listed, $milliseconds ms';
}

/// What one push did.
class PushReport {
  PushReport({this.logSent = false, this.blobs = 0, this.milliseconds = 0});
  bool logSent;
  int blobs;
  int milliseconds;
  bool get anything => logSent || blobs > 0;
  @override
  String toString() =>
      '${logSent ? 'log sent' : 'log unchanged'}, $blobs picture(s), $milliseconds ms';
}

/// A transport that fills a notebook's log folder from somewhere else and
/// sends this device's own log there: a Drive folder ([FolderBridge]) or an
/// Openote Server (`ServerBridge`). `AppState` talks to either through this.
abstract interface class NotebookBridge {
  /// Bring other devices' work into the log folder.
  Future<PullReport> pull({bool includeOwn = false});

  /// Send this device's own work. Throws on a failure the caller should show.
  Future<PushReport> push();

  /// Fetch picture [hash] in the background, and call [arrived] when it lands.
  void want(String hash, void Function() arrived);
}

/// **Pictures, on demand**: the queue both bridges use. [fetch] brings one
/// picture into the log folder (checked against its hash) and says whether it
/// did; [has] says whether it is here already.
class BlobFetchQueue {
  BlobFetchQueue(
      {required this.fetch,
      required this.has,
      this.retry = const Duration(seconds: 30)});
  final Future<bool> Function(String hash) fetch;
  final bool Function(String hash) has;

  /// How long a picture whose fetch failed waits before it is asked again.
  final Duration retry;

  final Set<String> _queued = {};
  final List<String> _queue = [];
  final Map<String, DateTime> _retryAfter = {};
  int _active = 0;

  /// How many pictures are being fetched at once. A few, so a page of pictures
  /// does not wait for them one at a time, and not so many that the provider
  /// is hammered.
  static const int concurrency = 3;

  /// Pictures asked for and not yet here. For the "loading" state.
  int get pending => _queue.length + _active;

  /// Fetch [hash] in the background if it is not here, and call [arrived] when
  /// it lands. Cheap to call again and again from a build: it asks once.
  void want(String hash, void Function() arrived) {
    final bare = hash.replaceFirst('sha256:', '');
    if (!blobHashPattern.hasMatch(bare)) return;
    if (_queued.contains(bare) || has(bare)) return;
    final wait = _retryAfter[bare];
    if (wait != null && DateTime.now().isBefore(wait)) return;
    _queued.add(bare);
    _queue.add(bare);
    _pump(arrived);
  }

  void _pump(void Function() arrived) {
    while (_active < concurrency && _queue.isNotEmpty) {
      final h = _queue.removeAt(0);
      _active++;
      () async {
        try {
          if (await fetch(h)) arrived();
        } catch (_) {
          // Try again later, not in a loop: a failing provider is not made
          // better by being asked again at once.
          _retryAfter[h] = DateTime.now().add(retry);
        } finally {
          _queued.remove(h);
          _active--;
          _pump(arrived);
        }
      }();
    }
  }
}

class FolderBridge implements NotebookBridge {
  FolderBridge(
      {required this.folder, required String logDirPath, this.ownDevice})
      : logDir = Directory(logDirPath);

  final FolderApi folder;
  final Directory logDir;

  /// This device's own log, which [push] sends. Not pulled while the notebook is
  /// open (a recorder is writing it); pulled when the notebook is first opened
  /// here, where a local file at least as long as the folder's is never replaced,
  /// so a notebook taken off the phone and opened again gets its history back.
  final String? ownDevice;

  OpLogStore get store => OpLogStore(logDir);

  Map<String, SafEntry>? _blobIndex;
  String? _blobsDoc;

  // ── Pulling the logs ─────────────────────────────────────────────────────

  static bool _isDir(SafEntry e, String name) => e.dir && e.name == name;

  @override
  Future<PullReport> pull({bool includeOwn = false}) async {
    final sw = Stopwatch()..start();
    final report = PullReport();
    final root = await folder.list();

    final manifest =
        root.where((e) => !e.dir && e.name == 'manifest.json').firstOrNull;
    if (manifest != null) {
      final bytes = await folder.read(manifest.id);
      _replace(File(p.join(logDir.path, 'manifest.json')), bytes);
    }

    final ops = root.where((e) => _isDir(e, 'ops')).firstOrNull;
    if (ops != null) {
      for (final e in await folder.list(doc: ops.id)) {
        if (e.dir || !e.name.endsWith('.oplog')) continue;
        // The name is the cloud's word, not ours: a path is not a log.
        if (p.basename(e.name) != e.name) continue;
        // This device's own log is left alone once the notebook is open, because
        // a recorder is writing to it; it is only brought back when the notebook
        // is first opened here ([includeOwn]), where the length rule below keeps
        // it from replacing anything longer.
        final device = e.name.substring(0, e.name.length - '.oplog'.length);
        if (device == ownDevice && !includeOwn) continue;
        final local = File(p.join(logDir.path, 'ops', e.name));
        // Append-only: a longer file is the newer one, and a local file that is
        // already as long is already everything. Never swap a long one for a
        // short one.
        if (local.existsSync() && e.size >= 0 && local.lengthSync() >= e.size) {
          continue;
        }
        final bytes = await folder.read(e.id);
        _replace(local, bytes);
        report.logs++;
        report.logBytes += bytes.length;
      }
    }

    // Each device's name file (`devices/<id>.json`, one writer each): small,
    // and only when it changed. This device's own is never brought down
    // while the notebook is open, for the same reason as its log.
    final devices = root.where((e) => _isDir(e, 'devices')).firstOrNull;
    if (devices != null) {
      for (final e in await folder.list(doc: devices.id)) {
        if (e.dir || !e.name.endsWith('.json')) continue;
        final device = e.name.substring(0, e.name.length - '.json'.length);
        if (!deviceIdPattern.hasMatch(device)) continue;
        if (device == ownDevice && !includeOwn) continue;
        final local = File(p.join(logDir.path, 'devices', e.name));
        if (local.existsSync() && e.size >= 0 && local.lengthSync() == e.size) {
          continue;
        }
        _replace(local, await folder.read(e.id));
      }
    }

    final blobs = root.where((e) => _isDir(e, 'blobs')).firstOrNull;
    _blobsDoc = blobs?.id;
    if (blobs != null) {
      _blobIndex = await _indexBlobs(blobs.id);
      report.blobsListed = _blobIndex!.length;
    }
    report.milliseconds = sw.elapsedMilliseconds;
    return report;
  }

  /// One listing of `blobs/`, keyed by hash. Names the cloud client has changed
  /// (`<hash>.pdf`, `<hash> (1).blob`) still begin with the hash, so they are
  /// found; the bytes are checked against the hash either way. The file under
  /// the canonical name `<hash>.blob` is preferred when there are several,
  /// because it is the one [push] writes and so the one it can repair.
  Future<Map<String, SafEntry>> _indexBlobs(String blobsDoc) async {
    final out = <String, SafEntry>{};
    for (final e in await folder.list(doc: blobsDoc)) {
      if (e.dir || e.name.length < 64) continue;
      final head = e.name.substring(0, 64);
      if (!_hex64.hasMatch(head)) continue;
      if (e.name == '$head${OpLogStore.blobSuffix}') {
        out[head] = e;
      } else {
        out.putIfAbsent(head, () => e);
      }
    }
    return out;
  }

  static final RegExp _hex64 = blobHashPattern;

  /// Write [bytes] to [target] without ever leaving half a file there.
  void _replace(File target, Uint8List bytes) {
    atomicWriteBytesSync(target.path, bytes, createParent: true);
  }

  /// The file's bytes when their SHA-256 is [hash], else null (also null for a
  /// file that cannot be read). Both the read and the hash run off this isolate.
  static Future<Uint8List?> _readIfNamed(String path, String hash) =>
      offThread(() {
        try {
          final bytes = File(path).readAsBytesSync();
          return sha256Hex(bytes) == hash ? bytes : null;
        } catch (_) {
          return null;
        }
      });

  // ── Pushing this device's own changes ────────────────────────────────────

  /// The length of our log the last time it went up, so an unchanged log is not
  /// sent again.
  int _sentLogLength = -1;

  bool _pushing = false;

  /// This device's name file as it was last sent (or found already there).
  String? _sentDeviceFile;

  /// Send what this device has written. Safe to call as often as you like: it
  /// does nothing when nothing has changed, and a call while another is running
  /// returns at once. Throws on a failure the caller should show; whatever did
  /// get sent stays sent (each file is whole or absent from the other side's
  /// point of view, and a torn log costs its last line and is replaced next time).
  @override
  Future<PushReport> push() async {
    final report = PushReport();
    final own = ownDevice;
    if (own == null || _pushing) return report;
    _pushing = true;
    final sw = Stopwatch()..start();
    try {
      final root = await folder.list();
      final ops = root.where((e) => _isDir(e, 'ops')).firstOrNull;
      // A folder with no `ops` is not a notebook we know how to add to.
      if (ops == null) return report;

      // This device's own log.
      final log = File(p.join(logDir.path, 'ops', '$own.oplog'));
      if (log.existsSync()) {
        final length = log.lengthSync();
        if (length > 0 && length != _sentLogLength) {
          final there = (await folder.list(doc: ops.id))
              .where((e) => !e.dir && e.name == '$own.oplog')
              .firstOrNull;
          if (there != null && there.size > length) {
            throw StateError(
                'the copy of this device log in the folder is longer than '
                'the one here; not replacing it');
          }
          // Read off the UI isolate: a long-lived log is megabytes.
          final bytes = await log.readAsBytes();
          await folder.write(parent: ops.id, name: '$own.oplog', bytes: bytes);
          _sentLogLength = bytes.length;
          report.logSent = true;
        }
      }

      // This device's name file, when it differs from the folder's copy.
      final mine = store.deviceFileFor(own);
      if (mine != null && mine.existsSync()) {
        final text = mine.readAsStringSync();
        if (text != _sentDeviceFile) {
          final docId =
              root.where((e) => _isDir(e, 'devices')).firstOrNull?.id;
          final there = docId == null
              ? null
              : (await folder.list(doc: docId))
                  .where((e) => !e.dir && e.name == '$own.json')
                  .firstOrNull;
          final same = there != null &&
              utf8.decode(await folder.read(there.id), allowMalformed: true) ==
                  text;
          if (!same) {
            await folder.write(
                parent: docId ?? await folder.makeDir(name: 'devices'),
                name: '$own.json',
                bytes: Uint8List.fromList(utf8.encode(text)));
          }
          _sentDeviceFile = text;
        }
      }

      // Pictures the folder does not have yet.
      final blobsDir = Directory(p.join(logDir.path, 'blobs'));
      if (blobsDir.existsSync()) {
        final local = <String, File>{
          for (final e in blobsDir.listSync())
            if (e is File && e.path.endsWith('.blob'))
              p.basenameWithoutExtension(e.path): e
        }..removeWhere((h, _) => !_hex64.hasMatch(h));
        if (local.isNotEmpty) {
          final blobsDoc =
              root.where((e) => _isDir(e, 'blobs')).firstOrNull?.id ??
                  await folder.makeDir(name: 'blobs');
          final there = await _indexBlobs(blobsDoc);
          _blobsDoc = blobsDoc;
          _blobIndex = there;
          for (final e in local.entries) {
            // **A picture already there is never replaced, unless it is the
            // wrong size** (#71). A copy cut short (an interrupted write, a
            // provider that wrote in place) used to count as "there" for
            // ever: every reader rejected its bytes and asked again every
            // 30 s, and nothing ever sent it again. A size that is unknown
            // (-1) is not evidence of anything, so it still counts as there.
            final known = there[e.key];
            if (known != null &&
                (known.size < 0 || known.size == e.value.lengthSync())) {
              continue;
            }
            // Read and hashed off the UI isolate (a picture can be a video).
            // Only bytes that are what their name says leave this phone.
            final bytes = await _readIfNamed(e.value.path, e.key);
            if (bytes == null) continue;
            final name = '${e.key}${OpLogStore.blobSuffix}';
            final id =
                await folder.write(parent: blobsDoc, name: name, bytes: bytes);
            there[e.key] = SafEntry(
                id: id,
                name: name,
                dir: false,
                size: bytes.length,
                modified: 0);
            report.blobs++;
          }
        }
      }
      return report;
    } finally {
      report.milliseconds = sw.elapsedMilliseconds;
      _pushing = false;
    }
  }

  // ── Pictures, on demand ──────────────────────────────────────────────────

  late final BlobFetchQueue _pictures =
      BlobFetchQueue(fetch: _fetch, has: store.hasBlob);

  /// Pictures asked for and not yet here. For the "loading" state.
  int get pending => _pictures.pending;

  @override
  void want(String hash, void Function() arrived) =>
      _pictures.want(hash, arrived);

  Future<bool> _fetch(String hash) async {
    var index = _blobIndex;
    if (index == null) {
      final doc = _blobsDoc;
      if (doc == null) return false;
      index = _blobIndex = await _indexBlobs(doc);
    }
    final doc = index[hash]?.id;
    if (doc == null) return false; // not in the folder (yet)
    final bytes = await folder.read(doc);
    // **Only bytes that are what their name says are kept.** A half download or
    // a changed file is thrown away, and the picture stays a placeholder.
    if (await offThread(() => sha256Hex(bytes)) != hash) {
      throw StateError('picture $hash did not match its name');
    }
    store.writeBlob(hash, bytes);
    return true;
  }
}
