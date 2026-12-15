@echo off
setlocal
set "GODOT="
if defined GODOT_EXE if exist "%GODOT_EXE%" set "GODOT=%GODOT_EXE%"
for %%G in (godot4.exe godot.exe Godot_v4.7.2-stable_win64.exe) do if not defined GODOT if not "%%~$PATH:G"=="" set "GODOT=%%~$PATH:G"
if not defined GODOT (
  echo Import project.godot in Godot 4.7.2 or set GODOT_EXE to the full path of your Godot executable.
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0." -- --trainer
endlocal
