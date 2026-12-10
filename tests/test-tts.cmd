@rem tts tests through nkcmd. Usage: tests\test-tts.cmd   (errorlevel = number of failed checks)
@rem Works on a temporary copy of nkcmd.cmd with its own LOCALAPPDATA.
@setlocal
@set "NK=%NKCMD%"
@if not defined NK set "NK=%~dp0..\..\..\nkcmd-cli-in-batchfile-for-sysadmin\main\nkcmd.cmd"
@set "T=%TEMP%\tts-test-%RANDOM%%RANDOM%"
@mkdir "%T%\lad"
@set "LOCALAPPDATA=%T%\lad"
@copy /y "%NK%" "%T%\nkcmd.cmd" >NUL
@set "N=%T%\nkcmd.cmd"
@set /a "FAILS=0, CHECKS=0"
@call "%~dp0..\build.cmd" >NUL
@call :rc 0 "build"
@call "%N%" pm add "%~dp0..\dist\tts.nkpkg" >NUL
@call :rc 0 "pm add"
@rem every check runs once per build: NKCMD_HOST puts that build first, and a command it lacks (-9) still reaches the other
@for %%H in (js ps) do @call :suite %%H
@set "NKCMD_HOST="
@echo # %CHECKS% checks, %FAILS% failed
@rmdir /s /q "%T%" 2>NUL
@endlocal&@exit /b %FAILS%

:suite
@set "NKCMD_HOST=%~1"
@echo # build: %~1
@call "%N%" pm ls >"%T%\o.txt"
@call :has "+%~1 " "the %~1 build is installed"
@call "%N%" tts --help >"%T%\o.txt"
@call :rc 0 "--help"
@call :first "tts - text to speech" "--help: first line"
@call "%N%" tts --no-such-option >NUL 2>NUL
@call :rc -1 "unknown option: -1"

@call "%N%" tts voices >"%T%\o.txt"
@set "RC=%ERRORLEVEL%"
@for /f %%C in ('@type "%T%\o.txt" ^| "%WinDir%\System32\find.exe" /c /v ""') do @set "LINES=%%C"
@if "%RC%" == "%LINES%" (@call :ok "voices: errorlevel = lines (%RC%)") else (@call :fail "voices: errorlevel %RC%, lines %LINES%")
@call "%N%" tts --wav "%T%\hello.wav" hello from nkcmd >"%T%\o.txt"
@call :rc 0 "--wav: 0 failures"
@call :first "OK SAY" "--wav: line"
@set "Z=0"
@for %%F in ("%T%\hello.wav") do @set "Z=%%~zF"
@if %Z% GTR 10000 (@call :ok "--wav writes speech") else (@call :fail "--wav writes speech (%Z% bytes)")
@echo from standard input| "%N%" tts --wav "%T%\in.wav" >NUL
@if exist "%T%\in.wav" (@call :ok "text from standard input") else (@call :fail "text from standard input")
@call "%N%" tts --rate 11 x >NUL 2>NUL
@call :rc -1 "--rate out of range: -1"
@call "%N%" tts --voice no-such-voice-name x >NUL 2>NUL
@call :rc -1 "an unknown voice: -1"

@goto :eof

:rc
@set "GOT=%ERRORLEVEL%"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (errorlevel %GOT%)")
@goto :eof

:first
@set "GOT="
@set /p GOT=<"%T%\o.txt"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (got: %GOT%)")
@goto :eof

:lines
@for /f %%C in ('@type "%T%\o.txt" ^| "%WinDir%\System32\find.exe" /c /v ""') do @set "GOT=%%C"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (lines: %GOT%)")
@goto :eof

:has
@"%WinDir%\System32\findstr.exe" /l /c:"%~1" "%T%\o.txt" >NUL && (@call :ok "%~2") || (@call :fail "%~2")
@goto :eof

:ok
@set /a "CHECKS+=1"
@echo ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof

:fail
@set /a "CHECKS+=1, FAILS+=1"
@echo not ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof
