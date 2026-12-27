# PowerPoint in the viewer (findings, 27 Dec 2026)

Status: not built. The viewer is PDF only for this release. The owner wants PowerPoint later.

## What I tested

A generated 4-slide deck (title with background, bullet levels, a table with a
bar chart, a picture with shapes, a rotated shape, a pie chart, Chinese text).

- **LibreOffice (`soffice --headless --convert-to pdf`)**: about 1 second for a
  small deck. Everything correct, including charts, table styling, shadows and
  Chinese text. Output is a PDF, so the existing viewer shows it.
- **flutter_office 0.4.0 (pub.dev, pure Dart, MIT)**: lays out slides, pictures,
  shapes, rotation, charts and tables in the right places. It loses table
  styling and shape shadows, and draws charts in its own colours. Its text did
  not draw with real fonts in a test run, so text quality is NOT confirmed.
  Pictures: /mnt/project-files/panels-viewer/pptx/.

## What a person sees with neither PowerPoint nor LibreOffice

- Conversion only: nothing to show. The viewer would say so in one line and
  offer to open the original file.
- In-app viewer: the slides, minus the styling lost above.
- Phones: LibreOffice is not there, so only the in-app viewer could work.

## flutter_office facts

- About 212k lines of Dart, about 12 MB added, 3 weeks old, one author.
- Depends on `webview_flutter` and `flutter_svg`. No native code of its own.
- Reads the system font folders (thousands of files) on first use. It does this
  on a background isolate.
- Its error messages are hard-coded Chinese ("无法打开这个文件", "幻灯片 1 / 0").
  The seven-language rule means these would have to be replaced or wrapped.
- A broken file does not throw. It shows that message.
- Does not run on the web (`dart:io`).

## Suggested way in

1. Detect LibreOffice. If found, convert to PDF in a temp folder and open it in
   the existing viewer (best picture, small code).
2. Otherwise offer the original file in its own app.
3. Only add flutter_office if the owner wants slides to show on computers with
   no LibreOffice and on phones. First test it on a real machine with real
   fonts and our own error text.

Never install or run anything on the owner's machine to do this without asking.
