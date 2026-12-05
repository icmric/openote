// How classes sort in the notebooks column (docs/server/19).
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/class_sidebar.dart';

NotebookRef nb(String id, [String? title]) =>
    NotebookRef(id: id, file: '/tmp/$id.onote', title: title ?? id);

void main() {
  const physics = ClassSpace(
      key: 'org/physics', name: 'Year 10 Physics', color: 'sky', lead: false);
  const science = ClassSpace(
      key: 'org/science', name: 'Year 8 Science', color: 'rose', lead: true);

  ClassNotebookInfo info(String space, String kind,
          {String level = 'write', bool ended = false}) =>
      ClassNotebookInfo(
          spaceKey: space, kind: kind, level: level, ended: ended);

  test('own notebooks first, then each class in order, kinds sorted', () {
    final infos = {
      'shared': info('org/physics', 'shared'),
      'material': info('org/physics', 'material', level: 'read'),
      'mine': info('org/physics', 'part'),
      'g3': info('org/physics', 'group'),
    };
    final l = layoutSidebar(
        [nb('recipes'), nb('shared'), nb('g3'), nb('material'), nb('notes'), nb('mine')],
        infoOf: (id) => infos[id],
        spaceOf: (k) => k == physics.key ? physics : null);
    expect(l.own.map((n) => n.id), ['recipes', 'notes']);
    expect(l.classes, hasLength(1));
    expect(l.classes.single.notebooks.map((n) => n.id),
        ['material', 'mine', 'shared', 'g3']);
    expect(l.classes.single.students, isEmpty);
    expect(infos['material']!.readOnly, isTrue);
  });

  test('a teacher sees students and groups in their own folds, by name', () {
    final infos = {
      'm': info('org/science', 'material', level: 'manage'),
      'zara': info('org/science', 'part', level: 'manage'),
      'aisha': info('org/science', 'part', level: 'manage'),
      'g2': info('org/science', 'group', level: 'manage'),
    };
    final l = layoutSidebar(
        [nb('zara', 'Zara Ali'), nb('m'), nb('g2', 'Group 2'), nb('aisha', 'Aisha Rahman')],
        infoOf: (id) => infos[id],
        spaceOf: (k) => k == science.key ? science : null);
    final c = l.classes.single;
    expect(c.notebooks.map((n) => n.id), ['m']);
    expect(c.students.map((n) => n.title), ['Aisha Rahman', 'Zara Ali']);
    expect(c.groups.map((n) => n.id), ['g2']);
  });

  test('a class with no name known here stays with the own notebooks', () {
    final l = layoutSidebar([nb('x')],
        infoOf: (_) => info('org/gone', 'material'), spaceOf: (_) => null);
    expect(l.own.map((n) => n.id), ['x']);
    expect(l.hasClasses, isFalse);
  });

  test('ended: every notebook ended, or the class no longer listed', () {
    final l = layoutSidebar([nb('a'), nb('b')],
        infoOf: (id) => info('org/physics', 'part', ended: true),
        spaceOf: (_) => physics);
    expect(l.classes.single.ended, isTrue);
    expect(info('k', 'part', ended: true).readOnly, isTrue);
  });

  test('next and previous student, and find', () {
    final s = [nb('a', 'Aisha'), nb('b', 'Ben'), nb('c', 'Chloe')];
    expect(neighbourStudent(s, 'b', 1)?.id, 'c');
    expect(neighbourStudent(s, 'b', -1)?.id, 'a');
    expect(neighbourStudent(s, 'c', 1), isNull);
    expect(neighbourStudent(s, 'zz', 1), isNull);
    expect(filterStudents(s, 'BE').map((n) => n.id), ['b']);
    expect(filterStudents(s, '  ').length, 3);
  });
}
