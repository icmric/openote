/// Where each dockable thing sits: the left edge, the right edge or the bottom.
///
/// Pure data and rules, no widgets, so the one docking system is decided here
/// and the shell, the panels and the PDF viewer all ask it the same questions
/// (the VS Code model: a rail per edge, one thing open per side edge, tabs along
/// the bottom).
///
/// Rules, in the order they matter:
/// * A side edge (left or right) shows one dockable at a time. Opening another
///   there replaces it, so at most two side panels are open together.
/// * The bottom edge holds any number of dockables as tabs, one shown.
/// * A dockable lives on exactly one edge, or is floating (a window).
library;

import 'dart:ui' show Offset, Rect, Size;

enum DockEdge { left, right, bottom }

/// What is docked where, for dockables identified by [T] (a panel kind, or the
/// viewer).
class DockLayout<T extends Object> {
  DockLayout({
    Map<DockEdge, List<T>>? edges,
    Map<DockEdge, T?>? shown,
  })  : _tabs = {
          for (final e in DockEdge.values) e: [...?edges?[e]],
        },
        _shown = {for (final e in DockEdge.values) e: shown?[e]} {
    // Fail safe on odd saved data: a dockable on two edges keeps its first.
    final seen = <T>{};
    for (final e in DockEdge.values) {
      _tabs[e]!.removeWhere((t) => !seen.add(t));
      if (!_tabs[e]!.contains(_shown[e])) _shown[e] = null;
    }
  }

  final Map<DockEdge, List<T>> _tabs;
  final Map<DockEdge, T?> _shown;

  /// Everything docked on [edge], in tab order.
  List<T> tabs(DockEdge edge) => List.unmodifiable(_tabs[edge]!);

  /// What [edge] currently shows, or null when it is closed.
  T? shown(DockEdge edge) => _shown[edge];

  /// The edge [item] is docked on, or null when it is not docked.
  DockEdge? edgeOf(T item) {
    for (final e in DockEdge.values) {
      if (_tabs[e]!.contains(item)) return e;
    }
    return null;
  }

  /// Everything currently visible.
  List<T> get open => [
        for (final e in DockEdge.values)
          if (_shown[e] != null) _shown[e]!,
      ];

  /// Docks [item] on [edge] and shows it. Moves it from wherever it was.
  /// A side edge drops what it held (it goes back to being undocked, still
  /// reachable from its icon); the bottom adds a tab.
  void dock(T item, DockEdge edge) {
    undock(item);
    if (edge != DockEdge.bottom) {
      _tabs[edge]!.clear();
    }
    _tabs[edge]!.add(item);
    _shown[edge] = item;
  }

  /// Takes [item] off its edge.
  void undock(T item) {
    for (final e in DockEdge.values) {
      if (_tabs[e]!.remove(item) && _shown[e] == item) {
        _shown[e] = _tabs[e]!.isEmpty ? null : _tabs[e]!.last;
      }
    }
  }

  /// Hides what [edge] shows without forgetting the tabs.
  void close(DockEdge edge) => _shown[edge] = null;

  /// Shows the tab [item] on its own edge.
  void show(T item) {
    final e = edgeOf(item);
    if (e != null) _shown[e] = item;
  }

  Map<String, Object?> toJson(String Function(T) name) => {
        for (final e in DockEdge.values)
          e.name: {
            'tabs': [for (final t in _tabs[e]!) name(t)],
            if (_shown[e] != null) 'shown': name(_shown[e] as T),
          },
      };

  /// Reads a saved layout. Names that no longer exist are dropped, never
  /// guessed at.
  static DockLayout<T> fromJson<T extends Object>(
      Object? json, T? Function(String) parse) {
    final tabs = <DockEdge, List<T>>{};
    final shown = <DockEdge, T?>{};
    if (json is Map) {
      for (final e in DockEdge.values) {
        final m = json[e.name];
        if (m is! Map) continue;
        final list = m['tabs'];
        if (list is List) {
          tabs[e] = [
            for (final n in list)
              if (n is String && parse(n) != null) parse(n) as T,
          ];
        }
        final s = m['shown'];
        if (s is String) shown[e] = parse(s);
      }
    }
    return DockLayout<T>(edges: tabs, shown: shown);
  }
}

/// How close to an edge a drag must be before the snap zone lights up.
const double kDockSnapReach = 56;

/// The edge a window dragged to [pointer] would snap to, or null when it is
/// out in the middle and stays floating. The bottom wins in the bottom corners
/// because a bottom dock spans the full width.
DockEdge? dockEdgeAt(Offset pointer, Size area) {
  if (pointer.dy >= area.height - kDockSnapReach) return DockEdge.bottom;
  if (pointer.dx >= area.width - kDockSnapReach) return DockEdge.right;
  if (pointer.dx <= kDockSnapReach) return DockEdge.left;
  return null;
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
