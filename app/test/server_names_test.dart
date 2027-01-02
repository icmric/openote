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

AuditEntry _entry(String action,
        {String detail = '{}', String target = '', String? actor = 'a'}) =>
    AuditEntry({
      'id': 1,
      'at': 0,
      'actor': actor,
      'action': action,
      'target': target,
      'detail': detail,
    });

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
      'every big action says what it is, as an admin must know what they agree to',
      () {
    final labels = {
      for (final m in RegExp(r"^  gated\(.*?\}?, '([\w.-]+)'(?:, \{.*\})?\),$",
              multiLine: true)
          .allMatches(_read('$_core/org/actor.ts')))
        m[1]!
    };
    expect(labels, hasLength(greaterThan(10)));
    final other = approvalText(l, 'nothing known');
    expect(labels.where((c) => approvalText(l, c) == other), isEmpty);
  });

  test('every log entry has a sentence, or is on the list of those that do not',
      () {
    // Parked class features and layouts. They say "changed something" for now.
    const plain = {
      'handout.create',
      'handout.withdraw',
      'held.collected',
      'held.create',
      'held.match',
      'held.unmatch',
      'layout.create',
      'layout.delete',
    };
    // Their sentence depends on what the entry says.
    const facts = {
      'notebook.web': '{"on":true}',
      'notebook.update': '{"title":true}',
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
        l, _entry(a, detail: facts[a] ?? '{}'), const {'a': 'Ann'});
    final other = say('nothing.known');
    final silent = actions.where((a) => say(a) == other).toSet();
    expect(silent.difference(plain), isEmpty, reason: 'needs a sentence');
    expect(plain.difference(silent), isEmpty,
        reason: 'has a sentence now, or is gone: take it off the list');
  });

  group('a log entry', () {
    const names = {'a': 'Ann', 'b': 'Ben'};
    String say(AuditEntry e) => activityText(l, e, names);
    String? about(AuditEntry e) => activityAbout(l, e, names);

    test('names the person it was done to, when that is someone else', () {
      expect(
          about(_entry('notebook.share.add', detail: '{"person":"b"}')), 'Ben');
      expect(about(_entry('person.suspend', target: 'person:b')), 'Ben');
      expect(about(_entry('space.handover', detail: '{"to":"b"}')), 'Ben');
      expect(about(_entry('space.leave', detail: '{"person":"a"}')), isNull);
      expect(about(_entry('signin', target: 'person:a')), isNull);
    });

    test('says nothing about someone it has no name for', () {
      expect(about(_entry('person.suspend', target: 'person:zz')), isNull);
      expect(
          about(_entry('notebook.share.add', detail: '{"role":"r1"}')), isNull);
      expect(say(_entry('space.leave', actor: 'zz')), 'Someone left a team');
      expect(say(_entry('join.request', actor: null)), 'Someone asked to join');
    });

    test('names the role, the collection and the change that was agreed to',
        () {
      expect(about(_entry('role.delete', detail: '{"name":"Tutor"}')), 'Tutor');
      expect(about(_entry('collection.create', detail: '{"name":"Year 9"}')),
          'Year 9');
      expect(
          about(_entry('admin.request.approved', detail: '{"what":"roles"}')),
          'Change roles');
    });

    test('says what happened, not its opposite', () {
      expect(say(_entry('notebook.web', detail: '{"on":false}')),
          'Ann stopped a notebook opening in a browser');
      expect(
          say(_entry('notebook.update',
              detail: '{"title":false,"state":"archived"}')),
          'Ann archived a notebook');
      expect(say(_entry('notebook.update', detail: '{"title":false}')),
          say(_entry('nothing.known')));
      expect(say(_entry('admin.request.withdraw')), 'Ann took back a request');
      expect(
          say(_entry('server.update.installed',
              actor: null, detail: '{"version":"1.2.0"}')),
          'The server was updated to 1.2.0');
    });
  });
}
