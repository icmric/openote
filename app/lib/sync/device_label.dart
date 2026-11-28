/// The name a computer goes by inside a notebook.
///
/// **The one genuinely new thing Step 8a needs.** Attribution derived from the
/// log is free — the ops already carry `dev` — but a device id is a uuid, and
/// *"last changed by 019fdff4-8c31-7a2e-…"* is worse than saying nothing. The
/// machinery was half-built: `OpLogStore.announceDevice` takes an optional
/// `label` and writes it into `manifest.json`'s `devices` map, whose own
/// comment says the map exists *"for showing the user which devices touched a
/// notebook"* — and both call sites pass no label, so the map has entries and
/// no names.
///
/// This is the missing half: read the names, set this computer's, and default
/// it without asking a question at first run.
///
/// **The label is shared.** In a folder-shared notebook `manifest.json` is a
/// synced file, so everyone in the notebook sees this string. That is why the
/// default is a plain description of the machine and deliberately **not** the
/// Windows hostname — `DESKTOP-4G7H2K` is jargon by any reasonable reading of
/// the bar, and it is not the sort of thing anyone chose to publish.
///
/// Last-writer-wins on a display string, which is the weakest merge in the
/// codebase and the right one: the worst outcome is a name that is briefly out
/// of date.
library;

import 'dart:io';

import '../l10n/l10n.dart';
import 'op_log.dart';

abstract final class DeviceLabels {
  /// Every device this notebook has heard of, with the name it goes by. A
  /// device with no name is absent rather than mapped to null, so a caller can
  /// say *another device* in the reader's language rather than guess a name.
  static Map<String, String> read(OpLogStore store) {
    final devices = (store.readManifest()['devices'] as Map?) ?? const {};
    final out = <String, String>{};
    devices.forEach((k, v) {
      if (k is! String || v is! Map) return;
      final label = v['label'];
      if (label is String && label.trim().isNotEmpty) out[k] = label.trim();
    });
    return out;
  }

  static String? labelOf(OpLogStore store, String device) =>
      read(store)[device];

  /// Give this computer a name in this notebook, or clear it (empty string).
  ///
  /// Returns false when the manifest could not be written — a read-only
  /// folder, a cloud client holding the file. A name that would not save is
  /// worth reporting to the caller rather than pretending, but it is never
  /// worth failing a save over: the notebook is unaffected either way.
  static bool set(OpLogStore store, String device, String label) {
    final m = store.readManifest();
    if (m.isEmpty) return false;
    final devices = (m['devices'] as Map?)?.cast<String, dynamic>() ?? {};
    final entry = (devices[device] as Map?)?.cast<String, dynamic>() ??
        <String, dynamic>{'firstSeen': DateTime.now().millisecondsSinceEpoch};
    final trimmed = label.trim();
    if (trimmed.isEmpty) {
      entry.remove('label');
    } else {
      // Capped, because it is displayed in a list beside a date and a synced
      // file should not carry a paragraph.
      entry['label'] =
          trimmed.length > 60 ? trimmed.substring(0, 60).trimRight() : trimmed;
    }
    devices[device] = entry;
    m['devices'] = devices;
    return _write(store, m);
  }

  /// Name this computer if it has no name yet, so attribution reads sensibly
  /// on a notebook nobody has ever visited the sync dialog for.
  ///
  /// Idempotent, and never overwrites a name the user chose.
  static bool ensureNamed(OpLogStore store, String device, {L? words}) {
    if (read(store).containsKey(device)) return false;
    return set(store, device, defaultLabel(words));
  }

  /// What this computer is called before anybody says otherwise.
  ///
  /// Plain words, no hostname, no model number, in [words] (the device's
  /// language when nothing is passed). Two Windows machines in one notebook
  /// both start with the same name, which is honest, and the box in Settings is
  /// one click away for whoever minds.
  static String defaultLabel([L? words]) {
    final l = words ?? onoteStrings(null);
    if (Platform.isWindows) return l.deviceWindows;
    // stays-english: the machine's own name
    if (Platform.isMacOS) return 'Mac';
    if (Platform.isLinux) return l.deviceLinux;
    if (Platform.isAndroid) return l.deviceAndroid;
    if (Platform.isIOS) return l.deviceApple;
    return l.deviceOther;
  }

  /// Through the store's one manifest writer (atomic: temp, then rename).
  static bool _write(OpLogStore store, Map<String, dynamic> m) =>
      store.writeManifest(m);
}
