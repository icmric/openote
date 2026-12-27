// The name a device goes by in a notebook (owner, 24 December 2026): its own
// name when it has a real one, otherwise plain words. A name nobody chose
// follows the device; one the person typed never changes.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/sync/device_label.dart';
import 'package:openote/sync/op_log.dart';

void main() {
  late Directory tmp;
  late OpLogStore store;
  late L words;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('onote_label_');
    store = OpLogStore(Directory('${tmp.path}/nb.onotebook'))
      ..ensureInitialised(notebookId: 'nb', title: 'Nb');
    words = onoteStrings(null);
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  test('the device\'s own name is used, but not a made-up or empty one', () {
    expect(DeviceLabels.hostLabel('ideapad'), 'ideapad');
    expect(
        DeviceLabels.hostLabel('Erics-MacBook-Pro.local'), 'Erics-MacBook-Pro');
    expect(DeviceLabels.hostLabel('DESKTOP-4G7H2K1'), isNull);
    expect(DeviceLabels.hostLabel('LAPTOP-AB12CD3'), isNull);
    expect(DeviceLabels.hostLabel('localhost'), isNull);
    expect(
        DeviceLabels.hostLabel(
            'iad20-gt1018-741c7480-a4f9-4fa6-971f-79f57301d539'),
        isNull);
    expect(DeviceLabels.hostLabel(''), isNull);
    expect(DeviceLabels.hostLabel(null), isNull);
    expect(DeviceLabels.hostLabel('x' * 80)!.length, 60);
  });

  test('with no real name the plain words are used', () {
    final d = DeviceLabels.defaultLabel(words, 'DESKTOP-4G7H2K1');
    expect(d, isNot(contains('DESKTOP')));
    expect(d, isNotEmpty);
    expect(DeviceLabels.defaultLabel(words, 'ideapad'), 'ideapad');
  });

  test('a name nobody chose follows the device when it is renamed', () {
    expect(DeviceLabels.ensureNamed(store, 'me', words: words, host: 'ideapad'),
        isTrue);
    expect(DeviceLabels.labelOf(store, 'me'), 'ideapad');
    // Same name again: nothing to write.
    expect(DeviceLabels.ensureNamed(store, 'me', words: words, host: 'ideapad'),
        isFalse);
    expect(DeviceLabels.ensureNamed(store, 'me', words: words, host: 'studio'),
        isTrue);
    expect(DeviceLabels.labelOf(store, 'me'), 'studio');
  });

  test('a name the person typed is never changed', () {
    expect(DeviceLabels.set(store, 'me', 'Kitchen laptop'), isTrue);
    expect(DeviceLabels.ensureNamed(store, 'me', words: words, host: 'studio'),
        isFalse);
    expect(DeviceLabels.labelOf(store, 'me'), 'Kitchen laptop');
  });

  test('a plain default written before names were marked is brought up to date',
      () {
    DeviceLabels.set(store, 'me', words.deviceWindows);
    expect(DeviceLabels.ensureNamed(store, 'me', words: words, host: 'ideapad'),
        isTrue);
    expect(DeviceLabels.labelOf(store, 'me'), 'ideapad');
  });
}
