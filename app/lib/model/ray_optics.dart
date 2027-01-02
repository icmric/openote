/// Where light goes: a ray diagram worked out from its lens or mirror, how far
/// off the focus is, and the thing it is of.
///
/// Along is measured from the middle of the lens, the way the light goes. Up is
/// up. Every sign is the usual one: a focus or an image on the far side of a
/// lens, or in front of a mirror, is more than nothing.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'flow_parts.dart';

/// Further than this an image is not drawn, and the rays only lead that way.
const double kFarImage = 800;

/// One ray: to where it meets the lens, on from there, and, where the light
/// only seems to come from the image, back to that.
typedef Ray = ({double meets, Offset to, Offset? back});

typedef Seen = ({
  /// How far along the image is, and how tall, less than nothing for one that
  /// is upside down. Null when there is none.
  ({double along, double tall})? image,

  /// Where the focus on the light's side is, and the one on the other.
  double? near,
  double? far,
  List<Ray> rays,
});

/// The rays from the top of a thing [tall] high, [away] in front of [part],
/// whose focus is [focus] from it. [half] is how far the glass goes up and
/// down, and [room] how far on a ray that never meets another is drawn.
Seen raysThrough(FlowPart part,
    {required double away,
    required double tall,
    required double focus,
    required double half,
    double room = 260}) {
  final mirror = const {
    FlowPart.concaveMirror, FlowPart.convexMirror, FlowPart.planeMirror, //
  }.contains(part);
  final flat = part == FlowPart.planeMirror;
  final spreads = part == FlowPart.concaveLens || part == FlowPart.convexMirror;
  final f = spreads ? -focus : focus;
  // Which way "on the far side" is: a mirror sends the light back.
  final on = mirror ? -1.0 : 1.0;
  final off = flat ? -away : 1 / away == 1 / f ? double.infinity : 1 / (1 / f - 1 / away);
  final there = off.isFinite && off.abs() < kFarImage;
  final leads = -off / away * tall;
  final image = there ? (along: on * off, tall: leads) : null;

  Ray ray(double meets, double slope) {
    // Up for each step along, on the way out.
    final from = Offset(0, meets);
    if (image != null && off > 0) {
      return (meets: meets, to: Offset(image.along, image.tall), back: null);
    }
    final long = math.max(room, focus * 2);
    return (
      meets: meets,
      to: from + Offset(on * long, slope * long),
      back: image == null ? null : Offset(image.along, image.tall),
    );
  }

  // Up for each step on, for what meets the glass at [meets]: they all lead to
  // the image, or away from it.
  double slope(double meets) => off.isFinite
      ? (leads - meets) / off
      : -tall / away;
  final hits = <double>[
    tall,
    0,
    // The one through the focus, which comes out level, or a flat mirror's
    // half way: only where there is glass for it.
    if (flat)
      tall / 2
    else if (image != null && image.tall.abs() <= half)
      image.tall,
  ];
  return (
    image: image,
    near: flat ? null : -focus,
    far: flat || mirror && !spreads ? null : focus,
    rays: [for (final h in hits) ray(h, slope(h))],
  );
}

/// How far away a thing is whose image is [along], by the same rule turned
/// round. Null when nothing could make an image there.
double? awayFor(FlowPart part, double along, double focus) {
  if (part == FlowPart.planeMirror) return along > 0 ? along : null;
  final mirror =
      part == FlowPart.concaveMirror || part == FlowPart.convexMirror;
  final spreads = part == FlowPart.concaveLens || part == FlowPart.convexMirror;
  final f = spreads ? -focus : focus, off = mirror ? -along : along;
  if (off == 0) return null;
  final u = 1 / (1 / f - 1 / off);
  return u.isFinite && u > 4 && u < kFarImage ? u : null;
}
