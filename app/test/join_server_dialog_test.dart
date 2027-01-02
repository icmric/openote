// The Join with a code dialog (style guide §7j): every refusal the server can
// give has words of the app's own in every language, and the steps show what
// the style guide says. No network: the steps are opened on a looked-up
// answer.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_client.dart' show ServerProblem;
import 'package:openote/ui/join_server_dialog.dart';

void main() {
  test(
      'every refusal has its own words, in every language, never the '
      'server\'s', () async {
    const codes = [
      'bad_address',
      'bad_code',
      'offline',
      'bad_answer',
      'not_found',
      'code_closed',
      'member_id_invalid',
      'member_id_taken',
      'already_member',
      'no_key_store',
      'upgrade_required',
      'wrong_server',
      'rate_limited',
      'busy',
      'forbidden',
      'unauthorised',
      'bad_signature',
      'person_suspended',
      'device_revoked',
      'maintenance',
      'over_limit',
      'something_new',
    ];
    for (final locale in kOnoteLocales) {
      final l = await L.delegate.load(locale);
      final generic = serverProblemText(l, ServerProblem('something_new'));
      for (final c in codes) {
        final text = serverProblemText(l, ServerProblem(c));
        expect(text, isNotEmpty, reason: '$locale $c');
        if (c.contains('_')) {
          expect(text.contains(c), isFalse, reason: '$locale $c');
        }
        if (c != 'something_new' &&
            c != 'bad_answer' &&
            c != 'offline' &&
            c != 'busy' &&
            c != 'rate_limited') {
          expect(text, isNot(generic), reason: '$locale $c');
        }
      }
    }
  });

  test('a limit says the real wait the server gave, in every language', () async {
    for (final locale in kOnoteLocales) {
      final l = await L.delegate.load(locale);
      String say(int? after) => serverProblemText(
          l,
          ServerProblem('rate_limited',
              extra: {if (after != null) 'retryAfter': after}));
      expect(say(1200), contains('20'), reason: '$locale 20 minutes');
      expect(say(7200), contains('2'), reason: '$locale 2 hours');
      expect(say(1200), isNot(say(null)), reason: '$locale');
      // No wait given, or no more than a minute: the short words.
      expect(say(60), say(null), reason: '$locale');
    }
  });

  test('a copied invite pasted whole gives the address and the code, in any '
      'language, and nothing is guessed', () {
    final l10n = {
      'en': 'Join “Year-10 notes” in Openote. Server address: '
          'https://notes.example.workers.dev Join code: 7HMV-Q2KD',
      'zh': '在 Openote 中加入“笔记”。服务器地址：https://notes.example.workers.dev 加入代码：7HMV-Q2KD',
      'fr': 'Rejoignez « Notes » dans Openote. Adresse du serveur : '
          'https://notes.example.workers.dev Code d’accès : 7HMV-Q2KD',
    };
    for (final t in l10n.values) {
      final got = splitInvite(t)!;
      expect(got.address, 'https://notes.example.workers.dev');
      expect(got.code, '7HMV-Q2KD');
    }
    // A title that looks like a code makes two: nothing is filled in.
    expect(
        splitInvite('Join “ABCD-EFGH” in Openote. Server address: '
            'https://x.example Join code: 7HMV-Q2KD'),
        isNull);
    // A view link carries a secret after the #: it stays with the code.
    expect(
        splitInvite('https://notes.school.example/j/4829167#AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'),
        (
          address: 'https://notes.school.example',
          code: '482 9167',
          token: 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
        ));
    expect(
        splitInvite(
            'Join “Physics” in Openote: https://notes.school.example/j/4829167#AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA Or type the code 482 9167.'),
        (
          address: 'https://notes.school.example',
          code: '482 9167',
          token: 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
        ));
    // Only an address, or a code typed on its own: left as typed.
    // A join link carries both, whether alone or inside a message.
    expect(splitInvite('https://notes.school.example/j/4829167'),
        (address: 'https://notes.school.example', code: '482 9167', token: null));
    expect(
        splitInvite(
            'Join “Physics” in Openote: https://notes.school.example/j/4829167 Or type the code 482 9167.'),
        (address: 'https://notes.school.example', code: '482 9167', token: null));
    expect(splitInvite('https://notes.school.example/j/482916'),
        (address: 'https://notes.school.example', code: '482 916', token: null));
    expect(
        splitInvite(
            'Join “Physics” in Openote: https://notes.school.example:8443/j/482916 Or type the code 482 916.'),
        (address: 'https://notes.school.example:8443', code: '482 916', token: null));
    // An older long link has no code to read: left as typed.
    expect(splitInvite('https://notes.school.example/j/${'A' * 43}'), isNull);
    expect(splitInvite('https://x.example'), isNull);
    expect(splitInvite('7HMV-Q2KD'), isNull);
    expect(splitInvite('notes.example 7HMV-Q2KD'), isNull);
  });

  test('a code from Add a device asks for no name only when the server says '
      'who it joins as', () {
    ServerLookup look(Map<String, dynamic> extra) =>
        ServerLookup.fromAnswer('https://x.example',
            {'scope': 'device', 'org': 'Eric', 'open': true, ...extra});
    expect(look({'as': 'Eric'}).joinsAs, 'Eric');
    expect(look({'as': 'Eric'}).isDevice, isTrue);
    // A recovery code makes a new admin, and an older server does not say:
    // the name is asked for.
    expect(look({}).isDevice, isFalse);
    expect(ServerLookup.fromAnswer('https://x.example',
            {'scope': 'space', 'org': 'R', 'as': 'Jo', 'open': true}).joinsAs,
        isNull);
  });

  test('what a code joins is read from the answer, and nothing is guessed', () {
    final f = ServerLookup.fromAnswer('https://x.example', {
      'scope': 'space',
      'org': 'Riverside',
      'space': {'name': 'Physics', 'color': 'fern', 'leads': <String>[]},
      'mode': 'approve',
      'needs': {
        'memberId': {'pattern': '^.{1,64}\$', 'example': ''}
      },
      'open': true,
    });
    // No teacher named: the note says someone at the organisation is asked.
    expect(f.approver, isNull);
    expect(f.needsMemberId, isTrue);
    // An empty example is no helper text at all.
    expect(f.memberIdExample, isNull);
    expect(f.needsEmail, isFalse);
  });
}
