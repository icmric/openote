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
/// so everyone in the notebook sees this string. The default is the name the
/// device already goes by (`ideapad`), unless that is a made-up one such as
/// Windows' `DESKTOP-4G7H2K`, which is jargon: then a plain description of
/// the machine (*Windows device*). A name nobody chose is marked `auto`, so
/// it follows the device if it is renamed, or if the notebook's folder is
/// carried to another machine. A name the person typed is never changed
/// (owner, 24 December 2026: "the device name should autofill from that if
/// possible, and if they have never changed their device name, changing it
/// in there should update it").
///
/// Last-writer-wins on a display string, which is the weakest merge in the
/// codebase and the right one: the worst outcome is a name that is briefly out
/// of date.
library;

import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

import '../l10n/l10n.dart';
import 'op_log.dart';

abstract final class DeviceLabels {
  /// The kind of device a join request says it comes from, in words, or null
  /// when it says nothing we know. The device says this itself, so it is
  /// shown only as a hint to the person deciding, never as proof.
  static String? kindOf(L l, String platform) => switch (platform) {
        'windows' => l.deviceWindows,
        'linux' => l.deviceLinux,
        'android' => l.deviceAndroid,
        'ios' => l.deviceApple,
        // stays-english: the machine's own name
        'macos' => 'Mac',
        'web' => l.deviceBrowser,
        _ => null,
      };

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
  static bool set(OpLogStore store, String device, String label,
      {bool auto = false}) {
    // Not a notebook folder (no manifest): nothing to name a device in.
    if (store.readManifest().isEmpty) return false;
    final entry = <String, dynamic>{
      ...?store.readDeviceFiles()[device],
    };
    final trimmed = label.trim();
    if (trimmed.isEmpty) {
      entry.remove('label');
      entry.remove('auto');
    } else {
      // Capped, because it is displayed in a list beside a date and a synced
      // file should not carry a paragraph.
      entry['label'] =
          trimmed.length > 60 ? trimmed.substring(0, 60).trimRight() : trimmed;
      if (auto) {
        entry['auto'] = true;
      } else {
        entry.remove('auto');
      }
    }
    return store.writeDeviceFile(device, entry);
  }

  /// Name this computer if it has no name yet, so attribution reads sensibly
  /// on a notebook nobody has ever visited the sync dialog for. A name made
  /// here (`auto`) is brought up to date when the device's own name has
  /// changed; a name the person typed is left alone.
  ///
  /// Idempotent, and never overwrites a name the user chose.
  static bool ensureNamed(OpLogStore store, String device,
      {L? words, String? host}) {
    final entry = store.readDeviceFiles()[device];
    final have = read(store)[device];
    final fresh = defaultLabel(words, host);
    if (have == null) return set(store, device, fresh, auto: true);
    // A name written before names were marked, but equal to what the device
    // would have been called by default, was never chosen either.
    final l = words ?? onoteStrings(null);
    final plain = {
      l.deviceWindows,
      l.deviceLinux,
      l.deviceAndroid,
      l.deviceApple,
      l.deviceOther,
      // stays-english: the machine's own name
      'Mac',
    }.contains(have);
    if ((entry?['auto'] == true || plain) && have != fresh) {
      return set(store, device, fresh, auto: true);
    }
    return false;
  }

  /// The name a device goes by, as a label: its own name without the
  /// network part, or null when it has none worth showing (nothing, a
  /// placeholder like `localhost`, or a made-up one such as Windows'
  /// `DESKTOP-4G7H2K`).
  static String? hostLabel(String? host) {
    var h = (host ?? '').trim();
    final dot = h.indexOf('.');
    if (dot > 0) h = h.substring(0, dot);
    if (h.isEmpty) return null;
    final lower = h.toLowerCase();
    if (const {'localhost', 'android', 'unknown', 'ubuntu', 'debian'}
        .contains(lower)) {
      return null;
    }
    if (RegExp(r'^(desktop|laptop|win|pc|android)-[a-z0-9]{5,}$')
        .hasMatch(lower)) {
      return null;
    }
    // A made-up name with an id in it (a build machine's) is not a name.
    if (RegExp(r'[0-9a-f]{8}-[0-9a-f]{4}').hasMatch(lower)) return null;
    return h.length > 60 ? h.substring(0, 60).trimRight() : h;
  }

  static String? _ownHost() {
    try {
      return Platform.localHostname;
    } catch (_) {
      return null;
    }
  }

  /// What this computer is called before anybody says otherwise.
  ///
  /// The device's own name when it has a real one, otherwise plain words in
  /// [words] (the device's language when nothing is passed). Two Windows
  /// machines with made-up names in one notebook both start with the same
  /// name, which is honest, and the box in Settings is one click away for
  /// whoever minds.
  static String defaultLabel([L? words, String? host]) {
    final l = words ?? onoteStrings(null);
    // A browser has no host name and `Platform` throws there.
    if (kIsWeb) return l.deviceBrowser;
    final named = hostLabel(host ?? _ownHost());
    if (named != null) return named;
    if (Platform.isWindows) return l.deviceWindows;
    // stays-english: the machine's own name
    if (Platform.isMacOS) return 'Mac';
    if (Platform.isLinux) return l.deviceLinux;
    if (Platform.isAndroid) return l.deviceAndroid;
    if (Platform.isIOS) return l.deviceApple;
    return l.deviceOther;
  }
}
