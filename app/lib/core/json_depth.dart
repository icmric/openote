/// Whether [value], a decoded JSON document, is nested no deeper than [max]
/// levels of lists and maps.
///
/// Reading JSON is not limited by how deeply it nests, but writing it back is:
/// a document a few thousand levels deep reads fine and then throws a stack
/// overflow the moment it is saved. Anyone who can write into a shared
/// notebook could therefore make a page that can never be saved again, so what
/// comes from outside is checked here first. Walks with a list, not by calling
/// itself, so that a deep document cannot overflow the check.
bool jsonNestsWithin(Object? value, int max) {
  var level = <Object?>[value];
  for (var depth = 0; level.isNotEmpty; depth++) {
    if (depth > max) return false;
    final next = <Object?>[];
    for (final v in level) {
      if (v is Map) {
        next.addAll(v.values);
      } else if (v is List) {
        next.addAll(v);
      }
    }
    level = next;
  }
  return true;
}
