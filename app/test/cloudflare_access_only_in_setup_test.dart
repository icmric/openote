// With no Cloudflare key kept on a device or a server, only setting up and
// updating a server (and Docker's tunnel) talk to Cloudflare. Going back in
// time, Change address, adding a device and removing a server all use the
// server's own sign-in, so none of them can need a token that is not there.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only the setup dialog and the setup code reach Cloudflare\'s API', () {
    const allowed = {
      'cloudflare_setup.dart',
      'cloudflare_oauth.dart',
      'docker_setup.dart',
      'setup_server_dialog.dart',
    };
    final users = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final name = f.path.split(Platform.pathSeparator).last;
      if (allowed.contains(name)) continue;
      final text = f.readAsStringSync();
      if (text.contains('CloudflareApi') ||
          text.contains('CloudflareSetup') ||
          text.contains('api.cloudflare.com') ||
          text.contains('CF_TOKEN')) {
        users.add(f.path);
      }
    }
    expect(users, isEmpty, reason: 'these now reach Cloudflare');
  });
}
