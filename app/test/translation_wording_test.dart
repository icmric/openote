import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps one kind of language in each translation: Portuguese as in Brazil,
/// French with "vous", German with "du", and one kind of quote mark.
void main() {
  Map<String, String> words(String lang) {
    final all = jsonDecode(
      File('lib/l10n/app_$lang.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    return {
      for (final e in all.entries)
        if (!e.key.startsWith('@') && e.value is String)
          e.key: e.value as String,
    };
  }

  void none(String lang, String pattern, {String? skip}) {
    final rx = RegExp(pattern, caseSensitive: false, unicode: true);
    final leave = skip == null ? null : RegExp(skip);
    final found = [
      for (final e in words(lang).entries)
        if (leave?.hasMatch(e.key) != true && rx.hasMatch(e.value))
          '${e.key}: ${e.value}',
    ];
    expect(found, isEmpty, reason: 'app_$lang.arb');
  }

  // Letters with accents are not word letters to \b, so say what may not touch.
  String word(String w) => '(?<![\\p{L}])(?:$w)(?![\\p{L}])';

  test('Portuguese is Brazilian throughout', () {
    none(
      'pt',
      word(
        'ficheiros?|equipas?|partilh\\p{L}*|ecrãs?|telemóve(?:l|is)|'
        'utilizador\\p{L}*|palavras?-passe|regist(?:ad\\p{L}+|e|a)|acede[rm]?|'
        'sess(?:ão|ões) iniciada|iniciar sessão|início de sessão|terminar sessão|'
        'aceites?|carácter|hífenes|foste|podes|já não|à espera',
      ),
      // The words of importing by link, which the import work is correcting.
      skip: '^(graph|oneNote|linkStage)',
    );
  });

  test('French says vous and German says du', () {
    none(
      'fr',
      word('tu|toi|tes|te|mets|enregistres|réessaies?'),
      skip: '^(graph|oneNote|linkStage|saveProblem)',
    );
    none('de', word('verwenden Sie|prüfen Sie|bewahren Sie|kommen Sie|wählen Sie'));
  });

  test('one kind of quote mark in each language', () {
    none('es', '[“”]');
    none('it', '[“”]');
    none('pt', '[«»]', skip: '^graph');
    none('fr', "[“”]|(?<=\\p{L})'(?=\\p{L})");
  });
}
