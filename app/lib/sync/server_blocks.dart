/// What a server's admins are told when someone guesses at codes
/// (`GET /api/v1/org/limits`, docs/server/10 §3.4): what was tried, from
/// where, until when it is blocked, and which codes were worth guessing.
library;

import 'server_account.dart';

/// One time the server blocked a network, a device, or everyone, for wrong
/// codes.
class ServerBlock {
  const ServerBlock({
    required this.at,
    required this.until,
    required this.tries,
    this.recovery = false,
    this.network,
    this.here = false,
    this.active = false,
    this.device,
    this.deviceName = '',
    this.person,
  });

  final DateTime at;
  final DateTime until;
  final int tries;

  /// Recovery codes were tried rather than join codes.
  final bool recovery;

  /// The internet address (or IPv6 network) it came from; null when the
  /// whole server reached its limit.
  final String? network;

  /// This device is on that network, as at a school where many people share
  /// one address.
  final bool here;

  /// It still holds.
  final bool active;

  /// One device was blocked, and not the network it is on: what the server
  /// knows it by. Null for every other block.
  final String? device;

  /// What the device is called, or empty when it has not said (it says so
  /// only when it joins).
  final String deviceName;

  /// Who is signed in on the device, or null.
  final String? person;

  /// An admin can lift it: one device's, or one network's for join codes. The
  /// server-wide count is what keeps codes safe, so it only ends with the
  /// hour.
  bool get canLift =>
      active && !recovery && (device != null || network != null);

  /// What to send to lift it: the one device, or every network.
  Map<String, dynamic> get liftBody => {if (device != null) 'device': device};

  static ServerBlock? fromJson(Object? j) {
    if (j is! Map) return null;
    final at = j['at'], until = j['until'], tries = j['tries'];
    if (at is! int || until is! int || tries is! int) return null;
    return ServerBlock(
      at: DateTime.fromMillisecondsSinceEpoch(at),
      until: DateTime.fromMillisecondsSinceEpoch(until),
      tries: tries,
      recovery: j['what'] == 'recovery',
      network: j['network'] as String?,
      here: j['here'] == true,
      active: j['active'] == true,
      device: j['what'] == 'device' ? j['key'] as String? : null,
      deviceName: j['label'] is String ? j['label'] as String : '',
      person: j['person'] as String?,
    );
  }
}

/// A server's blocks in the last week, newest first, and the classes and
/// notebooks whose code lets people in without anyone approving. An empty
/// name is the staff code's.
class ServerBlocks {
  const ServerBlocks(this.blocks, this.open);

  final List<ServerBlock> blocks;
  final List<String> open;

  factory ServerBlocks.fromJson(Object? j) {
    final blocks = j is Map ? j['blocks'] : null;
    final open = j is Map ? j['open'] : null;
    return ServerBlocks([
      for (final b in (blocks is List ? blocks : const []))
        if (ServerBlock.fromJson(b) case final b?) b
    ], [
      for (final o in (open is List ? open : const []))
        if (o is Map) o['name'] is String ? o['name'] as String : ''
    ]);
  }
}

/// The newest block an admin has not put away, for the card in the corner.
class BlockAlert {
  const BlockAlert(this.account, this.block, this.open);

  final ServerAccount account;
  final ServerBlock block;
  final List<String> open;
}
