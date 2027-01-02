import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the app's own fonts (and the SDK's icon font) so a rendered test
/// shows real letters and icons, not the test font's blocks.
Future<void> loadTestFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final a in assets) {
      loader.addFont(rootBundle.load(a));
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/inter/Inter-Regular.ttf',
    'assets/fonts/inter/Inter-Medium.ttf',
    'assets/fonts/inter/Inter-SemiBold.ttf',
    'assets/fonts/inter/Inter-Bold.ttf',
  ]);
  await load('JetBrains Mono', [
    'assets/fonts/jetbrains-mono/JetBrainsMono-Regular.ttf',
    'assets/fonts/jetbrains-mono/JetBrainsMono-Bold.ttf',
  ]);
  // Material icons ship in the SDK, not the app bundle.
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons =
        File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData()));
      await loader.load();
    }
  }
}
