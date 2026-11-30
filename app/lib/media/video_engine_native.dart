/// Whether this platform can play video in the page, behind a conditional
/// import (`video_engine_web.dart` is the browser's half).
library;

import 'dart:io';

/// **Not on a phone.** The player is a set of desktop libraries; there is no
/// phone build of them yet, so Android and iOS say no and the Insert menu
/// greys Video out (with "Not yet").
bool get platformCanLoadEngine => !(Platform.isAndroid || Platform.isIOS);
