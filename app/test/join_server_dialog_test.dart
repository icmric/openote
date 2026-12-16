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
