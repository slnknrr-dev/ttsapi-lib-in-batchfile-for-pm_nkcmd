# tts: text to speech for nkcmd

| field | value |
|---|---|
| kind | package |
| name | tts |
| version | 0.1.0 |
| category | desktop |
| builds | js ps |
| abi | 1 |

Speaks text with the voices installed in Windows (SAPI), or writes the speech to a WAV file. A package for [nkcmd](https://github.com/slnknrr-dev/nkcmd-cli-in-batchfile-for-sysadmin), the command set for Windows in one batch file: it does nothing on its own, run it through `nkcmd`. Builds: JScript, PowerShell. nkcmd runs the faster build first and passes a command it lacks to the other one; `--help` comes from the build with more features (`nkcmd pm ls` shows them). `NKCMD_HOST=js` or `NKCMD_HOST=ps` puts that build first.

## Install

```bat
nkcmd pm add tts
```

From a local file instead of the index: `nkcmd pm add tts.nkpkg` (built by `build.cmd` or downloaded from the releases).

## Use

```
nkcmd tts <text...>                speaks the words; OK|FAIL SAY; errorlevel = failures
nkcmd tts                          speaks standard input: type notes.txt | nkcmd tts
nkcmd tts voices                   <n> <language id> <name>; errorlevel = count
--voice <n|text>                   a voice by number or by a part of its name
--rate <-10..10>  --volume <0..100>  --wav <out.wav>  (writes a file instead of speaking)
```

```bat
call nkcmd tts --voice Irina "?????? ?????????"
call nkcmd tts --wav done.wav Build finished
```

The language id is the hexadecimal Windows language code of the voice (409 = English US, 419 = Russian). `--wav` writes 22 kHz 16-bit mono. Without SAPI or without voices the errorlevel is -5. The tests only write WAV files: nothing is spoken aloud.

From another batch file, call it with `call nkcmd tts ...`. `for /f` reads the output but loses the errorlevel; read the errorlevel from a direct `call`. An errorlevel below zero is an error of nkcmd or of the call: -1 bad arguments, -5 not supported by this Windows.

## Build and test

```bat
build.cmd                 :: dist\tts.nkpkg from every src\tts.<host>.bat; version from the table above
tests\test-tts.cmd      :: errorlevel = failed checks
```

Both use `nkcmd.cmd` from the `NKCMD` variable or from the nkcmd repository next to this one.

## Release

`.github/workflows/release.yml` tests and builds on every push to `main`. When the version in the table above has no release yet, it creates `v<version>` with `tts.nkpkg` and `SHA256SUMS` and tells the nkcmd index (optional secret `NKCMD_DISPATCH_TOKEN`; without it the index finds the release within 15 minutes). The repository carries the topic `nkcmd-package`.

## License

MIT, see [LICENSE](LICENSE).
