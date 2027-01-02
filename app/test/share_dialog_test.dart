// The Share dialog (style guide §7k): what it shows comes from the server's
// answer, each button sends one change and then shows the answer to it, and
// Stop sharing asks first. A fake server; no network.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_sharing.dart';
import 'package:openote/ui/share_dialog.dart';

import 'support/app.dart';

Map<String, dynamic> _state(
        {bool codes = true,
        bool kim = true,
        bool lou = true,
        bool open = false}) =>
    {
      'codes': [
        if (codes)
          {
            'id': 'c1',
            'short': 'ABCD-EFGH',
            'level': 'read',
            'mode': open ? 'open' : 'approve'
          },
      ],
      'people': [
        {'person': 'p0', 'name': 'Eric', 'level': 'manage', 'owner': true},
        if (kim)
          {'person': 'p1', 'name': 'Kim', 'level': 'write', 'owner': false},
      ],
      'web': {'on': false, 'allowed': true},
      'requests': [
        if (lou) {'id': 'r1', 'name': 'Lou', 'level': 'read', 'created': 0},
      ],
    };

class _Fake implements ShareActions {
  final calls = <String>[];
  Map<String, dynamic> next = _state();
  Future<ShareState> _say(String c) async {
    calls.add(c);
    return ShareState.fromJson(next);
  }

  @override
  String get address => 'https://notes.example';
  @override
  String? get me => 'p0';
  @override
  bool get links => true;
  @override
  Future<List<({String id, String? name})>> roles() async => const [];
  @override
  Future<ShareState> addRole(String role, String level) => _say('role $role $level');
  @override
  Future<ShareState> agree(String role, String? level) => _say('agree $role $level');
  @override
  Future<ShareState> load() => _say('load');
  @override
  Future<ShareState> makeCode(String level, {bool open = false}) =>
      _say('code $level${open ? ' open' : ''}');
  @override
  Future<ShareState> setLevel(String person, String level) =>
      _say('level $person $level');
  @override
  Future<ShareState> remove(String person) => _say('remove $person');
  List<FoundPerson> found = const [];
  Object? findThrows;
  @override
  Future<List<FoundPerson>> find(String text) async {
    calls.add('find $text');
    if (findThrows != null) throw findThrows!;
    return found;
  }

  @override
  Future<ShareState> add(String person, String level) =>
      _say('add $person $level');
  @override
  Future<ShareState> answer(String request, bool yes) =>
      _say('${yes ? 'let in' : 'decline'} $request');
  @override
  Future<ShareState> stop() => _say('stop');
  @override
  Future<ShareState> setDiscover(bool on,
          {String level = 'read', bool open = false, String? audience}) =>
      _say(on
          ? 'find $level${open ? ' open' : ''}${audience == null ? '' : ' for $audience'}'
          : 'private');
  @override
  Future<List<({String id, String name})>> teams() async => const [];
  @override
  Future<ShareState> setWeb(bool on) => _say(on ? 'web on' : 'web off');
  @override
  Future<ShareState> setEnds(DateTime? at) =>
      _say(at == null ? 'ends never' : 'ends set');
  @override
  Future<ShareState> setPasscode(String how) => _say('passcode $how');
}

/// The dialog is taller than the test's default window; every row on screen.
void tall(WidgetTester t) {
  t.view.physicalSize = const Size(1200, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

/// Opens More options, where the code, the web, who can find it and Stop
/// sharing are.
Future<void> more(WidgetTester t) async {
  await t.tap(find.text('More options'));
  await t.pumpAndSettle();
}

/// Kim's level button (Can edit): the last one, after the View | Edit choice.
Finder kimsLevel(String name) => find.widgetWithText(TextButton, name).last;

/// Remove, from the menu behind Kim's level (Can edit).
Future<void> removeKim(WidgetTester t) async {
  await t.tap(kimsLevel('Can edit'));
  await t.pumpAndSettle();
  await t.tap(find.text('Remove'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('shows the codes, who is waiting and who has it, from the server',
      (t) async {
    tall(t);
    final f = _Fake();
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    expect(f.calls, ['load']);
    expect(find.text('Share “Recipes”'), findsOneWidget);
    // One link, for what anyone with it can do. The code is under More options.
    expect(find.text('https://notes.example/j/ABCDEFGH'), findsOneWidget);
    expect(find.text('ABCD-EFGH'), findsNothing);
    await more(t);
    expect(find.text('ABCD-EFGH'), findsOneWidget);
    await t.tap(find.text('Fewer options'));
    await t.pumpAndSettle();
    expect(find.text('Can edit and share'), findsNothing);
    expect(find.text('Lou'), findsOneWidget);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.text('Kim'), findsOneWidget);

    await t.tap(find.text('Let in'));
    await t.pumpAndSettle();
    // No Can edit link yet: choosing Edit offers to make it.
    await t.tap(find.widgetWithText(SegmentedButton<String>, 'Can edit'));
    await t.pumpAndSettle();
    await t.tap(find.text('Make link'));
    await t.pumpAndSettle();
    await removeKim(t);
    expect(f.calls, ['load', 'let in r1', 'code write', 'remove p1']);
  });

  testWidgets('the owner ticks Can also share under Can edit, and unticks it',
      (t) async {
    tall(t);
    final f = _Fake();
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    await t.tap(kimsLevel('Can edit'));
    await t.pumpAndSettle();
    expect(find.text('Can manage'), findsNothing);
    // The server answers with Kim now sharing too.
    f.next['people'] = [
      {'person': 'p0', 'name': 'Eric', 'level': 'manage', 'owner': true},
      {'person': 'p1', 'name': 'Kim', 'level': 'manage', 'owner': false},
    ];
    await t.tap(find.text('Can also share, rename and delete'));
    await t.pumpAndSettle();
    expect(f.calls.last, 'level p1 manage');

    await t.tap(kimsLevel('Can edit and share'));
    await t.pumpAndSettle();
    await t.tap(find.text('Can also share, rename and delete'));
    await t.pumpAndSettle();
    expect(f.calls.last, 'level p1 write');
  });

  testWidgets(
      'Copy code puts only the code on the clipboard and Copy link only the link',
      (t) async {
    tall(t);
    final copied = <String>[];
    t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    final f = _Fake()..next = _state(open: true);
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    final l = L.of(t.element(find.byType(ShareDialog)));
    final code = ShareState.fromJson(f.next).codes.first;
    await t.tap(find.text(l.shareCopyLink));
    await t.pumpAndSettle();
    expect(copied.last,
        'https://notes.example/j/${code.short.replaceAll(RegExp(r'[^0-9A-Z]'), '')}');
    // The code to read out, and the whole invitation, under More options.
    await more(t);
    await t.tap(find.text(l.shareCopyCode));
    await t.pumpAndSettle();
    expect(copied.last, code.short);
    await t.tap(find.text(l.shareCopyInvite));
    await t.pumpAndSettle();
    expect(copied.last, contains('Recipes'));
    expect(copied.last, contains(code.short));
  });

  testWidgets('someone who is in a web browser is tagged beside their name',
      (t) async {
    tall(t);
    final f = _Fake()..next = _state(open: true);
    f.next['people'] = [
      {'person': 'p0', 'name': 'Eric', 'level': 'manage', 'owner': true},
      {
        'person': 'p1',
        'name': 'Kim',
        'level': 'read',
        'owner': false,
        'web': true
      },
    ];
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    expect(find.text('A browser'), findsOneWidget);
  });

  testWidgets(
      'removing someone while the code lets anyone in offers to ask first',
      (t) async {
    tall(t);
    final f = _Fake()..next = _state(open: true);
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    f.next = _state(open: true, kim: false);
    await removeKim(t);
    expect(find.text('Ask before letting people in?'), findsOneWidget);
    expect(find.textContaining('so Kim could join again'), findsOneWidget);
    f.next = _state(kim: false);
    await t.tap(find.text('Ask me first'));
    await t.pumpAndSettle();
    expect(f.calls, ['load', 'remove p1', 'code read']);
    expect(find.text('Anyone with a code, or who finds it, gets in'),
        findsNothing);
  });

  testWidgets('removing someone: no question when the code already asks',
      (t) async {
    tall(t);
    final f = _Fake();
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    await removeKim(t);
    expect(find.text('Ask before letting people in?'), findsNothing);
    expect(f.calls, ['load', 'remove p1']);
  });

  testWidgets('Stop sharing asks first, and is off when nothing is shared',
      (t) async {
    tall(t);
    final f = _Fake();
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    expect(find.text('Stop sharing'), findsNothing);
    await more(t);
    await t.tap(find.text('Stop sharing'));
    await t.pumpAndSettle();
    expect(find.text('Stop sharing “Recipes”?'), findsOneWidget);
    f.next = _state(codes: false, kim: false, lou: false);
    await t.tap(find.text('Stop sharing').last);
    await t.pumpAndSettle();
    expect(f.calls, ['load', 'stop']);
    final stop =
        t.widget<TextButton>(find.widgetWithText(TextButton, 'Stop sharing'));
    expect(stop.onPressed, isNull);
  });

  test('a notebook code says whose notebook it is and what it gives', () {
    final f = ServerLookup.fromAnswer('https://x.example', {
      'scope': 'notebook',
      'org': "Eric's notebooks",
      'notebook': {'title': 'Recipes', 'owner': 'Eric'},
      'level': 'write',
      'mode': 'approve',
      'open': true,
    });
    expect(f.isNotebook, isTrue);
    expect(f.isSpace, isFalse);
    expect(f.title, 'Recipes');
    expect(f.approver, 'Eric');
    expect(f.level, 'write');
    expect(f.needsApproval, isTrue);
  });

  testWidgets('private or discoverable: the choice goes to the server',
      (t) async {
    tall(t);
    final f = _Fake();
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    await more(t);
    expect(find.text('Who can find it'), findsOneWidget);
    expect(find.text('Only people with a code can join'), findsOneWidget);
    f.next = {
      ..._state(),
      'discover': {'level': 'read', 'mode': 'approve'}
    };
    await t.tap(find.text('Discoverable'));
    await t.pumpAndSettle();
    expect(f.calls.last, 'find read');
    expect(find.text('Everyone on this server can see it and join'),
        findsOneWidget);
    // What people who find it can do, beside it.
    f.next = {
      ..._state(),
      'discover': {'level': 'write', 'mode': 'approve'}
    };
    await t.tap(find.widgetWithText(SegmentedButton<String>, 'Can edit').last);
    await t.pumpAndSettle();
    expect(f.calls.last, 'find write');
  });

  testWidgets(
      'one switch lets people in without asking, for every code and the '
      'listing at once', (t) async {
    tall(t);
    final f = _Fake()
      ..next = {
        ..._state(),
        'discover': {'level': 'read', 'mode': 'approve'}
      };
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    await more(t);
    expect(find.text('You let each person in'), findsOneWidget);
    f.next = {
      ..._state(open: true),
      'discover': {'level': 'read', 'mode': 'open'}
    };
    await t.tap(find.byType(Switch).first);
    await t.pumpAndSettle();
    expect(f.calls, ['load', 'code read open', 'find read open']);
    expect(find.text('Anyone with a code, or who finds it, gets in'),
        findsOneWidget);
    // A code made now lets people in the same way.
    await t.tap(find.widgetWithText(SegmentedButton<String>, 'Can edit').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Make link'));
    await t.pumpAndSettle();
    expect(f.calls.last, 'code write open');
  });

  testWidgets('the web switch is off until the owner turns it on', (t) async {
    tall(t);
    final f = _Fake();
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    await more(t);
    expect(find.text('Off. Only the Openote app opens it.'), findsOneWidget);
    await t.tap(find.text('Also open in a web browser'));
    await t.pumpAndSettle();
    expect(f.calls, contains('web on'));
  });

  testWidgets('the link says when it ends and whether it has a passcode',
      (t) async {
    tall(t);
    final f = _Fake();
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    expect(find.text('Never ends'), findsOneWidget);
    expect(find.text('No passcode'), findsOneWidget);
    await t.tap(find.text('Never ends'));
    await t.pumpAndSettle();
    await t.tap(find.text('30 minutes'));
    await t.pumpAndSettle();
    expect(f.calls, contains('ends set'));
    await t.tap(find.text('No passcode'));
    await t.pumpAndSettle();
    await t.tap(find.text('Passcode'));
    await t.pumpAndSettle();
    expect(f.calls, contains('passcode on'));
  });

  testWidgets('a link with a passcode shows it, and makes a new one',
      (t) async {
    tall(t);
    final f = _Fake()
      ..next = ({
        ..._state(),
        'codes': [
          {
            'id': 'c1',
            'short': 'ABCD-EFGH',
            'level': 'read',
            'mode': 'approve',
            'passcode': 'KQ7M2XWD',
            'expires': DateTime.now()
                .add(const Duration(minutes: 20))
                .millisecondsSinceEpoch
          }
        ]
      });
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    expect(find.text('Passcode on'), findsOneWidget);
    expect(find.textContaining('minutes'), findsOneWidget);
    await t.tap(find.text('Passcode on'));
    await t.pumpAndSettle();
    expect(find.text('KQ7M2XWD'), findsOneWidget);
    await t.tap(find.text('New passcode'));
    await t.pumpAndSettle();
    expect(f.calls, contains('passcode new'));
  });

  testWidgets('the owner sees how many opened the link, never who', (t) async {
    tall(t);
    for (final n in [0, 1, 3]) {
      final f = _Fake()
        ..next = ({
          ..._state(),
          'web': {'on': true, 'allowed': true, 'viewer': true, 'watching': n}
        });
      await t.pumpWidget(testApp(Scaffold(
          body: ShareDialog(
              key: ValueKey(n), sharing: f, title: 'Recipes'))));
      await t.pumpAndSettle();
      await more(t);
      expect(find.textContaining('opened it in a browser'),
          n == 0 ? findsNothing : findsOneWidget);
    }
    expect(find.text('3 people have opened it in a browser'), findsOneWidget);
  });

  testWidgets(
      'a server with no web viewer says so, and an admin is taken to add it',
      (t) async {
    tall(t);
    for (final admin in [true, false]) {
      final f = _Fake()
        ..next = ({
          ..._state(),
          'web': {'on': false, 'allowed': false, 'viewer': false}
        });
      await t.pumpWidget(testApp(Scaffold(
          body: ShareDialog(
              key: ValueKey(admin),
              sharing: f,
              title: 'Recipes',
              onAddViewer: admin ? () {} : null))));
      await t.pumpAndSettle();
      await more(t);
      expect(find.textContaining('has no web viewer yet'), findsOneWidget);
      expect(
          find.text('Add web viewer'), admin ? findsOneWidget : findsNothing);
      expect(find.text('Also open in a web browser'), findsNothing);
    }
  });

  testWidgets('Add web viewer closes Share and goes where it is added',
      (t) async {
    tall(t);
    var added = 0;
    final f = _Fake()
      ..next = ({
        ..._state(),
        'web': {'on': false, 'allowed': false, 'viewer': false}
      });
    await t.pumpWidget(testApp(Builder(
        builder: (c) => TextButton(
            onPressed: () =>
                showShareDialog(c, f, 'Recipes', onAddViewer: () => added++),
            child: const Text('open')))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await more(t);
    await t.tap(find.text('Add web viewer'));
    await t.pumpAndSettle();
    expect(added, 1);
    expect(find.byType(ShareDialog), findsNothing);
  });

  testWidgets(
      'typing a name finds people already on the server, and Add adds them',
      (t) async {
    tall(t);
    final f = _Fake()
      ..found = const [FoundPerson('p9', 'Sam Nguyen', 's***@school.example')];
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    // One letter is not a search.
    await t.enterText(find.byType(TextField), 's');
    await t.pump(const Duration(milliseconds: 600));
    expect(f.calls, ['load']);
    await t.enterText(find.byType(TextField), 'sam');
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle();
    expect(f.calls.last, 'find sam');
    expect(find.text('Sam Nguyen'), findsOneWidget);
    expect(find.text('s***@school.example'), findsOneWidget);
    await t.tap(find.widgetWithText(OutlinedButton, 'Add'));
    await t.pumpAndSettle();
    expect(f.calls.last, 'add p9 read');
    // The box is empty again and the toast says who was added.
    expect(find.text('Sam Nguyen'), findsNothing);
    expect(find.text('Sam Nguyen added'), findsOneWidget);
  });

  testWidgets('what the person can do is chosen when adding', (t) async {
    tall(t);
    final f = _Fake()..found = const [FoundPerson('p9', 'Sam Nguyen', null)];
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'sam');
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(SegmentedButton<String>, 'Can edit').first);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(OutlinedButton, 'Add'));
    await t.pumpAndSettle();
    expect(f.calls.last, 'add p9 write');
  });

  testWidgets('a server too old to search says it needs an update', (t) async {
    tall(t);
    final f = _Fake()..findThrows = const ServerNeedsUpdate();
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'sam');
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle();
    expect(find.textContaining('needs an update'), findsOneWidget);
    expect(find.textContaining('No one on this server matches'), findsNothing);
  });

  testWidgets('nobody found says so, and that the link is how they join',
      (t) async {
    tall(t);
    final f = _Fake();
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'zed');
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle();
    expect(
        find.textContaining('No one on this server matches'), findsOneWidget);
  });

  testWidgets('no web switch when the server does not allow it', (t) async {
    tall(t);
    final f = _Fake()
      ..next = ({
        ..._state(),
        'web': {'on': false, 'allowed': false}
      });
    await t.pumpWidget(
        testApp(Scaffold(body: ShareDialog(sharing: f, title: 'Recipes'))));
    await t.pumpAndSettle();
    await more(t);
    expect(find.text('Also open in a web browser'), findsNothing);
  });
}
