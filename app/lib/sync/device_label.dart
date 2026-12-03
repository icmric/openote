/// The name a computer goes by inside a notebook.
///
/// **The one genuinely new thing Step 8a needs.** Attribution derived from the
/// log is free — the ops already carry `dev` — but a device id is a uuid, and
/// *"last changed by 019fdff4-8c31-7a2e-…"* is worse than saying nothing. The
/// machinery was half-built: devices were announced in `manifest.json`'s
/// `devices` map with no name.
///
/// This is the missing half: read the names, set this computer's, and default
/// it without asking a question at first run.
///
/// **Where it lives.** Each device's name is in its own file,
/// `devices/<id>.json`, written only by that device (see
/// [OpLogStore.devicesDir] for why not the shared manifest: two devices
/// naming themselves at once wedged git sync for good). Names that 1.0.x
/// builds wrote into `manifest.json`'s `devices` map are still read, and a
/// device's own file wins over them.
///
/// **The label is shared.** In a folder-shared notebook the file is synced,
/// so everyone in the notebook sees this string. That is why the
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
    final out = <String, String>{};
    // 1.0.x builds named devices in the manifest; read those first…
    final legacy = (store.readManifest()['devices'] as Map?) ?? const {};
    legacy.forEach((k, v) {
      if (k is! String || v is! Map) return;
      final label = v['label'];
      if (label is String && label.trim().isNotEmpty) out[k] = label.trim();
    });
    // …and let each device's own file say what it is called now, including
    // that it has no name any more.
    store.readDeviceFiles().forEach((id, m) {
      final label = m['label'];
      if (label is String && label.trim().isNotEmpty) {
        out[id] = label.trim();
      } else {
        out.remove(id);
      }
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
    // Not a notebook folder (no manifest): nothing to name a device in.
    if (store.readManifest().isEmpty) return false;
    final entry = <String, dynamic>{
      ...?store.readDeviceFiles()[device],
    };
    final trimmed = label.trim();
    if (trimmed.isEmpty) {
      entry.remove('label');
    } else {
      // Capped, because it is displayed in a list beside a date and a synced
      // file should not carry a paragraph.
      entry['label'] =
          trimmed.length > 60 ? trimmed.substring(0, 60).trimRight() : trimmed;
    }
    return store.writeDeviceFile(device, entry);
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
}
