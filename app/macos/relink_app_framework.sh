#!/bin/bash
#
# Relink the built app's own Dart code (App.framework/App) with Apple's
# linker, so the app opens on macOS 10.15 and 11 as well as on 12 and later.
#
# WHY. From Flutter 3.44, gen_snapshot writes App.framework/App directly as a
# dynamic library, without the table of contents the loader of macOS 11 and
# earlier needs to find symbols in it. On those systems the app dies at once
# with "Isolate snapshot invalid and could not be inferred from settings",
# then "Could not create Dart VM instance", then a segmentation fault
# (flutter/flutter#189183; dart-lang/sdk#64051). macOS 12 and later look
# symbols up another way and never notice. Seen on a 2014 MacBook Air on
# Catalina, 28 November 2026.
#
# HOW. gen_snapshot also writes the same code as a relocatable object (app.o,
# one per architecture, in Flutter's build folder). Linking that with Apple's
# linker is how Flutter itself built App.framework up to 3.43, and Apple's
# linker writes the index of exports that is missing. The machine code is the same bytes either way, so
# newer Macs lose nothing: this changes how the file is put together, not what
# runs.
#
# Run from app/, after `flutter build macos --release`. Exits non-zero, and
# changes nothing, if anything about the result can't be checked.
#
# ============================================================================
# UNVERIFIED ON REAL HARDWARE UNTIL THE FIRST TEST BUILD RUNS ON A 10.15 MAC.
# Written on a Windows machine from Flutter 3.44.8's own build code
# (flutter_tools/lib/src/base/build.dart and build_system/targets/macos.dart).
# ============================================================================
set -euo pipefail

MIN_MACOS=10.15
APP=build/macos/Build/Products/Release/openote.app
FRAMEWORK="$APP/Contents/Frameworks/App.framework"
TARGET="$FRAMEWORK/Versions/A/App"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

[ -f "$TARGET" ] || { echo "No $TARGET: build the app first." >&2; exit 1; }

# The architectures in the App Flutter built, as lipo names them.
read -r -a ARCHS <<< "$(lipo -archs "$TARGET")"
echo "App.framework holds: ${ARCHS[*]}"

linked=()
for arch in "${ARCHS[@]}"; do
  # Flutter's build folder per architecture: .dart_tool/flutter_build/<hash>/<arch>/app.o.
  # The newest one, in case an older build left another.
  obj=$(ls -t .dart_tool/flutter_build/*/"$arch"/app.o 2>/dev/null | head -1 || true)
  [ -n "$obj" ] || { echo "No app.o for $arch under .dart_tool/flutter_build." >&2; exit 1; }
  echo "Linking $arch from $obj"
  # The same link Flutter did up to 3.43.
  xcrun clang -arch "$arch" -dynamiclib \
    -mmacosx-version-min="$MIN_MACOS" \
    -install_name @rpath/App.framework/App \
    -Xlinker -rpath -Xlinker @executable_path/Frameworks \
    -Xlinker -rpath -Xlinker @loader_path/Frameworks \
    -o "$WORK/App.$arch" "$obj"
  linked+=("$WORK/App.$arch")
done

lipo -create "${linked[@]}" -output "$WORK/App"
xcrun strip -x "$WORK/App"

# ── Checks, before anything is replaced ─────────────────────────────────────
# Each one is the reason this script exists; a result that fails any of them
# is not shipped.
for arch in "${ARCHS[@]}"; do
  # The four symbols the engine looks for.
  for sym in _kDartVmSnapshotData _kDartVmSnapshotInstructions \
             _kDartIsolateSnapshotData _kDartIsolateSnapshotInstructions; do
    xcrun nm -gU -arch "$arch" "$WORK/App" | grep -q " $sym\$" \
      || { echo "$arch: $sym is not exported." >&2; exit 1; }
  done
  # An index of what it exports, which older loaders need: Apple's linker
  # writes an exports trie (in LC_DYLD_EXPORTS_TRIE, or in LC_DYLD_INFO's
  # export area); a table of contents (ntoc) would do too. gen_snapshot's
  # own dylib has none of the three.
  loads=$(xcrun otool -arch "$arch" -l "$WORK/App")
  trie=$(grep -c 'LC_DYLD_EXPORTS_TRIE' <<< "$loads" || true)
  export_size=$(awk '/export_size/{print $2; exit}' <<< "$loads")
  toc=$(awk '/cmd LC_DYSYMTAB/{f=1} f&&/ntoc/{print $2; exit}' <<< "$loads")
  if [ "${trie:-0}" -eq 0 ] && [ "${export_size:-0}" -eq 0 ] && [ "${toc:-0}" -eq 0 ]; then
    echo "$arch: no index of exports (no trie, export_size=0, ntoc=0)." >&2
    exit 1
  fi
  # And the oldest macOS it claims to run on. Apple Silicon Macs started at
  # macOS 11, so the linker stamps 11.0 on that half whatever it is asked:
  # the Intel half is the one older Macs run.
  want=$MIN_MACOS
  [ "$arch" = arm64 ] && want=11.0
  minos=$(xcrun vtool -arch "$arch" -show-build "$WORK/App" \
          | awk '/minos/{print $2; exit}')
  [ "$minos" = "$want" ] || { echo "$arch: minos is $minos, not $want." >&2; exit 1; }
  echo "$arch: symbols exported, exports indexed, minos=$minos"
done

cp "$WORK/App" "$TARGET"
# The framework's seal covers the file just replaced.
codesign --force --sign - "$FRAMEWORK"
echo "App.framework relinked for macOS $MIN_MACOS and later."

# ── Everything else in the app, reported ────────────────────────────────────
# Any other binary that claims a newer macOS than this would stop the app on
# an older Mac too (a plugin's ready-made library, say). Listed as a warning,
# not a failure: the list is what tells us what to look at next.
while IFS= read -r -d '' f; do
  file -b "$f" | grep -q 'Mach-O' || continue
  for arch in $(lipo -archs "$f" 2>/dev/null); do
    v=$(xcrun vtool -arch "$arch" -show-build "$f" 2>/dev/null \
        | awk '/minos/{print $2; exit}')
    [ -n "$v" ] || continue
    # Apple Silicon starts at 11.0 (see above): only newer than that matters.
    floor=$MIN_MACOS
    [ "$arch" = arm64 ] && floor=11.0
    newest=$(printf '%s\n%s\n' "$floor" "$v" | sort -V | tail -1)
    if [ "$newest" != "$floor" ]; then
      echo "::warning::${f#"$APP"/} ($arch) needs macOS $v"
    fi
  done
done < <(find "$APP/Contents" -type f -print0)
