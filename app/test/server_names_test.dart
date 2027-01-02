// The names the server and the app share: permissions, log entries and the big
// actions a new admin asks for. The app says something safe about a name it
// does not know, so a forgotten one is easy to miss. Here it fails.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/l10n/gen/app_localizations_en.dart';
import 'package:openote/sync/server_audit.dart';
import 'package:openote/ui/server_activity_dialog.dart';
import 'package:openote/ui/server_roles.dart';

const _core = '../server/packages/core/src';
String _read(String path) => File(path).readAsStringSync();
Iterable<File> _files(String dir, String end) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith(end));

Set<String> _permissions() {
  final s = _read('$_core/org/permissions.ts');
  final from = s.indexOf('const MEANS = {');
  final list = s.substring(from, s.indexOf('} as const', from));
  return {
    for (final m
        in RegExp(r"^  '([\w.]+)': \{", multiLine: true).allMatches(list))
      m[1]!
  };
}

void main() {
  final l = LEn();

  test('every permission has words, or its tick would not be shown', () {
    final all = _permissions();
    expect(all, hasLength(greaterThan(10)));
    expect(all.where((p) => roleTick(l, p) == null), isEmpty);
  });

  test('the app asks only for permissions the server has', () {
    final asked = <String>{};
    for (final f in _files('lib', '.dart')) {
      final text = f.readAsStringSync();
      for (final m in RegExp(r"\bmay\(\s*'([^']+)'").allMatches(text)) {
        asked.add(m[1]!);
      }
      for (final m
          in RegExp(r'\[([^\]]*)\]\s*\.any\(\w+\.may\)').allMatches(text)) {
        asked.addAll(RegExp(r"'([^']+)'").allMatches(m[1]!).map((q) => q[1]!));
      }
    }
    expect(asked, containsAll(['teams.make', 'activity.see']));
    expect(asked.difference(_permissions()), isEmpty);
  });

  test(
      'every big action says what it is, or is on the list of those that do not',
      () {
    // They say "a change to this server" for now.
    const plain = {'signin.custom', 'signin.custom.off', 'signin.orgs'};
    final labels = {
      for (final m in RegExp(r"^  gated\(.*?\}?, '([\w.-]+)'(?:, \{.*\})?\),$",
              multiLine: true)
          .allMatches(_read('$_core/org/actor.ts')))
        m[1]!
    };
    expect(labels, hasLength(greaterThan(10)));
    final other = approvalText(l, 'nothing known');
    expect(labels.where((c) => approvalText(l, c) == other).toSet(), plain);
  });

  test('every log entry has a sentence, or is on the list of those that do not',
      () {
    // They say "changed something" for now.
    const plain = {
      'admin.decline',
      'admin.request.failed',
      'admin.request.void',
      'admin.withdraw',
      'audit.carried',
      'audit.carry-skipped',
      'code.pause',
      'code.resume',
      'collection.create',
      'collection.delete',
      'collection.update',
      'handout.create',
      'handout.withdraw',
      'held.collected',
      'held.create',
      'held.match',
      'held.unmatch',
      'join.decline',
      'join.request',
      'layout.create',
      'layout.delete',
      'link.expiry.set',
      'link.passcode.locked',
      'link.passcode.new',
      'link.passcode.set',
      'link.viewers.start',
      'notebook.collection',
      'notebook.discover',
      'notebook.grants',
      'notebook.share.add',
      'notebook.share.level',
      'notebook.share.remove',
      'notebook.share.stop',
      'notebook.update',
      'notebook.web',
      'org.archive',
      'org.recovery',
      'org.restored',
      'org.setup',
      'person.rename',
      'server.restore-failed',
      'server.update.failed',
      'server.update.installed',
      'signin',
      'signin.custom',
      'signin.custom.off',
      'signin.orgs',
      'space.archive',
      'space.collection',
      'space.create',
      'space.delete',
      'space.handover',
      'space.leave',
      'space.member-add',
      'space.member-remove',
      'space.member-update',
      'space.restore',
      'space.update',
    };
    // Names the server puts together from two parts, spelled out.
    const built = {
      // `history` in update.ts, read below.
      r'`server.update.${': <String>[],
      r'`space.${': ['space.restore', 'space.archive', 'space.delete'],
      r'`code.${': ['code.pause', 'code.resume'],
    };
    final actions = <String>{};
    final parts = <String>{};
    for (final f in _files(_core, '.ts')) {
      final text = f.readAsStringSync();
      for (final m in RegExp(r"\bhistory\(a, '([\w-]+)'").allMatches(text)) {
        actions.add('server.update.${m[1]}');
      }
      for (final m
          in RegExp(r'\b(?:a|this|actor)\.audit\([^,()]+,[^,]+,\s*([^,]+),')
              .allMatches(text)) {
        final name = m[1]!;
        if (name.startsWith('`')) {
          parts.add(name.substring(0, name.indexOf('{') + 1));
        } else {
          final quoted =
              RegExp(r"'([\w.-]+)'").allMatches(name).map((q) => q[1]!);
          actions.addAll(quoted.length == 1
              ? quoted
              : quoted.where((q) => q.contains('.')));
        }
      }
    }
    expect(parts, built.keys.toSet());
    actions.addAll(built.values.expand((n) => n));
    expect(actions, hasLength(greaterThan(50)));
    String say(String a) => activityText(
        l,
        AuditEntry({
          'id': 1,
          'at': 0,
          'actor': 'a',
          'action': a,
          'target': '',
          'detail': '{}',
        }),
        const {'a': 'Ann'});
    final other = say('nothing.known');
    final silent = actions.where((a) => say(a) == other).toSet();
    expect(silent.difference(plain), isEmpty, reason: 'needs a sentence');
    expect(plain.difference(silent), isEmpty,
        reason: 'has a sentence now, or is gone: take it off the list');
  });
}
