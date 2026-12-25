/// The app's translation surface, in one import.
///
/// Everything user-facing should read its words from [L], reached as
/// `L.of(context)`. The English text itself lives in `app_en.arb` beside this
/// file and is the source of truth; `flutter gen-l10n` turns it into
/// `gen/app_localizations.dart`, which is checked in.
///
/// **Some screens still hold English words in the code.** How many, file by
/// file, is the baseline in `test/english_text_ratchet_test.dart`: it can
/// only go down, and a new file starts at zero. Moving a screen's words here
/// means lowering its number there.
library;

import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart'
    show MaterialLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'gen/app_localizations.dart';

export 'gen/app_localizations.dart' show L, lookupL;

/// Pass to `MaterialApp.localizationsDelegates`. The Material, widget and
/// Cupertino delegates are what translate the parts of the UI Flutter itself
/// owns — the text-selection menu, the modal barrier's screen-reader label,
/// the date picker — and leaving them out is why a half-translated app shows
/// an English "Paste" inside a Spanish sentence.
const List<LocalizationsDelegate<Object>> kOnoteLocalizations = [
  L.delegate,
  _DayFirstMaterial(),
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

/// Flutter's own words and dates, with English asked for as Australia writes
/// it. Plain `en` is American there: its date picker reads "Dec 25", takes a
/// typed 12/25/2026 and starts the week on Sunday, while every date Openote
/// writes itself is day, month, year.
class _DayFirstMaterial extends LocalizationsDelegate<MaterialLocalizations> {
  const _DayFirstMaterial();

  static const _all = GlobalMaterialLocalizations.delegate;

  @override
  bool isSupported(Locale locale) => _all.isSupported(locale);

  @override
  Future<MaterialLocalizations> load(Locale locale) => _all.load(
      locale == const Locale('en') ? const Locale('en', 'AU') : locale);

  @override
  bool shouldReload(_DayFirstMaterial old) => false;
}

/// Generated from the `.arb` files present, so adding `app_fr.arb` and
/// regenerating is the whole job of adding French — no list to remember to
/// update, and no locale that is offered but has no strings behind it.
const List<Locale> kOnoteLocales = L.supportedLocales;

/// Pick the language, given what the computer asks for.
///
/// **This exists because Flutter's default answer is wrong for us.**
/// `basicLocaleListResolution` matches the OS's preferred languages properly —
/// exact locale, then script, then language — and that part is exactly what is
/// wanted: a Chinese machine gets Chinese with nothing to set up. But when
/// NOTHING matches it returns `supportedLocales.first`, and that list is
/// generated in alphabetical order of the `.arb` files. The first entry is
/// `de`. So an Icelandic student, whose language Openote does not have, was
/// being handed **German** — a language they very likely do not read, chosen
/// because "de" sorts before "en".
///
/// English is the fallback because English is the template every other
/// translation is made from: it is the one language guaranteed to be complete.
Locale onoteResolveLocale(List<Locale>? preferred, Iterable<Locale> supported) {
  final chosen = basicLocaleListResolution(preferred, supported);
  if (preferred == null || preferred.isEmpty) return const Locale('en');
  // `basicLocaleListResolution` returning the first supported locale is how it
  // says "nothing matched" — there is no other signal. Check the answer
  // against what was actually asked for rather than trusting it.
  final asked = preferred.map((l) => l.languageCode).toSet();
  return asked.contains(chosen.languageCode) ? chosen : const Locale('en');
}

/// The words for code with no screen to ask, such as the name a new page is
/// saved with. [chosen] is the language picked in Settings; null follows the
/// device.
L onoteStrings(Locale? chosen) => lookupL(onoteResolveLocale(
    chosen != null ? [chosen] : PlatformDispatcher.instance.locales,
    kOnoteLocales));

/// Whether [title] is the name a new page is given, in any language, which
/// means nobody has named it. A saved name never changes, so a notebook can
/// hold more than one language's.
bool isDefaultPageName(String title) =>
    kOnoteLocales.any((l) => lookupL(l).defaultPageName == title);

/// `en`, `pt-BR`, `zh-Hant` → a [Locale]. Anything unparseable is null,
/// which means "follow the device" and is the safe answer.
Locale? onoteParseLocale(String? tag) {
  if (tag == null || tag.isEmpty) return null;
  final parts = tag.split(RegExp('[-_]'));
  if (parts.isEmpty || parts.first.isEmpty) return null;
  return switch (parts.length) {
    1 => Locale(parts[0]),
    2 => parts[1].length == 4
        ? Locale.fromSubtags(languageCode: parts[0], scriptCode: parts[1])
        : Locale(parts[0], parts[1]),
    _ => Locale.fromSubtags(
        languageCode: parts[0],
        scriptCode: parts[1].length == 4 ? parts[1] : null,
        countryCode: parts[1].length == 4 ? parts[2] : parts[1]),
  };
}

/// What each supported language is called **in that language**.
///
/// Not "Spanish" but "Español": somebody looking for their own language is
/// looking for the word they would write it with, and a list that names them
/// all in English is a list they have to translate in their head first.
///
/// Anything in [kOnoteLocales] with no entry here falls back to its own
/// language tag, so adding an `.arb` never leaves a blank row — but do add the
/// name, because a row reading "sv" helps nobody.
const Map<String, String> kLanguageNames = {
  'en': 'English',
  'de': 'Deutsch',
  'es': 'Español',
  'fr': 'Français',
  'it': 'Italiano',
  'pt': 'Português',
  'zh': '中文',
};

/// The English name of each language, used ONLY for ordering the picker.
///
/// The list is shown in each language's own name — somebody looking for their
/// language recognises "Deutsch", not "German" — but a list sorted by those
/// names is sorted by an alphabet that changes per row, which reads as no
/// order at all. Sorting by a single language's names gives one consistent
/// sequence, and English is the one this project is written in.
const Map<String, String> kLanguageNamesInEnglish = {
  'en': 'English',
  'de': 'German',
  'es': 'Spanish',
  'fr': 'French',
  'it': 'Italian',
  'pt': 'Portuguese',
  'zh': 'Chinese',
};

/// [kOnoteLocales], in the order a picker should show them.
///
/// `supportedLocales` comes out in whatever order the `.arb` files happened to
/// generate in, which is alphabetical by language TAG — so the sequence a
/// reader sees is decided by two-letter codes they never see.
List<Locale> get kOnoteLocalesInOrder {
  final out = [...kOnoteLocales];
  out.sort((a, b) => englishLanguageNameOf(a)
      .toLowerCase()
      .compareTo(englishLanguageNameOf(b).toLowerCase()));
  return out;
}

String englishLanguageNameOf(Locale locale) =>
    kLanguageNamesInEnglish[locale.toLanguageTag()] ??
    kLanguageNamesInEnglish[locale.languageCode] ??
    locale.toLanguageTag();

/// The name to show for [locale] in the language picker.
String languageNameOf(Locale locale) =>
    kLanguageNames[locale.toLanguageTag()] ??
    kLanguageNames[locale.languageCode] ??
    locale.toLanguageTag();
