/// How classes (a server's spaces) sit in the notebooks column
/// (docs/server/19, agreed by the owner on 5 December).
///
/// A class is a heading, drawn like the column's own Notebooks heading, with
/// its notebooks under it at the same indent as the person's own. A teacher's
/// students fold under one Students row, and groups under one Groups row.
/// This file only sorts; the sidebar draws.
library;

import '../model/models.dart';

/// What the app knows about one server notebook's place in a class.
class ClassNotebookInfo {
  const ClassNotebookInfo({
    required this.spaceKey,
    required this.kind,
    required this.level,
    this.ended = false,
  });

  /// `<org id>/<space id>`: a space id is only unique on its own server.
  final String spaceKey;

  /// `material`, `shared`, `part` or `group` (spec 15 §9).
  final String? kind;

  /// `read`, `write` or `manage`.
  final String level;

  /// The class ended (archived), or this person is no longer in it, or this
  /// notebook is no longer theirs. What is on the device stays, read-only,
  /// until they leave the class (owner, 5 December).
  final bool ended;

  bool get readOnly => ended || level == 'read';
}

/// One class as the person sees it.
class ClassSpace {
  const ClassSpace({
    required this.key,
    required this.name,
    required this.color,
    required this.lead,
    this.ended = false,
  });
  final String key;
  final String name;

  /// A section colour token, or null for the default.
  final String? color;

  /// A teacher (space role `lead`) rather than a student.
  final bool lead;

  /// No longer in the server's list of this person's classes.
  final bool ended;
}

/// One class heading and what goes under it.
class ClassBlock {
  ClassBlock(this.space);
  final ClassSpace space;

  /// The rows directly under the heading, in order: Class material, My work,
  /// Shared, then a student's groups.
  final List<NotebookRef> notebooks = [];

  /// A teacher's students' notebooks (`part`), by name. Empty for a student.
  final List<NotebookRef> students = [];

  /// A teacher's groups. A student's groups are in [notebooks].
  final List<NotebookRef> groups = [];

  bool get ended =>
      space.ended ||
      (notebooks.isNotEmpty && notebooks.every((n) => _ended.contains(n.id)));
  final Set<String> _ended = {};
}

/// The notebooks column, sorted: the person's own notebooks, then each class.
class SidebarLayout {
  SidebarLayout(this.own, this.classes);
  final List<NotebookRef> own;
  final List<ClassBlock> classes;

  bool get hasClasses => classes.isNotEmpty;
}

const _kindOrder = {'material': 0, 'part': 1, 'shared': 2, 'group': 3};

/// Sort [shown] (already in the person's order) into own notebooks and class
/// blocks. [infoOf] says where a notebook sits (null: not in a class);
/// [spaceOf] names a class by its key. A notebook whose class is unknown here
/// stays with the person's own notebooks: never hidden for want of a name.
SidebarLayout layoutSidebar(
  List<NotebookRef> shown, {
  required ClassNotebookInfo? Function(String nb) infoOf,
  required ClassSpace? Function(String key) spaceOf,
}) {
  final own = <NotebookRef>[];
  final blocks = <String, ClassBlock>{};
  final order = <String>[];
  final infos = <String, ClassNotebookInfo>{};
  for (final n in shown) {
    final info = infoOf(n.id);
    final space = info == null ? null : spaceOf(info.spaceKey);
    if (info == null || space == null) {
      own.add(n);
      continue;
    }
    infos[n.id] = info;
    final b = blocks.putIfAbsent(space.key, () {
      order.add(space.key);
      return ClassBlock(space);
    });
    if (info.ended) b._ended.add(n.id);
    if (space.lead && info.kind == 'part') {
      b.students.add(n);
    } else if (space.lead && info.kind == 'group') {
      b.groups.add(n);
    } else {
      b.notebooks.add(n);
    }
  }
  int rank(NotebookRef n) => _kindOrder[infos[n.id]?.kind] ?? 4;
  String low(NotebookRef n) => n.title.toLowerCase();
  for (final b in blocks.values) {
    // A stable sort by kind keeps the person's own order within a kind.
    final rows = [
      for (final (i, n) in b.notebooks.indexed) (i, n),
    ]..sort((x, y) {
        final k = rank(x.$2).compareTo(rank(y.$2));
        return k != 0 ? k : x.$1.compareTo(y.$1);
      });
    b.notebooks
      ..clear()
      ..addAll(rows.map((r) => r.$2));
    b.students.sort((a, c) => low(a).compareTo(low(c)));
    b.groups.sort((a, c) => low(a).compareTo(low(c)));
  }
  return SidebarLayout(own, [for (final k in order) blocks[k]!]);
}

/// The student before or after [current] in [students] (as listed), wrapping
/// round neither end. Null at either end, or when [current] is not there.
NotebookRef? neighbourStudent(
    List<NotebookRef> students, String current, int step) {
  final i = students.indexWhere((n) => n.id == current);
  if (i < 0) return null;
  final j = i + step;
  return j < 0 || j >= students.length ? null : students[j];
}

/// Students shown under the Students row, filtered by [query] (any part of
/// the name, any case). The Find field shows above ten students.
List<NotebookRef> filterStudents(List<NotebookRef> students, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return students;
  return [
    for (final n in students)
      if (n.title.toLowerCase().contains(q)) n
  ];
}

/// More than this many students shows the Find field (docs/server/19 §3).
const kStudentsFindAbove = 10;

/// The notebooks column widens to this the first time a class appears, unless
/// the person has set their own width (docs/server/19 §1).
const kClassColumnWidth = 168.0;
