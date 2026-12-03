// What a replayed notebook IS, as comparable values: one canonical JSON string
// (and its sha256) per page, per node, plus the blobs and the notebook meta.
//
// Shared by the multi-device harness (convergence: "every device's state
// equals a fresh sorted replay"), the replay pin and the conformance corpus,
// so all three agree on what "the same state" means.
import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'package:openote/sync/materializer.dart';
import 'package:openote/sync/op.dart';

/// Every page and node of [m], keyed `page:<id>` / `node:<id>`, plus `blobs`
/// and `meta`, each as canonical JSON. Two materialisers hold the same state
/// exactly when these maps are equal.
Map<String, String> stateDigest(Materializer m) {
  final out = <String, String>{};
  for (final id in m.pages.keys) {
    out['page:$id'] = canonicalJson(m.pageMirror(id));
  }
  for (final n in m.nodes.values) {
    out['node:${n.id}'] = canonicalJson(n.toJson());
  }
  out['blobs'] = canonicalJson(m.blobs.toList()..sort());
  out['meta'] = canonicalJson(m.meta);
  return out;
}

/// [stateDigest] with each value replaced by its sha256, for a golden file
/// that pins real notebooks without copying their content.
Map<String, String> hashedDigest(Materializer m) => {
      for (final e in stateDigest(m).entries)
        e.key: sha256.convert(utf8.encode(e.value)).toString(),
    };

/// A fresh replay of [ops] in the total order: the reference answer.
Materializer replaySorted(Iterable<Op> ops) =>
    Materializer()..applyAll(ops.toList()..sort(Op.compare));

/// The keys whose values differ between two digests, for a failure message.
List<String> digestDiff(Map<String, String> a, Map<String, String> b) => [
      for (final k in {...a.keys, ...b.keys})
        if (a[k] != b[k]) k
    ]..sort();
