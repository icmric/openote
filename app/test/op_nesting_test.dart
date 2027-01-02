import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/core/json_depth.dart';
import 'package:openote/sync/op.dart';

String _line(Object? data) => jsonEncode({
      'v': 1,
      'dev': 'd1',
      'seq': 1,
      'lc': 1,
      'ts': 0,
      'enc': 'none',
      'op': 'page.put',
      'd': data,
    });

void main() {
  // jsonEncode would overflow the stack on these, so the test builds the text.
  String deep(int n) => '${'[' * n}${']' * n}';

  test('an op whose data nests absurdly deep is not taken in', () {
    final line = '{"v":1,"dev":"d1","seq":1,"lc":1,"ts":0,"enc":"none","op":"page.put","d":${deep(20000)}}';
    expect(Op.decode(line), isNull);
  });

  test('an op that nests as much as any page does is', () {
    final op = Op.decode(_line({'blocks': [{'content': {'cells': [[{'text': 'x'}]]}}]}));
    expect(op, isNotNull);
    expect(() => jsonEncode(op!.toJson()), returnsNormally);
    expect(Op.decode('{"v":1,"dev":"d1","seq":1,"lc":1,"ts":0,"enc":"none","op":"page.put","d":${deep(Op.kOpMostDepth - 2)}}'), isNotNull);
  });

  test('the check itself cannot be overflowed', () {
    expect(jsonNestsWithin(jsonDecode(deep(2000000)), 100), isFalse);
    expect(jsonNestsWithin({'a': [1, 2, {'b': []}]}, 3), isTrue);
    expect(jsonNestsWithin({'a': [1, 2, {'b': []}]}, 2), isFalse);
    expect(jsonNestsWithin('text', 0), isTrue);
  });
}
