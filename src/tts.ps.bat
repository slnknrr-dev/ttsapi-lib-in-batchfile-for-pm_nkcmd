@rem tts: text to speech. nkcmd package, PowerShell build, ABI 1..1
@rem nkcmd-features: say voices wav
@if not defined NKCMD_VER (@echo tts - part of nkcmd. Install it with: nkcmd pm add tts, then: nkcmd tts --help>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".tts.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.tts.bad%" == "0" (@set ".tts.bad="&@echo tts: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".tts.bad="&@set "NK_SELF=%~f0"&@set NK_ARGS=%*
@"%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:NK_SELF);iex $t.Substring($t.IndexOf('#PS'+'-BEGIN'))"
@rem the main script is a .cmd, so "set" clears the errorlevel even in this .bat: give it back in the same line
@set "NK_SELF="&@set "NK_ARGS="&@"%WinDir%\System32\cmd.exe" /D /C exit /b %ERRORLEVEL%
@goto :eof
#PS-BEGIN
$ErrorActionPreference = 'Stop'
$PKG = 'tts'
# PowerShell 2.0 compatible. Exit codes with "exit N" (also from functions); [Environment]::Exit costs seconds.
function Say([string]$s) { [Console]::Out.WriteLine($s) }
function Warn([string]$s) { [Console]::Error.WriteLine("${PKG}: $s") }
function Fail([string]$s) { Warn $s; exit -1 }
function IsHelp([string]$x) { $x -eq '--help' -or $x -eq '-h' -or $x -eq '/?' -or $x -eq '-?' }
$argv = @(); foreach ($m in [regex]::Matches([string]$env:NK_ARGS, '"([^"]*)"|(\S+)')) { if ($m.Groups[1].Success) { $argv += $m.Groups[1].Value } else { $argv += $m.Groups[2].Value } }
$CMD = ''; if ($argv.Count) { $CMD = $argv[0] }
$a = @($argv | Select-Object -Skip 1)
# native code is compiled once into %LOCALAPPDATA%\nkcmd.cli\native, named by a hash of its source
function Use-Native([string]$code, [string]$type) {
  if ($type -as [type]) { return }
  $dir = Join-Path $env:LOCALAPPDATA 'nkcmd.cli\native'
  $sha = [BitConverter]::ToString([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($code))).Replace('-', '').Substring(0, 16)
  $dll = Join-Path $dir "$PKG-$sha.dll"
  if (-not (Test-Path $dll)) {
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory $dir | Out-Null }
    $tmp = "$dll.$PID.tmp"
    Add-Type -TypeDefinition $code -OutputAssembly $tmp -OutputType Library
    try { Move-Item $tmp $dll -Force } catch { $dll = $tmp }
  }
  if (-not ($type -as [type])) { Add-Type -Path $dll }
}
function Help {
  Say 'tts - text to speech'
  Say '  tts <text...>                speaks the words; OK|FAIL SAY; errorlevel = failures'
  Say '  tts                          speaks standard input: type notes.txt | nkcmd tts'
  Say '  tts voices                   <n> <language id> <name>; errorlevel = count'
  Say '  --voice <n|text>  a voice by number or by a part of its name'
  Say '  --rate <-10..10>  --volume <0..100>  --wav <out.wav>  (writes a file instead of speaking)'
}
$opt = @{}; $rest = @()
for ($i = 0; $i -lt $a.Count; $i++) {
  $x = $a[$i]
  if (IsHelp $x) { Help; exit 0 }
  if ($x -match '^--(voice|rate|volume|wav)$') { if ($i + 1 -ge $a.Count) { Fail "$x needs a value" }; $i++; $opt[$x.Substring(2)] = $a[$i]; continue }
  if ($x.StartsWith('--')) { Fail "unknown option $x" }
  $rest += $x
}
if ($opt.ContainsKey('rate') -and -not ($opt['rate'] -match '^-?\d+$' -and [int]$opt['rate'] -ge -10 -and [int]$opt['rate'] -le 10)) { Fail '--rate is -10..10' }
if ($opt.ContainsKey('volume') -and -not ($opt['volume'] -match '^\d+$' -and [int]$opt['volume'] -le 100)) { Fail '--volume is 0..100' }
try { $sp = New-Object -ComObject SAPI.SpVoice } catch { Warn 'no speech engine (SAPI) on this system'; exit -5 }
$voices = @(); $vs = $sp.GetVoices(); for ($i = 0; $i -lt $vs.Count; $i++) { $voices += $vs.Item($i) }
if ($rest.Count -eq 1 -and $rest[0].ToLower() -eq 'voices') {
  for ($i = 0; $i -lt $voices.Count; $i++) { $lang = ''; try { $lang = $voices[$i].GetAttribute('Language') } catch {}; if (-not $lang) { $lang = '-' }; Say ("{0} {1} {2}" -f $i, $lang, $voices[$i].GetDescription()) }
  exit $voices.Count
}
if (-not $voices.Count) { Warn 'no voices are installed'; exit -5 }
if ($opt.ContainsKey('voice')) {
  $pick = $null; $want = $opt['voice']
  if ($want -match '^\d+$') { if ([int]$want -lt $voices.Count) { $pick = $voices[[int]$want] } }
  else { foreach ($v in $voices) { if (-not $pick -and $v.GetDescription().ToLower().Contains($want.ToLower())) { $pick = $v } } }
  if (-not $pick) { Fail "no voice $want (see: nkcmd tts voices)" }
  $sp.Voice = $pick
}
if ($opt.ContainsKey('rate')) { $sp.Rate = [int]$opt['rate'] }
if ($opt.ContainsKey('volume')) { $sp.Volume = [int]$opt['volume'] }
if ($rest.Count) { $text = $rest -join ' ' } else { $text = [Console]::In.ReadToEnd() }
if (-not ($text -replace '\s', '')) { Fail 'nothing to say' }
try {
  if ($opt.ContainsKey('wav')) {
    $fs = New-Object -ComObject SAPI.SpFileStream; $fmt = New-Object -ComObject SAPI.SpAudioFormat
    $fmt.Type = 22; $fs.Format = $fmt; $fs.Open([IO.Path]::GetFullPath($opt['wav']), 3, $false)
    $sp.AudioOutputStream = $fs; [void]$sp.Speak($text, 0); $fs.Close()
  } else { [void]$sp.Speak($text, 0) }
  Say 'OK SAY'; exit 0
} catch { Say 'FAIL SAY'; exit 1 }
