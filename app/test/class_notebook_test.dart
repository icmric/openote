import 'package:flutter_test/flutter_test.dart';

import 'package:openote/onenote/class_notebook.dart';

void main() {
  group('detecting a class notebook', () {
    test('the group names seen on a real class notebook', () {
      final s = detectClassNotebook(
          ['_Collaboration Space', '_Content Library', '_Teacher Only']);
      expect(s, isNotNull);
      expect(s!.students, isEmpty);
      expect(s.groupFor(ClassPart.teacherOnly), '_Teacher Only');
    });

    test('every other group is offered as a student folder', () {
      final s = detectClassNotebook([
        '_Content Library',
        '_Collaboration Space',
        '_Teacher Only',
        'Sam Lee',
        'Priya Nair'
      ]);
      expect(s!.students, ['Sam Lee', 'Priya Nair']);
    });

    test('an ordinary notebook is not a class notebook', () {
      expect(detectClassNotebook(['2024', '2025']), isNull);
      expect(detectClassNotebook(['_Content Library', 'Sam']), isNull);
      expect(detectClassNotebook([]), isNull);
    });
  });

  group('matching students to people', () {
    const sam = ServerPerson(
        id: 'p1', name: 'Sam Lee', email: 'sam@school.edu', emailVerified: true);
    const samToo = ServerPerson(id: 'p2', name: 'Sam Lee');
    const priya = ServerPerson(
        id: 'p3', name: 'Priya Nair', email: 'priya@school.edu');

    test('a verified email matches by itself', () {
      final m = matchStudent(
          studentName: 'S. Lee',
          studentEmail: 'SAM@school.edu',
          people: [sam, priya]);
      expect(m.kind, MatchKind.verified);
      expect(m.person!.id, 'p1');
    });

    test('an email the server did not verify is not trusted', () {
      final m = matchStudent(
          studentName: 'Someone',
          studentEmail: 'priya@school.edu',
          people: [priya]);
      expect(m.kind, MatchKind.none);
    });

    test('a name alone is only a suggestion', () {
      final m = matchStudent(studentName: 'priya nair', people: [priya]);
      expect(m.kind, MatchKind.suggested);
    });

    test('two people with one name give no suggestion', () {
      final m = matchStudent(studentName: 'Sam Lee', people: [samToo, sam.copyName()]);
      expect(m.kind, MatchKind.none);
    });
  });
}

extension on ServerPerson {
  ServerPerson copyName() => ServerPerson(id: 'p9', name: name);
}
