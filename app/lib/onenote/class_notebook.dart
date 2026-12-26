/// **Telling a OneNote class notebook from an ordinary one, and matching its
/// students to people.** Pure logic, so it can be tested without OneNote.
///
/// A class notebook has three section groups: `_Content Library`,
/// `_Collaboration Space` and `_Teacher Only` (seen on a real one, 25 Dec
/// 2026), a loose `Welcome` section, and one section group per student. The
/// student groups have no fixed name pattern in Microsoft's documentation, so
/// every other top-level group is *offered* as a student folder and the lead
/// confirms what was found before anything is saved.
///
/// **Student folders are untested on a real class notebook.** The one we have
/// has no students in it.
library;

/// What one top-level section group is.
enum ClassPart { contentLibrary, collaborationSpace, teacherOnly, student }

/// The groups of a class notebook, sorted into parts.
class ClassNotebookShape {
  const ClassNotebookShape(this.parts);

  /// Top-level group name to its part.
  final Map<String, ClassPart> parts;

  List<String> get students => [
        for (final e in parts.entries)
          if (e.value == ClassPart.student) e.key
      ];

  String? groupFor(ClassPart p) {
    for (final e in parts.entries) {
      if (e.value == p) return e.key;
    }
    return null;
  }
}

String _norm(String s) =>
    s.trim().toLowerCase().replaceFirst(RegExp(r'^_+'), '').trim();

/// Null unless the notebook looks like a class notebook: it needs both the
/// Content Library and the Collaboration Space. Anything less is an ordinary
/// notebook, and the importer must not guess.
ClassNotebookShape? detectClassNotebook(Iterable<String> topLevelGroups) {
  final parts = <String, ClassPart>{};
  for (final g in topLevelGroups) {
    switch (_norm(g)) {
      case 'content library':
        parts[g] = ClassPart.contentLibrary;
      case 'collaboration space':
        parts[g] = ClassPart.collaborationSpace;
      case 'teacher only':
        parts[g] = ClassPart.teacherOnly;
      default:
        parts[g] = ClassPart.student;
    }
  }
  final have = parts.values.toSet();
  if (!have.contains(ClassPart.contentLibrary) ||
      !have.contains(ClassPart.collaborationSpace)) {
    return null;
  }
  return ClassNotebookShape(parts);
}

/// A person on the server a student could be.
class ServerPerson {
  const ServerPerson(
      {required this.id, required this.name, this.email, this.emailVerified = false});
  final String id;
  final String name;
  final String? email;

  /// Whether the server's sign-in vouched for the email.
  final bool emailVerified;
}

/// How sure a match is.
enum MatchKind {
  /// A verified email is the same. Safe to apply without asking.
  verified,

  /// Only the name is the same. A lead must confirm it: a wrong guess would
  /// show one student's private work to another.
  suggested,

  /// Nobody fits.
  none,
}

class StudentMatch {
  const StudentMatch(this.kind, [this.person]);
  final MatchKind kind;
  final ServerPerson? person;
}

String _same(String s) => s.trim().toLowerCase();

/// Matches one OneNote student to the server's people. [studentEmail] is what
/// OneNote gave (its user principal name), when it gave anything. Name alone
/// never gives [MatchKind.verified], and two people with the same name give
/// no suggestion at all.
StudentMatch matchStudent(
    {required String studentName,
    String? studentEmail,
    required List<ServerPerson> people}) {
  if (studentEmail != null && studentEmail.trim().isNotEmpty) {
    final hits = [
      for (final p in people)
        if (p.emailVerified &&
            p.email != null &&
            _same(p.email!) == _same(studentEmail))
          p
    ];
    if (hits.length == 1) return StudentMatch(MatchKind.verified, hits.single);
  }
  final byName = [
    for (final p in people)
      if (_same(p.name) == _same(studentName)) p
  ];
  if (byName.length == 1) return StudentMatch(MatchKind.suggested, byName.single);
  return const StudentMatch(MatchKind.none);
}
