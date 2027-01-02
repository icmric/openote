// People (docs/server/07 §3 B2): with enough people there is a search box
// (name, email or member ID) and a choice of role. Everyone is read, a page
// at a time, so a search never says "no one" about someone past the first
// hundred. Few people get neither.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/ui/server_people_dialog.dart';

import 'support/app.dart';

void main() {
  late List<String> asked;

  Map<String, dynamic> person(String id, String name, String role,
          {String? email, String? memberId}) =>
      {
        'id': id,
        'name': name,
        'role': role,
        'status': 'active',
        'email': email,
        'memberId': memberId,
      };

  // Six people over two pages: the second is only read if the first says so.
  final first = [
    person('me', 'Alex Reed', 'admin'),
    person('p2', 'Sam Okoro', 'lead', email: 'sam@school.example'),
    person('p3', 'Kim Lee', 'member'),
  ];
  final second = [
    person('p4', 'Riley Stone', 'member', email: 'riley@outlook.example'),
    person('p5', 'Noor Haddad', 'member', memberId: 'S-1042'),
    person('p6', 'Jo Park', 'lead'),
  ];

  var fewPeople = false;

  Future<Map<String, dynamic>> call(String m, String p, {Object? body}) async {
    asked.add(p);
    return switch (p) {
      '/api/v1/org/people' => fewPeople
          ? {'items': first, 'next': null}
          : {'items': first, 'next': 'p3'},
      '/api/v1/org/people?after=p3' => {'items': second, 'next': null},
      _ => const {'items': []},
    };
  }

  Future<L> open(WidgetTester t) async {
    t.view.physicalSize = const Size(1200, 1600);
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
    asked = [];
    fewPeople = false;
  });

  testWidgets('every page of people is read, so the last ones are here too',
      (t) async {
    await open(t);
    expect(asked, contains('/api/v1/org/people?after=p3'));
    expect(find.text('Jo Park'), findsOneWidget);
  });

  testWidgets('search finds a person by name, by email and by member ID',
      (t) async {
    final l = await open(t);
    final box = find.widgetWithText(TextField, l.serverPeopleSearchHint);
    await t.enterText(box, 'okoro');
    await t.pumpAndSettle();
    expect(find.text('Sam Okoro'), findsOneWidget);
    expect(find.text('Kim Lee'), findsNothing);

    await t.enterText(box, 'RILEY@outlook');
    await t.pumpAndSettle();
    expect(find.text('Riley Stone'), findsOneWidget);
    expect(find.text('Sam Okoro'), findsNothing);

    await t.enterText(box, 's-1042');
    await t.pumpAndSettle();
    expect(find.text('Noor Haddad'), findsOneWidget);

    await t.enterText(box, 'zzz');
    await t.pumpAndSettle();
    expect(find.text(l.serverPeopleNone), findsOneWidget);
  });

  testWidgets('a role can be chosen, and the choices are the roles here',
      (t) async {
    final l = await open(t);
    expect(find.widgetWithText(ChoiceChip, l.serverPeopleAllRoles),
        findsOneWidget);
    await t.tap(find.widgetWithText(ChoiceChip, l.serverRoleLead));
    await t.pumpAndSettle();
    expect(find.text('Sam Okoro'), findsOneWidget);
    expect(find.text('Jo Park'), findsOneWidget);
    expect(find.text('Kim Lee'), findsNothing);
    await t.tap(find.widgetWithText(ChoiceChip, l.serverPeopleAllRoles));
    await t.pumpAndSettle();
    expect(find.text('Kim Lee'), findsOneWidget);
  });

  testWidgets('a small server gets no search box', (t) async {
    fewPeople = true;
    final l = await open(t);
    expect(find.widgetWithText(TextField, l.serverPeopleSearchHint),
        findsNothing);
    expect(find.text('Kim Lee'), findsOneWidget);
  });
}
