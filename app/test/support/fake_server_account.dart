// A server account that answers from a table instead of a server, so a whole
// server window can be tested and drawn with every part of it filled in.

import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_client.dart';

class FakeServerAccount implements ServerAccount {
  FakeServerAccount({
    this.isAdmin = true,
    this.kind = 'personal',
    this.orgName = 'Home',
    this.origin = 'http://127.0.0.1:1',
    List<Map<String, Object?>> notebooks = const [],
    this.spaces = const [],
    this.answers = const {},
  }) : session = ServerSession({
          'token': 't',
          'person': {'id': 'p1'},
          'notebooks': notebooks,
        });

  /// What a `GET` of each path answers; any other path answers nothing known.
  final Map<String, Map<String, dynamic>> answers;

  /// When set, the server refuses every sign-in with this code.
  String? refuses;

  /// Every call made, as `METHOD path`.
  final calls = <String>[];

  /// What changes when something is sent, before it is answered.
  void Function(String method, String path)? onSend;

  @override
  final bool isAdmin;
  @override
  final String kind;
  @override
  String orgName;
  @override
  final String origin;
  @override
  List<Map<String, dynamic>> spaces;
  @override
  ServerSession? session;

  @override
  String get org => 'org-fake';
  @override
  String get person => 'p1';
  @override
  String get device => 'd1';
  @override
  String get name => 'Alex';
  @override
  String? get role => isAdmin ? 'admin' : 'member';
  @override
  bool get mayAddNotebooks => true;
  @override
  bool get hasRoles => answers.containsKey('/api/v1/org/roles');
  @override
  bool may(String permission) => isAdmin;

  @override
  late final ServerClient client = ServerClient(origin);
  @override
  Set<String>? seen;
  @override
  void keepSeen(Iterable<String> ids) => seen = {...ids};
  @override
  JoinState get state => JoinState.approved;

  /// Null is a server from before it could say.
  String? mark;
  @override
  Future<String?> waitingMark() async => mark;
  @override
  void keepSpaces(List<Map<String, dynamic>> list) {}
  @override
  Future<List<Map<String, dynamic>>> discoverable() async => const [];
  @override
  Future<ServerSession> ensureSession(
          {int Function()? now, bool again = false}) async =>
      refuses == null ? session! : throw ServerProblem(refuses!, status: 403);

  @override
  Future<Map<String, dynamic>> manage(String method, String path,
      {Object? body, Duration timeout = const Duration(seconds: 60)}) async {
    calls.add('$method $path');
    if (method != 'GET') onSend?.call(method, path);
    return answers[path] ?? const {};
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}
