## corex/app_paths — Portable vs Installed Application Path Resolution & Crash Logging
##
## Follows docs/DISTRIBUTION.md:
## - Portable mode: when `portable.flag` exists next to the executable OR the executable
##   directory is writable -> config/cache/crashes live next to the executable.
## - Installed mode: otherwise -> `%LOCALAPPDATA%\NimRT\<appId>\` on Windows
##   (or `$XDG_DATA_HOME/NimRT/<appId>` / `$HOME/.local/share/NimRT/<appId>` on POSIX).
## - Privacy-first crash logging: writes scrubbed crash logs into `crashDir` locally.

import std/[os, strutils, times]
import ./result

type
  AppMode* = enum
    amPortable
    amInstalled

  AppPaths* = object
    mode*: AppMode
    dataDir*: string
    configDir*: string
    cacheDir*: string
    crashDir*: string

proc sanitizeAppId*(appId: string): string {.raises: [].} =
  if appId.len == 0:
    return "NimRTApp"
  result = newStringOfCap(appId.len)
  for c in appId:
    if c in {'a'..'z', 'A'..'Z', '0'..'9', '-', '_', '.'}:
      result.add(c)
    else:
      result.add('_')
  if result.len == 0 or result == "." or result == "..":
    result = "NimRTApp"

proc isDirWritable*(dir: string): bool {.raises: [].} =
  if dir.len == 0:
    return false
  try:
    if not dirExists(dir):
      return false
    let probePath = dir / (".nimrt_write_probe_" & $getCurrentProcessId())
    var f: File
    if not open(f, probePath, fmWrite):
      return false
    close(f)
    discard tryRemoveFile(probePath)
    true
  except CatchableError:
    false

proc defaultLocalAppDataDir(): string {.raises: [].} =
  try:
    when defined(windows):
      let lad = getEnv("LOCALAPPDATA")
      if lad.len > 0:
        return lad
      let ad = getEnv("APPDATA")
      if ad.len > 0:
        return ad
      return getHomeDir() / "AppData" / "Local"
    else:
      let xdg = getEnv("XDG_DATA_HOME")
      if xdg.len > 0:
        return xdg
      let home = getHomeDir()
      if home.len > 0:
        return home / ".local" / "share"
      return getTempDir()
  except CatchableError:
    getTempDir()

proc safeGetExeDir(): string {.raises: [].} =
  try:
    splitFile(getAppFilename()).dir
  except CatchableError:
    ""

proc resolveAppPaths*(
  appId: string,
  exeDir: string = "",
  localAppDataOverride: string = ""
): AppPaths {.raises: [].} =
  let effExeDir = if exeDir.len > 0: exeDir else: safeGetExeDir()
  let safeId = sanitizeAppId(appId)

  var usePortable = false
  if effExeDir.len > 0:
    try:
      if fileExists(effExeDir / "portable.flag") or isDirWritable(effExeDir):
        usePortable = true
    except CatchableError:
      usePortable = false

  let rootDir = if usePortable:
    effExeDir
  else:
    let baseDir = if localAppDataOverride.len > 0: localAppDataOverride else: defaultLocalAppDataDir()
    baseDir / "NimRT" / safeId

  AppPaths(
    mode: if usePortable: amPortable else: amInstalled,
    dataDir: rootDir,
    configDir: rootDir / "config",
    cacheDir: rootDir / "cache",
    crashDir: rootDir / "crashes"
  )

proc scrubPrefixUserSegment(input, prefix: string, sep: char): string {.raises: [].} =
  let lowInput = input.toLowerAscii()
  let lowPrefix = prefix.toLowerAscii()
  var pos = 0
  var outStr = newStringOfCap(input.len)
  while pos < input.len:
    let found = lowInput.find(lowPrefix, start = pos)
    if found < 0:
      outStr.add(input[pos .. ^1])
      break
    outStr.add(input[pos ..< found])
    outStr.add(input[found ..< found + prefix.len])
    var uEnd = found + prefix.len
    while uEnd < input.len and input[uEnd] notin {'\\', '/', ' ', '\t', '\r', '\n', '"', '\''}:
      inc uEnd
    if uEnd > found + prefix.len:
      outStr.add("<redacted>")
    pos = uEnd
    if pos < input.len and input[pos] == sep:
      outStr.add(sep)
      inc pos
  outStr

proc scrubPiiPaths*(text: string): string {.raises: [].} =
  ## Strips local OS username path segments before storing or displaying crash diagnostics.
  result = text
  # Scrub drive-letter Windows user profiles (e.g., C:\Users\alice\...)
  var i = 0
  var pass1 = newStringOfCap(result.len)
  let low = result.toLowerAscii()
  while i < result.len:
    if i + 9 <= result.len and result[i].isAlphaAscii() and result[i + 1] == ':' and
       low[i + 2 ..< i + 9] == "\\users\\":
      pass1.add(result[i ..< i + 9])
      var uEnd = i + 9
      while uEnd < result.len and result[uEnd] notin {'\\', '/', ' ', '\t', '\r', '\n', '"', '\''}:
        inc uEnd
      if uEnd > i + 9:
        pass1.add("<redacted>")
      i = uEnd
    else:
      pass1.add(result[i])
      inc i
  result = scrubPrefixUserSegment(pass1, "/home/", '/')
  result = scrubPrefixUserSegment(result, "/Users/", '/')

proc writeCrashLog*(
  appId: string,
  title: string,
  details: string,
  exeDir: string = "",
  localAppDataOverride: string = ""
): Result[string, string] {.raises: [].} =
  let paths = resolveAppPaths(appId, exeDir = exeDir, localAppDataOverride = localAppDataOverride)
  try:
    createDir(paths.crashDir)
    let stamp = epochTime()
    let ms = int64(stamp * 1000.0)
    let fileName = "crash_" & $ms & "_" & $getCurrentProcessId() & ".log"
    let logPath = paths.crashDir / fileName
    let safeTitle = scrubPiiPaths(title)
    let safeDetails = scrubPiiPaths(details)
    let content = "NimRT Crash Report\n" &
                  "appId=" & sanitizeAppId(appId) & "\n" &
                  "mode=" & $paths.mode & "\n" &
                  "title=" & safeTitle & "\n" &
                  "---\n" &
                  safeDetails & "\n"
    writeFile(logPath, content)
    ok[string, string](logPath)
  except CatchableError as e:
    err[string, string]("Failed to write crash log: " & e.msg)
