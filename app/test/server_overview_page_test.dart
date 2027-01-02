// Overview (style guide §7h-3): what needs an admin, with one button each,
// and "All well" only when both things that can go wrong were read.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/l10n/planner_words.dart';
import 'package:openote/ui/server_overview_page.dart';
import 'package:openote/ui/server_window_pages.dart';

import 'support/app.dart';

class _Host implements ServerPageHost {
  _Host(this.listing);
  ServerWindowPage? opened;

  @override
  final ServerListing? listing;
  @override
  void openPage(ServerWindowPage page) => opened = page;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  const good = OverviewFacts(updates: {
    'version': '1.1.4'
  }, backups: {
    'supported': true,
    'last': {'ok': true, 'at': 1797000000000, 'bytes': 1000}
  }, people: 3);

  Future<(L, _Host)> open(WidgetTester t, OverviewFacts facts,
      {int waiting = 0}) async {
    final host = _Host(
        ServerListing(mine: const [], toJoin: const [], waiting: waiting));
    await t.pumpWidget(testApp(
        Scaffold(body: ServerOverviewPage(host: host, debugFacts: facts))));
    await t.pumpAndSettle();
    return (L.of(t.element(find.byType(ServerOverviewPage))), host);
  }

  testWidgets('everything read and fine says All well', (t) async {
    final (l, _) = await open(t, good);
    expect(find.text(l.serverOverviewAllWell), findsOneWidget);
    expect(find.text(l.serverUpdatesVersion('1.1.4')), findsOneWidget);
  });

  final soon = DateTime.now().add(const Duration(hours: 5));
  final late = DateTime.now().subtract(const Duration(hours: 2));

  testWidgets('a new server before its first backup is due is not told it has a fault',
      (t) async {
    final (l, _) = await open(
        t,
        OverviewFacts(updates: const {
          'version': '1.1.4'
        }, backups: {
          'supported': true,
          'firstDue': soon.millisecondsSinceEpoch
        }, people: 1));
    expect(find.text(l.serverBackupNone), findsNothing);
    expect(find.text(l.serverOverviewAllWell), findsOneWidget);
  });

  testWidgets('the first backup is said in the server\'s own time, with its place only when the clocks differ',
      (t) async {
    final here = DateTime.now().timeZoneOffset.inMinutes;
    Map<String, dynamic> backups(int offset) => {
          'supported': true,
          'time': '02:00',
          'timeZone': 'Australia/Sydney',
          'zoneOffset': offset,
          'firstDue': soon.millisecondsSinceEpoch
        };
    var (l, _) = await open(t,
        OverviewFacts(updates: const {'version': '1.1.4'}, backups: backups(here), people: 1));
    expect(find.text(l.serverBackupFirst(clockIn(l, DateTime(2000, 1, 1, 2)))),
        findsOneWidget);
    await t.pumpWidget(const SizedBox());
    (l, _) = await open(
        t,
        OverviewFacts(
            updates: const {'version': '1.1.4'}, backups: backups(here + 90), people: 1));
    expect(
        find.text(l.serverBackupFirst(
            l.serverTimeIn(clockIn(l, DateTime(2000, 1, 1, 2)), 'Sydney'))),
        findsOneWidget);
  });

  testWidgets('once the first backup is overdue it needs attention', (t) async {
    final (l, _) = await open(
        t,
        OverviewFacts(updates: const {
          'version': '1.1.4'
        }, backups: {
          'supported': true,
          'firstDue': late.millisecondsSinceEpoch
        }, people: 1));
    expect(find.text(l.serverBackupNone), findsOneWidget);
    expect(find.text(l.serverOverviewAllWell), findsNothing);
  });

  testWidgets('a server that does not say when keeps the old warning', (t) async {
    final (l, _) = await open(
        t,
        const OverviewFacts(updates: {
          'version': '1.1.4'
        }, backups: {
          'supported': true
        }, people: 1));
    expect(find.text(l.serverBackupNone), findsOneWidget);
  });

  testWidgets('one person is counted as a person, not as people', (t) async {
    final (l, _) = await open(
        t,
        const OverviewFacts(updates: {
          'version': '1.1.4'
        }, backups: {
          'supported': true,
          'last': {'ok': true, 'at': 1797000000000, 'bytes': 1000}
        }, people: 1));
    expect(find.text(l.serverOverviewPeople(1)), findsOneWidget);
    expect(find.text('People'), findsNothing);
  });

  testWidgets('a part that could not be read never says All well', (t) async {
    final (l, _) = await open(t,
        const OverviewFacts(updates: {'version': '1.1.4'}, people: 3));
    expect(find.text(l.serverOverviewAllWell), findsNothing);
  });

  testWidgets('an update, a failed backup and waiting people are listed',
      (t) async {
    final (l, host) = await open(
        t,
        const OverviewFacts(updates: {
          'version': '1.1.4',
          'available': {'version': '1.2.0'}
        }, backups: {
          'supported': true,
          'last': {'ok': false, 'at': 1797000000000}
        }, people: 3),
        waiting: 2);
    expect(find.text(l.serverOverviewNeeds(3)), findsOneWidget);
    expect(find.text(l.serverOverviewUpdateReady), findsOneWidget);
    expect(find.text(l.serverWaitingStrip(2)), findsOneWidget);
    await t.tap(find.text(l.serverWaitingOpen));
    expect(host.opened, ServerWindowPage.people);
    await t.tap(find.text(l.commonOpen).first);
    expect(host.opened, ServerWindowPage.server);
  });
}
