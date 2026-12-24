// What an admin is told when someone guesses at a server's codes: the answer
// read safely, and the words for each kind.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/gen/app_localizations_en.dart';
import 'package:openote/sync/server_blocks.dart';
import 'package:openote/ui/alert_popup.dart' show blockText;

void main() {
  test('reads blocks and the codes at risk; nonsense is left out', () {
    final got = ServerBlocks.fromJson({
      'blocks': [
        {
          'at': 1797000000000, 'until': 1797003600000, 'tries': 40,
          'what': 'codes', 'network': '203.0.113.5', 'active': true,
        },
        {'at': 'yesterday'},
        'no',
      ],
      'open': [
        {'scope': 'space', 'name': 'Physics'},
        {'scope': 'staff', 'name': ''},
      ],
    });
    expect(got.blocks, hasLength(1));
    expect(got.blocks.single.canLift, isTrue);
    expect(got.open, ['Physics', '']);
    expect(ServerBlocks.fromJson('nonsense').blocks, isEmpty);
    expect(ServerBlocks.fromJson({'blocks': null}).open, isEmpty);
  });

  test('only a network blocked for join codes can be lifted', () {
    final at = DateTime(2026, 12, 24, 9);
    ServerBlock b({String? net = 'n', bool rec = false, bool active = true}) =>
        ServerBlock(
            at: at, until: at, tries: 40,
            network: net, recovery: rec, active: active);
    expect(b().canLift, isTrue);
    expect(b(net: null).canLift, isFalse); // the whole server's count stays
    expect(b(rec: true).canLift, isFalse);
    expect(b(active: false).canLift, isFalse);
  });

  test('a blocked device: who is on it when known, and lifted alone', () {
    final l = LEn();
    ServerBlock read(Map<String, dynamic> more) => ServerBlocks.fromJson({
          'blocks': [
            {
              'at': 1797000000000, 'until': 1797086400000, 'tries': 10,
              'what': 'device', 'network': '203.0.113.5', 'key': 'ab12',
              'active': true, 'person': null, 'label': '', ...more,
            }
          ]
        }).blocks.single;
    expect(read({}).canLift, isTrue);
    expect(read({}).liftBody, {'device': 'ab12'});
    expect(blockText(l, read({})),
        l.serverBlockDeviceUnknown(10, '203.0.113.5'));
    expect(blockText(l, read({'person': 'Sam', 'label': 'Lab PC 4'})),
        l.serverBlockDevice(10, 'Lab PC 4', '203.0.113.5', 'Sam'));
    expect(ServerBlock(at: DateTime(2026), until: DateTime(2026), tries: 40,
        network: 'n').liftBody, isEmpty);
  });

  test('says where they came from', () {
    final l = LEn();
    final at = DateTime(2026, 12, 24, 9);
    String say({String? net, bool rec = false, bool here = false}) => blockText(
        l,
        ServerBlock(
            at: at, until: at, tries: 40,
            network: net, recovery: rec, here: here));
    expect(say(net: '203.0.113.5'), contains('203.0.113.5'));
    expect(say(net: '203.0.113.5', here: true), 
        allOf(contains('your own network'), contains('203.0.113.5')));
    expect(say(), contains('several networks'));
    expect(say(net: '203.0.113.5', rec: true), contains('recovery codes'));
  });
}
