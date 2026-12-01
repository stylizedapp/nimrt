## tests/test_app_paths.nim — Portable vs Installed Mode & Crash Log Verification

import std/[os, strutils]
import corex

proc main() =
  echo "================================================================="
  echo ">>> STARTING COREX APP_PATHS (PORTABLE / INSTALLED) TESTS <<<"
  echo "================================================================="

  let tempRoot = getTempDir() / ("nimrt_app_paths_test_" & $getCurrentProcessId())
  if dirExists(tempRoot):
    removeDir(tempRoot)
  createDir(tempRoot)
  defer:
    if dirExists(tempRoot):
      removeDir(tempRoot)

  let fakeLocalAppData = tempRoot / "local_appdata"
  createDir(fakeLocalAppData)

  testWithLeakCheck("1. Portable mode via writable exeDir"):
    let writableExeDir = tempRoot / "portable_writable"
    createDir(writableExeDir)
    let p = resolveAppPaths("html_desktop", exeDir = writableExeDir, localAppDataOverride = fakeLocalAppData)
    doAssert p.mode == amPortable
    doAssert p.dataDir == writableExeDir
    doAssert p.configDir == writableExeDir / "config"
    doAssert p.cacheDir == writableExeDir / "cache"
    doAssert p.crashDir == writableExeDir / "crashes"

    let logRes = writeCrashLog(
      "html_desktop",
      "Crash in C:\\Users\\alice\\project\\app.nim",
      "Stack trace at /home/bob/src/main.nim",
      exeDir = writableExeDir,
      localAppDataOverride = fakeLocalAppData
    )
    doAssert logRes.isOk, "Expected crash log write in portable mode to succeed"
    let logPath = logRes.unwrap()
    doAssert fileExists(logPath)
    doAssert logPath.startsWith(writableExeDir / "crashes")
    let raw = readFile(logPath)
    doAssert "alice" notin raw and "bob" notin raw
    doAssert "<redacted>" in raw
    echo "  [PASS] 1. Portable writable exeDir + crash log + PII scrubbing verified."

  testWithLeakCheck("2. Portable mode via explicit portable.flag"):
    let flaggedExeDir = tempRoot / "portable_flagged"
    createDir(flaggedExeDir)
    writeFile(flaggedExeDir / "portable.flag", "")
    let p = resolveAppPaths("wiztree", exeDir = flaggedExeDir, localAppDataOverride = fakeLocalAppData)
    doAssert p.mode == amPortable
    doAssert p.dataDir == flaggedExeDir
    doAssert p.crashDir == flaggedExeDir / "crashes"
    echo "  [PASS] 2. Portable mode via portable.flag verified."

  testWithLeakCheck("3. Installed fallback mode to %LOCALAPPDATA%\\NimRT\\<appId>"):
    # Non-existent / non-writable exeDir forces fallback to installed app-data dir
    let nonWritableDir = tempRoot / "non_writable_program_files_dir"
    doAssert not isDirWritable(nonWritableDir)
    let p = resolveAppPaths("my_app", exeDir = nonWritableDir, localAppDataOverride = fakeLocalAppData)
    let expectedRoot = fakeLocalAppData / "NimRT" / "my_app"
    doAssert p.mode == amInstalled
    doAssert p.dataDir == expectedRoot
    doAssert p.configDir == expectedRoot / "config"
    doAssert p.cacheDir == expectedRoot / "cache"
    doAssert p.crashDir == expectedRoot / "crashes"

    let logRes = writeCrashLog(
      "my_app",
      "VK_ERROR_DEVICE_LOST",
      "User file: C:\\Users\\charlie\\Desktop\\test.html",
      exeDir = nonWritableDir,
      localAppDataOverride = fakeLocalAppData
    )
    doAssert logRes.isOk, "Expected crash log write in installed mode to succeed"
    let logPath = logRes.unwrap()
    doAssert fileExists(logPath)
    doAssert logPath.startsWith(expectedRoot / "crashes")
    let raw = readFile(logPath)
    doAssert "mode=amInstalled" in raw
    doAssert "charlie" notin raw and "<redacted>" in raw
    echo "  [PASS] 3. Installed fallback mode + crash log + PII scrubbing verified."

  echo "================================================================="
  echo ">>> [SUCCESS] ALL APP_PATHS TESTS PASSED WITH 0 LEAKS! <<<"
  echo "================================================================="

when isMainModule:
  main()
