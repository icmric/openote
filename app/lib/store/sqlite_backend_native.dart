/// The `dart:ffi` half of [sqlite_backend]: the real SQLite, on a real disk.
///
/// `sqlite3_flutter_libs` links the library (FTS5 included, which is why that
/// package is in the pubspec at all) and `package:sqlite3` loads it on first
/// use, so there is nothing to initialise here.
library;

import 'dart:ffi';
import 'dart:typed_data';

import 'package:sqlite3/common.dart';
import 'package:sqlite3/open.dart' as sqlite_open;
import 'package:sqlite3/sqlite3.dart';

Future<void> platformInitSqlite() async {}

CommonDatabase platformOpenSqliteFile(String path) => sqlite3.open(path);

CommonDatabase platformOpenSqliteFileReadOnly(String path) =>
    sqlite3.open(path, mode: OpenMode.readOnly);

CommonDatabase platformOpenSqliteInMemory() => sqlite3.openInMemory();

/// Nothing to do: there is a real filesystem here, and the bytes are already
/// on it. See the web half, where there is not.
void platformSeedSqliteFile(String path, Uint8List bytes) {}

/// `sqlite3_limit(db, id, value)` — not exposed by `package:sqlite3`, but the
/// symbol is in the library it loads.
typedef _LimitC = Int32 Function(Pointer<Void>, Int32, Int32);
typedef _LimitDart = int Function(Pointer<Void>, int, int);

const int _limitLength = 0; // SQLITE_LIMIT_LENGTH
const int _limitAttached = 7; // SQLITE_LIMIT_ATTACHED

bool platformLockDownScratchDatabase(CommonDatabase db, {required int maxBytes}) {
  try {
    if (db is! Database) return false;
    final limit = sqlite_open.open
        .openSqlite()
        .lookupFunction<_LimitC, _LimitDart>('sqlite3_limit');
    final h = db.handle.cast<Void>();
    // No ATTACH, so no statement can open or create a file by path. (VACUUM
    // INTO takes the same limit: it attaches its target to write it.)
    limit(h, _limitAttached, 0);
    limit(h, _limitLength, maxBytes);
    // Say it back: the limit is only trusted if the library reports it.
    return limit(h, _limitAttached, -1) == 0;
  } catch (_) {
    return false;
  }
}

/// `open.overrideForAll` is a static, and statics are per-isolate — so a
/// worker spawned to do import or query work has to be told again where the
/// library is, even though the isolate that spawned it already knew.
void platformUseSqliteLibraryAt(String path) {
  sqlite_open.open.overrideForAll(() => DynamicLibrary.open(path));
}
