/// **When a format older devices cannot read may be written** (ADR-0009 §5).
///
/// Each device says in its own `devices/<id>.json` which formats it reads:
/// `"reads": {"op": 2, "ink": 2}`. A device with no such record (every 1.0.x
/// device) reads `op 2, ink 1`. A notebook writes a newer format only when
/// **every device that has written to it** says it reads it; until then the
/// old format is written and nothing changes for anyone.
///
/// A device that is gone for good would hold that back for ever, so another
/// device can retire it in its own file: `"retired": {"<id>": <its last
/// seq>}` (ADR-0009 said a list; the seq is added so that a device retired by
/// mistake, which then writes again, counts again).
/// Every device file keeps one writer, as git sync needs. Choosing which
/// device to retire is later work (it needs words in seven languages), so
/// only [retire] exists here.
library;

import 'op_log.dart';

abstract final class FormatGate {
  /// What this build reads.
  static const Map<String, int> readsHere = {'op': 2, 'ink': 2};

  /// What a device that says nothing reads: every 1.0.x build.
  static const Map<String, int> readsUnsaid = {'op': 2, 'ink': 1};

  /// Say in [device]'s own file what this build reads. Writes only when the
  /// file says something else, so an open costs one read. False when the
  /// file could not be written (a read-only folder): then the device just
  /// counts as an older one, which holds new formats back and loses nothing.
  static bool announce(OpLogStore store, String device) {
    if (store.readManifest().isEmpty) return false;
    final mine = store.readDeviceFiles()[device] ?? const <String, dynamic>{};
    final said = mine['reads'];
    if (said is Map &&
        readsHere.entries
            .every((e) => (said[e.key] as num?)?.toInt() == e.value) &&
        said.length == readsHere.length) {
      return true;
    }
    // A newer build may say more (or a higher number): never take that back
    // to what this one reads, or the newer device's own announcement would
    // flap each time this one opened the notebook. That cannot happen with
    // one file per device unless the same device runs two builds, which is
    // when it matters.
    final merged = <String, dynamic>{
      ...readsHere,
      if (said is Map)
        for (final e in said.entries)
          if (e.key is String &&
              e.value is num &&
              (e.value as num).toInt() > (readsHere[e.key] ?? -1))
            e.key as String: (e.value as num).toInt(),
    };
    return store.writeDeviceFile(device, {...mine, 'reads': merged});
  }

  /// Whether every device that has written to this notebook, apart from
  /// retired ones, reads [format] at [version] or above.
  static bool everyWriterReads(OpLogStore store, String format, int version) {
    final files = store.readDeviceFiles();
    // Retired at its last seq then; a write since means it is not gone.
    final retired = <String, int>{};
    for (final f in files.values) {
      final r = f['retired'];
      if (r is! Map) continue;
      r.forEach((id, seq) {
        if (id is String && seq is num) {
          final s = seq.toInt();
          if (s > (retired[id] ?? -1)) retired[id] = s;
        }
      });
    }
    for (final d in store.deviceIds()) {
      final at = retired[d];
      if (at != null && store.lastSeq(d) <= at) continue;
      final said = files[d]?['reads'];
      final v = said is Map
          ? (said[format] as num?)?.toInt() ?? readsUnsaid[format] ?? 0
          : readsUnsaid[format] ?? 0;
      if (v < version) return false;
    }
    return true;
  }

  /// The ink layout to write in this notebook: 2 once every writer reads it.
  static int inkWriteVersion(OpLogStore store) =>
      everyWriterReads(store, 'ink', 2) ? 2 : 1;

  /// [device] retires [gone] as of its last op: it no longer holds new
  /// formats back unless it writes again. Written in [device]'s own file.
  static bool retire(OpLogStore store, String device, String gone) {
    if (gone == device || store.readManifest().isEmpty) return false;
    final mine = store.readDeviceFiles()[device] ?? const <String, dynamic>{};
    final was = mine['retired'];
    return store.writeDeviceFile(device, {
      ...mine,
      'retired': {
        if (was is Map)
          for (final e in was.entries)
            if (e.key is String && e.value is num) e.key as String: e.value,
        gone: store.lastSeq(gone),
      },
    });
  }
}
