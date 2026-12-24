/// Reading a code back from a file the person saved, or from a paste of the
/// whole file: the recovery code and the backup key are saved as `.txt`
/// (Save as a file, beside Copy), and a restore asks for them again. Eric,
/// 24 December 2026: "we should be able to paste it in or just open the txt
/// file in it".
library;

import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';

/// The code in [text], whether it is the code alone or the whole saved file
/// (`Openote recovery code: K7QM-…` and an address line). Null when there is
/// none. Groups of four joined by hyphens are looked for first, so an address
/// or a label is never taken for the code.
String? codeFromText(String text) {
  final grouped =
      RegExp(r'(?:[A-Za-z0-9]{4}-){3,}[A-Za-z0-9]{4}').firstMatch(text);
  if (grouped != null) return grouped[0]!;
  final lines = [
    for (final l in text.split(RegExp(r'[\r\n]+')))
      if (l.trim().isNotEmpty) l.trim()
  ];
  if (lines.length == 1 && !lines.first.contains(RegExp(r'\s|:'))) {
    return lines.first;
  }
  return null;
}

/// Makes a pasted file the code in it, in place. Leaves anything else as
/// typed.
void tidyPastedCode(TextEditingController c) {
  final t = c.text;
  if (!t.contains(RegExp(r'\s|:'))) return;
  final code = codeFromText(t);
  if (code != null && code != t) {
    c.value = TextEditingValue(
        text: code, selection: TextSelection.collapsed(offset: code.length));
  }
}

/// Asks for a text file and returns the code in it: null when none was
/// chosen, an empty string when the file holds no code.
Future<String?> openCodeFile({Future<XFile?> Function()? choose}) async {
  final file = await (choose ??
      () => openFile(acceptedTypeGroups: [
            // stays-english: a file type's label
            const XTypeGroup(label: 'Text', extensions: ['txt'])
          ]))();
  if (file == null) return null;
  try {
    // A key file is a few lines; anything bigger is not one.
    if (await File(file.path).length() > 64 * 1024) return '';
    return codeFromText(await File(file.path).readAsString()) ?? '';
  } on FileSystemException {
    return '';
  }
}
