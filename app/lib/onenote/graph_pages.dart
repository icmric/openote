/// **A OneNote page fetched over the internet, turned into the shape the
/// importer already understands.**
///
/// ## Why this exists
///
/// The only other way in is a file a human exported from OneNote by hand, and on
/// two of the three platforms that is not merely high-friction but impossible.
/// **OneNote for Mac cannot export a notebook at all** — no `.one`, no `.onepkg`,
/// only one page at a time as PDF — and there is no OneNote for Linux. The usual
/// workaround of finding the files in OneDrive does not exist either: a modern
/// notebook lives in OneNote's own cloud store and is never synced to disk as
/// files, so a real OneDrive tree holds no `.onetoc2` at all.
///
/// Microsoft Graph is the one door open on every platform. It hands back a
/// page as HTML rather than as the binary revision store, which costs
/// fidelity — see [GraphPageLoss] — but it works from inside the app with one
/// sign-in and no export step.
///
/// ## What this file is, and is not
///
/// It is **pure**: HTML and bytes in, plain maps out. No network, no
/// authentication, no `AppState`. Everything expensive to get wrong is
/// therefore testable without a Microsoft account, which is the whole reason
/// the conversion is separated from the fetching.
///
/// The maps it produces are deliberately **the same shape the Rust parser
/// emits** for a `.one` file — `{name, group, section: {pages: […]}}`, each
/// page `{title, level, boxes, images}` — so every hard-won piece of the
/// existing translation is reused rather than rewritten: box geometry, in-flow
/// image rewriting, table column widths, restacking, tag mapping. A OneNote
/// page that arrives over the internet and one that arrives from a file go
/// through exactly the same code from here on.
library;

import 'package:flutter/widgets.dart' show Locale;

import '../l10n/l10n.dart';
import 'dart:typed_data';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import 'graph_multipart.dart';
import 'inkml.dart';
import 'mathml_latex.dart';

/// What a page lost on the way through Graph, so the import can say so.
///
/// Stated rather than hidden: notes that LOOK complete when something has
/// silently gone is the failure mode this project already refuses elsewhere
/// (the importer counts dropped ink strokes for the same reason).
class GraphPageLoss {
  GraphPageLoss();

  /// Pages whose handwriting could not be read.
  ///
  /// Was once "pages that contained handwriting", when ink was thought to be
  /// unreachable over this route because the page HTML has no representation
  /// of a stroke. It has none — but `includeinkML=true` returns the ink in a
  /// second part of a multipart body, so this now counts only real failures.
  int inkPages = 0;

  /// Attachments (`<object>`) referenced but not fetched.
  int attachments = 0;

  /// Images whose bytes could not be fetched.
  int images = 0;

  /// Sections whose page list could not be fetched at all.
  ///
  /// A whole section's worth of pages, missing for a reason that had nothing
  /// to do with them. Counted so the import can say so and go back for it,
  /// rather than quietly returning a notebook with a hole in it.
  int sections = 0;

  /// **Pages that could not be read at all.**
  ///
  /// Found by importing the same notebook four times: three brought 332 pages
  /// and the fourth brought 331. A page whose content request failed was
  /// dropped with a bare `continue` and counted by nothing, so the card would
  /// have said "Imported 331 pages" with no hint that one had gone — the exact
  /// quiet partial success this project refuses everywhere else.
  ///
  /// Costs nothing to count, and once counted it can be said out loud AND
  /// picked up later, because a page that was never written is not in the
  /// resume list and so is still owed.
  int pages = 0;

  bool get any =>
      inkPages > 0 ||
      attachments > 0 ||
      images > 0 ||
      pages > 0 ||
      sections > 0;

  GraphPageLoss operator +(GraphPageLoss other) => GraphPageLoss()
    ..inkPages = inkPages + other.inkPages
    ..attachments = attachments + other.attachments
    ..images = images + other.images
    ..pages = pages + other.pages
    ..sections = sections + other.sections;
}

/// One image the page referenced, ready to be fetched.
class GraphImageRef {
  const GraphImageRef({
    required this.url,
    required this.index,
    this.width,
    this.height,
    this.inFlow = false,
  });

  /// The Graph resource URL. Fetched by the caller, which is the half that
  /// needs a token.
  final String url;

  /// Position in the page's image list, which is how in-flow images are
  /// referenced from box markdown (`onote-img://N`).
  final int index;

  final double? width;
  final double? height;

  /// Inside a paragraph's flow rather than floating on the canvas.
  final bool inFlow;
}

/// A file attached to the page, ready to be fetched.
class GraphFileRef {
  const GraphFileRef({
    required this.url,
    required this.name,
    required this.mime,
    required this.index,
  });

  final String url;
  final String name;
  final String mime;

  /// Position in the page's file list.
  final int index;
}

/// The result of reading one page's HTML: the page map the importer wants,
/// plus the images it still needs bytes for.
class GraphPage {
  const GraphPage({
    required this.page,
    required this.images,
    required this.loss,
    this.files = const [],
  });

  /// `{title, level, boxes, images}` — the parser-shaped map.
  final Map<String, dynamic> page;

  /// Referenced images, in the order the page map's `images` list expects.
  final List<GraphImageRef> images;

  /// Attachments, in the order the page map's `files` list expects.
  final List<GraphFileRef> files;

  final GraphPageLoss loss;
}

/// **CSS pixels into the canvas's own space.**
///
/// Graph writes geometry as CSS px, which are 96 to the inch. The canvas works
/// at 120 — the `.one` importer beside this converts type as `sizePt * 120/72`
/// and every coordinate the Rust parser emits is in that space. Placing boxes
/// at 96-dpi coordinates while their text is laid out at 120 makes every line
/// a quarter wider than the box holding it, which is most of "many things are
/// just generally off": text overflows its box, wraps early, and a narrow one
/// wraps to a word or a letter a line.
const double kGraphPxToCanvas = 120.0 / 96.0;

/// Where a page's content starts when it says nothing, already in canvas
/// space. OneNote's own default outline sits half an inch in.
const double kGraphDefaultLeft = 48 * kGraphPxToCanvas;
const double kGraphDefaultTop = 90 * kGraphPxToCanvas;

/// Tag names that belong to a LINE rather than starting one.
///
/// This distinction is the whole of "some text new lines after every char".
/// OneNote does not always wrap a run in a `<p>` — a positioned outline can
/// hold `<span>`s, links and `<b>`s as direct children — and treating every
/// child element as a block put each of those runs on a line of its own. A
/// sentence broken into four styled spans came out as four lines, and one
/// broken per character came out per character.
const Set<String> kInlineTags = {
  'a', 'abbr', 'b', 'big', 'cite', 'code', 'del', 'em', 'font', 'i', 'kbd',
  'mark', 'q', 's', 'samp', 'small', 'span', 'strike', 'strong', 'sub',
  'sup', 'time', 'tt', 'u', 'var',
};

/// Read one page of Graph HTML.
///
/// [title] and [level] come from the page's Graph metadata rather than from
/// the HTML, because the metadata is authoritative for both and the HTML's
/// `<title>` is occasionally empty on a page whose first line is a picture.
GraphPage readGraphPage(
  String htmlSource, {
  required String title,
  int level = 0,
  String? createdIso,
  L? words,
}) {
  final w = words ?? lookupL(const Locale('en'));
  // **Equations first, before the HTML parser sees them.** MathML is XML and
  // uses self-closing tags; HTML has no such concept, so an HTML parser reads
  // `<mrow />` as an opening tag that swallows everything after it. Measured
  // on a real page: `⌊ ⌋ Floor (Round down)` came out as the single word
  // `Floor`. See `mathml_latex.dart`.
  // The response may be HTML, or a multipart body with the handwriting
  // beside it. `readPageBody` is tolerant of both, so the ink request can be
  // made unconditionally.
  final parts = readPageBody(htmlSource);
  final doc = html_parser.parse(inlineMathIntoHtml(parts.html));
  final body = doc.body;
  final boxes = <Map<String, dynamic>>[];
  final images = <GraphImageRef>[];
  final imageMaps = <Map<String, dynamic>>[];
  final files = <GraphFileRef>[];
  final fileMaps = <Map<String, dynamic>>[];
  final loss = GraphPageLoss();

  if (body != null) {
    // OneNote emits one absolutely-positioned <div> per outline when the page
    // uses absolute layout, which is the common case and maps one-to-one onto
    // Openote's positioned boxes. A page without them is a single flow, which
    // becomes one box at the default margin.
    final positioned = body.children
        .where((e) => e.localName == 'div' && _hasPosition(e))
        .toList();
    final roots = positioned.isNotEmpty ? positioned : [body];

    // **One flow per outline, and this is not optional.**
    //
    // Every box an outline produces starts at that outline's origin, because
    // HTML says where the OUTLINE is and nothing about where the third
    // paragraph inside it ends up. `restackFlows` is what turns those
    // coincident boxes into a column, measuring each one's real height with a
    // TextPainter — but it only groups boxes that carry a `flow`, and skips
    // everything else. Emitting no flow meant nothing was ever restacked, so a
    // heading, its paragraph and its table were all written at the same point
    // and drawn on top of one another. That was "some tables are all over the
    // place".
    var flow = 0;
    for (final root in roots) {
      final at = _positionOf(root);
      _readContainer(
        root,
        left: at.$1,
        top: at.$2,
        width: at.$3,
        flow: ++flow,
        boxes: boxes,
        images: images,
        imageMaps: imageMaps,
        files: files,
        fileMaps: fileMaps,
        loss: loss,
        words: w,
      );
    }
  }

  // Handwriting has no representation in Graph's HTML, so its absence cannot
  // be detected from the HTML either. The caller knows from the page metadata
  // whether ink was there; this flag is set by [markInkLost].
  // Handwriting, in exactly the shape the `.one` parser produces, so
  // `importOneParsedPage` builds the ink block with all the same code and
  // nothing downstream can tell the two routes apart.
  final ink =
      parts.inkml == null ? const <InkStroke>[] : strokesFromInkML(parts.inkml!);
  if (ink.isEmpty && parts.inkml != null) {
    // An empty traceGroup is the ordinary case and not a loss. Only a page
    // that HAD ink and could not be read counts against the import, and that
    // is `strokesFromInkML` returning nothing for a document that plainly had
    // traces in it.
    if (parts.inkml!.contains('<inkml:trace ')) loss.inkPages++;
  }

  final page = <String, dynamic>{
    'title': title,
    'level': level.clamp(0, 2),
    'boxes': boxes,
    'images': imageMaps,
    if (fileMaps.isNotEmpty) 'files': fileMaps,
    if (ink.isNotEmpty) 'ink': ink,
    if (createdIso != null) 'created_iso': createdIso,
  };
  return GraphPage(
      page: page, images: images, files: files, loss: loss);
}

/// Walk one container, emitting a box per run of prose and a table per table.
void _readContainer(
  dom.Element root, {
  required double left,
  required double top,
  required double? width,
  required int flow,
  required List<Map<String, dynamic>> boxes,
  required List<GraphImageRef> images,
  required List<Map<String, dynamic>> imageMaps,
  required List<GraphFileRef> files,
  required List<Map<String, dynamic>> fileMaps,
  required GraphPageLoss loss,
  required L words,
}) {
  final markdown = StringBuffer();

  /// Append to the line being built. Inline runs and loose text use this.
  void writeInline(String text) {
    if (text.isEmpty) return;
    markdown.write(text);
  }

  /// Start a new line for a block. Never doubles a newline that is there.
  ///
  /// [evenIfEmpty] is what keeps a blank line blank. An empty paragraph is not
  /// nothing — it is the gap the student typed — and dropping it ran their
  /// paragraphs together: *"if i put an extra return between paragraphs, that
  /// is gone and they are now touching, doesnt matter if it was 1 or 10."*
  /// Measured on the real notebook: 492 paragraphs and 332 `<br>`s across
  /// forty-seven pages, so this is most of a page's shape rather than an edge
  /// case.
  void writeBlock(String md, {bool evenIfEmpty = false}) {
    if (md.isEmpty && !evenIfEmpty) return;
    final soFar = markdown.toString();
    if (soFar.isNotEmpty && !soFar.endsWith('\n')) {
      markdown.write('\n');
    }
    markdown
      ..write(md)
      ..write('\n');
  }

  void flushText() {
    final text = markdown.toString().trimRight();
    if (text.trim().isEmpty) {
      markdown.clear();
      return;
    }
    boxes.add({
      'kind': 'text',
      'flow': flow,
      'x': left,
      'y': top,
      if (width != null) 'w': width,
      'markdown': text,
    });
    markdown.clear();
  }

  for (final node in root.nodes) {
    if (node is! dom.Element) {
      // Loose text directly under the container — rare, but a page whose body
      // is a bare sentence is not worth losing. Appended, not given a line:
      // it is part of whatever run surrounds it.
      final text = node.text ?? '';
      if (text.trim().isNotEmpty) {
        writeInline(text.replaceAll('\u00A0', ' '));
      }
      continue;
    }
    // A styled run, a link, a bit of bold: part of the current line, and
    // carrying its OWN mark rather than only its children's.
    if (kInlineTags.contains(node.localName)) {
      writeInline(inlineElement(node));
      continue;
    }
    switch (node.localName) {
      case 'table':
        flushText();
        // **A cell holds what a text box holds.** Pictures and attachments in
        // a cell were read as text, which is to say not at all, and counted
        // nowhere (owner, 1 Dec 2026: the `.one` route had the same gap for
        // pictures). A picture keeps its place in the cell, as the same
        // placeholder a paragraph's picture gets; a file cannot sit in a cell,
        // so it becomes a file beside the table and the cell keeps its name.
        final cellFiles = <Map<String, dynamic>>[];
        final cells = _readTable(
          node,
          picture: (img) {
            final ref = _readImage(img, images.length, inFlow: true);
            if (ref == null) {
              loss.images++;
              return '';
            }
            images.add(ref);
            imageMaps.add({'x': left, 'y': top, 'in_flow': true});
            final size = ref.width != null && ref.height != null
                ? ' =${ref.width!.round()}x${ref.height!.round()}'
                : '';
            return '![image](onote-img://${ref.index}$size)';
          },
          file: (obj) {
            final url = obj.attributes['data']?.trim() ?? '';
            final given = obj.attributes['data-attachment']?.trim() ?? '';
            final name = given.isEmpty ? words.importUnnamedFile : given;
            if (url.isEmpty) {
              loss.attachments++;
              return name;
            }
            files.add(GraphFileRef(
              url: url,
              name: name,
              mime: obj.attributes['type']?.trim() ?? 'application/octet-stream',
              index: files.length,
            ));
            final at = <String, dynamic>{'flow': flow};
            fileMaps.add(at);
            cellFiles.add(at);
            return name;
          },
        );
        if (cells.isNotEmpty && cells.first.isNotEmpty) {
          final colW = _columnWidths(node, cells.first.length, width);
          final w = colW.reduce((a, b) => a + b);
          boxes.add({
            'kind': 'table',
            'flow': flow,
            'x': left,
            'y': top,
            'cells': cells,
            'col_w': colW,
            'w': w,
          });
          // Beside the table, one under another, so none sits on it.
          for (var k = 0; k < cellFiles.length; k++) {
            cellFiles[k]
              ..['x'] = left + w + 16
              ..['y'] = top + k * 56.0;
          }
        } else {
          for (var k = 0; k < cellFiles.length; k++) {
            cellFiles[k]
              ..['x'] = left
              ..['y'] = top + k * 56.0;
          }
        }
      case 'img':
        // **A picture OneNote placed itself floats; one it did not flows.**
        // Taken off the wire: some `<img>` carry
        // `style="position:absolute;left:799px;top:144px"` and some carry no
        // style at all. Treating both as part of the paragraph put a diagram
        // the student had dragged to the side of the page back into the middle
        // of their sentence.
        final floating = _hasPosition(node);
        final ref = _readImage(node, images.length, inFlow: !floating);
        if (ref == null) {
          loss.images++;
          break;
        }
        images.add(ref);
        if (floating) {
          final at = _positionOf(node);
          // Its own box at its own place, and its own flow so the restacker
          // does not slide the paragraph under it.
          imageMaps.add({'x': at.$1, 'y': at.$2, 'in_flow': false});
          break;
        }
        imageMaps.add({'x': left, 'y': top, 'in_flow': true});
        // The same placeholder the `.one` parser writes, so the existing
        // rewrite step turns it into a stored blob reference and the picture
        // flows inside the paragraph rather than floating over it.
        final size = ref.width != null && ref.height != null
            ? ' =${ref.width!.round()}x${ref.height!.round()}'
            : '';
        writeBlock('![image](onote-img://${ref.index}$size)');
      case 'object':
        // **An attachment, kept.** It used to be counted and dropped, on the
        // reasoning that the translation had no box for a file. It has one —
        // the same one a dropped file lands in — and the `.one` route imports
        // attachments not at all, so this is one thing the internet route
        // does BETTER rather than worse.
        final url = node.attributes['data']?.trim() ?? '';
        final name = node.attributes['data-attachment']?.trim() ?? '';
        if (url.isEmpty) {
          loss.attachments++;
          break;
        }
        flushText();
        files.add(GraphFileRef(
          url: url,
          name: name.isEmpty ? words.importUnnamedFile : name,
          mime: node.attributes['type']?.trim() ?? 'application/octet-stream',
          index: files.length,
        ));
        fileMaps.add({'x': left, 'y': top, 'flow': flow});
      case 'div':
        flushText();
        // A nested div that positions ITSELF is a separate outline and gets a
        // flow of its own; one that does not is part of this one and must keep
        // both the position and the flow, or the restacker treats it as an
        // unrelated anchor and leaves it sitting on its parent.
        final nested = _hasPosition(node);
        final at = _positionOf(node);
        _readContainer(
          node,
          left: nested ? at.$1 : left,
          top: nested ? at.$2 : top,
          width: (nested ? at.$3 : null) ?? width,
          flow: nested ? flow * 1000 + 1 : flow,
          boxes: boxes,
          images: images,
          imageMaps: imageMaps,
          files: files,
          fileMaps: fileMaps,
          loss: loss,
        words: words,
        );
      case 'br':
        // **A blank line the writer typed.** Reported as paragraphs running
        // together into one block however many returns had been pressed.
        //
        // The gap is NOT what anyone would guess. OneNote does not write it as
        // an empty paragraph — it writes a bare `<br />` as a SIBLING of the
        // paragraphs, between one `</p>` and the next `<p>`:
        //
        //     <p …>Dictionary</p>
        //     <br />
        //     <p …>Bridge Assessment Folder</p>
        //
        // So it never reached the paragraph branch below, and fell through to
        // a default that emits nothing for an element with no text.
        //
        // Counted before trusting it, because the same fix on the `.one` side
        // once double-spaced an entire notebook by assuming every empty thing
        // was a gap: across fifty real pages there are 492 paragraphs to 332
        // `<br>`, and **eighteen of the fifty pages contain none at all**. A
        // separator would be on every page and between every pair. This is
        // selective, which is what a deliberate gap looks like.
        //
        // The other 99 sit INSIDE a paragraph; those are line breaks within
        // one block and are handled by the inline reader, not here.
        writeBlock('', evenIfEmpty: true);
      default:
        // A paragraph ALWAYS gets its line, even with nothing in it. OneNote
        // writes a deliberate gap as `<p></p>` or as a paragraph holding only
        // a `<br>`, and both used to vanish.
        final isParagraph = node.localName == 'p';
        writeBlock(_blockToMarkdown(node),
            evenIfEmpty: isParagraph && _isBlankParagraph(node));
    }
  }
  flushText();
}

/// One block element as Markdown, which is what a text box stores.
String _blockToMarkdown(dom.Element el, {int depth = 0}) {
  switch (el.localName) {
    case 'h1':
      return '# ${_inline(el).trim()}';
    case 'h2':
      return '## ${_inline(el).trim()}';
    case 'h3':
      return '### ${_inline(el).trim()}';
    case 'h4':
    case 'h5':
    case 'h6':
      return '#### ${_inline(el).trim()}';
    case 'ul':
    case 'ol':
      final out = <String>[];
      var n = 1;
      for (final li in el.children.where((c) => c.localName == 'li')) {
        final pad = '  ' * depth;
        final marker = el.localName == 'ol' ? '${n++}.' : '-';
        // A checkbox in OneNote is a tag on the paragraph, not a list kind.
        final tag = li.attributes['data-tag'] ?? '';
        final box = tag.startsWith('to-do')
            ? (tag.contains('completed') ? '[x] ' : '[ ] ')
            : '';
        out.add('$pad$marker $box${_inlineExcludingLists(li).trim()}'
            .trimRight());
        // Nested lists live inside the <li>.
        for (final sub in li.children
            .where((c) => c.localName == 'ul' || c.localName == 'ol')) {
          final nested = _blockToMarkdown(sub, depth: depth + 1);
          if (nested.isNotEmpty) out.add(nested);
        }
      }
      return out.join('\n');
    case 'p':
      final tag = el.attributes['data-tag'] ?? '';
      final text = _inline(el).trim();
      if (text.isEmpty) return '';
      if (tag.startsWith('to-do')) {
        return '- ${tag.contains('completed') ? '[x]' : '[ ]'} $text';
      }
      return text;
    case 'br':
      return '';
    default:
      return _inline(el).trim();
  }
}

/// A list item's own text, without the text of any list nested inside it.
///
/// `<li>top<ul><li>under</li></ul></li>` is legal and is what OneNote emits
/// for an indented bullet. Reading the item's whole subtree pulled the child's
/// words into the parent, so the line came out as `- topunder` with `under`
/// then repeated on the line below.
String _inlineExcludingLists(dom.Element li) {
  final shallow = li.clone(true);
  for (final child in shallow.children.toList()) {
    if (child.localName == 'ul' || child.localName == 'ol') child.remove();
  }
  return _inline(shallow);
}

/// Inline content as Markdown: the children of [node], with their own marks.
///
/// **Does not trim.** A fragment's leading and trailing spaces are what hold
/// it apart from the run beside it — trimming here glued `<span>Hello</span>`
/// to `<b> there</b>` and produced "Hellothere". Trimming happens once, where
/// a block or a whole box is finished.
String _inline(dom.Node node) {
  final out = StringBuffer();
  for (final child in node.nodes) {
    if (child is dom.Text) {
      // `&nbsp;` arrives as U+00A0 and behaves like a space everywhere except
      // in a word count, where a run of them would read as one long word.
      out.write(child.data.replaceAll('\u00A0', ' '));
      continue;
    }
    if (child is! dom.Element) continue;
    out.write(inlineElement(child));
  }
  return _collapseSpaces(out.toString());
}

/// One table cell as Markdown, a line per paragraph.
///
/// [_inline] is for a run of text and joins whatever it is given: a cell of
/// two paragraphs came out as one word (`<p>one</p><p>two</p>` → `onetwo`),
/// and a picture or attachment in a cell as nothing at all. A table inside a
/// cell has no table to go into, so its rows become lines, cells parted by
/// ` | `, rather than vanishing.
String _cellMarkdown(dom.Element td,
    {String Function(dom.Element img)? picture,
    String Function(dom.Element obj)? file}) {
  final out = StringBuffer();
  void newLine() {
    final soFar = out.toString();
    if (soFar.isNotEmpty && !soFar.endsWith('\n')) out.write('\n');
  }

  void walk(dom.Node node) {
    if (node is dom.Text) {
      out.write(node.data.replaceAll('\u00A0', ' '));
      return;
    }
    if (node is! dom.Element) return;
    switch (node.localName) {
      case 'br':
        out.write('\n');
      case 'img':
        final md = picture?.call(node) ?? '';
        if (md.isEmpty) return;
        newLine();
        out.write(md);
        newLine();
      case 'object':
        final md = file?.call(node) ?? '';
        if (md.isEmpty) return;
        newLine();
        out.write(md);
        newLine();
      case 'table':
        newLine();
        for (final tr in _rowsOf(node)) {
          final parts = [
            for (final c in tr.children)
              if (c.localName == 'td' || c.localName == 'th')
                _cellMarkdown(c, picture: picture, file: file)
                    .replaceAll('\n', ' ')
          ];
          if (parts.any((t) => t.trim().isNotEmpty)) {
            out.write(parts.join(' | '));
            newLine();
          }
        }
      case 'p' || 'div' || 'li' || 'h1' || 'h2' || 'h3' || 'h4' || 'h5' ||
            'h6' || 'ul' || 'ol':
        newLine();
        node.nodes.forEach(walk);
        newLine();
      default:
        // A run: its own marks, unless something below it needs a line or
        // a placeholder of its own, which the run's marks cannot hold.
        if (node.querySelector('img,object,p,div,br,table,li') != null) {
          node.nodes.forEach(walk);
        } else {
          out.write(inlineElement(node));
        }
    }
  }

  td.nodes.forEach(walk);
  return _collapseSpaces(out.toString())
      .split('\n')
      .map((l) => l.trimRight())
      .join('\n')
      .trim();
}

/// One inline element **including the markup for its own tag**.
///
/// Separated from [_inline] because both callers need it and only one of them
/// used to have it: `_inline` applied a tag's marks while walking a parent's
/// children, so an element reached directly — a `<b>` sitting as a direct
/// child of a positioned outline, which OneNote emits freely — had its
/// contents read and its bold silently dropped.
String inlineElement(dom.Element el) {
  if (el.localName == 'br') return '\n';
  final inner = _inline(el);
  // **This is where nearly all OneNote formatting actually is.** Counted over
  // sixty real pages: 375 `font-weight` spans, 173 `color`, 124 `font-style`,
  // 90 `font-family` — and NOT ONE `<b>`, `<i>`, `<strong>` or `<em>` in the
  // entire sample. The tag-based branches below are kept because other
  // producers use them and they cost nothing, but on a notebook that came out
  // of OneNote they never fire, which is why bold and italic were being
  // dropped wholesale while everything else imported.
  final styled = _styledRun(el, inner);
  if (styled != null) return styled;
  switch (el.localName) {
    case 'b':
    case 'strong':
      return _mark(inner, '**');
    case 'i':
    case 'em':
      return _mark(inner, '*');
    case 'del':
    case 's':
    case 'strike':
      return _mark(inner, '~~');
    case 'code':
      return _mark(inner, '`');
    case 'u':
      return _mark(inner, '<u>', close: '</u>');
    case 'a':
      final href = el.attributes['href'];
      if (href == null || href.isEmpty) return inner;
      final label = inner.trim();
      return label.isEmpty ? '[$href]($href)' : '[$label]($href)';
    default:
      return inner;
  }
}

/// Wrap [inner] in [marker], leaving its outer whitespace OUTSIDE the marks.
///
/// `** there**` is not bold in any Markdown renderer — emphasis cannot open on
/// a space — so the spaces are hoisted out and the words wrapped, giving
/// ` **there**`. Whitespace-only content is returned untouched rather than
/// wrapped around nothing.
String _mark(String inner, String marker, {String? close}) {
  final lead = RegExp(r'^\s*').firstMatch(inner)!.group(0)!;
  final tail = RegExp(r'\s*$').firstMatch(inner)!.group(0)!;
  if (lead.length + tail.length >= inner.length) return inner;
  final core = inner.substring(lead.length, inner.length - tail.length);
  return '$lead$marker$core${close ?? marker}$tail';
}

/// Runs of spaces and tabs collapse the way HTML lays them out, per line.
/// Explicit breaks from `<br>` survive.
String _collapseSpaces(String s) => s
    .split('\n')
    .map((line) => line.replaceAll(RegExp(r'[ \t]+'), ' '))
    .join('\n');

/// The width of each column, in canvas space.
///
/// **OneNote sends no widths at all.** Measured on the real notebook: every
/// one of forty-two `<td>`s carried exactly one style property, `border`, and
/// the `<table>` itself only `border` and `border-collapse`. The earlier
/// attempt to read a `width` from each cell was therefore reading something
/// that is never there, which is why the tables did not change.
///
/// So the widths have to be derived, and the two things that were wrong before
/// are both fixable without them:
///
///  * **Too wide.** With nothing supplied the importer falls back to 140 px a
///    column, clamped to 240–900, and a six-column table became 840 px
///    regardless of the outline it sits in — *"they all default to larger when
///    they should be smaller"*, and wider than its outline is exactly how a
///    table comes to *"overlap horizontally"* with whatever is beside it. The
///    table is now fitted to [outlineWidth], which OneNote DOES send, on every
///    positioned div.
///  * **All the same.** Every column got an equal share whatever it held. They
///    are now shared out by how much text is in each, so a column of single
///    digits stops taking the same room as one holding a sentence.
///
/// This is a layout guess and says so. It is a much better guess than a fixed
/// 140, and the only honest alternative — the real widths — is not in the
/// format. A `.onepkg` import still has them (`col_w`, from 0x1D66 in the
/// binary), which is one of the things that route is still better at.
List<double> _columnWidths(
    dom.Element table, int columns, double? outlineWidth) {
  // Longest cell per column, as a stand-in for how much room it wants.
  final weights = List<double>.filled(columns, 1);
  for (final tr in table.querySelectorAll('tr')) {
    var col = 0;
    for (final cell in tr.children) {
      if (cell.localName != 'td' && cell.localName != 'th') continue;
      if (col >= columns) break;
      // Square-rooted so a paragraph does not swallow the whole table: a cell
      // with a hundred characters wants more room than one with four, but not
      // twenty-five times more.
      final len = cell.text.trim().length;
      final want = 1.0 + (len <= 0 ? 0.0 : _sqrt(len.toDouble()));
      if (want > weights[col]) weights[col] = want;
      col++;
    }
  }
  final total = weights.reduce((a, b) => a + b);
  // The outline is the room the student gave it. Without one, a page-ish width
  // that at least does not run off the side.
  final available = outlineWidth ?? (620 * kGraphPxToCanvas);
  // **Reserve the minimum first, then share what is left.** Clamping each
  // column and rescaling afterwards fights itself: the rescale pushes the
  // clamped ones back under the floor it just applied. Taking the floor off
  // the top means every column keeps it AND the total is exactly the room
  // available, with no second pass.
  const minColumn = 48.0;
  final reserved = minColumn * columns;
  if (reserved >= available) {
    // More columns than room. An even split is the only fair answer, and the
    // table will scroll rather than hide a column.
    return List<double>.filled(columns, available / columns);
  }
  final share = available - reserved;
  return [
    for (final w in weights) minColumn + share * (w / total),
  ];
}

/// Newton's method, because `dart:math` is not imported here for one call and
/// this needs no more precision than a column width.
double _sqrt(double v) {
  var x = v;
  for (var i = 0; i < 12; i++) {
    x = 0.5 * (x + v / x);
  }
  return x;
}

/// A table's own rows: under `tbody`, `thead` or `tfoot` (the HTML parser
/// implies a `tbody` even when the source has none), never a table inside one
/// of its cells, whose rows used to be read as rows of this one.
List<dom.Element> _rowsOf(dom.Element table) => [
      for (final c in table.children)
        if (c.localName == 'tr')
          c
        else if (const {'tbody', 'thead', 'tfoot'}.contains(c.localName))
          ...c.children.where((r) => r.localName == 'tr'),
    ];

/// A table as the rectangular grid of per-cell Markdown the importer stores.
/// [picture] and [file] say what a picture or an attachment in a cell
/// becomes; without them, as before, nothing.
List<List<String>> _readTable(dom.Element table,
    {String Function(dom.Element img)? picture,
    String Function(dom.Element obj)? file}) {
  final rows = <List<String>>[];
  for (final tr in _rowsOf(table)) {
    final cells = <String>[];
    for (final td in tr.children) {
      if (td.localName != 'td' && td.localName != 'th') continue;
      cells.add(_cellMarkdown(td, picture: picture, file: file));
    }
    if (cells.isNotEmpty) rows.add(cells);
  }
  if (rows.isEmpty) return const [];
  // Rectangular, because a ragged grid is not something a table block can
  // hold: pad short rows rather than dropping the row or the table.
  final width = rows.map((r) => r.length).reduce((a, b) => a > b ? a : b);
  for (final r in rows) {
    while (r.length < width) {
      r.add('');
    }
  }
  return rows;
}

GraphImageRef? _readImage(dom.Element img, int index, {bool inFlow = false}) {
  // `data-fullres-src` is the original; `src` is OneNote's display copy. The
  // original is what somebody importing their notes wants.
  final url = img.attributes['data-fullres-src']?.trim().isNotEmpty == true
      ? img.attributes['data-fullres-src']!.trim()
      : (img.attributes['src']?.trim() ?? '');
  if (url.isEmpty) return null;
  return GraphImageRef(
    url: url,
    index: index,
    width: double.tryParse(img.attributes['width'] ?? ''),
    height: double.tryParse(img.attributes['height'] ?? ''),
    inFlow: inFlow,
  );
}

/// Is this paragraph a deliberate gap rather than content?
///
/// True for `<p></p>` and for one holding nothing but `<br>`s and spaces,
/// which is how OneNote spells the blank line between two paragraphs.
bool _isBlankParagraph(dom.Element el) {
  if (el.text.trim().isNotEmpty) return false;
  for (final child in el.children) {
    if (child.localName != 'br' && child.localName != 'span') return false;
  }
  return true;
}

/// Bold, italic and strikethrough carried in a `style` attribute.
///
/// Returns null when the element carries no formatting worth keeping, so the
/// caller falls through to the tag-based rules.
///
/// **Colour and font are deliberately not kept.** The app has a private
/// `{{#hex text}}` colour syntax that PLANNING already marks for replacement,
/// and a font per run has nowhere to live in a Markdown box — importing either
/// would bake a decision that is being reversed into every page of somebody's
/// notebook. Losing a colour is a smaller harm than that, and it is the same
/// choice the `.one` importer makes.
String? _styledRun(dom.Element el, String inner) {
  final style = el.attributes['style'];
  if (style == null || style.isEmpty) return null;
  if (inner.trim().isEmpty) return null;
  final lower = style.toLowerCase();

  var out = inner;
  // Order matters only for readability of the result: bold outermost is what
  // a person would type.
  if (_declares(lower, 'font-style', 'italic') ||
      _declares(lower, 'font-style', 'oblique')) {
    out = _mark(out, '*');
  }
  if (_isBold(lower)) out = _mark(out, '**');
  if (lower.contains('line-through')) out = _mark(out, '~~');
  return identical(out, inner) || out == inner ? null : out;
}

/// A weight is bold at 600 and above, which is what `bold` means in CSS and
/// what OneNote writes when a student presses Ctrl+B.
bool _isBold(String lowerStyle) {
  final m = RegExp(r'font-weight\s*:\s*([a-z0-9]+)').firstMatch(lowerStyle);
  if (m == null) return false;
  final v = m.group(1)!;
  if (v == 'bold' || v == 'bolder') return true;
  final n = int.tryParse(v);
  return n != null && n >= 600;
}

bool _declares(String lowerStyle, String prop, String value) =>
    RegExp('$prop' r'\s*:\s*' '$value').hasMatch(lowerStyle);

bool _hasPosition(dom.Element el) =>
    (el.attributes['style'] ?? '').contains('position:absolute');

/// `(left, top, width)` from an element's inline style, in the CANVAS's
/// coordinate space — Graph writes CSS px, which are 96 to the inch.
(double, double, double?) _positionOf(dom.Element el) {
  final style = el.attributes['style'] ?? '';
  double? read(String name) {
    // The property must START a declaration. Without the boundary, `left`
    // also matches `margin-left` and `padding-left` — and OneNote puts
    // `margin-left` on indented paragraphs, so an indented bullet dragged its
    // whole box to x=0 and left the rest of the outline behind it.
    final m = RegExp('(?:^|[;{\\s])$name\\s*:\\s*(-?[0-9.]+)\\s*px')
        .firstMatch(style);
    if (m == null) return null;
    final v = double.tryParse(m.group(1)!);
    return v == null ? null : v * kGraphPxToCanvas;
  }

  return (
    read('left') ?? kGraphDefaultLeft,
    read('top') ?? kGraphDefaultTop,
    read('width'),
  );
}

/// Attach fetched bytes to a page's image list, in place.
///
/// Separated from [readGraphPage] because fetching needs a token and reading
/// does not — which is what keeps every rule above testable offline.
/// Attach fetched attachment bytes, dropping any that did not arrive.
void attachFileBytes(
  Map<String, dynamic> page,
  List<GraphFileRef> refs,
  List<Uint8List?> bytes,
  GraphPageLoss loss,
) {
  final maps = (page['files'] as List?)?.cast<Map<String, dynamic>>();
  if (maps == null) return;
  for (var i = 0; i < maps.length && i < refs.length; i++) {
    final data = i < bytes.length ? bytes[i] : null;
    if (data == null || data.isEmpty) {
      loss.attachments++;
      continue;
    }
    maps[i]
      ..['bytes'] = data
      ..['name'] = refs[i].name
      ..['mime'] = refs[i].mime;
  }
  maps.removeWhere((m) => m['bytes'] == null);
}

void attachImageBytes(
  Map<String, dynamic> page,
  List<GraphImageRef> refs,
  List<Uint8List?> bytes,
  GraphPageLoss loss,
) {
  final maps = (page['images'] as List?)?.cast<Map<String, dynamic>>();
  if (maps == null) return;
  for (var i = 0; i < maps.length && i < refs.length; i++) {
    final data = i < bytes.length ? bytes[i] : null;
    if (data == null || data.isEmpty) {
      loss.images++;
      continue;
    }
    maps[i]['bytes'] = data;
    if (refs[i].width != null) maps[i]['w'] = refs[i].width;
    if (refs[i].height != null) maps[i]['h'] = refs[i].height;
  }
  // An image whose bytes never arrived keeps its slot, with no `bytes`: the
  // translation skips it, and the pictures after it stay at the index their
  // `onote-img://N` reference names (#79). Dropping the map shifted every
  // later picture into the wrong reference.
}

/// Wrap converted pages into the section shape the importer takes.
///
/// [group] is the section-group path, `/`-joined, exactly as the `.one` parser
/// reports it — the translation turns it into ` › ` for display.
Map<String, dynamic> graphSection({
  required String name,
  String? group,
  required List<Map<String, dynamic>> pages,
}) =>
    {
      'name': name,
      if (group != null && group.isNotEmpty) 'group': group,
      'section': {'pages': pages},
    };

/// The page's created time, as the importer's millisecond stamp.
int? createdMsFromIso(String? iso) {
  if (iso == null || iso.isEmpty) return null;
  return DateTime.tryParse(iso)?.millisecondsSinceEpoch;
}
