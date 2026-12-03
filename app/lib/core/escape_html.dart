/// **The one HTML/XML escape.** `&`, `<` and `>` always; the two quote marks
/// too by default, so the result is safe inside an attribute as well as in
/// text. Pass `quotes: false` where the text only ever lands between tags and
/// a person may read the source (an Anki field, the text the importer parses
/// back), so an apostrophe stays an apostrophe.
///
/// There were five hand-written copies of this, each with a different set of
/// characters; a sixth place (the Anki export) had none (#82).
library;

import 'dart:convert' show HtmlEscape, HtmlEscapeMode;

const HtmlEscape _attribute = HtmlEscape(HtmlEscapeMode.attribute);
const HtmlEscape _element = HtmlEscape(HtmlEscapeMode.element);

String escapeHtml(String s, {bool quotes = true}) =>
    (quotes ? _attribute : _element).convert(s);
