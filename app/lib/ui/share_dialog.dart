/// **Share**: a notebook on a server, with other people, to view or to edit
/// (style guide §7k; docs/server/14 §3.2, §3.3).
///
/// On an organisation's server there is no link: people and roles are added
/// by name (docs/server/30-roles.md §4). On a personal one:
///
/// One link with Copy link and what anyone with it can do (view or edit),
/// the people waiting to be let in, the people who have it, and under More
/// options the code to read out, the web, who can find it and Stop sharing. Every change is sent to the server
/// and the dialog then shows what the server says, never a guess.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../l10n/planner_words.dart';
import '../sync/device_label.dart';
import '../sync/server_sharing.dart';
import '../theme/tokens.dart';
import 'compact_choice.dart';
import 'onote_dialog.dart';
import 'toast.dart';
import 'server_calls.dart';
import 'server_roles.dart' show roleName;

Future<void> showShareDialog(
        BuildContext context, ShareActions sharing, String title,
        {VoidCallback? onAddViewer}) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) =>
          ShareDialog(sharing: sharing, title: title, onAddViewer: onAddViewer),
    );

class ShareDialog extends StatefulWidget {
  const ShareDialog(
      {super.key,
      required this.sharing,
      required this.title,
      this.debugState,
      this.onAddViewer});
  final ShareActions sharing;

  /// The notebook's name.
  final String title;

  /// For the screenshots and tests: show this instead of asking the server.
  final ShareState? debugState;

  /// Takes an admin to where a server gets its web viewer; null for anyone
  /// else, who is only told it is missing.
  final VoidCallback? onAddViewer;

  @override
  State<ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<ShareDialog> with ServerCalls {
  ShareState? _state;

  /// The teams that may be named as who finds a notebook (none on a server
  /// without teams, or when the server would not say).
  List<({String id, String name})> _teams = const [];

  final _findCtl = TextEditingController();
  Timer? _findTimer;

  /// What the last search found; null until something of two letters or more
  /// is typed.
  List<FoundPerson>? _found;

  /// The roles this server has, and the ones the last search found.
  List<({String id, String? name})> _roles = const [];
  List<({String id, String? name})> _foundRoles = const [];

  /// What a person added from the search can do; Can view until chosen.
  String _addLevel = 'read';

  /// The server could not search: it has to be updated first.
  bool _tooOld = false;

  @override
  void dispose() {
    _findTimer?.cancel();
    _findCtl.dispose();
    super.dispose();
  }

  /// A search a moment after the typing stops, so each letter is not a call.
  void _typed(String text) {
    _findTimer?.cancel();
    final q = text.trim();
    if (q.length < 2) {
      setState(() {
        _found = null;
        _foundRoles = const [];
      });
      return;
    }
    _findTimer = Timer(const Duration(milliseconds: 450), () async {
      List<FoundPerson> r;
      var old = false;
      try {
        r = await widget.sharing.find(q);
      } on ServerNeedsUpdate {
        r = const [];
        old = true;
      } catch (_) {
        r = const [];
      }
      if (!mounted || _findCtl.text.trim() != q) return;
      final l = L.of(context);
      setState(() {
        _found = r;
        final have = {
          for (final x in _state?.roles ?? const <ShareRole>[])
            if (!x.byCollection) x.id
        };
        _foundRoles = [
          for (final x in _roles)
            if (!have.contains(x.id) &&
                roleName(l, x.id, x.name)
                    .toLowerCase()
                    .contains(q.toLowerCase()))
              x
        ];
        _tooOld = old;
      });
    });
  }

  Future<void> _add(FoundPerson p) =>
      _addAs(p.name, () => widget.sharing.add(p.id, _addLevel));

  Future<void> _addAs(String name, Future<ShareState> Function() add) async {
    final l = L.of(context);
    final m = ScaffoldMessenger.maybeOf(context);
    final ok = await _run(add);
    if (!ok || !mounted) return;
    _findCtl.clear();
    setState(() {
      _found = null;
      _foundRoles = const [];
    });
    m?.showToast(SnackBar(content: Text(l.shareAddedToast(name))));
  }

  /// **Add people**: type a name (or a whole email address or member id) and
  /// whoever is already on this server and matches can be added at once.
  Widget _addBox() {
    final l = L.of(context);
    final found = _found;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        controller: _findCtl,
        onChanged: _typed,
        decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search, size: OnoteIcon.sm),
            hintText:
                _roles.isEmpty ? l.shareAddPeople : l.shareAddPeopleRoles),
      ),
      if (found != null && found.isEmpty && _foundRoles.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
              _tooOld
                  ? l.shareFindOld
                  : widget.sharing.links
                      ? l.shareFindNone
                      : l.serverPeopleNone,
              style: OnoteType.small.quiet(context)),
        ),
      if (found != null && (found.isNotEmpty || _foundRoles.isNotEmpty))
        DialogSplit(
          words: Text(l.shareAddAs, style: OnoteType.small.quiet(context)),
          actions: [
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 'read', label: Text(l.serverCanView)),
                ButtonSegment(value: 'write', label: Text(l.serverCanEdit)),
              ],
              selected: {_addLevel},
              onSelectionChanged: (v) => setState(() => _addLevel = v.first),
            ),
          ],
        ),
      for (final r in _foundRoles)
        DialogRow(roleName(l, r.id, r.name), lines: [
          l.shareRoleTag
        ], actions: [
          OutlinedButton(
              onPressed: isBusy()
                  ? null
                  : () => _addAs(roleName(l, r.id, r.name),
                      () => widget.sharing.addRole(r.id, _addLevel)),
              child: Text(l.shareAdd)),
        ]),
      if (found != null)
        for (final p in found)
          DialogRow(p.name, lines: [
            if (p.hint != null) p.hint!
          ], actions: [
            OutlinedButton(
                onPressed: isBusy() ? null : () => _add(p),
                child: Text(l.shareAdd)),
          ]),
      const SizedBox(height: 12),
    ]);
  }

  @override
  void initState() {
    super.initState();
    _state = widget.debugState;
    if (_state == null) {
      _run(widget.sharing.load);
      widget.sharing.teams().then((t) {
        if (mounted) setState(() => _teams = t);
      }, onError: (_) {});
      widget.sharing.roles().then((r) {
        if (mounted) setState(() => _roles = r);
      }, onError: (_) {});
    }
  }

  Future<bool> _run(Future<ShareState> Function() f) => run(() async {
        final s = await f();
        if (mounted) setState(() => _state = s);
      });

  String _levelName(L l, String level) => switch (level) {
        'manage' => l.serverCanManage,
        'write' => l.serverCanEdit,
        _ => l.serverCanView,
      };

  String _linkOf(ShareCode c) =>
      c.link ??
      '${widget.sharing.address.replaceFirst(RegExp(r'/+$'), '')}/j/${c.short.replaceAll(RegExp(r'[^0-9A-Z]'), '')}';

  /// Puts [text] on the clipboard and says what was copied: the code alone,
  /// the link alone, or a whole invitation.
  Future<void> _copy(String text, String said) async {
    final m = ScaffoldMessenger.maybeOf(context);
    await Clipboard.setData(ClipboardData(text: text));
    m?.showToast(SnackBar(content: Text(said)));
  }

  /// Which level the link and the code give: what **anyone with the link
  /// can** do. Starts on what the notebook already has, view first.
  String? _levelPicked;
  bool _more = false;

  String get _level {
    final st = _state;
    final picked = _levelPicked;
    if (picked != null) return picked;
    if (st != null &&
        st.codeFor('read') == null &&
        st.codeFor('write') != null) {
      return 'write';
    }
    return 'read';
  }

  bool _passOpen = false;

  /// The whole invitation: the link and code, and the passcode when there is
  /// one (sent in the same message, or on its own by hand).
  String _invite(ShareCode c) {
    final l = L.of(context);
    final text = l.shareCopyLinkText(widget.title, _linkOf(c), c.short);
    return c.passcode == null
        ? text
        : '$text\n${l.sharePasscodeLine(c.passcode!)}';
  }

  /// When the link ends, in words: in minutes or hours while it is near,
  /// else the date and time.
  String _endsText(L l, ShareCode c) {
    final ends = c.ends;
    if (c.ended) return l.shareEnded;
    if (ends == null) return l.shareEndsNever;
    final left = DateTime.fromMillisecondsSinceEpoch(ends).difference(DateTime.now());
    if (left.inMinutes < 60) {
      return l.shareEndsMinutes(left.inMinutes < 1 ? 1 : left.inMinutes);
    }
    if (left.inHours < 24) return l.shareEndsHours((left.inMinutes / 60).ceil());
    final at = DateTime.fromMillisecondsSinceEpoch(ends);
    return l.shareEndsOn(dateTimeIn(l, at));
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final day = await showDatePicker(
        context: context,
        initialDate: now.add(const Duration(days: 7)),
        firstDate: now,
        lastDate: now.add(const Duration(days: 365)));
    if (day == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 17, minute: 0));
    if (time == null || !mounted) return;
    final at = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    await _run(() => widget.sharing.setEnds(at));
  }

  /// One quiet line under the link: when it ends, and whether it has a
  /// passcode. Each part opens its own small choice.
  Widget _linkFacts(ShareCode code) {
    final l = L.of(context);
    final on = code.passcode != null;
    Future<void> inFor(Duration d) =>
        _run(() => widget.sharing.setEnds(DateTime.now().add(d)));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        MenuAnchor(
          builder: (context, controller, _) => TextButton(
              onPressed: isBusy()
                  ? null
                  : () => controller.isOpen
                      ? controller.close()
                      : controller.open(),
              child: Text(_endsText(l, code))),
          menuChildren: [
            MenuItemButton(
                onPressed: () => _run(() => widget.sharing.setEnds(null)),
                child: Text(l.shareEndsNeverItem)),
            MenuItemButton(
                onPressed: () => inFor(const Duration(minutes: 30)),
                child: Text(l.shareEnds30m)),
            MenuItemButton(
                onPressed: () => inFor(const Duration(hours: 6)),
                child: Text(l.shareEnds6h)),
            MenuItemButton(
                onPressed: () => inFor(const Duration(days: 1)),
                child: Text(l.shareEnds1d)),
            MenuItemButton(
                onPressed: () => inFor(const Duration(days: 7)),
                child: Text(l.shareEnds1w)),
            MenuItemButton(
                onPressed: () => inFor(const Duration(days: 30)),
                child: Text(l.shareEnds1mo)),
            MenuItemButton(onPressed: _pickDate, child: Text(l.shareEndsPick)),
          ],
        ),
        Text('·', style: OnoteType.small.quiet(context)),
        TextButton(
            onPressed: () => setState(() => _passOpen = !_passOpen),
            child: Text(on ? l.sharePasscodeOn : l.shareNoPasscode)),
      ]),
      if (_passOpen) ...[
        DialogSwitch(
          title: l.sharePasscodeTitle,
          hint: l.sharePasscodeHint,
          value: on,
          onChanged: isBusy()
              ? null
              : (v) => _run(() => widget.sharing.setPasscode(v ? 'on' : 'off')),
        ),
        if (on)
          DialogSplit(
            words: SelectableText(code.passcode!,
                maxLines: 1,
                style: OnoteType.mono.copyWith(fontSize: 20, letterSpacing: 3)),
            wide: false,
            actions: [
              TextButton(
                  onPressed: () =>
                      _copy(code.passcode!, l.sharePasscodeCopied),
                  child: Text(l.commonCopy)),
              Tooltip(
                message: l.sharePasscodeNewTip,
                child: TextButton(
                    onPressed: isBusy()
                        ? null
                        : () => _run(() => widget.sharing.setPasscode('new')),
                    child: Text(l.sharePasscodeNew)),
              ),
            ],
          ),
      ],
    ]);
  }

  /// The link, with Copy link beside it, and what anyone who has it can do.
  /// With no link yet, one button makes it.
  Widget _linkBlock() {
    final l = L.of(context);
    final code = _state?.codeFor(_level);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DecoratedBox(
        decoration: BoxDecoration(
            color: context.surfaces.chrome2,
            borderRadius: BorderRadius.circular(OnoteRadius.lg)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
          child: Row(children: [
            Icon(Icons.link,
                size: OnoteIcon.sm, color: context.surfaces.textSecondary),
            const SizedBox(width: 8),
            Expanded(
                child: code == null
                    ? Text(l.shareNoLink, style: OnoteType.small.quiet(context))
                    : SelectableText(_linkOf(code),
                        maxLines: 1, style: OnoteType.small.quiet(context))),
            const SizedBox(width: 8),
            if (code == null)
              FilledButton.tonal(
                  onPressed: isBusy()
                      ? null
                      : () => _run(
                          () => widget.sharing.makeCode(_level, open: _open)),
                  child: Text(l.shareMakeLink))
            else
              FilledButton.tonal(
                  onPressed: () => _copy(_linkOf(code), l.shareLinkCopied),
                  child: Text(l.shareCopyLink)),
          ]),
        ),
      ),
      if (code != null) _linkFacts(code),
      const SizedBox(height: 8),
      DialogSplit(
        words:
            Text(l.shareAnyoneWithLink, style: OnoteType.small.quiet(context)),
        wide: false,
        actions: [
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: 'read', label: Text(l.serverCanView)),
              ButtonSegment(value: 'write', label: Text(l.serverCanEdit)),
            ],
            selected: {_level},
            onSelectionChanged:
                isBusy() ? null : (v) => setState(() => _levelPicked = v.first),
          ),
        ],
      ),
    ]);
  }

  /// Under **More options**: the code to read out (the same way in as the
  /// link), then everything a teacher rarely needs.
  Widget _moreBlock() {
    final l = L.of(context);
    final code = _state?.codeFor(_level);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (code != null) ...[
        DialogHeading(l.shareReadOut),
        DialogSplit(
          words: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: SelectableText(code.short,
                  maxLines: 1,
                  style:
                      OnoteType.mono.copyWith(fontSize: 22, letterSpacing: 3))),
          wide: false,
          actions: [
            TextButton.icon(
                onPressed: () => _copy(code.short, l.shareCodeCopied),
                icon: const Icon(Icons.copy, size: OnoteIcon.sm),
                label: Text(l.shareCopyCode)),
            IconButton(
                tooltip: l.shareNewCodeTip,
                icon: const Icon(Icons.refresh, size: OnoteIcon.sm),
                onPressed: isBusy()
                    ? null
                    : () => _run(() =>
                        widget.sharing.makeCode(_level, open: code.open))),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
              onPressed: () => _copy(
                  _invite(code),
                  l.shareInviteCopied),
              icon: const Icon(Icons.mail_outline, size: OnoteIcon.sm),
              label: Text(l.shareCopyInvite)),
        ),
      ],
      // Without a link, letting people in is only about who finds it.
      if (widget.sharing.links || _state?.discover != null) _openRow(),
      if (widget.sharing.links) _webRow(),
      DialogHeading(l.shareFindHeading),
      _findRows(),
    ]);
  }

  /// Whether people get in without asking: on when any way in lets them, so
  /// an open door is never shown as shut. With no way in yet, what the owner
  /// last chose here, for the first code or listing.
  bool get _open {
    final st = _state;
    if (st == null) return _openWanted;
    final ways = [
      for (final c in st.codes) c.open,
      if (st.discover != null) st.discover!.open,
    ];
    return ways.isEmpty ? _openWanted : ways.any((o) => o);
  }

  bool _openWanted = false;

  /// **Let people in without asking**, for every way in at once: both codes
  /// and the listing. A code that changes how it lets people in is a new
  /// code (the old one stops working), as the switch's tooltip says.
  Future<void> _setOpen(bool on) async {
    setState(() => _openWanted = on);
    final st = _state;
    if (st == null) return;
    // Every way in as it was when the switch was pressed.
    final d = st.discover;
    for (final c in st.codes) {
      if (c.open == on) continue;
      await _run(() => widget.sharing.makeCode(c.level, open: on));
      if (error != null || !mounted) return;
    }
    if (d != null && d.open != on) {
      await _run(() => widget.sharing
          .setDiscover(true, level: d.level, open: on, audience: d.audience));
    }
  }

  Widget _openRow() {
    final l = L.of(context);
    return Tooltip(
      message: l.shareOpenTip,
      child: DialogSwitch(
        title: l.shareLetInWithoutAsking,
        hint: _open ? l.shareOpenAll : l.shareAskEach,
        value: _open,
        onChanged: isBusy() ? null : _setOpen,
      ),
    );
  }

  /// **Also open in a web browser**: off unless the owner turns it on, and
  /// only offered when the server allows it at all. Browsers only ever read.
  Widget _webRow() {
    final l = L.of(context);
    final w = _state?.web;
    if (w != null && !w.allowed && !w.viewer) {
      // Said, not left out: links open in Openote only until the server has
      // the viewer, and an admin can add it from here.
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child:
              Text(l.shareWebNoViewer, style: OnoteType.small.quiet(context)),
        ),
        if (widget.onAddViewer != null)
          TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                widget.onAddViewer!();
              },
              icon: const Icon(Icons.public, size: OnoteIcon.sm),
              label: Text(l.serverAddViewer)),
      ]);
    }
    if (w == null || !w.allowed) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      DialogSwitch(
        title: l.shareWebTitle,
        hint: w.on ? (_open ? l.shareWebOnOpen : l.shareWebOn) : l.shareWebOff,
        value: w.on,
        onChanged:
            isBusy() ? null : (on) => _run(() => widget.sharing.setWeb(on)),
      ),
      // Only a count: people who open a view link give no name.
      if (w.on && w.watching > 0)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(l.shareWatching(w.watching),
              style: OnoteType.small.quiet(context)),
        ),
    ]);
  }

  /// **Who can find it**: private (only a code lets people in) or
  /// discoverable to everyone already on the server. Two words side by side,
  /// so both choices are always in view; the line under says what the chosen
  /// one means.
  Widget _findRows() {
    final l = L.of(context);
    final d = _state?.discover;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DialogSplit(
        words: Text(d == null ? l.sharePrivateHint : l.shareDiscoverableHint,
            style: OnoteType.small.quiet(context)),
        wide: true,
        actions: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(l.sharePrivate)),
              ButtonSegment(value: true, label: Text(l.shareDiscoverable)),
            ],
            selected: {d != null},
            onSelectionChanged: isBusy()
                ? null
                : (v) {
                    final on = v.first;
                    if (on == (d != null)) return;
                    _run(() => widget.sharing.setDiscover(on, open: _open));
                  },
          ),
        ],
      ),
      if (d != null)
        DialogSplit(
          words: Text(l.shareFindersCan, style: OnoteType.uiStrong),
          wide: true,
          actions: [
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 'read', label: Text(l.serverCanView)),
                ButtonSegment(value: 'write', label: Text(l.serverCanEdit)),
              ],
              selected: {d.level},
              onSelectionChanged: isBusy()
                  ? null
                  : (v) {
                      if (v.first == d.level) return;
                      _run(() => widget.sharing.setDiscover(true,
                          level: v.first, open: d.open, audience: d.audience));
                    },
            ),
          ],
        ),
      if (d != null && _teams.isNotEmpty)
        DialogSplit(
          words: Text(l.shareFoundBy, style: OnoteType.uiStrong),
          actions: [
            compactChoice<String>(
                context, ['', for (final t in _teams) t.id], d.audience ?? '',
                (v) {
              if (isBusy()) return;
              _run(() => widget.sharing.setDiscover(true,
                  level: d.level,
                  open: d.open,
                  audience: v.isEmpty ? null : v));
            },
                (v) => v.isEmpty
                    ? l.shareFoundByAll
                    : _teams.where((t) => t.id == v).firstOrNull?.name ?? v),
          ],
        ),
    ]);
  }

  Widget _requestRow(ShareRequest r) {
    final l = L.of(context);
    return DialogRow(
      r.name,
      lines: [
        [
          r.level == 'write'
              ? l.shareAskedEdit(askedWhenIn(l, r.at))
              : l.shareAskedView(askedWhenIn(l, r.at)),
          DeviceLabels.kindOf(l, r.platform),
        ].whereType<String>().join(' · '),
      ],
      actions: [
        OutlinedButton(
            onPressed: isBusy()
                ? null
                : () => _run(() => widget.sharing.answer(r.id, true)),
            child: Text(l.shareLetIn)),
        const SizedBox(width: 4),
        TextButton(
            onPressed: isBusy()
                ? null
                : () => _run(() => widget.sharing.answer(r.id, false)),
            child: Text(l.shareDecline)),
      ],
    );
  }

  /// Whether this person owns the notebook, as the server lists it. Not
  /// known counts as not the owner.
  bool get _iAmOwner {
    final me = widget.sharing.me;
    return me != null &&
        (_state?.people.any((x) => x.owner && x.id == me) ?? false);
  }

  /// One person: their name, and what they can do as a quiet button whose
  /// menu changes it or removes them. One control per row, not a dropdown
  /// beside a button.
  Widget _personRow(SharePerson p) {
    final l = L.of(context);
    return DialogRow(p.name, lines: [
      if (p.web) l.deviceBrowser,
    ], actions: [
      if (p.owner)
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Text(l.shareOwner, style: OnoteType.small.quiet(context)),
        )
      else
        MenuAnchor(
          builder: (context, controller, _) => TextButton.icon(
            onPressed: isBusy()
                ? null
                : () =>
                    controller.isOpen ? controller.close() : controller.open(),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_drop_down, size: OnoteIcon.sm),
            label: Text(_levelName(l, p.level)),
          ),
          menuChildren: [
            for (final v in const ['read', 'write'])
              MenuItemButton(
                leadingIcon: Icon(
                    // Can edit and share is also Can edit.
                    v == p.level || (v == 'write' && p.level == 'manage')
                        ? Icons.check
                        : null,
                    size: OnoteIcon.sm),
                onPressed: v == p.level || (v == 'write' && p.level == 'manage')
                    ? null
                    : () => _run(() => widget.sharing.setLevel(p.id, v)),
                child: Text(_levelName(l, v)),
              ),
            // Only someone who can edit can also share, and only the owner
            // gives that (owner, 22 Dec 2026: "manage" read as a button to
            // manage the person, so it is a tick under Can edit).
            if (_iAmOwner)
              CheckboxMenuButton(
                value: p.level == 'manage',
                onChanged: p.level == 'read'
                    ? null
                    : (on) => _run(() => widget.sharing
                        .setLevel(p.id, on == true ? 'manage' : 'write')),
                child: Text(l.shareAlsoManage),
              ),
            const Divider(height: 8),
            MenuItemButton(
              leadingIcon:
                  const Icon(Icons.person_remove_outlined, size: OnoteIcon.sm),
              onPressed: () => _remove(p),
              child: Text(l.shareRemove),
            ),
          ],
        ),
    ]);
  }

  /// A role that has the notebook. One shared with by name is changed and
  /// removed like a person; one that comes through the collection waits for
  /// the owner, who can also take it back.
  Widget _roleRow(ShareRole r) {
    final l = L.of(context);
    final subject = 'role:${r.id}';
    return DialogRow(roleName(l, r.id, r.name), lines: [
      r.byCollection ? l.shareByCollection : l.shareRoleTag
    ], actions: [
      if (r.byCollection && !_iAmOwner)
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Text(
              r.agreed == null ? l.shareWaiting : _levelName(l, r.agreed!),
              style: OnoteType.small.quiet(context)),
        )
      else if (r.byCollection && r.waits) ...[
        Text(_levelName(l, r.level), style: OnoteType.small.quiet(context)),
        const SizedBox(width: 8),
        OutlinedButton(
            onPressed: isBusy()
                ? null
                : () => _run(() => widget.sharing.agree(r.id, r.level)),
            child: Text(l.shareLetIn)),
      ] else
        MenuAnchor(
          builder: (context, controller, _) => TextButton.icon(
            onPressed: isBusy()
                ? null
                : () =>
                    controller.isOpen ? controller.close() : controller.open(),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_drop_down, size: OnoteIcon.sm),
            label: Text(_levelName(l, r.level)),
          ),
          menuChildren: [
            if (!r.byCollection) ...[
              for (final v in const ['read', 'write'])
                MenuItemButton(
                  leadingIcon: Icon(v == r.level ? Icons.check : null,
                      size: OnoteIcon.sm),
                  onPressed: v == r.level
                      ? null
                      : () => _run(() => widget.sharing.setLevel(subject, v)),
                  child: Text(_levelName(l, v)),
                ),
              const Divider(height: 8),
            ],
            MenuItemButton(
              leadingIcon:
                  const Icon(Icons.person_remove_outlined, size: OnoteIcon.sm),
              onPressed: () => _run(() => r.byCollection
                  ? widget.sharing.agree(r.id, null)
                  : widget.sharing.remove(subject)),
              child: Text(l.shareRemove),
            ),
          ],
        ),
    ]);
  }

  /// **Remove someone, and close the door behind them when it is open**
  /// (owner, 18 Dec 2026: "There are legitimate reasons where someone might
  /// be removed and rejoin. Maybe we have a prompt in there though when
  /// removing them to enable join approvals if it is off"). A code that lets
  /// anyone in still works for the person removed, so the owner is asked
  /// whether to let people in themselves from now on. Yes makes each open
  /// code ask first, which also changes it.
  Future<void> _remove(SharePerson p) async {
    await _run(() => widget.sharing.remove(p.id));
    final open = [
      for (final c in _state?.codes ?? const <ShareCode>[])
        if (c.open) c.level
    ];
    if (!mounted || error != null || open.isEmpty) return;
    final l = L.of(context);
    final ok = await confirmAction(context,
        title: l.shareAskFirstTitle,
        body: l.shareAskFirstBody(p.name),
        confirm: l.shareAskFirst);
    if (!ok || !mounted) return;
    for (final level in open) {
      await _run(() => widget.sharing.makeCode(level, open: false));
      if (error != null || !mounted) return;
    }
  }

  Future<void> _stop() async {
    final l = L.of(context);
    final ok = await confirmAction(context,
        title: l.shareStopTitle(widget.title),
        body: l.shareStopBody,
        confirm: l.shareStop,
        danger: true);
    if (ok && mounted) await _run(widget.sharing.stop);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final st = _state;
    final shared = st != null &&
        (st.codes.isNotEmpty ||
            st.discover != null ||
            st.requests.isNotEmpty ||
            st.roles.any((r) => r.agreed != null) ||
            st.people.any((p) => !p.owner));
    return AlertDialog(
      title: Text(l.shareTitle(widget.title)),
      content: DialogBody(
        width: 480,
        loading: st == null && error == null,
        error: error,
        children: [
          if (st != null) ...[
            _addBox(),
            if (widget.sharing.links) _linkBlock(),
            if (st.requests.isNotEmpty) ...[
              DialogHeading(l.shareWaiting),
              ...st.requests.map(_requestRow),
            ],
            DialogHeading(l.sharePeople),
            ...st.people.map(_personRow),
            ...st.roles.map(_roleRow),
            if (_more) _moreBlock(),
          ],
        ],
      ),
      actions: [
        Row(children: [
          TextButton(
              onPressed: () => setState(() => _more = !_more),
              child: Text(_more ? l.shareFewerOptions : l.shareMoreOptions)),
          if (_more)
            TextButton(
                style: TextButton.styleFrom(
                    foregroundColor: context.surfaces.danger),
                onPressed: isBusy() || !shared ? null : _stop,
                child: Text(l.shareStop)),
          const Spacer(),
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonDone)),
        ]),
      ],
    );
  }
}
