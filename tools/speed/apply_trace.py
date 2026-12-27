"""Puts the start-up timer into an older checkout so old and new builds report
the same lines. Usage: apply_trace.py <checkout> <startup_trace.dart to copy>.
Does nothing to a checkout that already has it."""
import shutil
import sys

root, trace = sys.argv[1], sys.argv[2]
main = root + '/app/lib/main.dart'
s = open(main).read()
if 'StartupTrace' in s:
    sys.exit(0)
shutil.copy(trace, root + '/app/lib/core/startup_trace.dart')
import os
# The window script needs the servers window and the navigator key; an older
# checkout without them only gets the start-up lines.
with_script = (os.path.exists(root + '/app/lib/ui/servers_dialog.dart')
               and '_navigator' in s)
if with_script:
    shutil.copy(trace.replace('core/startup_trace.dart', 'ui/speed_script.dart'),
                root + '/app/lib/ui/speed_script.dart')


def put(old, new):
    global s
    assert old in s, old
    s = s.replace(old, new, 1)


put("import 'core/pen_buttons.dart';",
    "import 'core/pen_buttons.dart';\nimport 'core/startup_trace.dart';"
    + ("\nimport 'ui/speed_script.dart';" if with_script else ''))
put("  WidgetsFlutterBinding.ensureInitialized();\n",
    "  StartupTrace.mark('main');\n  WidgetsFlutterBinding.ensureInitialized();\n")
put("  runApp(OpenoteBoot(",
    "  StartupTrace.mark('runApp');\n  runApp(OpenoteBoot(")
put("      final repo = await Repository.open();\n"
    "      final app = AppState(repo);\n"
    "      await app.init(notebookPath: widget.notebookPath);",
    "      final repo = await Repository.open();\n"
    "      final app = AppState(repo);\n"
    "      await app.init(notebookPath: widget.notebookPath);\n"
    "      StartupTrace.mark('boot: app state ready');")
put("      if (mounted) setState(() => _app = app);",
    "      if (mounted) setState(() => _app = app);\n"
    "      StartupTrace.markNextFrame('first frame with the notebook');\n"
    + ("\n      if (SpeedScript.wanted) unawaited(SpeedScript.run(app, _navigator));"
       if with_script else ''))
open(main, 'w').write(s)
