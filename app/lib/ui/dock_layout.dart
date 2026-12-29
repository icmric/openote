/// Where each dockable thing sits: the left edge, the right edge or the bottom.
///
/// Pure data and rules, no widgets, so the one docking system is decided here
/// and the shell, the panels and the PDF viewer all ask it the same questions.
///
/// Rules:
/// * An edge holds any number of dockables and shows them all: side by side
///   along the bottom, one above the other down a side.
/// * A dockable lives on exactly one edge, or is floating (a window).
library;

import 'dart:ui' show Offset, Rect, Size;

enum DockEdge { left, right, bottom }

/// What is docked where, for dockables identified by [T] (a panel kind, or the
/// viewer).
class DockLayout<T extends Object> {
  DockLayout({Map<DockEdge, List<T>>? edges})
      : _items = {
          for (final e in DockEdge.values) e: [...?edges?[e]],
        } {
    // Fail safe on odd saved data: a dockable on two edges keeps its first.
    final seen = <T>{};
    for (final e in DockEdge.values) {
      _items[e]!.removeWhere((t) => !seen.add(t));
    }
  }

  final Map<DockEdge, List<T>> _items;

  /// Everything docked on [edge], in order (left to right, or top to bottom).
  List<T> items(DockEdge edge) => List.unmodifiable(_items[edge]!);

  /// The edge [item] is docked on, or null when it is not docked.
  DockEdge? edgeOf(T item) {
    for (final e in DockEdge.values) {
      if (_items[e]!.contains(item)) return e;
    }
    return null;
  }

  /// Everything docked, on every edge.
  List<T> get open => [
        for (final e in DockEdge.values) ..._items[e]!,
      ];

  /// Docks [item] on [edge], at [index] or at the end. Moves it from wherever
  /// it was; what the edge already holds stays.
  void dock(T item, DockEdge edge, {int? index}) {
    undock(item);
    final list = _items[edge]!;
    list.insert((index ?? list.length).clamp(0, list.length), item);
  }

  /// Takes [item] off its edge.
  void undock(T item) {
    for (final e in DockEdge.values) {
      _items[e]!.remove(item);
    }
  }

  Map<String, Object?> toJson(String Function(T) name) => {
        for (final e in DockEdge.values)
          e.name: [for (final t in _items[e]!) name(t)],
      };

  /// Reads a saved layout. Names that no longer exist are dropped, never
  /// guessed at.
  static DockLayout<T> fromJson<T extends Object>(
      Object? json, T? Function(String) parse) {
    final items = <DockEdge, List<T>>{};
    if (json is Map) {
      for (final e in DockEdge.values) {
        final list = json[e.name];
        if (list is List) {
          items[e] = [
            for (final n in list)
              if (n is String && parse(n) != null) parse(n) as T,
          ];
        }
      }
    }
    return DockLayout<T>(edges: items);
  }
}

/// The edge a window dragged to [pointer] would snap to, or null when it is
/// out in the middle and stays floating. The bottom wins in the bottom corners
/// because a bottom dock spans the full width.
///
/// [reluctant] is the edge the window has just been pulled away from: its zone
/// is a good deal smaller, so it does not catch the window again at once and
/// the other edges are easy to reach. The caller drops it once the window has
/// been out in the middle.
DockEdge? dockEdgeAt(Offset pointer, Size area, {DockEdge? reluctant}) {
  // A share of the area, within limits, so it is easy to reach on a big
  // screen and still leaves a middle on a small one.
  double zone(DockEdge e, double full) =>
      e == reluctant ? full * kReluctantZone : full;
  final across = (area.width * .14).clamp(96.0, 220.0);
  final down = (area.height * .22).clamp(96.0, 200.0);
  if (pointer.dy >= area.height - zone(DockEdge.bottom, down)) {
    return DockEdge.bottom;
  }
  if (pointer.dx >= area.width - zone(DockEdge.right, across)) {
    return DockEdge.right;
  }
  if (pointer.dx <= zone(DockEdge.left, across)) return DockEdge.left;
  return null;
}

/// How much of its zone an edge keeps just after a window leaves it.
const kReluctantZone = .35;

/// The same for a window with a body: the part of it that leads. Dragged
/// right, its right edge is what meets the edge of the page, dragged left its
/// left edge, dragged down its bottom edge, wherever it was grabbed. [heading]
/// says which way it has been moving (-1, 0 or 1 on each axis; 0 means no
/// lean, and the pointer is used).
DockEdge? dockEdgeForWindow(
    Rect window, Offset pointer, ({int x, int y}) heading, Size area,
    {DockEdge? reluctant}) {
  final probe = Offset(
    heading.x > 0
        ? window.right
        : heading.x < 0
            ? window.left
            : pointer.dx,
    heading.y > 0 ? window.bottom : pointer.dy,
  );
  return dockEdgeAt(probe, area, reluctant: reluctant);
}

/// The strip that lights up for [edge] inside [area], [share] of the way across
/// (side) or down (bottom).
Rect dockZone(DockEdge edge, Size area, {double share = 0.38}) =>
    switch (edge) {
      DockEdge.left => Rect.fromLTWH(0, 0, area.width * share, area.height),
      DockEdge.right => Rect.fromLTWH(
          area.width * (1 - share), 0, area.width * share, area.height),
      DockEdge.bottom => Rect.fromLTWH(
          0, area.height * (1 - share), area.width, area.height * share),
    };
