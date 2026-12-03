// S9 (ADR-0009 §5): a notebook writes a format older devices cannot read only
// once every device that has written to it says it reads it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/format_gate.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';

void main() {
  late Directory dir;
  late OpLogStore store;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('onote_gate_');
    store = OpLogStore(dir)..ensureInitialised(notebookId: 'nb', title: 'Gate');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  // Device ids as the app makes them.
  const a = '019fdff4-8c31-7a2e-9c11-0000000000aa';
  const b = '019fdff4-8c31-7a2e-9c11-0000000000bb';

  void writes(String device, int seq) => store.append(device, [
        Op(
            device: device,
            seq: seq,
            lamport: seq,
            timestamp: 0,
            kind: OpKind.notebookMeta,
            data: {'n': seq})
      ]);

  test('a device that says nothing reads what 1.0.x reads', () {
    writes(a, 1);
    expect(FormatGate.everyWriterReads(store, 'op', 2), isTrue);
    expect(FormatGate.inkWriteVersion(store), 1);
  });

  test('the new ink layout waits for every device that has written', () {
    writes(a, 1);
    writes(b, 1);
    expect(FormatGate.announce(store, a), isTrue);
    expect(store.readDeviceFiles()[a]!['reads'], FormatGate.readsHere);
    expect(FormatGate.inkWriteVersion(store), 1, reason: 'b is an older build');
    FormatGate.announce(store, b);
    expect(FormatGate.inkWriteVersion(store), 2);
  });

  test('announcing keeps the device name and what a newer build said', () {
    store.writeDeviceFile(a, {
      'label': 'Laptop',
      'reads': {'op': 2, 'ink': 3, 'table': 1}
    });
    FormatGate.announce(store, a);
    final f = store.readDeviceFiles()[a]!;
    expect(f['label'], 'Laptop');
    expect(f['reads'], {'op': 2, 'ink': 3, 'table': 1});
  });

  test('a retired device no longer holds it back, until it writes again', () {
    writes(a, 1);
    writes(b, 1);
    FormatGate.announce(store, a);
    expect(FormatGate.inkWriteVersion(store), 1);
    expect(FormatGate.retire(store, a, b), isTrue);
    expect(FormatGate.inkWriteVersion(store), 2);
    // It was not gone after all.
    writes(b, 2);
    expect(FormatGate.inkWriteVersion(store), 1);
  });

  test('a device cannot retire itself', () {
    writes(a, 1);
    expect(FormatGate.retire(store, a, a), isFalse);
  });
}
