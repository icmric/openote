/// The page a browser ends on after signing in to Cloudflare, Microsoft or an
/// organisation's own provider: the same page for all of them, in Openote's
/// own colours, light or dark as the person's browser is set.
///
/// The colours come from the theme tokens, so this page cannot drift from the
/// app. Anything that came from outside (an error from the provider) is
/// escaped before it is shown.
library;

import 'package:flutter/painting.dart' show Color;

import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'escape_html.dart';

/// The words on the page, in the person's language.
typedef SignInWords = ({
  String done,
  String failed,
  String doneBody,
  String failedBody,
  String open
});

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// The page's HTML. [ok] picks the tick or the cross. [said] is the
/// provider's own words for a refusal, shown small and selectable so it can
/// be copied. [openLabel] is the button that brings Openote forward.
String signInPage({
  required bool ok,
  required String heading,
  required String body,
  required String openLabel,
  String? said,
}) {
  const light = OnoteSurfaces.light;
  const dark = OnoteSurfaces.dark;
  String e(String s) => escapeHtml(s, quotes: true);
  final tick = ok
      ? '<path d="M7 12.5l3.2 3.2L17 8.8" />'
      : '<path d="M8 8l8 8M16 8l-8 8" />';
  return '<!doctype html><html><head><meta charset="utf-8">'
      '<meta name="viewport" content="width=device-width,initial-scale=1">'
      '<title>Openote</title><style>'
      ':root{--bg:${_hex(light.canvas)};--card:${_hex(light.raised)};'
      '--line:${_hex(light.border)};--text:${_hex(light.textStrong)};'
      '--soft:${_hex(light.textSecondary)};--ok:${_hex(light.success)};'
      '--bad:${_hex(light.danger)};--ink:${_hex(OnoteColors.ink600)}}'
      '@media(prefers-color-scheme:dark){:root{--bg:${_hex(dark.canvas)};'
      '--card:${_hex(dark.raised)};--line:${_hex(dark.border)};'
      '--text:${_hex(dark.textStrong)};--soft:${_hex(dark.textSecondary)};'
      '--ok:${_hex(dark.success)};--bad:${_hex(dark.danger)};'
      '--ink:${_hex(OnoteColors.ink500)}}}'
      'body{margin:0;min-height:100vh;display:flex;align-items:center;'
      'justify-content:center;background:var(--bg);color:var(--text);'
      'font-family:system-ui,sans-serif}'
      '.card{box-sizing:border-box;width:min(26rem,92vw);padding:2rem;'
      'background:var(--card);border:1px solid var(--line);'
      'border-radius:14px;text-align:center}'
      '.mark{font-weight:600;letter-spacing:.02em;color:var(--soft);'
      'margin-bottom:1.25rem}'
      'svg{width:56px;height:56px;fill:none;stroke:var(${ok ? '--ok' : '--bad'});'
      'stroke-width:2;stroke-linecap:round;stroke-linejoin:round}'
      'h1{font-size:1.4rem;margin:.75rem 0 .5rem}'
      'p{margin:0 0 1.25rem;color:var(--soft);line-height:1.5}'
      'a.open{display:inline-block;padding:.6rem 1.2rem;border-radius:8px;'
      'background:var(--ink);color:#fff;text-decoration:none;font-weight:600}'
      'code{display:block;margin-top:1.25rem;padding:.6rem;text-align:left;'
      'font-size:.8rem;border:1px solid var(--line);border-radius:8px;'
      'color:var(--soft);white-space:pre-wrap;word-break:break-word;'
      'user-select:all}'
      '</style></head><body><div class="card"><div class="mark">Openote</div>'
      '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="10"/>$tick</svg>'
      '<h1>${e(heading)}</h1><p>${e(body)}</p>'
      '<a class="open" href="openote://open">${e(openLabel)}</a>'
      '${said == null ? '' : '<code>${e(said)}</code>'}'
      '</div></body></html>';
}
