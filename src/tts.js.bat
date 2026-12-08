@if (@X)==(@Y) @end /* tts: text to speech. nkcmd package, JScript build, ABI 1..1
@rem nkcmd-features: say voices wav
@if not defined NKCMD_VER (@echo tts - part of nkcmd. Install it with: nkcmd pm add tts>&2&@echo.>&2&@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~f0" tts --help 1>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".tts.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.tts.bad%" == "0" (@set ".tts.bad="&@echo tts: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".tts.bad="
@if exist "%~dpn0.js" (@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~dpn0.js" %*) else (@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~f0" %*)
@goto :eof
*/
var A = WScript.Arguments, a = [], fso = new ActiveXObject("Scripting.FileSystemObject");
for (var i = 1; i < A.length; i++) a.push(A(i));
function say(s) { try { WScript.StdOut.WriteLine(s); } catch (e) { s = String(s); for (var j = 0; j < s.length; j++) { try { WScript.StdOut.Write(s.charAt(j)); } catch (x) { WScript.StdOut.Write("?"); } } WScript.StdOut.WriteLine(""); } }
function fail(s) { WScript.StdErr.WriteLine("tts: " + s); WScript.Quit(-1); }
function help() {
  say("tts - text to speech");
  say("  tts <text...>                speaks the words; OK|FAIL SAY; errorlevel = failures");
  say("  tts                          speaks standard input: type notes.txt | nkcmd tts");
  say("  tts voices                   <n> <language id> <name>; errorlevel = count");
  say("  --voice <n|text>  a voice by number or by a part of its name");
  say("  --rate <-10..10>  --volume <0..100>  --wav <out.wav>  (writes a file instead of speaking)");
}
var rest = [], opt = {};
for (var i = 0; i < a.length; i++) {
  if (a[i] == "--help" || a[i] == "-h" || a[i] == "/?" || a[i] == "-?") { help(); WScript.Quit(0); }
  if (/^--(voice|rate|volume|wav)$/.test(a[i])) { if (i + 1 >= a.length) fail(a[i] + " needs a value"); opt[a[i].substr(2)] = a[++i]; }
  else if (a[i].substr(0, 2) == "--") fail("unknown option " + a[i]);
  else rest.push(a[i]);
}
if (opt.rate != null && !(/^-?\d+$/.test(opt.rate) && +opt.rate >= -10 && +opt.rate <= 10)) fail("--rate is -10..10");
if (opt.volume != null && !(/^\d+$/.test(opt.volume) && +opt.volume <= 100)) fail("--volume is 0..100");
var v;
try { v = new ActiveXObject("SAPI.SpVoice"); } catch (e) { WScript.StdErr.WriteLine("tts: no speech engine (SAPI) on this system"); WScript.Quit(-5); }
var voices = v.GetVoices(), list = [];
for (var i = 0; i < voices.Count; i++) list.push(voices.Item(i));
if (rest.length == 1 && rest[0].toLowerCase() == "voices") {
  for (var i = 0; i < list.length; i++) { var lang = ""; try { lang = list[i].GetAttribute("Language"); } catch (e) {} say(i + " " + (lang || "-") + " " + list[i].GetDescription()); }
  WScript.Quit(list.length);
}
if (!list.length) { WScript.StdErr.WriteLine("tts: no voices are installed"); WScript.Quit(-5); }
if (opt.voice != null) {
  var pick = null;
  if (/^\d+$/.test(opt.voice)) pick = list[+opt.voice];
  else for (var i = 0; i < list.length && !pick; i++) if (list[i].GetDescription().toLowerCase().indexOf(opt.voice.toLowerCase()) >= 0) pick = list[i];
  if (!pick) fail("no voice " + opt.voice + " (see: nkcmd tts voices)");
  v.Voice = pick;
}
if (opt.rate != null) v.Rate = +opt.rate;
if (opt.volume != null) v.Volume = +opt.volume;
var text = rest.length ? rest.join(" ") : WScript.StdIn.ReadAll();
if (!text.replace(/\s+/g, "")) fail("nothing to say");
try {
  if (opt.wav) {
    var s = new ActiveXObject("SAPI.SpFileStream"), fmt = new ActiveXObject("SAPI.SpAudioFormat");
    fmt.Type = 22; s.Format = fmt; s.Open(fso.GetAbsolutePathName(opt.wav), 3, false);
    v.AudioOutputStream = s; v.Speak(text, 0); s.Close();
  } else v.Speak(text, 0);
  say("OK SAY"); WScript.Quit(0);
} catch (e) { say("FAIL SAY"); WScript.Quit(1); }
