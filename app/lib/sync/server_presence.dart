import 'dart:async';

/// **Other people on a server notebook's page** (spec 15 §10, style guide
/// §7m). Never stored: it lives only while the connection is open.
///
/// A place is given in page units when the server passes them on: inside a
/// box ([bx], [by] from the box's top-left, with the line's height [h]) for a
/// caret, or on the page ([px], [py]) for a pointer. An older server passes
/// only [x] and [y], 0 to 1 across the page, which come close but not exact,
/// because a page's size differs a little between devices.
class Presence {
  const Presence({
    required this.device,
    required this.page,
    required this.x,
    required this.y,
    required this.at,
    this.name,
    this.box,
    this.bx,
    this.by,
    this.h,
    this.px,
    this.py,
  });

  final String device;
  final String? name;
  final String page;
  final String? box;
  final double x, y;
  final double? bx, by, h, px, py;

  /// When it last moved here. A still caret sends nothing new, so a repeat
  /// that changes nothing keeps this.
  final DateTime at;

  /// The same place with another name on the tag.
  Presence named(String? tag) => Presence(
        device: device,
        page: page,
        x: x,
        y: y,
        at: at,
        name: tag,
        box: box,
        bx: bx,
        by: by,
        h: h,
        px: px,
        py: py,
      );

  /// A caret in a box this device can place exactly.
  bool get isCaret => box != null && bx != null && by != null;

  /// A caret that also has a pointer: the writer moved their pointer while
  /// the caret shows. Typing again sends the caret alone.
  bool get hasPointerWithCaret => isCaret && px != null && py != null;

  /// From the server's `here`, or null for one that does not say enough.
  /// Nothing is guessed: no page or no device is nothing to show.
  static Presence? fromMessage(Map<String, dynamic> m,
      {String? knownName, required DateTime now}) {
    final device = m['device'], page = m['page'];
    final x = m['x'], y = m['y'];
    if (device is! String || page is! String || x is! num || y is! num) {
      return null;
    }
    double? d(String k) =>
        switch (m[k]) { final num n => n.toDouble(), _ => null };
    final name = m['name'];
    return Presence(
      device: device,
      page: page,
      box: m['box'] is String ? m['box'] as String : null,
      x: x.toDouble().clamp(0, 1),
      y: y.toDouble().clamp(0, 1),
      bx: d('bx'),
      by: d('by'),
      h: d('h'),
      px: d('px'),
      py: d('py'),
      name: name is String && name.trim().isNotEmpty ? name : knownName,
      at: now,
    );
  }

  /// Whether [other] is in the same place, so a repeat does not count as a
  /// move (the name tag fades after a still spell).
  bool samePlace(Presence other) =>
      page == other.page &&
      box == other.box &&
      bx == other.bx &&
      by == other.by &&
      px == other.px &&
      py == other.py &&
      x == other.x &&
      y == other.y;
}

/// Where this device is, to send.
class HereNow {
  const HereNow({
    required this.page,
    required this.x,
    required this.y,
    this.box,
    this.bx,
    this.by,
    this.h,
    this.px,
    this.py,
  });

  final String page;
  final String? box;
  final double x, y;
  final double? bx, by, h, px, py;

  static final _uuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

  /// The message, or null when a page or box id is not one the server takes
  /// (an imported page with an id of its own): nothing is sent for it.
  Map<String, dynamic>? toMessage() {
    if (!_uuid.hasMatch(page)) return null;
    final b = box != null && _uuid.hasMatch(box!) ? box : null;
    double r(double v) => (v * 10).roundToDouble() / 10;
    double inPage(double v) => r(v.clamp(-100000, 100000));
    return {
      't': 'here',
      'page': page,
      'box': b,
      'x': x.clamp(0.0, 1.0),
      'y': y.clamp(0.0, 1.0),
      'sharing': true,
      if (b != null && bx != null) 'bx': inPage(bx!),
      if (b != null && by != null) 'by': inPage(by!),
      if (b != null && h != null) 'h': r(h!.clamp(0, 10000)),
      // A pointer with a caret: the pointer moved while the caret is in a
      // box. Typing again sends the caret alone, which hides it.
      if (px != null) 'px': inPage(px!),
      if (py != null) 'py': inPage(py!),
    };
  }

  bool sameAs(HereNow o) =>
      page == o.page &&
      box == o.box &&
      bx == o.bx &&
      by == o.by &&
      h == o.h &&
      px == o.px &&
      py == o.py;
}

/// Sends this device's place at the pace the spec allows: at most ten a
/// second while it moves, nothing while it is still, and the last place again
/// every [repeat] so the server does not count it gone (spec 15 §10).
class HereSender {
  HereSender(this._send,
      {this.gap = const Duration(milliseconds: 100),
      this.repeat = const Duration(seconds: 12)});

  /// Sends one message; false when there is no connection to send on.
  final bool Function(Map<String, dynamic> message) _send;
  final Duration gap;
  final Duration repeat;

  HereNow? _last;
  Map<String, dynamic>? _waiting;
  DateTime _sentAt = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _soon;
  Timer? _again;

  /// This device is here now.
  void here(HereNow now) {
    if (_last != null && _last!.sameAs(now)) return;
    _last = now;
    final m = now.toMessage();
    if (m == null) return;
    _waiting = m;
    final wait = gap - DateTime.now().difference(_sentAt);
    if (wait <= Duration.zero) {
      _flush();
    } else {
      _soon ??= Timer(wait, _flush);
    }
  }

  /// A new connection: say where this device is straight away.
  void connected() {
    final m = _last?.toMessage();
    if (m == null) return;
    _waiting = m;
    _flush();
  }

  void _flush() {
    _soon?.cancel();
    _soon = null;
    final m = _waiting;
    if (m == null) return;
    if (!_send(m)) return; // kept for [connected]
    _waiting = null;
    _sentAt = DateTime.now();
    _again?.cancel();
    _again = Timer(repeat, () {
      final m = _last?.toMessage();
      if (m == null) return;
      _waiting = m;
      _flush();
    });
  }

  /// Not on a page of this notebook any more: nothing more is sent, and the
  /// server says gone after its quiet spell or the close.
  void away() {
    _last = null;
    _waiting = null;
    _soon?.cancel();
    _soon = null;
    _again?.cancel();
    _again = null;
  }

  void dispose() => away();
}
