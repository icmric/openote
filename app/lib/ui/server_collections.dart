/// **Collections** in a server's window (design 25 December 2026): a named
/// group of notebooks and teams, one inside another at most. They only
/// organise; who can see a notebook comes from its own sharing. Admins make
/// and arrange them; everyone sees the ones that lead to what they have.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../sync/server_account.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'server_calls.dart' show ManageCall;

/// One collection, as the server sent it.
class ServerCollection {
  const ServerCollection(
      {required this.id, required this.name, this.parent});
  final String id;
  final String name;
  final String? parent;
}

/// Asks [a]'s server for the collections this person may see. Throws
/// `ServerProblem`.
Future<List<ServerCollection>> readServerCollections(ServerAccount a) =>
    readCollections(a.manage);

/// The same, from a window that holds only the [call].
Future<List<ServerCollection>> readCollections(ManageCall call) async {
  final r = await call('GET', '/api/v1/collections');
  return [
    for (final x in (r['items'] as List? ?? const []))
      if (x is Map && x['id'] is String)
        ServerCollection(
            id: x['id'] as String,
            name: (x['name'] as String?) ?? '',
            parent: x['parent'] as String?)
  ];
}

/// Where to put something: one of [collections], or none. Null when asked to
/// stop; an empty string means *No collection*.
Future<String?> showMoveToCollection(BuildContext context,
    List<ServerCollection> collections, String? current) {
  final l = L.of(context);
  final tops = collections.where((c) => c.parent == null);
  Widget option(BuildContext c, String? id, String name, {double indent = 0}) {
    final on = (current ?? '') == (id ?? '');
    return InkWell(
      mouseCursor: SystemMouseCursors.click,
      onTap: () => Navigator.pop(c, id ?? ''),
      child: Padding(
        padding: EdgeInsets.fromLTRB(indent, 10, 0, 10),
        child: Row(children: [
          SizedBox(
              width: 24,
              child: on ? const Icon(Icons.check, size: OnoteIcon.sm) : null),
          Expanded(child: Text(name, style: OnoteType.ui)),
        ]),
      ),
    );
  }

  return showOnoteDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(l.serverMoveTo),
      content: DialogBody(width: 340, children: [
        option(c, null, l.serverNoCollection),
        for (final t in tops) ...[
          option(c, t.id, t.name),
          for (final k in collections.where((x) => x.parent == t.id))
            option(c, k.id, k.name, indent: 20),
        ],
      ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c), child: Text(l.commonCancel)),
      ],
    ),
  );
}
