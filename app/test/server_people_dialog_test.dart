// People (docs/server/07 §3 B2, B3): an admin lets people in, makes the
// staff code, changes roles (making or unmaking an admin is confirmed, with
// the name the server asks for) and suspends someone, each sent to the
// server; their own row offers none of it.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/ui/server_people_dialog.dart';

import 'support/app.dart';

void main() {
  late List<(String, String, Object?)> calls;
  var withNewAdmin = false;
  var blocked = false;

  Future<Map<String, dynamic>> call(String m, String p, {Object? body}) async {
    calls.add((m, p, body));
    return switch (p) {
      '/api/v1/org/people' => {
          'items': [
            {'id': 'me', 'name': 'Alex', 'role': 'admin', 'status': 'active'},
            {'id': 'p2', 'name': 'Sam', 'role': 'lead', 'status': 'active'},
            {'id': 'p3', 'name': 'Kim', 'role': 'member', 'status': 'active'},
            if (withNewAdmin)
              {
                'id': 'p4',
                'name': 'Noor',
                'role': 'admin',
                'status': 'active',
                'askUntil': DateTime(2026, 12, 30).millisecondsSinceEpoch
              },
          ]
        },
      '/api/v1/org/requests' => {
          'items': [
            {'id': 'r1', 'scope': 'staff', 'name': 'Lou', 'platform': 'windows'},
            {'id': 'r2', 'scope': 'notebook', 'name': 'Not here'},
          ]
        },
      '/api/v1/org/codes' => {'items': const []},
      '/api/v1/org/limits' => {
          'blocks': [
            if (blocked)
              for (final active in [true, false])
                {
                  'at': 1797000000000,
                  'until': 1797003600000,
                  'tries': 40,
                  'what': 'codes',
                  'network': active ? '198.51.100.9' : '203.0.113.5',
                  'active': active,
                },
          ],
          'open': const [],
        },
      '/api/v1/org/approvals' => {
          'canApprove': true,
          'items': [
            if (withNewAdmin)
              {
                'id': 'a1',
                'by': 'Noor',
                'label': 'notebook.delete',
                'target': 'Maths',
                'mine': false
              },
          ]
        },
      '/api/v1/org/proposals' => {
          'items': [
            {
              'id': 'x1',
              'name': 'Kim',
              'role': 'admin',
              'by': 'Sam',
              'mine': false
            },
            {
              'id': 'x2',
              'name': 'Sam',
              'role': 'member',
              'by': 'Alex',
              'mine': true
            },
          ]
        },
      _ => const {},
    };
  }

  Future<L> open(WidgetTester t) async {
    t.view.physicalSize = const Size(1200, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(testApp(Scaffold(
        body: ServerPeopleDialog(
            kind: 'school',
            origin: 'https://notes.school.example',
            me: 'me',
            call: call))));
    await t.pumpAndSettle();
    return L.of(t.element(find.byType(ServerPeopleDialog)));
  }

  setUp(() {
    calls = [];
    withNewAdmin = false;
    blocked = false;
  });

  testWidgets('lists who waits and who is here; a share request is not here',
      (t) async {
    final l = await open(t);
    expect(find.text('Lou'), findsOneWidget);
    expect(find.text('Not here'), findsNothing);
    expect(find.text('${l.serverAskedStaff} · ${l.deviceWindows}'), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget);
    // Your own role is shown, not offered.
    expect(find.byType(DropdownButton<String>), findsNWidgets(2));
    await t.tap(find.text(l.shareLetIn));
    await t.pumpAndSettle();
    expect(calls.map((c) => '${c.$1} ${c.$2}'),
        contains('POST /api/v1/org/requests/r1/approve'));
  });

  testWidgets(
      'a change of admin waits for another admin: agree to theirs, withdraw your own (S-R3)',
      (t) async {
    final l = await open(t);
    expect(find.text(l.serverProposalsHeading), findsOneWidget);
    expect(find.text(l.serverMakeAdminTitle('Kim').replaceAll('?', '')),
        findsOneWidget);
    expect(find.text(l.serverProposalBy('Sam')), findsOneWidget);
    await t.tap(find.text(l.serverProposalAgree));
    await t.pumpAndSettle();
    expect(calls.map((c) => '${c.$1} ${c.$2}'),
        contains('POST /api/v1/org/proposals/x1/agree'));
    await t.tap(find.text(l.serverProposalWithdraw));
    await t.pumpAndSettle();
    expect(calls.map((c) => '${c.$1} ${c.$2}'),
        contains('POST /api/v1/org/proposals/x2/decline'));
  });

  testWidgets('making someone an admin is confirmed and sends their name',
      (t) async {
    final l = await open(t);
    await t.tap(find.byType(DropdownButton<String>).first);
    await t.pumpAndSettle();
    await t.tap(find.text(l.serverRoleAdmin).last);
    await t.pumpAndSettle();
    expect(find.text(l.serverMakeAdminTitle('Kim')), findsOneWidget);
    await t.tap(find.text(l.serverChangeRole));
    await t.pumpAndSettle();
    final patch = calls.firstWhere((c) => c.$1 == 'PATCH');
    expect(patch.$2, '/api/v1/org/people/p3');
    expect(patch.$3, {'role': 'admin', 'confirm': 'Kim'});
  });

  testWidgets('a staff code is made when there is none', (t) async {
    final l = await open(t);
    expect(find.text(l.serverStaffNoCode), findsOneWidget);
    await t.tap(find.text(l.shareMakeCode));
    await t.pumpAndSettle();
    expect(calls.where((c) => c.$1 == 'POST' && c.$2 == '/api/v1/org/codes'),
        hasLength(1));
  });

  testWidgets(
      'unblocking joining asks the server to lift the wrong-code blocks',
      (t) async {
    var l = await open(t);
    // Nothing blocked: nothing to say.
    expect(find.text(l.serverUnblockJoin), findsNothing);
    await t.pumpWidget(const SizedBox());
    blocked = true;
    l = await open(t);
    expect(find.text(l.serverBlockNetwork(40, '198.51.100.9')), findsOneWidget);
    expect(find.textContaining('203.0.113.5'), findsNothing); // over already
    await t.ensureVisible(find.text(l.serverUnblockJoin));
    await t.tap(find.text(l.serverUnblockJoin));
    await t.pumpAndSettle();
    expect(calls.map((c) => '${c.$1} ${c.$2}'),
        contains('POST /api/v1/org/limits/clear'));
  });

  testWidgets('suspending is confirmed', (t) async {
    final l = await open(t);
    await t.tap(find.text(l.serverSuspend).first);
    await t.pumpAndSettle();
    expect(find.text(l.serverSuspendTitle('Kim')), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, l.serverSuspend));
    await t.pumpAndSettle();
    expect(calls.map((c) => '${c.$1} ${c.$2}'),
        contains('POST /api/v1/org/people/p3/suspend'));
  });

  testWidgets(
      'a new admin\'s big change waits: agree, agree and trust, trust (docs/server/23)',
      (t) async {
    withNewAdmin = true;
    final l = await open(t);
    expect(find.text(l.serverApprovalsHeading), findsOneWidget);
    expect(
        find.text('${l.serverApprovalNotebookDelete}: Maths'), findsOneWidget);
    expect(find.textContaining('30'),
        findsWidgets); // the date they stop being asked
    await t.tap(find.text(l.serverApprovalAgreeTrust));
    await t.pumpAndSettle();
    expect(
        calls
            .where((c) => c.$2 == '/api/v1/org/approvals/a1/approve')
            .single
            .$3,
        {'trust': true});
    await t.tap(find.text(l.serverTrust));
    await t.pumpAndSettle();
    expect(calls.map((c) => '${c.$1} ${c.$2}'),
        contains('POST /api/v1/org/people/p4/trust'));
  });
}
