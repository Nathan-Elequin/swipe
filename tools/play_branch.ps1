# Play this checkout on a COPY of your real save. Your real save is only read, never written.
# Run it again to carry on from the copy. Add -Fresh to copy your real save over again.
param([switch]$Fresh, [string]$Godot = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe")
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$sandbox = Join-Path $root 'build\play-save'
$real = Join-Path $env:APPDATA 'Godot\app_userdata\Spinheritance'
$copy = Join-Path $sandbox 'Godot\app_userdata\Spinheritance'
if (-not (Test-Path $Godot)) { throw "Godot was not found at $Godot. Pass its path with -Godot." }
if ($Fresh -and (Test-Path $copy)) { Remove-Item -Recurse -Force $copy }
if (-not (Test-Path $copy)) {
	New-Item -ItemType Directory -Force $copy | Out-Null
	if (Test-Path $real) { Copy-Item (Join-Path $real '*.json') $copy }
}
$keepRoaming = $env:APPDATA; $keepLocal = $env:LOCALAPPDATA
try {
	$env:APPDATA = $sandbox
	$env:LOCALAPPDATA = $sandbox
	Start-Process -FilePath $Godot -ArgumentList '--path', "`"$root`"" -Wait
} finally {
	$env:APPDATA = $keepRoaming; $env:LOCALAPPDATA = $keepLocal
}
