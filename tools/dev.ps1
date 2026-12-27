# Builds the web viewer, then starts Openote for development with the viewer where the app finds it.
# From the Openote folder (for example C:\src\openote):
#
#     .\tools\dev.ps1
#
# A server that is set up or updated from this app then carries the viewer, so share links open in a web
# browser. The viewer is built from the code in this folder (so it always matches the app and the server you
# have pulled) and only rebuilt when something it is made from has changed. Only a development build started
# this way uses it; a released Openote checks a signed viewer instead and never looks here.
#
#     .\tools\dev.ps1 -BuildOnly    builds the viewer and stops (what the check on GitHub runs)
#     .\tools\dev.ps1 -Rebuild      builds it again even though nothing changed
#     .\tools\dev.ps1 -Debug        the slow debug build, which is the one that can hot reload (press r)
#
# It runs a profile build by default: compiled the way a released Openote is, so it opens and reacts the way
# people will see it, and the timeline tools still work. It cannot hot reload; use -Debug while changing code
# you want to see at once.
#
# Needs Flutter (already needed to run Openote) and Git for Windows (its bash and curl build the viewer).
param(
  [switch]$BuildOnly,
  [switch]$Rebuild,
  [switch]$Debug
)
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root 'app\build\dev-viewer'
$fonts = Join-Path $root 'app\build\dev-viewer-fonts'
$stamp = Join-Path $root 'app\build\dev-viewer.stamp'

# A copy of Openote built from this folder that is still running holds its files, and the build then fails at
# the last step. This only says so; it never stops a program (and an installed Openote is a different copy).
$running = Get-Process -Name openote -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($root, [StringComparison]::OrdinalIgnoreCase) }
if ($running) { throw 'Quit Openote first. A copy built from this folder is still open (look in the tray beside the clock), and it blocks the new build.' }

# Git for Windows brings the bash the viewer's build script is written for. A bash.exe that is not Git's (the one
# that starts Windows Subsystem for Linux sits in WindowsApps and System32) cannot translate Windows paths, so each
# candidate is asked to before it is used, and Git's own folder is looked in first.
function Test-GitBash([string]$b) {
  if (-not $b -or -not (Test-Path -LiteralPath $b)) { return $false }
  try {
    $r = & $b -c "cygpath -u 'C:\'" 2>$null
    return ($LASTEXITCODE -eq 0 -and "$r".Trim().Length -gt 0)
  } catch { return $false }
}
$candidates = New-Object System.Collections.Generic.List[string]
$git = Get-Command git.exe -ErrorAction SilentlyContinue | Select-Object -First 1
if ($git) {
  $dir = Split-Path -Parent $git.Source
  for ($i = 0; $i -lt 3 -and $dir; $i++) {
    $candidates.Add((Join-Path $dir 'bin\bash.exe'))
    $dir = Split-Path -Parent $dir
  }
  try {
    $exec = (& git --exec-path 2>$null | Select-Object -First 1)
    $dir = if ($exec) { $exec.Replace('/', '\') } else { $null }
    for ($i = 0; $i -lt 4 -and $dir; $i++) {
      $candidates.Add((Join-Path $dir 'bin\bash.exe'))
      $dir = Split-Path -Parent $dir
    }
  } catch { }
}
foreach ($p in @("$env:ProgramFiles\Git\bin\bash.exe", "${env:ProgramFiles(x86)}\Git\bin\bash.exe", "$env:LOCALAPPDATA\Programs\Git\bin\bash.exe")) { $candidates.Add($p) }
Get-Command bash.exe -All -ErrorAction SilentlyContinue | Where-Object { $_.Source -notmatch 'System32|WindowsApps' } | ForEach-Object { $candidates.Add($_.Source) }
$bash = $candidates | Where-Object { Test-GitBash $_ } | Select-Object -First 1
if (-not $bash) { throw 'Git for Windows is needed to build the viewer (https://git-scm.com/download/win), and its bash was not found. A bash that is not from Git (for example the one for Windows Subsystem for Linux) cannot be used. Install Git for Windows and run this again.' }
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Flutter is not on the PATH.' }

# What the viewer is made from: the app's code and assets, its page, and the build script with its font list.
$inputs = @(
  Get-ChildItem (Join-Path $root 'app\lib'), (Join-Path $root 'app\web_viewer'), (Join-Path $root 'app\assets') -Recurse -File
  Get-Item (Join-Path $root 'app\pubspec.yaml'), (Join-Path $root 'app\pubspec.lock'), (Join-Path $root 'tools\build_viewer.sh'), (Join-Path $root 'tools\viewer-fonts.txt')
) | Sort-Object FullName
$sum = [System.Security.Cryptography.SHA256]::Create()
$text = ($inputs | ForEach-Object { '{0} {1}' -f $_.FullName.Substring($root.Length), (Get-FileHash $_.FullName -Algorithm SHA256).Hash }) -join "`n"
$now = -join ($sum.ComputeHash([Text.Encoding]::UTF8.GetBytes($text)) | ForEach-Object { $_.ToString('x2') })

$built = (Test-Path (Join-Path $out 'index.html')) -and (Test-Path $stamp) -and ((Get-Content $stamp -Raw).Trim() -eq $now)
if ($built -and -not $Rebuild) {
  Write-Host 'The viewer is up to date, so it is not built again.'
} else {
  Write-Host 'Building the web viewer (the first time takes a few minutes, later ones less)...'
  $rootU = (& $bash -c "cygpath -u '$root'").Trim()
  & $bash -c "OPENOTE_FONT_CACHE='$rootU/app/build/dev-viewer-fonts' bash '$rootU/tools/build_viewer.sh' '$rootU/app/build/dev-viewer'"
  if ($LASTEXITCODE -ne 0) { throw 'The viewer did not build.' }
  Set-Content -Path $stamp -Value $now -NoNewline
}
$count = (Get-ChildItem $out -Recurse -File | Measure-Object).Count
Write-Host "The viewer is in $out ($count files)."
if ($BuildOnly) { return }

Set-Location (Join-Path $root 'app')
$mode = if ($Debug) { '--debug' } else { '--profile' }
flutter run -d windows $mode "--dart-define=OPENOTE_DEV_VIEWER=$out"
