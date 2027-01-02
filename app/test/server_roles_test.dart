// Roles on an organisation's server (docs/server/30-roles.md): the list, one
// role, one person, and a notebook shared with a role. A made-up server; the
// real one is asked by "roles:" in server_e2e_test.dart.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/sync/server_client.dart' show ServerProblem;
import 'package:openote/sync/server_sharing.dart';
import 'package:openote/ui/server_people_dialog.dart';
import 'package:openote/ui/server_roles.dart';
import 'package:openote/ui/share_dialog.dart';

import 'support/app.dart';

Map<String, dynamic> _roles() => {
      'default': 'member',
      'admins': 1,
      'permissions': ['notebooks.make', 'people.see', 'later.tick'],
      'items': [
        {'id': 'member', 'name': null, 'people': 3, 'removable': false, 'can': ['notebooks.make'], 'opens': []},
        {'id': 'guest', 'name': null, 'people': 0, 'removable': true, 'can': [], 'opens': []},
        {
          'id': 'maths',
          'name': 'Maths staff',
          'people': 2,
          'removable': true,
          // members.edit is not shown, and a newer server's tick has no words here.
          'can': ['people.see', 'members.edit', 'later.tick'],
          'opens': [
            {'collection': 'c1', 'level': 'read'}
          ]
        },
      ]
    };

void main() {
  late List<(String, String, Object?)> calls;
  ServerProblem? refuse;
  var people = <Map<String, dynamic>>[];

  Future<Map<String, dynamic>> call(String m, String p, {Object? body}) async {
    calls.add((m, p, body));
    if (m != 'GET' && refuse != null) throw refuse!;
    if (m == 'PUT' && p.endsWith('/roles')) {
      final asked = ((body! as Map)['roles'] as List).cast<String>();
      return {'roles': asked.isEmpty ? ['member'] : asked};
    }
    if (m != 'GET') return const {};
    return switch (p) {
      '/api/v1/org/roles' => _roles(),
      '/api/v1/collections' => {
          'items': [
            {'id': 'c1', 'name': 'Resources'},
            {'id': 'c2', 'name': 'Year 9'},
          ]
        },
      '/api/v1/org/sign-in/rules' => {
          'items': [
            {'domain': 'staff.school.edu', 'role': 'maths'}
          ]
        },
      '/api/v1/org/people' => {'items': people},
      _ => const {'items': []},
    };
  }

  Future<L> show(WidgetTester t, Widget w) async {
    t.view.physicalSize = const Size(1200, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(testApp(Scaffold(body: w)));
    await t.pumpAndSettle();
    return L.of(t.element(find.byWidget(w)));
  }

  Iterable<(String, String, Object?)> sent() => calls.where((c) => c.$1 != 'GET');

  setUp(() {
    calls = [];
    refuse = null;
    people = [
      {'id': 'me', 'name': 'Alex', 'role': 'admin', 'roles': ['admin'], 'status': 'active'},
      {'id': 'p2', 'name': 'Sam', 'role': 'member', 'roles': ['member', 'maths'], 'status': 'active'},
      {'id': 'p3', 'name': 'Kim', 'role': 'member', 'roles': ['guest'], 'status': 'active'},
      for (final n in ['Lou', 'Ari'])
        {'id': n, 'name': n, 'role': 'member', 'roles': ['member'], 'status': 'active'},
    ];
  });

  testWidgets('saving a role sends only what changed, and never loses a tick it has no words for', (t) async {
    await show(t, RolesPage(call: call));
    await t.tap(find.text('Open').last);
    await t.pumpAndSettle();
    expect(find.text('later.tick'), findsNothing);
    await t.tap(find.text('Make notebooks'));
    await t.pump();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final (m, p, body) = sent().single;
    expect((m, p), ('PATCH', '/api/v1/org/roles/maths'));
    expect((body! as Map).keys, ['can']);
    expect((body as Map)['can'],
        unorderedEquals(['people.see', 'members.edit', 'later.tick', 'notebooks.make']));
  });

  testWidgets('a role nobody changed is not sent, so Member keeps following the settings', (t) async {
    await show(t, RolesPage(call: call));
    await t.tap(find.text('Open').first);
    await t.pumpAndSettle();
    // One that came with the server cannot be deleted when it says so.
    expect(find.text('Delete role'), findsNothing);
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.byType(RoleDialog), findsNothing);
    expect(sent(), isEmpty);
  });

  testWidgets('a collection is added to what it opens, to view until someone says edit', (t) async {
    await show(t, RolesPage(call: call));
    await t.tap(find.text('New role'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Year 9 staff');
    await t.tap(find.text('Add collection'));
    await t.pumpAndSettle();
    await t.tap(find.text('Year 9').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(sent().single.$1, 'POST');
    expect(sent().single.$3, {
      'name': 'Year 9 staff',
      'can': <String>[],
      'opens': [
        {'collection': 'c2', 'level': 'read'}
      ],
    });
  });

  testWidgets('a refusal stays in the window, in its own words', (t) async {
    refuse = ServerProblem('bad_request', status: 400, extra: const {'reason': 'in_use'});
    final l = await show(t, RolesPage(call: call));
    await t.tap(find.text('Open').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Delete role'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Delete role'));
    await t.pumpAndSettle();
    expect(find.byType(RoleDialog), findsOneWidget);
    expect(find.text(l.roleErrInUse), findsOneWidget);
  });

  testWidgets('the role for an email address is taken away without touching the others', (t) async {
    await show(t, RolesPage(call: call));
    expect(find.text('@staff.school.edu'), findsOneWidget);
    await t.tap(find.byIcon(Icons.close));
    await t.pumpAndSettle();
    final (m, p, body) = sent().single;
    expect((m, p), ('PUT', '/api/v1/org/sign-in/rules'));
    expect(body, {'items': <Object>[]});
  });

  testWidgets('People filters by any role someone holds, and opens one person', (t) async {
    await show(t, ServerPeopleDialog(kind: 'organisation', origin: 'https://x.example', me: 'me', call: call));
    expect(find.text('Member, Maths staff'), findsOneWidget);
    await t.tap(find.widgetWithText(ChoiceChip, 'Maths staff'));
    await t.pumpAndSettle();
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('Kim'), findsNothing);
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    // Taking one away leaves the rest, and the window shows the server's answer.
    await t.tap(find.widgetWithText(FilterChip, 'Maths staff'));
    await t.pumpAndSettle();
    expect(sent().single, isA<(String, String, Object?)>());
    expect(sent().single.$2, '/api/v1/org/people/p2/roles');
    expect(sent().single.$3, {'roles': ['member']});
    expect(t.widget<FilterChip>(find.widgetWithText(FilterChip, 'Maths staff')).selected, isFalse);
    await t.tap(find.widgetWithText(FilterChip, 'Member'));
    await t.pumpAndSettle();
    expect(t.widget<FilterChip>(find.widgetWithText(FilterChip, 'Member')).selected, isTrue,
        reason: 'nobody is left with no role');
  });

  testWidgets('making someone an admin still asks first', (t) async {
    final l = await show(t, ServerPeopleDialog(kind: 'organisation', origin: 'https://x.example', me: 'me', call: call));
    await t.tap(find.descendant(
        of: find.ancestor(of: find.text('Sam'), matching: find.byType(Row)).first,
        matching: find.text('Open')));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilterChip, 'Admin'));
    await t.pumpAndSettle();
    expect(find.text(l.serverMakeAdminTitle('Sam')), findsOneWidget);
    expect(sent(), isEmpty);
    await t.tap(find.text(l.serverChangeRole));
    await t.pumpAndSettle();
    expect(sent().single.$3, {'role': 'admin', 'confirm': 'Sam'});
  });

  testWidgets('someone who looks after people asks for nothing of an admin’s, and gives no roles', (t) async {
    await show(t, ServerPeopleDialog(
        kind: 'organisation', origin: 'https://x.example', me: 'p3', isAdmin: false, call: call));
    expect(calls.map((c) => c.$2), unorderedEquals(
        ['/api/v1/org/people', '/api/v1/org/requests', '/api/v1/org/roles']));
    expect(find.text('Join code for staff'), findsNothing);
    // An admin is not theirs to suspend.
    await t.tap(find.text('Open').first);
    await t.pumpAndSettle();
    expect(find.text('Alex'), findsWidgets);
    expect(find.text('Suspend'), findsNothing);
    expect(t.widgetList<FilterChip>(find.byType(FilterChip)).every((c) => c.onSelected == null), isTrue);
  });

  testWidgets('someone who only lets people in sees only who is waiting', (t) async {
    final l = await show(t, ServerPeopleDialog(
        kind: 'organisation', origin: 'https://x.example', me: 'p3', isAdmin: false, looksAfter: false, call: call));
    expect(calls.map((c) => c.$2), ['/api/v1/org/requests']);
    expect(find.text(l.serverNoOneWaiting), findsOneWidget);
  });

  group('sharing with a role', () {
    ShareState state(List<Map<String, Object?>> roles) => ShareState.fromJson({
          'people': [
            {'person': 'p0', 'name': 'Eric', 'level': 'manage', 'owner': true}
          ],
          'roles': roles,
        });

    testWidgets('there is no link on an organisation’s server, and a role is found and added', (t) async {
      final s = _Sharing(state(const []));
      await show(t, ShareDialog(sharing: s, title: 'Fractions'));
      expect(find.byIcon(Icons.link), findsNothing);
      await t.enterText(find.byType(TextField), 'math');
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle();
      await t.tap(find.text('Add'));
      await t.pumpAndSettle();
      expect(s.did, ['role maths read']);
    });

    testWidgets('a role that came through the collection waits for the owner, who lets it in or takes it back', (t) async {
      Map<String, Object?> maths(String? agreed) =>
          {'role': 'maths', 'name': 'Maths staff', 'level': 'write', 'agreed': agreed, 'via': 'collection'};
      final s = _Sharing(state([maths(null)]));
      await show(t, ShareDialog(sharing: s, title: 'Fractions'));
      s.next = state([maths('write')]);
      await t.tap(find.text('Let in'));
      await t.pumpAndSettle();
      expect(s.did, ['agree maths write']);
      expect(find.text('Let in'), findsNothing);
      await t.tap(find.text('Can edit'));
      await t.pumpAndSettle();
      await t.tap(find.text('Remove'));
      await t.pumpAndSettle();
      expect(s.did.last, 'agree maths null');
    });

    testWidgets('someone who is not the owner is not offered Let in', (t) async {
      final s = _Sharing(state([
        {'role': 'maths', 'name': 'Maths staff', 'level': 'write', 'agreed': null, 'via': 'collection'}
      ]), me: 'p9');
      await show(t, ShareDialog(sharing: s, title: 'Fractions'));
      expect(find.text('Maths staff'), findsOneWidget);
      expect(find.text('Let in'), findsNothing);
    });
  });
}

class _Sharing implements ShareActions {
  _Sharing(this.next, {this.me = 'p0'});
  ShareState next;
  final did = <String>[];
  @override
  final String? me;
  @override
  bool get links => false;
  @override
  String get address => 'https://x.example';
  Future<ShareState> _did(String what) async {
    did.add(what);
    return next;
  }

  @override
  Future<ShareState> load() async => next;
  @override
  Future<List<({String id, String name})>> teams() async => const [];
  @override
  Future<List<({String id, String? name})>> roles() async =>
      const [(id: 'member', name: null), (id: 'maths', name: 'Maths staff')];
  @override
  Future<List<FoundPerson>> find(String text) async => const [];
  @override
  Future<ShareState> addRole(String role, String level) => _did('role $role $level');
  @override
  Future<ShareState> agree(String role, String? level) => _did('agree $role $level');
  @override
  dynamic noSuchMethod(Invocation i) => throw UnsupportedError('${i.memberName}');
}
