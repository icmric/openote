// What each language's settings colour, read off the real spans.
//
// The highlighter's languages differ in how they write comments, which
// quotes open a string and whether keywords care about case. These tests
// pin those differences, one language at a time, so a change to the shared
// tokenizer cannot quietly break the language it was not made for.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/editor/code_highlight.dart';

/// The five colours, taken from snippets whose colouring is not in question.
final _kw = _style(highlightCode('return 1', 'js', false), 'return');
final _type = _style(highlightCode('int x', 'c', false), 'int');
final _str = _style(highlightCode('"a"', 'js', false), '"a"');
final _num = _style(highlightCode('x 1', 'js', false), '1');
final _com = _style(highlightCode('// c', 'js', false), '// c');

TextStyle? _style(List<TextSpan> spans, String text) {
  for (final s in spans) {
    if (s.text == text) return s.style;
  }
  throw StateError('no span reads "$text" in ${spans.map((s) => s.text)}');
}

/// The style the whole of [text] is drawn in, wherever it is in [spans]. A
/// token can share a span with its neighbours (two comments in a row), so
/// this walks characters, not spans.
TextStyle? _styleOf(List<TextSpan> spans, String text) {
  final all = spans.map((s) => s.text).join();
  final at = all.indexOf(text);
  if (at < 0) throw StateError('"$text" is not in the source');
  TextStyle? found;
  var pos = 0;
  var first = true;
  for (final s in spans) {
    final t = s.text ?? '';
    final from = pos, to = pos + t.length;
    pos = to;
    if (to <= at || from >= at + text.length) continue;
    if (first) {
      found = s.style;
      first = false;
    } else if (s.style != found) {
      throw StateError('"$text" is drawn in more than one style');
    }
  }
  return found;
}

TextStyle? _in(String lang, String src, String text) =>
    _styleOf(highlightCode(src, lang, false), text);

void main() {
  test('the reference colours are five different colours', () {
    final colours = {_kw, _type, _str, _num, _com}.map((s) => s?.color);
    expect(colours.toSet().length, 5);
  });

  group('Python', () {
    test('a docstring is one string, over every line it covers', () {
      const src = 'def f(x):\n'
          '    """Square x.\n'
          '\n'
          '    Returns x times x.\n'
          '    """\n'
          '    return x * x\n';
      expect(_in('python', src, '"""Square x.\n\n    Returns x times x.\n    """'),
          _str);
      expect(_in('python', src, 'return'), _kw,
          reason: 'the code after the docstring is code again');
    });

    test("'''single-quoted''' too, and an empty string is still empty", () {
      expect(_in('python', "x = '''a\nb'''\ny = 1", "'''a\nb'''"), _str);
      expect(_in('python', 'x = ""\ny = 1', '""'), _str);
      expect(_in('python', 'x = ""\ny = 1', '1'), _num);
    });

    test('a hash inside a string is not a comment', () {
      expect(_in('python', 's = "#1"', '"#1"'), _str);
    });
  });

  group('SQL', () {
    test('keywords are keywords in any case', () {
      for (final w in ['SELECT', 'select', 'Select']) {
        expect(_in('sql', '$w name FROM t', w), _kw, reason: w);
      }
      expect(_in('sql', 'select a from t group by a order by a', 'group'), _kw);
      expect(_in('sql', 'select a from t group by a order by a', 'order'), _kw);
    });

    test('column types are types', () {
      expect(_in('sql', 'CREATE TABLE t (n INTEGER, s varchar(9))', 'INTEGER'),
          _type);
      expect(_in('sql', 'CREATE TABLE t (n INTEGER, s varchar(9))', 'varchar'),
          _type);
    });

    test("a doubled quote stays inside its string: 'it''s'", () {
      expect(_in('sql', "SELECT 'it''s' AS x", "'it''s'"), _str);
      expect(_in('sql', "SELECT 'it''s' AS x", 'AS'), _kw);
    });

    test('both comment forms', () {
      expect(_in('sql', 'SELECT 1 -- one', '-- one'), _com);
      expect(_in('sql', 'SELECT /* two */ 2', '/* two */'), _com);
    });

    test('a name that only contains a keyword is not one', () {
      expect(_in('sql', 'SELECT selection FROM t', 'selection'), isNull);
    });
  });

  group('HTML', () {
    const page = '<!DOCTYPE html>\n'
        '<!-- the header -->\n'
        '<p class="lead" hidden>Don\'t &amp; won\'t</p>\n'
        '<input type=text>';

    test('tag names are keywords, attributes types, values strings', () {
      final s = highlightCode(page, 'html', false);
      expect(_styleOf(s, 'p'), _kw);
      expect(_styleOf(s, 'class'), _type);
      expect(_styleOf(s, '"lead"'), _str);
      expect(_styleOf(s, 'hidden'), _type);
      expect(_styleOf(s, 'input'), _kw);
      expect(_styleOf(s, 'text>'.substring(0, 4)), _str,
          reason: 'an unquoted value is still a value');
    });

    test('a comment is a comment, and the doctype a keyword', () {
      final s = highlightCode(page, 'html', false);
      expect(_styleOf(s, '<!-- the header -->'), _com);
      expect(_styleOf(s, '<!DOCTYPE html>'), _kw);
    });

    test("the words between tags are words: an apostrophe opens nothing", () {
      final s = highlightCode(page, 'html', false);
      expect(_styleOf(s, "Don't "), isNull);
      expect(_styleOf(s, " won't"), isNull);
      expect(_styleOf(s, '&amp;'), _type);
    });

    test('a closing tag is coloured like its opening one', () {
      expect(_in('html', '<div></div>', '</'), isNull);
      final s = highlightCode('<div></div>', 'html', false);
      expect(s.where((x) => x.text == 'div').every((x) => x.style == _kw), isTrue);
    });

    test('a script is JavaScript and a style is CSS', () {
      const src = '<script>\nconst n = 1; // one\n</script>\n'
          '<style>\nbody { color: red; }\n</style>';
      expect(_in('html', src, 'const'), _kw);
      expect(_in('html', src, '// one'), _com);
      expect(_in('html', src, 'color'), _kw);
    });

    test('half a tag, while it is being typed, colours what it can', () {
      expect(() => highlightCode('<a href="x', 'html', false), returnsNormally);
      expect(() => highlightCode('<script>let a', 'html', false), returnsNormally);
      expect(_in('html', '<a href="x', 'a'), _kw);
    });
  });

  group('CSS', () {
    const sheet = '@media (max-width: 600px) {\n'
        '  #main .card, h1:hover {\n'
        '    font-size: 1.5rem;\n'
        '    color: #1e40af !important;\n'
        '  }\n'
        '}';

    test('properties are keywords, values are not', () {
      final s = highlightCode(sheet, 'css', false);
      expect(_styleOf(s, 'font-size'), _kw);
      expect(_styleOf(s, 'color'), _kw);
    });

    test('selectors: ids and classes are types, elements keywords', () {
      final s = highlightCode(sheet, 'css', false);
      expect(_styleOf(s, '#main'), _type);
      expect(_styleOf(s, '.card'), _type);
      expect(_styleOf(s, 'h1'), _kw);
      expect(_styleOf(s, 'hover'), isNull, reason: 'a pseudo-class is not an element');
    });

    test('a number keeps its unit, and a hex colour reads as a number', () {
      final s = highlightCode(sheet, 'css', false);
      expect(_styleOf(s, '1.5rem'), _num);
      expect(_styleOf(s, '600px'), _num);
      expect(_styleOf(s, '#1e40af'), _num);
    });

    test('@rules and !important are keywords', () {
      final s = highlightCode(sheet, 'css', false);
      expect(_styleOf(s, '@media'), _kw);
      expect(_styleOf(s, '!important'), _kw);
    });
  });

  group('Rust and Dart', () {
    test("a lifetime is not a string", () {
      const src = "fn first<'a>(s: &'a str) -> &'a str { s }";
      expect(_in('rust', src, 'str'), _type,
          reason: 'before, everything after the first tick was a string');
      expect(_in('rust', "let c = 'x';", "'x'"), _str);
      expect(_in('rust', r"let c = '\n';", r"'\n'"), _str);
    });

    test("Dart's triple-quoted string runs over lines", () {
      const src = "var s = '''one\ntwo's''';\nvar n = 1;";
      expect(_in('dart', src, "'''one\ntwo's'''"), _str);
      expect(_in('dart', src, '1'), _num);
    });
  });

  group('Visual Basic', () {
    test("' and REM start a comment, and an apostrophe in one is fine", () {
      expect(_in('vb', "x = 1 ' don't", "' don't"), _com);
      expect(_in('vb', 'REM old code', 'REM old code'), _com);
      expect(_in('vb', 'rem old code', 'rem old code'), _com,
          reason: 'case does not matter in Visual Basic');
      expect(_in('vb', 'Dim Remainder As Integer', 'Remainder'), isNull,
          reason: 'REM only counts as a whole word');
    });

    test('keywords and types in any case', () {
      const src = 'Dim x As Integer\ndim y as string\nEND SUB';
      expect(_in('vb', src, 'Dim'), _kw);
      expect(_in('vb', src, 'dim'), _kw);
      expect(_in('vb', src, 'Integer'), _type);
      expect(_in('vb', src, 'string'), _type);
      expect(_in('vb', src, 'END'), _kw);
    });

    test('a quote inside a string is written twice', () {
      const src = 'Console.WriteLine("Say ""hi"" now")';
      expect(_in('vb', src, '"Say ""hi"" now"'), _str);
    });
  });

  group('Pseudocode', () {
    test('its words are keywords in capitals, and plain in a sentence', () {
      const src = 'IF mark >= 50 THEN\n    DISPLAY "Pass"\nENDIF\n'
          'read the mark and if it is high then say so';
      expect(_in('pseudocode', src, 'IF'), _kw);
      expect(_in('pseudocode', src, 'THEN'), _kw);
      expect(_in('pseudocode', src, 'ENDIF'), _kw);
      expect(_in('pseudocode', src, '"Pass"'), _str);
      expect(_in('pseudocode', src, 'read the mark and if it is high then'),
          isNull, reason: 'English stays English');
    });

    test("OCR's lower-case closing words count", () {
      const src = 'while x < 10\n  x = x + 1\nendwhile';
      expect(_in('pseudocode', src, 'endwhile'), _kw);
      expect(_in('pseudocode', src, 'while'), isNull,
          reason: 'a word English uses too');
    });

    test('the assignment arrow, types and // comments', () {
      const src = 'DECLARE Total : INTEGER\nTotal ← 0 // start\nx <- 1';
      expect(_in('pseudocode', src, 'DECLARE'), _kw);
      expect(_in('pseudocode', src, 'INTEGER'), _type);
      expect(_in('pseudocode', src, '←'), _kw);
      expect(_in('pseudocode', src, '<-'), _kw);
      expect(_in('pseudocode', src, '// start'), _com);
    });
  });

  group('Assembly', () {
    test('x86: instruction, registers, numbers, label and comment', () {
      const src = 'section .data\nmsg db "Hi", 10\nsection .text\n'
          '_start:\n    mov eax, 4     ; write\n    int 0x80';
      expect(_in('asm', src, 'section'), _kw);
      expect(_in('asm', src, '.data'), isNull, reason: 'an operand');
      expect(_in('asm', src, 'msg'), _type, reason: 'a label before db');
      expect(_in('asm', src, 'db'), _kw);
      expect(_in('asm', src, '"Hi"'), _str);
      expect(_in('asm', src, '_start'), _type);
      expect(_in('asm', src, 'mov'), _kw);
      expect(_in('asm', src, 'eax'), _type);
      expect(_in('asm', src, '4'), _num);
      expect(_in('asm', src, '; write'), _com);
      expect(_in('asm', src, '0x80'), _num);
    });

    test('MIPS: # is a comment, \$t0 a register, a directive a keyword', () {
      const src = '.text\nmain:  li \$t0, 5   # five\n        syscall';
      expect(_in('asm', src, '.text'), _kw);
      expect(_in('asm', src, 'main'), _type);
      expect(_in('asm', src, 'li'), _kw);
      expect(_in('asm', src, r'$t0'), _type);
      expect(_in('asm', src, '# five'), _com);
      expect(_in('asm', src, 'syscall'), _kw);
    });

    test('ARM and AQA: #5 is a number, not a comment', () {
      const src = 'MOV R0, #5\nloop: SUB R0, R0, #1\n  BNE loop // again';
      expect(_in('asm', src, 'MOV'), _kw);
      expect(_in('asm', src, 'R0'), _type);
      expect(_in('asm', src, '#5'), _num);
      expect(_in('asm', src, '#1'), _num);
      expect(_in('asm', src, '// again'), _com);
    });

    test("Little Man Computer: a bare label before the instruction", () {
      const src = '        INP\nloop    SUB one\n        BRP loop\none     DAT 1';
      expect(_in('asm', src, 'INP'), _kw);
      expect(_in('asm', src, 'loop'), _type);
      expect(_in('asm', src, 'SUB'), _kw);
      expect(_in('asm', src, 'BRP'), _kw);
      expect(_in('asm', 'one     DAT 1', 'one'), _type);
      expect(_in('asm', src, 'DAT'), _kw);
      expect(_in('asm', 'BRA loop', 'BRA'), _kw,
          reason: 'an instruction and its operand, not a label');
      expect(_in('asm', 'loop HLT', 'loop'), _type);
    });
  });

  group('MATLAB', () {
    test("' after a name or bracket transposes; elsewhere it is a string", () {
      const src = "B = A';\nC = x(1)';\nname = 'it''s';";
      expect(_in('matlab', src, "B = A';".substring(4)), isNull);
      expect(_in('matlab', src, "'it''s'"), _str);
      expect(_in('matlab', src, 'B'), isNull);
    });

    test('% comments, and %{ %} blocks only alone on their lines', () {
      const src = "x = 1; % one\n%{\nall of this\n%}\ny = 2;";
      expect(_in('matlab', src, '% one'), _com);
      expect(_in('matlab', src, '%{\nall of this\n%}'), _com);
      expect(_in('matlab', src, '2'), _num);
      const inline = 'x = 1; %{ not a block\ny = 2;';
      expect(_in('matlab', inline, '%{ not a block'), _com);
      expect(_in('matlab', inline, '2'), _num,
          reason: 'only a line comment, so y = 2 is code');
    });

    test('keywords', () {
      const src = 'function y = f(x)\n  if x > 0\n    y = x;\n  end\nend';
      expect(_in('matlab', src, 'function'), _kw);
      expect(_in('matlab', src, 'if'), _kw);
    });
  });

  group('R', () {
    test('arrows and pipes are keywords, and a dot belongs to its name', () {
      const src = 'df <- data.frame(x = c(1, 2))\ndf |> head()\nis.na(NA)';
      expect(_in('r', src, '<-'), _kw);
      expect(_in('r', src, '|>'), _kw);
      expect(_in('r', src, 'data.frame'), isNull, reason: 'one name');
      expect(_in('r', src, 'is.na'), isNull);
      expect(_in('r', src, 'NA'), _kw);
    });

    test('# comments, and both quotes', () {
      const src = "x <- 'a' # note\ny <- \"b\"";
      expect(_in('r', src, '# note'), _com);
      expect(_in('r', src, "'a'"), _str);
      expect(_in('r', src, '"b"'), _str);
    });
  });

  group('VHDL and Verilog', () {
    test("VHDL: no case, -- comments, and ' is a bit or an attribute", () {
      const src = "ENTITY counter IS\n  signal q : STD_LOGIC := '0'; -- reset\n"
          "end entity;\nif clk'event and clk = '1' then";
      expect(_in('vhdl', src, 'ENTITY'), _kw);
      expect(_in('vhdl', src, 'end'), _kw);
      expect(_in('vhdl', src, 'STD_LOGIC'), _type);
      expect(_in('vhdl', src, "'0'"), _str);
      expect(_in('vhdl', src, '-- reset'), _com);
      expect(_in('vhdl', src, 'event'), isNull,
          reason: "clk'event is an attribute, not the start of a string");
      expect(_in('vhdl', src, "'1'"), _str);
    });

    test('Verilog: sized numbers, `define, and system tasks', () {
      const src = "`define WIDTH 8\nmodule m(input wire clk);\n"
          "  reg [7:0] r = 8'hFF;\n  always @(posedge clk) r <= 'b0;\n"
          "  initial \$display(\"hi\"); // note\nendmodule";
      expect(_in('verilog', src, '`define'), _kw);
      expect(_in('verilog', src, 'module'), _kw);
      expect(_in('verilog', src, 'wire'), _type);
      expect(_in('verilog', src, "8'hFF"), _num);
      expect(_in('verilog', src, "'b0"), _num);
      expect(_in('verilog', src, 'posedge'), _kw);
      expect(_in('verilog', src, r'$display'), _type);
      expect(_in('verilog', src, '"hi"'), _str);
      expect(_in('verilog', src, '// note'), _com);
      expect(_in('verilog', src, 'endmodule'), _kw);
    });
  });

  group('Haskell, Prolog and Racket', () {
    test("Haskell: types by their capital, ' in names, nested comments", () {
      const src = "module Main where\n{- outer {- inner -} still -}\n"
          "sumIt :: [Int] -> Int\nsumIt = foldl' (+) 0 -- add\n"
          "c = 'x'";
      expect(_in('haskell', src, 'module'), _kw);
      expect(_in('haskell', src, 'Main'), _type);
      expect(_in('haskell', src, '{- outer {- inner -} still -}'), _com,
          reason: 'the comment ends at the second -}, not the first');
      expect(_in('haskell', src, 'Int'), _type);
      expect(_in('haskell', src, "foldl'"), isNull,
          reason: "the ' is part of the name, not a string");
      expect(_in('haskell', src, '-- add'), _com);
      expect(_in('haskell', src, "'x'"), _str);
    });

    test('Prolog: % comments, variables by their capital, :- a keyword', () {
      const src = "% family\nparent(tom, bob).\n"
          "grandparent(X, Z) :- parent(X, Y), parent(Y, _Z).\n"
          "?- N is 2 + 3, \\+ member(N, [1]).";
      expect(_in('prolog', src, '% family'), _com);
      expect(_in('prolog', src, 'tom'), isNull, reason: 'an atom');
      expect(_in('prolog', src, 'X'), _type, reason: 'a variable');
      expect(_in('prolog', src, '_Z'), _type);
      expect(_in('prolog', src, ':-'), _kw);
      expect(_in('prolog', src, '?-'), _kw);
      expect(_in('prolog', src, 'is'), _kw);
      expect(_in('prolog', src, r'\+'), _kw);
    });

    test("Racket: ; and #| |# comments, ' quotes a list, -> in a name", () {
      const src = "#lang racket\n#| a #| nested |# note |#\n"
          "(define (f lst) ; doubles\n  (map (lambda (x) (* 2 x)) lst))\n"
          "(list->vector '(1 2)) #t \"s\"";
      expect(_in('racket', src, '#lang'), _kw);
      expect(_in('racket', src, '#| a #| nested |# note |#'), _com);
      expect(_in('racket', src, 'define'), _kw);
      expect(_in('racket', src, '; doubles'), _com);
      expect(_in('racket', src, 'lambda'), _kw);
      expect(_in('racket', src, 'list->vector'), isNull, reason: 'one name');
      expect(_in('racket', src, "'("), isNull,
          reason: "' quotes a datum; it opens no string");
      expect(_in('racket', src, '#t'), _kw);
      expect(_in('racket', src, '"s"'), _str);
    });
  });

  test('every language copes with any input, half-typed or odd', () {
    const odd = [
      '', '"', "'", '`', '/*', '"""', "'''", '<', '</', '<!--', '<a', '#',
      '--', '@', '.', '&', '\\', '{-', 'x"\\', "'\\", '<style>', '<script ',
      '←', '<-', 'REM', 'rem', '""', '"a""', '#Region', '%{', '%{\n', "A'",
      "#'", '#-', '\$', '%', 'x:', 'loop LDA', ';', '\n\n', '#|', '{- {-',
      "8'", "'h", "'s", '`', ":-", "x'", '#t', "'b", "4'bz?",
    ];
    for (final lang in ['python', 'sql', 'html', 'css', 'rust', 'dart', 'js',
        'c', 'cpp', 'csharp', 'bash', 'json', 'yaml', 'text', 'vb',
        'pseudocode', 'asm', 'matlab', 'r', 'vhdl', 'verilog', 'haskell',
        'prolog', 'racket']) {
      for (final s in odd) {
        final spans = highlightCode(s, lang, false);
        expect(spans.map((x) => x.text).join(), s,
            reason: '$lang loses or adds text on "$s"');
      }
    }
  });
}
