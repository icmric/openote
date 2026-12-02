/// The web half of `key_alone.dart`: a browser composes dead keys itself and
/// hands over the result, so there is nothing to ask.
library;

import 'package:flutter/services.dart';

String? platformCharacterOfKeyAlone(KeyEvent e) => null;
