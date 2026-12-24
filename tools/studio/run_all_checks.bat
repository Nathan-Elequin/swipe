@echo off
REM Spinheritance Studio — one-shot verification from repo root (Cherry Windows).
setlocal
cd /d "%~dp0..\.."

if not defined GODOT (
  where godot >nul 2>&1 && set GODOT=godot
)
if not defined GODOT (
  if exist "%LOCALAPPDATA%\Godot\Godot_v4.7.2-stable_win64.exe" set GODOT=%LOCALAPPDATA%\Godot\Godot_v4.7.2-stable_win64.exe
)
if not defined GODOT (
  echo GODOT binary not found. Set GODOT= to your Godot 4.7.2 exe.
  exit /b 1
)

echo == parse_gate ==
"%GODOT%" --headless --path . --script res://tools/qa/parse_gate.gd
if errorlevel 1 exit /b 1

echo == balance_scorecard ==
"%GODOT%" --headless --path . --script res://tools/studio/balance_scorecard.gd
if not exist tools\studio\reports\balance_scorecard.html (
  echo missing balance_scorecard.html
  exit /b 1
)

echo == perf_benchmark ==
"%GODOT%" --headless --path . --script res://tools/studio/perf_benchmark.gd
if errorlevel 1 exit /b 1
if not exist tools\studio\reports\perf_baseline.json exit /b 1

echo == export_studio_data ==
python tools\studio\export_studio_data.py
if errorlevel 1 exit /b 1

echo == proof_artifacts ==
python tools\studio\proof_artifacts.py self-check
if errorlevel 1 exit /b 1

echo == render_lab preset ==
"%GODOT%" --headless --path . res://tools/studio/render_lab.tscn -- --preset=all
if errorlevel 1 exit /b 1

echo STUDIO_RUN_ALL_OK
endlocal
