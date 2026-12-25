import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/background_run.dart';
import '../core/platform_open.dart';
import '../core/pen_buttons.dart';
import '../l10n/l10n.dart';
import '../l10n/labels.dart';
import '../spell/writing_language.dart' show kSpellLanguages;
import '../state/app_state.dart';
import '../state/ui_scale.dart';
import '../theme/tokens.dart';
import '../update/app_update.dart';
import 'compact_choice.dart';
import 'mcp_dialog.dart';
import 'onboarding.dart';
import 'onote_dialog.dart';
import 'servers_dialog.dart';
import 'your_devices_dialog.dart' show showYourDevicesDialog;
import 'pen_test_dialog.dart';
import 'shortcut_overlay.dart';
import 'notebook_details.dart' show ComputerNameField, PullChangesSetting;
import 'notebook_manager.dart';
import 'theme_gallery.dart';
import 'update_dialog.dart';
import 'keyboard_map.dart' show keysIn;

/// The centralised settings page (PLANNING "Consistency/UX"): one place
/// holding every app-wide preference and door — previously each lived only
/// wherever its feature happened to put a control. The per-feature controls
/// stay where they are (a toggle you use while drawing belongs in Draw);
/// this page is where you LOOK for one you can't find.
///
/// **A rail of groups down the left, one group at a time on the right.** It
/// was one long scroll with headings in it, which worked until it grew: the
/// owner, *"The settings menu is looking pretty messy though at the moment.
/// Like its alright but its a bit hard to find things and navigate. I wonder
/// if we go for a more standard 'tab' style … rather than one long page we
/// instead have a series of groups along the left."*
///
/// Quite so, and the headings were already doing half of it — they named the
/// groups but you still had to scroll past every one of them to read the
/// names. The rail says all five at once, and a page is then short enough to
/// take in whole, which is the thing a long scroll can never be.
///
/// **Where the things that are coming go**, since the point of a rail is
/// having somewhere to put them: the size of the interface's text and icons
/// under [_Group.appearance]; custom keybindings in a Keyboard group split out
/// of [_Group.help], which is where the shortcut list already is; dictionaries
/// and automatic capitalisation under [_Group.writing] (see
/// `docs/planning/backlog.md` §1.16).
Future<void> showSettingsDialog(BuildContext context, AppState app) {
  return showOnoteDialog<void>(
    context: context,
    builder: (_) => _SettingsDialog(app: app),
  );
}

/// The dialog's size, stated here rather than per child (style guide §7h).
/// Wide enough for the rail and a row of label-plus-control beside it; tall
/// enough that no group has to scroll on an ordinary window.
const double _kWidth = 620;
const double _kHeight = 380;

/// Below this window width the groups become a strip across the top.
const double _kNarrow = 560;

/// The groups in the rail, in rail order.
///
/// Deliberately the same five names the headings already used. The owner,
/// proposing the rail: *"Dont have to be the same as the existing headings,
/// and ideally shouldnt be"* — but the complaint was about finding things in
/// one long page, which is the layout rather than the words, and renaming five
/// groups costs seven translations each to say the same thing. Language stays
/// under Appearance for the reason the row itself gives.
enum _Group { appearance, writing, connections, help, about }

class _SettingsDialog extends StatefulWidget {
  const _SettingsDialog({required this.app});
  final AppState app;

  @override
  State<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<_SettingsDialog> {
  AppState get app => widget.app;

  _Group _group = _Group.appearance;

  bool _checking = false;
  String? _updateNote;

  Future<void> _checkNow() async {
    setState(() {
      _checking = true;
      _updateNote = null;
    });
    await app.checkForAppUpdate();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _updateNote = app.updateAvailable == null
          ? L.of(context).settingsUpToDate(kAppVersion)
          : null;
    });
    if (app.updateAvailable != null && mounted) {
      await showUpdateDialog(context, app);
    }
  }

  /// One setting: what it is, what it does if that is not obvious, and the
  /// control.
  ///
  /// **The hint is optional and most rows do not want one.** The owner, of the
  /// first version of this dialog: *"the items within it now feel quite messy
  /// due to the length and redundancy in some situations of the descriptions,
  /// many of them are long and add nearly nothing."* Quite so, and the test a
  /// line has to pass to be here is that it says something the label and the
  /// control between them do not. "Spell check / On" needs no sentence under
  /// it; "Draw with your finger / Auto (pen takes over)" does, because two
  /// fingers mean something else again and nothing on the row says so.
  Widget _row(String label, Widget control, {String? hint}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 13)),
                if (hint != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2, right: 8),
                    child: Text(hint,
                        style: TextStyle(
                            fontSize: 11,
                            color: context.surfaces.textDisabled)),
                  ),
              ],
            ),
          ),
          control,
        ]),
      );

  /// A group within a group, for the settings that are related to each other
  /// and not to the rest of the page: *"We can also have sub headings in each
  /// menu within settings if there are multiple related but distinct
  /// groups."*
  ///
  /// Quieter than the rail's own entries — it is a label inside the page, not
  /// a place you can go.
  Widget _subhead(String text) => _Subhead(text);

  /// An on/off preference, shown the same way as the Theme row above it — a
  /// highlighted segment, not a switch. One visual language for "this is
  /// currently set to X" throughout the dialog, not two.
  Widget _toggle(bool value, ValueChanged<bool> onChanged) =>
      SegmentedButton<bool>(
        showSelectedIcon: false,
        style: const ButtonStyle(
            visualDensity: VisualDensity.compact,
            textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 11))),
        segments: [
          ButtonSegment(value: false, label: Text(L.of(context).commonOff)),
          ButtonSegment(value: true, label: Text(L.of(context).commonOn)),
        ],
        selected: {value},
        onSelectionChanged: (s) => onChanged(s.first),
      );

  /// A settings row's dropdown: [compactChoice].
  Widget _choice<T>(List<T> values, T current, void Function(T) set,
          String Function(T) label,
          {String? Function(T)? tip}) =>
      compactChoice(context, values, current, set, label, tip: tip);

  /// A settings row that opens something else.
  ///
  /// **The whole row is the button.** It used to be a label and a hint sitting
  /// beside a small "Open…" button, which made the hit target a fraction of
  /// the row it belonged to and gave every one of these entries two visual
  /// weights to read — the owner: *"the link buttons arent exactly the
  /// clearest things, given they are all to open things i dont see any reason
  /// why we shouldnt just turn that whole block into a button"*.
  ///
  /// Quite so. The words already say what pressing does, so the word "Open"
  /// beside them was saying it twice. What is left is the title, the sentence
  /// under it, and a chevron — the shape everybody already reads as "this
  /// leads somewhere".
  Widget _door(IconData icon, String label, String hint, VoidCallback open) =>
      InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        onTap: open,
        borderRadius: OnoteRadius.smAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          child: Row(children: [
            Icon(icon, size: 16, color: context.surfaces.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(fontSize: 13)),
                    Text(hint,
                        style: TextStyle(
                            fontSize: 11,
                            color: context.surfaces.textDisabled)),
                  ]),
            ),
            Icon(Icons.chevron_right,
                size: 18, color: context.surfaces.textSecondary),
          ]),
        ),
      );

  /// A link out of the app, left-aligned under its group.
  Widget _link(String label, String url) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => PlatformOpen.url(url),
          child: Text(label, style: const TextStyle(fontSize: 12)),
        ),
      );

  String _label(_Group g, L l) => switch (g) {
        _Group.appearance => l.settingsAppearance,
        _Group.writing => l.settingsWriting,
        _Group.connections => l.settingsConnections,
        _Group.help => l.settingsHelp,
        _Group.about => l.settingsAbout,
      };

  IconData _icon(_Group g) => switch (g) {
        _Group.appearance => Icons.palette_outlined,
        _Group.writing => Icons.edit_outlined,
        _Group.connections => Icons.cloud_outlined,
        _Group.help => Icons.help_outline,
        _Group.about => Icons.info_outline,
      };

  /// One entry in the rail. No heading is repeated on the page beside it: the
  /// highlighted entry already says which group is open, and saying it twice
  /// in one dialog is how a page of preferences starts reading like a form.
  /// In the side rail the label takes the room left; in the narrow strip it
  /// is as wide as its words.
  Widget _railLabel(bool strip, Widget text) =>
      strip ? text : Expanded(child: text);

  Widget _railEntry(_Group g, L l, {bool strip = false}) {
    final on = g == _group;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: OnoteRadius.smAll,
        onTap: () => setState(() => _group = g),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: OnoteRadius.smAll,
            color: on ? scheme.primary.withValues(alpha: .12) : null,
          ),
          child: Row(
              mainAxisSize: strip ? MainAxisSize.min : MainAxisSize.max,
              children: [
                Icon(_icon(g),
                    size: 16,
                    color:
                        on ? scheme.primary : context.surfaces.textSecondary),
                const SizedBox(width: 8),
                _railLabel(
                    strip,
                    Text(
                      _label(g, l),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                        color: on ? scheme.primary : null,
                      ),
                    )),
              ]),
        ),
      ),
    );
  }

  /// **A hairline between one setting and the next**, which is the other half
  /// of the mess: *"Please also make it a bit clearer where one setting ends
  /// and the next starts."* A row with a sentence under it and a row with no
  /// sentence read as one run of text otherwise, and the control on the right
  /// is no help in saying which line it belongs to.
  ///
  /// Not around a subheading, which is already a boundary — two of them
  /// together would be a line under a line.
  List<Widget> _ruled(List<Widget> items) {
    final out = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0 && items[i] is! _Subhead && items[i - 1] is! _Subhead) {
        out.add(
            Divider(height: 1, thickness: 1, color: context.surfaces.border));
      }
      out.add(items[i]);
    }
    return out;
  }

  List<Widget> _page(_Group g, L l) => switch (g) {
        _Group.appearance => [
            // The looks. One switch decides whether Openote follows the
            // computer's light/dark setting; the gallery under it is one choice
            // when it does not, and one choice per setting when it does.
            _row(
              l.settingsMatchComputer,
              Switch(
                value: app.matchesComputer,
                onChanged: (on) => app.setMatchComputer(
                    on, MediaQuery.platformBrightnessOf(context)),
              ),
              hint: l.settingsMatchComputerHint,
            ),
            ThemeGallery(app: app),
            // Seasonal decorations: a layer on top of the colours above, never
            // one of them. Off here and it never shows.
            _row(
              l.settingsFestive,
              Switch(
                value: app.festiveDecorations,
                onChanged: app.setFestiveDecorations,
              ),
            ),
            _row(l.settingsSidebarIcons,
                _toggle(app.sidebarIcons, app.setSidebarIcons)),
            // **Interface size: one dropdown, and a line when the window says no.**
            // Zooms the whole window. Never more than the window can hold, so
            // this dialog can always be reached to put it back; when the size
            // chosen is more than that, the line says what is shown instead.
            _row(
              l.settingsUiScale,
              DropdownButtonHideUnderline(
                child: DropdownButton<double>(
                  value: app.uiScale,
                  isDense: true,
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurface),
                  items: [
                    for (final v in kUiScales)
                      DropdownMenuItem(
                          value: v,
                          child: Text(uiScalePercent(v),
                              style: const TextStyle(fontSize: 12))),
                  ],
                  onChanged: (v) => v == null ? null : app.setUiScale(v),
                ),
              ),
              hint: app.effectiveUiScale + 0.001 < app.uiScale
                  ? l.settingsUiScaleLimited(
                      uiScalePercent(app.effectiveUiScale))
                  : l.settingsUiScaleHint,
            ),
            // **Language sits under Appearance, not behind a "Region" page
            // nobody opens.** It is the first thing somebody whose computer
            // is not in English needs, and by then they are reading a dialog
            // they cannot read.
            _row(
              l.settingsLanguage,
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: app.uiLocale?.toLanguageTag() ?? '',
                  isDense: true,
                  style: const TextStyle(fontSize: 12),
                  items: [
                    DropdownMenuItem(
                        value: '',
                        child: Text(l.settingsLanguageAuto,
                            style: const TextStyle(fontSize: 12))),
                    for (final loc in kOnoteLocalesInOrder)
                      DropdownMenuItem(
                          value: loc.toLanguageTag(),
                          child: Text(languageNameOf(loc),
                              style: const TextStyle(fontSize: 12))),
                  ],
                  onChanged: (v) => app
                      .setUiLocale(v == null || v.isEmpty ? null : Locale(v)),
                ),
              ),
            ),
            // No sentence about who translates Openote: the link under it is
            // that sentence, and said it second.
            _link(l.settingsLanguageContribute,
                'https://github.com/icmric/openote/blob/master/CONTRIBUTING.md#ways-to-help-right-now'),
          ],
        _Group.writing => [
            _row(l.settingsSpellCheck,
                _toggle(app.spellCheckEnabled, app.setSpellCheck)),
            // **Four independent switches and a language, in plain words.**
            // Grammar, small-typo fixing and capitals each have their own
            // because people differ on which they want (a student who dislikes
            // being corrected mid-sentence still wants the red underline). On
            // by default; all of them do nothing outside English, and the line
            // under them says so rather than leaving a German reader to wonder.
            // The one sentence that says what all three are for, and that they
            // are English-only: said here once, under the first of them,
            // because a line under each would be three copies of it.
            _row(l.settingsGrammarCheck,
                _toggle(app.grammarCheckEnabled, app.setGrammarCheck),
                hint: l.settingsWritingEnglishOnly),
            _row(l.settingsAutoCorrect,
                _toggle(app.autoCorrectEnabled, app.setAutoCorrect)),
            _row(l.settingsAutoCapitalize,
                _toggle(app.autoCapitalizeEnabled, app.setAutoCapitalize)),
            _row(
              l.settingsSpellLanguage,
              // Capped and ellipsised: the longest name ("English (United
              // Kingdom)") must not push the label off a narrow window.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 170),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: app.spellLanguage,
                    isDense: true,
                    isExpanded: true,
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurface),
                    items: [
                      for (final v in kSpellLanguages)
                        DropdownMenuItem(
                          value: v,
                          child: Text(
                            switch (v) {
                              'system' => l.settingsSpellLanguageSystem,
                              'en-AU' => l.settingsEnglishAU,
                              'en-GB' => l.settingsEnglishGB,
                              'en-US' => l.settingsEnglishUS,
                              'en-CA' => l.settingsEnglishCA,
                              'en-IN' => l.settingsEnglishIN,
                              _ => l.settingsSpellLanguageOther,
                            },
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) =>
                        v == null ? null : app.setSpellLanguage(v),
                  ),
                ),
              ),
            ),
            // **Moved off the Draw tab, and under a heading of their own.**
            // The owner: *"i think that option should be in settings rather
            // than that bar."* Both are hardware preferences somebody sets
            // once and never looks at again, which is what this page is for —
            // and they are about the pen and the screen rather than about
            // writing, which is what the subhead is for.
            _subhead(l.settingsPenAndTouch),
            _row(
                l.settingsPenButton,
                _choice<PenButtonAction>(
                  PenButtonAction.values,
                  app.penButton,
                  app.setPenButton,
                  (v) => v.label(l),
                ),
                hint: l.settingsPenButtonHint),
            _row(l.settingsHoldToErase,
                _toggle(app.holdToErase, app.setHoldToErase),
                hint: l.settingsHoldToEraseHint),
            _row(l.settingsHoldForShape,
                _toggle(app.holdForShape, app.setHoldForShape),
                hint: l.settingsHoldForShapeHint),
            _row(l.settingsScribbleToErase,
                _toggle(app.scribbleToErase, app.setScribbleToErase),
                hint: l.settingsScribbleToEraseHint),
            _row(
                l.settingsTouchDrawing,
                _choice<TouchDrawing>(
                  TouchDrawing.values,
                  app.touchDrawing,
                  app.setTouchDrawing,
                  (v) => v.label(l),
                  tip: (v) => v.tip(l),
                ),
                hint: l.settingsTouchDrawingHint),
          ],
        _Group.connections => [
            if (BackgroundRun.supported)
              _row(l.settingsKeepRunning,
                  _toggle(app.keepRunning, app.setKeepRunning),
                  hint: l.settingsKeepRunningHint),
            // Where each notebook lives and syncs is in the notebook
            // manager now, on that notebook's details.
            _door(
                Icons.sync,
                l.settingsNotebooks,
                l.settingsNotebooksHint,
                () =>
                    showNotebookManager(context, app, focusId: app.notebookId)),
            _door(Icons.dns_outlined, l.settingsServers, l.settingsServersHint,
                () => showServersDialog(context, app)),
            _door(
                Icons.devices_outlined,
                l.serverYourDevices,
                l.yourDevicesHint,
                () => showYourDevicesDialog(context, app)),
            // Two things that cover every notebook rather than one, so they
            // moved here from the old Sync dialog (owner, 25 Nov).
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 4),
              child: ComputerNameField(app: app),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: PullChangesSetting(app: app),
            ),
            _door(
                Icons.smart_toy_outlined,
                l.settingsAi,
                app.mcpEnabled ? l.settingsAiOn : l.settingsAiOff,
                () => showMcpDialog(context, app)),
          ],
        _Group.help => [
            // The welcome flow is the only place that teaches the canvas
            // itself, and it used to be shown exactly once, ever: skip it on
            // the first run — or be the second person to use the machine —
            // and there was no way back to it. A door here is what makes
            // "Skip" a fair offer.
            _door(Icons.school_outlined, l.settingsWelcomeTour,
                l.settingsWelcomeTourHint, () => showOnboarding(context, app)),
            _door(Icons.keyboard_outlined, l.settingsShortcuts,
                keysIn(l, 'Ctrl+/'), () => showShortcutOverlay(context)),
            // The project's issues page. No email address on purpose: a
            // public page gets a reply anyone can read and build on, and
            // does not make one person's inbox the support desk.
            _door(
                Icons.forum_outlined,
                l.settingsReportProblem,
                l.settingsReportProblemHint,
                () => PlatformOpen.url(
                    'https://github.com/icmric/openote/issues')),
            // **The instrument for the pen-buttons report.** It has come back
            // three times from two people on hardware nobody here owns, and
            // each answer has been a guess about what Windows sends. In
            // Settings rather than on the Draw tab because it is for the one
            // conversation where it is needed, not for the toolbar — and
            // under its own heading because it is not something to read.
            _subhead(l.settingsDiagnostics),
            _door(Icons.draw_outlined, l.settingsPenTest, l.settingsPenTestHint,
                () => showPenTestDialog(context)),
          ],
        _Group.about => [
            _row(
              l.settingsVersion(kAppVersion),
              _checking
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : TextButton(
                      onPressed: _checkNow,
                      child: Text(l.settingsCheckUpdates,
                          style: const TextStyle(fontSize: 12)),
                    ),
            ),
            if (_updateNote != null)
              Text(_updateNote!,
                  style: TextStyle(
                      fontSize: 11.5, color: context.surfaces.textDisabled)),
            _link(l.settingsWhatsNew,
                'https://github.com/icmric/openote/releases'),
          ],
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final l = L.of(context);
        // **A narrow window gets the groups as a strip across the top**, not a
        // rail down the side. The rail costs 169 points, and on a phone that
        // leaves the page about 100 points to draw its rows in. The page is
        // the same list either way.
        final size = MediaQuery.sizeOf(context);
        final narrow = size.width < _kNarrow;
        final page = ListView(
          // Keyed by the group, so moving between groups starts the new page
          // at the top rather than at the old one's scroll offset.
          key: ValueKey(_group),
          padding: EdgeInsets.zero,
          children: _ruled(_page(_group, l)),
        );
        return AlertDialog(
          insetPadding: narrow
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 24)
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          title: Text(l.settingsTitle),
          // The page scrolls right down to a line, and the foot sits below it
          // on its own: the same colour on both sides used to make it unclear
          // where the scrolling stopped and the foot began.
          contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          content: SizedBox(
            // **Both fixed, and that is what keeps the dialog still.** A page
            // of three rows and a page of three doors are different heights,
            // and a dialog that resized as you moved down the rail would be a
            // dialog whose rail moved under the pointer. A `SizedBox` takes
            // the smaller of this and what the window leaves, so a small
            // window gets a smaller dialog rather than an overflow, and the
            // height is held to the style guide's section 7h ceiling of 60% of
            // the window, which on a short window is less than this asks for.
            width: narrow ? size.width - 24 - 48 : _kWidth,
            height: math.min(_kHeight, size.height * 0.6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: narrow
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: 40,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  for (final g in _Group.values)
                                    _railEntry(g, l, strip: true),
                                ],
                              ),
                            ),
                            const Divider(height: 9, thickness: 1),
                            Expanded(child: page),
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: 152,
                              child: ListView(
                                padding: EdgeInsets.zero,
                                children: [
                                  for (final g in _Group.values)
                                    _railEntry(g, l),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const VerticalDivider(width: 1, thickness: 1),
                            const SizedBox(width: 8),
                            Expanded(child: page),
                          ],
                        ),
                ),
                // Where the page ends and the foot begins.
                const Divider(height: 1, thickness: 1),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l.commonClose)),
          ],
          actionsPadding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        );
      },
    );
  }
}

/// A heading for a run of settings inside one group. Its own type, so
/// [_SettingsDialogState._ruled] can tell it from a setting and not draw a
/// line against it.
class _Subhead extends StatelessWidget {
  const _Subhead(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 2),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: .4,
            color: context.surfaces.textSecondary,
          ),
        ),
      );
}
