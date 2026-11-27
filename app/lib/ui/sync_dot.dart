/// "Is this notebook backed up?", answered at a glance (style guide §7e).
///
/// **Why it needs to exist.** The status bar's sync chip answers this for the
/// notebook you have *open*, and nowhere else did. Someone with four notebooks
/// — one in Drive, one in a shared folder, two only on this laptop — had to
/// open each in turn to find out which were safe. That is the wrong shape for
/// a question whose whole value is being asked about everything at once.
///
/// **A dot, deliberately, not a word.** The notebook list already carries a
/// title, a section/page count and four action buttons per row; a "Synced to
/// OneDrive" label per row would be the widest thing in it. A dot is glanceable
/// at list scale, and §3.5 forbids colour carrying meaning alone — so the
/// tooltip always says it in words.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';

/// How a notebook's storage reads to someone scanning a list.
enum SyncState {
  /// In a folder something else keeps in step — the notes exist elsewhere.
  synced,

  /// Not in a sync folder, but one-way mirrors are configured. Recoverable,
  /// but not live, so it is deliberately NOT the same green as [synced].
  mirrored,

  /// Only on this machine. Not an error — most notebooks start here — so this
  /// is a hollow ring rather than a red warning.
  local,
}

/// Work out the state for [notebookId] without the caller reaching into
/// `syncStatus` and re-deriving the rules differently each time.
SyncState syncStateOf(AppState app, String notebookId) {
  final s = app.syncStatus(notebookId);
  if (s.isSynced) return SyncState.synced;
  if (s.mirrors > 0) return SyncState.mirrored;
  return SyncState.local;
}

/// The sentence behind the dot. Always available, because the dot's colour is
/// never the only carrier of the meaning.
String syncStateTooltip(AppState app, String notebookId) {
  final s = app.syncStatus(notebookId);
  final l = app.strings;
  if (s.isSynced) {
    final how = _synced(s, l);
    return s.hasOtherDevices
        ? '$how · ${l.syncDevicesEditedTip(s.devices)}'
        : how;
  }
  return s.mirrors > 0 ? l.syncTipBackedUp : l.syncTipLocal;
}

/// Where a synced notebook goes. Git is named as a minute behind rather than as
/// continuous: the difference matters the moment someone closes a laptop
/// mid-sentence.
String _synced(SyncStatus s, L l) {
  // `where`, never `folder!`: a git-synced notebook has no folder, and this is
  // asked for every row of the notebook list.
  final where = s.where ?? 'git'; // stays-english: a name
  return s.isFolderSynced
      ? l.syncTipSyncedWith(where)
      : l.syncTipSyncedDelayed(where);
}

/// The status bar chip's longer tooltip, which is also where the number of
/// devices is said (the chip itself names the place).
///
/// Here rather than in `app_shell.dart` because it lived there as a private
/// method on a private widget, which meant nothing could reach it. Public,
/// taking a [SyncStatus], it is coverable by anything that can build one.
String syncChipTooltip(SyncStatus s, L l) => [
      if (s.isSynced) ...[
        _synced(s, l),
        s.hasOtherDevices
            ? l.syncDevicesEditedTip(s.devices)
            : l.syncTipOpenElsewhere,
      ] else
        l.syncTipLocal,
      if (s.mirrors > 0) l.syncTipAlsoCopied(s.mirrors),
    ].join('\n');

/// A 8px status dot for one notebook.
class SyncDot extends StatelessWidget {
  const SyncDot({super.key, required this.app, required this.notebookId});

  final AppState app;
  final String notebookId;

  static const double size = 8;

  @override
  Widget build(BuildContext context) {
    final state = syncStateOf(app, notebookId);
    return Tooltip(
      message: syncStateTooltip(app, notebookId),
      child: SizedBox(
        // A fixed box the same size for every state, so a row's layout does
        // not shift by a pixel when a notebook starts syncing.
        width: size + 4,
        height: size + 4,
        child: Center(child: _Dot(state: state, surfaces: context.surfaces)),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.state, required this.surfaces});

  final SyncState state;
  final OnoteSurfaces surfaces;

  @override
  Widget build(BuildContext context) => Container(
        width: SyncDot.size,
        height: SyncDot.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // Filled for the two states that mean "a copy exists somewhere
          // else"; hollow for local-only. Shape carries the meaning as well as
          // colour, which is the §3.5 rule and also what makes it readable at
          // 8px on a bad monitor.
          color: switch (state) {
            SyncState.synced => OnoteColors.success,
            SyncState.mirrored => OnoteColors.brass500,
            SyncState.local => Colors.transparent,
          },
          border: state == SyncState.local
              ? Border.all(color: surfaces.textDisabled, width: 1.4)
              : null,
        ),
      );
}
