// The address rules of the hidden browser window. The window itself needs a real
// browser engine and is proved on a device.
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/onenote/link_browser.dart';

void main() {
  test('only Microsoft OneDrive and SharePoint addresses may be visited', () {
    for (final ok in [
      '1drv.ms',
      'onedrive.live.com',
      'school-my.sharepoint.com',
      'a.b.sharepoint.com',
    ]) {
      expect(isAllowedPublicLinkHost(ok), isTrue, reason: ok);
    }
    for (final no in [
      'sharepoint.com.example.org',
      'evil-1drv.ms',
      'example.com',
      'sharepoint.com',
      'login.microsoftonline.com',
      '',
    ]) {
      expect(isAllowedPublicLinkHost(no), isFalse, reason: no);
    }
  });

  test('a Microsoft sign-in page means the link is not public', () {
    expect(isSignInHost('login.microsoftonline.com'), isTrue);
    expect(isSignInHost('login.live.com'), isTrue);
    expect(isSignInHost('x.sharepoint.com'), isFalse);
  });
}
