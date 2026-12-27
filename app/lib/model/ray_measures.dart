/// What a ray diagram says beside its rays when it is measured: how far, how
/// tall, how many times as large, real or not, and the angles.
///
/// Everything is worked out in the same numbers the rays are, so nothing here
/// can disagree with the picture. A centimetre is [kRayCm] on the page.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'flow_parts.dart';
import 'models.dart';
import 'number_line.dart' show LineScale;
import 'ray_optics.dart';

/// How long a centimetre is: a new lens has its focus at 10 of them.
const double kRayCm = 8.5;

/// What each measure's part in the diagram begins with (`ray`).
const kMeasure = 'mark.';

/// Thin lines and angles drawn round a diagram, which are over none of it: a
/// press goes through them.
bool drawnRound(Block b) => drawnRoundBy(b.content);
bool drawnRoundBy(Map<String, dynamic> content) =>
    const {'${kMeasure}lines', '${kMeasure}arcs'}.contains(content['ray']);

/// One thing said: words by themselves, or on a line between two places. [key]
/// is what it says in no language, so that two people who do not share one do
/// not keep changing it for each other.
typedef RayMark = ({String role, String says, String key, Offset at, Offset? to});

/// [lines] are thin and dotted, [arcs] the angles.
typedef RayMeasures = ({List<RayMark> marks, List<List<Offset>> lines, List<List<Offset>> arcs});

/// Everything there is to say of [seen], in the numbers [raysThrough] uses:
/// along the light from the middle of the lens, and up.
RayMeasures measuresOf(FlowPart part, Seen seen,
    {required double away,
    required double tall,
    required double focus,
    required double half,
    bool comma = false,
    required String real,
    required String virtual}) {
  final marks = <RayMark>[], lines = <List<Offset>>[], arcs = <List<Offset>>[];
  final says = LineScale(0, 1, 1, comma: comma);
  String number(double v, [int places = 1]) {
    final by = math.pow(10, places);
    return says.say((v * by).round() / by);
  }

  void say(String role, String words, Offset at, {Offset? to, String? key}) =>
      marks.add((role: '$kMeasure$role', says: words, key: key ?? words, at: at, to: to));
  String cm(double v) => '${number(v / kRayCm)} cm';

  final image = seen.image;
  final flat = part == FlowPart.planeMirror;
  final mirror =
      flat || part == FlowPart.concaveMirror || part == FlowPart.convexMirror;
  final spreads = part == FlowPart.concaveLens || part == FlowPart.convexMirror;

  // ── How far: under all of it, the shortest first ──
  final deep = image == null ? half : math.max(half, math.min(-image.tall, half * 2));
  final rows = [
    if (!flat) (role: 'f', at: seen.near!),
    (role: 'u', at: -away),
    if (image != null) (role: 'v', at: image.along),
  ]..sort((a, b) => a.at.abs().compareTo(b.at.abs()));
  final taken = <double, int>{};
  var lowest = 0.0;
  for (final r in rows) {
    final side = r.at.sign, row = taken[side] ?? 0;
    taken[side] = row + 1;
    final y = -(deep + 22 + row * 26);
    lowest = math.min(lowest, y);
    say(r.role, cm(r.at.abs()), Offset(math.min(r.at, 0), y), to: Offset(math.max(r.at, 0), y));
    // From the foot of what it is to: under the F there, and past the image.
    final foot = r.role == 'f'
        ? -40.0
        : r.role == 'v'
            ? math.min(0.0, image!.tall)
            : 0.0;
    lines.add([Offset(r.at, foot), Offset(r.at, y - 5)]);
  }
  lines.add([Offset(0, -half), Offset(0, lowest - 5)]);

  // ── How tall, and how many times as large ──
  say('hu', cm(tall), Offset(-away - 40, tall / 2));
  if (image != null) {
    final h = image.tall, out = image.along < 0 ? -1.0 : 1.0;
    final isReal = seen.rays.first.back == null;
    final times = '${number(h / tall, 2)}×';
    // On the side away from the lens, where no ray is on its way to it. Above
    // it where it is small and among them.
    say(
        'image',
        '${isReal ? real : virtual}\n$times\n${cm(h.abs())}',
        spreads
            ? Offset(image.along, (mirror ? h : math.max(tall, h)) + 36)
            : Offset(image.along + out * 40, h / 2),
        key: '${isReal ? 'real' : 'virtual'} $times ${cm(h.abs())}');
  }

  // ── Angles ──
  /// The angle at [c] from the way [a] to the way [b], in radians.
  void angle(String role, Offset c, double a, double b) {
    final turn = (b - a).abs();
    if (turn < .017) return;
    // Far enough out for the words to be between the two.
    // Nearer a mirror, which sends its rays back across there.
    final out = ((mirror ? 8.5 : 11) / math.sin(math.min(turn, math.pi / 2) / 2))
        .clamp(mirror ? 52.0 : 62.0, 124.0);
    final r = out > 70 ? 46.0 : out - 21;
    arcs.add([
      for (var i = 0; i <= 16; i++) c + Offset.fromDirection(a + (b - a) * i / 16, r)
    ]);
    say(role, '${number(turn * 180 / math.pi)}°', c + Offset.fromDirection((a + b) / 2, out.toDouble()));
  }

  // The ray through the middle: as steep on the way out as on the way in.
  final straight = math.atan2(tall, away);
  // Not on the way in where the thing or its image is in the way.
  if (away >= 90 && (mirror || !spreads)) {
    angle('a1', Offset.zero, math.pi, math.pi - straight);
  }
  if (mirror) {
    angle('a2', Offset.zero, math.pi, math.pi + straight);
  } else {
    angle('a2', Offset.zero, 0, -straight);
  }
  // The level ray: how far it is turned.
  final level = seen.rays.first;
  final went = level.to - Offset(0, level.meets);
  if (!flat && went.distance > 1) {
    final way = math.atan2(went.dy, went.dx.abs()), top = Offset(0, level.meets);
    if (mirror) {
      angle('a3', top, math.pi, math.pi - way);
    } else {
      angle('a3', top, 0, way);
      if (way.abs() >= .017) lines.add([top, top + const Offset(70, 0)]);
    }
  }
  return (marks: marks, lines: lines, arcs: arcs);
}

/// The number somebody has written over a measure, whatever they wrote after
/// it: `12`, `12 cm` or `12,5cm`.
String measureIn(String s) =>
    s.replaceAll(RegExp(r'(cm|°|×|x)\s*$', caseSensitive: false), '').trim();
