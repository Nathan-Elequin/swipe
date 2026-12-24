@echo off
REM Spinheritance Studio — double-click launcher (Cherry / Windows).
REM Opens the local Studio Workbench with one-click Action buttons.
setlocal
cd /d "%~dp0..\.."

where py >nul 2>&1
if %ERRORLEVEL%==0 (
  echo Starting Spinheritance Studio…
  py -3 tools\studio\launch_studio.py
  goto :after
)

where python >nul 2>&1
if %ERRORLEVEL%==0 (
  echo Starting Spinheritance Studio…
  python tools\studio\launch_studio.py
  goto :after
)

where python3 >nul 2>&1
if %ERRORLEVEL%==0 (
  echo Starting Spinheritance Studio…
  python3 tools\studio\launch_studio.py
  goto :after
)

echo.
echo Python was not found on PATH.
echo Install Python 3, or open a terminal and run:
echo   py -3 tools\studio\launch_studio.py
echo.
pause
exit /b 1

:after
if errorlevel 1 (
  echo.
  echo Studio exited with an error.
  pause
  exit /b 1
)
endlocal
