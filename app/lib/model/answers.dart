/// The word that goes with another on the two ways out of a question.
library;

/// Each with its opposite, in every language Openote is in. What somebody
/// writes on an arrow is in the language of their notes, not of the app.
const _pairs = [
  ['yes', 'no'], ['y', 'n'], ['true', 'false'], ['t', 'f'], // stays-english: read, never shown
  ['confirm', 'reject'], ['accept', 'reject'], ['accept', 'decline'], // stays-english
  ['approve', 'reject'], ['on', 'off'], ['pass', 'fail'], // stays-english
  ['valid', 'invalid'], ['success', 'failure'], ['1', '0'], ['✓', '✗'], // stays-english
  ['ja', 'nein'], ['j', 'n'], ['wahr', 'falsch'], ['richtig', 'falsch'],
  ['bestätigen', 'ablehnen'], ['annehmen', 'ablehnen'], ['an', 'aus'],
  ['sí', 'no'], ['si', 'no'], ['s', 'n'], ['verdadero', 'falso'],
  ['confirmar', 'rechazar'], ['aceptar', 'rechazar'],
  ['oui', 'non'], ['o', 'n'], ['vrai', 'faux'], ['confirmer', 'rejeter'],
  ['accepter', 'refuser'],
  ['sì', 'no'], ['vero', 'falso'], ['conferma', 'rifiuta'],
  ['accetta', 'rifiuta'],
  ['sim', 'não'], ['sim', 'nao'], ['verdadeiro', 'falso'],
  ['confirmar', 'rejeitar'], ['aceitar', 'rejeitar'],
  ['是', '否'], ['对', '错'], ['真', '假'], ['确认', '拒绝'],
  ['同意', '拒绝'], ['有', '无'],
];

/// What the other way out says when one says [said], written as that is:
/// `Y` has `N`, and `yes` has `no`. Null for words with no one opposite. Of
/// several, the one [yes] would have, which is the app's own word for it.
String? oppositeOf(String said, {required String yes}) {
  final t = said.trim(), low = t.toLowerCase();
  if (low.isEmpty) return null;
  final all = [
    for (final [a, b] in _pairs)
      if (a == low) b else if (b == low) a
  ];
  if (all.isEmpty) return null;
  final mine = yes.toLowerCase();
  final to = all.contains(mine)
      ? mine
      : all.firstWhere((o) => o.length == 1 && mine.startsWith(o),
          orElse: () => all.first);
  if (t == low) return to;
  return t.length > 1 && t == t.toUpperCase()
      ? to.toUpperCase()
      : to[0].toUpperCase() + to.substring(1);
}
