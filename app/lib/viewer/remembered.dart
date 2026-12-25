/// **"Remember this browser"** (docs/server/27). Off unless the person ticks
/// it: on a shared computer a remembered browser is somebody else's way in.
///
/// What is kept, in this browser's own storage for this server's address and
/// nowhere else: the device key's seed and the one account record, which holds
/// no secret. The notebook itself is not kept: the next visit asks the server
/// for it again, so nothing here can show what the server no longer shows.
///
/// The seed sits in IndexedDB as plain bytes, because the signing is done in
/// the app's own code and not by the browser. That is safe from other sites
/// (storage is per address) and from script (the server's page policy lets
/// nothing but its own files run); it is not safe from someone using this
/// browser's profile, which is what the checkbox's hint says.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

const _db = 'openote-viewer';
const _store = 's';
const _key = 'remembered';

/// What a visit left behind: the secrets by name, and each account's record
/// by the server's organisation id.
class Remembered {
  const Remembered(this.secrets, this.accounts);
  final Map<String, String> secrets;
  final Map<String, String> accounts;

  String toJson() => jsonEncode({'secrets': secrets, 'accounts': accounts});

  static Remembered? fromJson(String? text) {
    if (text == null) return null;
    try {
      final j = jsonDecode(text);
      if (j is! Map) return null;
      final s = j['secrets'], a = j['accounts'];
      if (s is! Map || a is! Map || a.isEmpty) return null;
      return Remembered(
        {for (final e in s.entries) '${e.key}': '${e.value}'},
        {for (final e in a.entries) '${e.key}': '${e.value}'},
      );
    } catch (_) {
      return null;
    }
  }
}

Future<web.IDBDatabase?> _open() {
  final done = Completer<web.IDBDatabase?>();
  try {
    final req = web.window.indexedDB.open(_db, 1);
    req.onupgradeneeded = ((web.Event _) {
      (req.result as web.IDBDatabase).createObjectStore(_store);
    }).toJS;
    req.onsuccess = ((web.Event _) {
      done.complete(req.result as web.IDBDatabase);
    }).toJS;
    // A private window or a blocked store: nothing is remembered, nothing breaks.
    req.onerror = ((web.Event _) => done.complete(null)).toJS;
    req.onblocked = ((web.Event _) => done.complete(null)).toJS;
  } catch (_) {
    done.complete(null);
  }
  return done.future;
}

Future<T?> _run<T>(
    String mode, web.IDBRequest Function(web.IDBObjectStore s) go) async {
  final db = await _open();
  if (db == null) return null;
  final done = Completer<T?>();
  try {
    final tx = db.transaction(_store.toJS, mode);
    final req = go(tx.objectStore(_store));
    req.onsuccess = ((web.Event _) {
      final r = req.result;
      done.complete(r is JSString ? r.toDart as T? : null);
    }).toJS;
    req.onerror = ((web.Event _) => done.complete(null)).toJS;
  } catch (_) {
    done.complete(null);
  } finally {
    // Closed after the answer, whatever it was.
    unawaited(done.future.whenComplete(() => db.close()));
  }
  return done.future;
}

/// What an earlier visit remembered, or null.
Future<Remembered?> loadRemembered() async => Remembered.fromJson(
    await _run<String>('readonly', (s) => s.get(_key.toJS)));

/// Remembers [r], replacing what was there.
Future<void> saveRemembered(Remembered r) async {
  await _run<String>('readwrite', (s) => s.put(r.toJson().toJS, _key.toJS));
}

/// Forgets this browser: the key and the record both go.
Future<void> forgetRemembered() async {
  await _run<String>('readwrite', (s) => s.delete(_key.toJS));
}
