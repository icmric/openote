#!/usr/bin/env python3
"""Does replacing Openote.app with another build keep what is on the Mac?

Run on a throwaway Mac only (a GitHub runner): it starts from an empty Openote
workspace, writes notes with one build, replaces the app the way a person does
(delete, copy in the new one) and reads the notes back with the next.

    mac_update_test.py OLD.app NEW.app OUTDIR

Notes are written and read through the app's own local AI-tools server, so it
is the shipped app doing the work and not a test build. Screenshots and
report.md go to OUTDIR. Exits non-zero when notes were lost.
"""
import base64
import json
import os
import shutil
import subprocess
import sys
import time
import urllib.request

BUNDLE = 'org.openote.openote'
APP = '/Applications/openote.app'
SUPPORT = os.path.expanduser(f'~/Library/Application Support/{BUNDLE}/Openote')
WORKSPACE = os.path.join(SUPPORT, 'workspace.json')
TOKEN = 'mac-update-test'
PORT = 27191

old_app, new_app, out = (os.path.abspath(a) for a in sys.argv[1:4])
os.makedirs(out, exist_ok=True)
report, failed = [], []


def say(line):
    print(line, flush=True)
    report.append(line)


def check(ok, line):
    say(f"- {'PASS' if ok else 'FAIL'}: {line}")
    if not ok:
        failed.append(line)
    return ok


def sh(*cmd, timeout=120):
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    return r.returncode, (r.stdout + r.stderr).strip()


def shot(name):
    png = os.path.join(out, f'{name}.png')
    jpg = os.path.join(out, 'small.jpg')
    sh('screencapture', '-x', png)
    sh('sips', '-Z', '1100', '-s', 'format', 'jpeg', '-s', 'formatOptions', '45',
       png, '--out', jpg)
    # In the log as well, for reading a run without downloading it.
    if os.path.exists(jpg):
        with open(jpg, 'rb') as f:
            print(f'SHOT {name} {base64.b64encode(f.read()).decode()}', flush=True)
        os.remove(jpg)


def pid():
    code, text = sh('pgrep', '-f', f'{APP}/Contents/MacOS/openote')
    return text.split()[0] if code == 0 else None


def quit_app():
    if not pid():
        return True
    try:
        sh('osascript', '-e', f'tell application id "{BUNDLE}" to quit', timeout=30)
    except subprocess.TimeoutExpired:
        pass
    for _ in range(30):
        if not pid():
            return True
        time.sleep(1)
    sh('pkill', '-9', '-f', f'{APP}/Contents/MacOS/openote')
    time.sleep(2)
    return False


def install(source):
    quit_app()
    shutil.rmtree(APP, ignore_errors=True)
    code, text = sh('ditto', source, APP)
    assert code == 0, text


def call(tool, **args):
    req = urllib.request.Request(
        f'http://127.0.0.1:{PORT}/mcp',
        json.dumps({'jsonrpc': '2.0', 'id': 1, 'method': 'tools/call',
                    'params': {'name': tool, 'arguments': args}}).encode(),
        {'Authorization': f'Bearer {TOKEN}', 'Content-Type': 'application/json'})
    with urllib.request.urlopen(req, timeout=20) as r:
        answer = json.load(r)
    if 'error' in answer or answer['result'].get('isError'):
        raise RuntimeError(f'{tool}: {answer}')
    text = answer['result']['content'][0]['text']
    try:
        return json.loads(text)
    except ValueError:
        return text


def open_app():
    # `open` itself waits while macOS asks about a downloaded app.
    try:
        sh('open', APP, timeout=20)
    except subprocess.TimeoutExpired:
        pass


def launch(wait=90):
    """Open the app; True once it answers."""
    open_app()
    for _ in range(wait):
        time.sleep(1)
        try:
            call('list_notebooks')
            return True
        except Exception:
            pass
    return False


def edit_settings(change):
    with open(WORKSPACE) as f:
        j = json.load(f)
    change(j.setdefault('settings', {}))
    with open(WORKSPACE, 'w') as f:
        json.dump(j, f)


def notes():
    """Every page of every notebook, as the running app reads it."""
    found = {}
    books = call('list_notebooks')
    books = books if isinstance(books, list) else books['notebooks']
    for b in books:
        listed = call('list_pages', notebookId=b['id'], kind='page', limit=1000)
        for page in listed['items']:
            try:
                body = call('read_page', pageId=page['id'], format='markdown')
            except RuntimeError as e:
                body = f'unreadable: {e}'
            found[f"{b.get('title')} / {page['title']}"] = body
    return found


def compare(before, after, what):
    lost = [k for k in before if k not in after]
    changed = [k for k in before if k in after and after[k] != before[k]]
    check(not lost and not changed,
          f'{what}: {len(before)} pages before, {len(after)} after, '
          f'{len(lost)} missing, {len(changed)} changed')
    for k in lost + changed:
        say(f'  - {k}')


def version(app):
    return sh('/usr/libexec/PlistBuddy', '-c', 'Print CFBundleShortVersionString',
              f'{app}/Contents/Info.plist')[1]


def cdhash(app):
    lines = sh('codesign', '-dvvv', app)[1].splitlines()
    return next((x for x in lines if x.startswith('CDHash=')), '?')


# A third build, so the test build is itself updated: the same app under
# another version number, signed again, which gives it a new signature.
later_app = os.path.join(out, 'later', 'openote.app')
shutil.rmtree(os.path.dirname(later_app), ignore_errors=True)
sh('ditto', new_app, later_app)
sh('/usr/libexec/PlistBuddy', '-c', 'Set CFBundleShortVersionString 1.0.99',
   f'{later_app}/Contents/Info.plist')
code, text = sh('codesign', '--force', '--sign', '-', '--entitlements',
                'app/macos/Runner/Release.entitlements', later_app)
assert code == 0, text

say(f"macOS {sh('sw_vers', '-productVersion')[1]}, {sh('uname', '-m')[1]}, "
    f"{sh('sysctl', '-n', 'machdep.cpu.brand_string')[1]}")
for name, app in (('old', old_app), ('new', new_app), ('later', later_app)):
    say(f'- {name}: {version(app)} {cdhash(app)}')

assert not os.path.exists(SUPPORT), 'this Mac already has an Openote workspace'

say('\n## Notes')
install(old_app)
open_app()
for _ in range(90):
    if os.path.exists(WORKSPACE):
        break
    time.sleep(1)
time.sleep(10)
shot('1-old-first-run')
check(os.path.exists(WORKSPACE), f'old build keeps its workspace in {SUPPORT}')
check(quit_app(), 'old build quits when asked')
edit_settings(lambda s: s.update(
    mcp={'enabled': True, 'token': TOKEN, 'port': PORT}))
check(launch(), 'old build opens again')
call('create_page', title='Local note', markdown='Kept on this Mac only: \u00e9\u4e2d\u6587 marker-7391')
call('create_page', title='Local table', markdown='| a | b |\n|---|---|\n| 1 | marker-8842 |')
time.sleep(5)
before = notes()
check(any('marker-7391' in str(v) for v in before.values()), 'the new note reads back')
shot('2-old-with-notes')
check(quit_app(), 'old build quits with notes open')

install(new_app)
if check(launch(), 'new build opens on the same notes'):
    time.sleep(5)
    after = notes()
    compare(before, after, 'old to new')
    shot('3-new-after-update')
    call('create_page', title='Written by the new build', markdown='marker-5520')
    time.sleep(5)
    before = notes()
else:
    shot('3-new-did-not-open')
check(quit_app(), 'new build quits')

install(later_app)
if check(launch(), 'later build opens on the same notes'):
    time.sleep(5)
    compare(before, notes(), 'new to later')
    shot('4-later-after-update')
else:
    shot('4-later-did-not-open')
check(quit_app(), 'later build quits')

# What the saved server sign-in goes through. A fake GitHub key is used
# because the app moves one it finds in the settings into the Keychain by
# itself; the server's key is kept by the same code.
say('\n## Saved sign-in (Keychain)')


def saved():
    return sh('security', 'find-generic-password', '-s', 'Openote', '-a', 'github')[0] == 0


install(new_app)
edit_settings(lambda s: s.update(github={'login': 'nobody', 'token': 'not-a-real-key'}))
launch()
time.sleep(5)
say(f'- the new build saved the key in the Keychain: {saved()}')
quit_app()
say(f'- the same build starts again without being asked: {launch(45)}')
shot('5-keychain-same-build')
quit_app()
say('```\n' + '\n'.join(
    x for x in sh('security', 'dump-keychain', '-a')[1].split('keychain:')
    if '"Openote"' in x)[:4000] + '\n```')
install(later_app)
answered = launch(45)
shot('6-keychain-after-update')
say(f'- after an update the app starts without waiting on a question: {answered}')
say(f'- the key is still in the Keychain: {saved()}')
if answered:
    with open(WORKSPACE) as f:
        say(f"- login kept in settings: {json.load(f)['settings'].get('github')}")
quit_app()

# An invite link has to reach the app both ways. Read the pictures: the Join
# screen should be up with the code filled in.
say('\n## Invite links')
sh('security', 'delete-generic-password', '-s', 'Openote', '-a', 'github')
sh('pkill', '-9', 'SecurityAgent')  # its question outlives the app that asked
edit_settings(lambda s: s.pop('github', None))
install(new_app)
link = 'openote://join?server=https%3A%2F%2Fserver.invalid&code=123456'
sh('open', '-a', APP, link)
say(f'- a link opens the app: {launch(45)}')
time.sleep(5)
shot('6a-link-opened-the-app')
quit_app()
launch(45)
time.sleep(5)
sh('open', link)
time.sleep(5)
shot('6b-link-while-open')
quit_app()

say('\n## First opening after a download')


def downloaded():
    install(new_app)
    sh('xattr', '-w', 'com.apple.quarantine',
       f'0083;{int(time.time()):x};Safari;', APP)


# Cleared first: once macOS has asked about the app, later openings wait
# behind that question.
downloaded()
sh('xattr', '-cr', APP)
check(launch(60), 'a downloaded app opens after `xattr -cr`')
shot('7-after-xattr')
quit_app()
downloaded()
say('```\n' + sh('spctl', '-a', '-vv', APP)[1] + '\n```')
open_app()
time.sleep(12)
shot('8-first-opening')
say(f'- opened without being let through: {pid() is not None}')
quit_app()

shutil.rmtree(os.path.dirname(later_app), ignore_errors=True)
say(f"\n{'FAILED: ' + '; '.join(failed) if failed else 'All note checks passed.'}")
with open(os.path.join(out, 'report.md'), 'w') as f:
    f.write('\n'.join(report) + '\n')
sys.exit(1 if failed else 0)
