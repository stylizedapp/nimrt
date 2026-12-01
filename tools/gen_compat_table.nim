## tools/gen_compat_table.nim — Generate or verify README HTML/CSS table from docs/html_css_manifest.json
##
## Usage:
##   nim c -r tools/gen_compat_table.nim --write
##   nim c -r tools/gen_compat_table.nim --check

import std/[os, json, strutils]
import ../src/nimui/html/manifest

const
  ManifestPath = "docs/html_css_manifest.json"
  ReadmePath = "README.md"
  BeginMarker = "<!-- BEGIN:HTML_CSS_COMPAT_TABLE -->"
  EndMarker = "<!-- END:HTML_CSS_COMPAT_TABLE -->"

proc toStrSeq(arr: JsonNode): seq[string] =
  result = @[]
  if arr.kind == JArray:
    for item in arr:
      result.add(item.getStr())

proc generateTableFromJson(manifestRaw: string): string =
  let root = parseJson(manifestRaw)
  let tags = root["tags"]
  let attrs = root["attributes"]
  let sels = root["selectors"]
  let props = root["properties"]
  let events = root["events"]
  let limits = root["limits"]
  formatHtmlCssCompatTable(
    toStrSeq(tags["supported"]), toStrSeq(tags["parsedOnly"]), toStrSeq(tags["unsupported"]),
    toStrSeq(attrs["supported"]), toStrSeq(attrs["parsedOnly"]), toStrSeq(attrs["unsupported"]),
    toStrSeq(sels["supported"]), toStrSeq(sels["parsedOnly"]), toStrSeq(sels["unsupported"]),
    toStrSeq(props["supported"]), toStrSeq(props["parsedOnly"]), toStrSeq(props["unsupported"]),
    toStrSeq(events["supported"]), toStrSeq(events["unsupported"]),
    engineVersion = root["version"].getStr(),
    zeroJsDefault = limits["zeroJsDefault"].getBool(),
    noExternalNetwork = limits["noExternalNetwork"].getBool(),
    maxInstancesPerFrame = limits["maxInstancesPerFrame"].getInt()
  )

proc main() =
  var mode = "--check"
  for arg in commandLineParams():
    if arg in ["--write", "--check"]:
      mode = arg
    else:
      stderr.writeLine("Unknown argument: " & arg)
      quit(2)

  if not fileExists(ManifestPath):
    stderr.writeLine("Missing manifest: " & ManifestPath)
    quit(1)
  if not fileExists(ReadmePath):
    stderr.writeLine("Missing README: " & ReadmePath)
    quit(1)

  let manifestRaw = readFile(ManifestPath)
  let expectedTable = generateTableFromJson(manifestRaw).replace("\r\n", "\n").strip()

  let readmeRaw = readFile(ReadmePath)
  let normReadme = readmeRaw.replace("\r\n", "\n")
  let bIdx = normReadme.find(BeginMarker)
  let eIdx = normReadme.find(EndMarker)
  if bIdx < 0 or eIdx < 0 or eIdx <= bIdx:
    stderr.writeLine("README.md is missing valid markers: " & BeginMarker & " .. " & EndMarker)
    quit(1)

  let innerStart = bIdx + BeginMarker.len
  let currentInner = normReadme[innerStart ..< eIdx].strip()

  if mode == "--check":
    if currentInner != expectedTable:
      stderr.writeLine("[FAIL] README.md HTML/CSS compatibility table is out of sync with " & ManifestPath)
      stderr.writeLine("Run: nim c -r tools/gen_compat_table.nim --write")
      quit(1)
    echo "[OK] README.md HTML/CSS compatibility table matches " & ManifestPath
  else:
    let lineSep = if "\r\n" in readmeRaw: "\r\n" else: "\n"
    let bRaw = readmeRaw.find(BeginMarker) + BeginMarker.len
    let eRaw = readmeRaw.find(EndMarker)
    let updated = readmeRaw[0 ..< bRaw] & lineSep & expectedTable.replace("\n", lineSep) & lineSep & readmeRaw[eRaw .. ^1]
    writeFile(ReadmePath, updated)
    echo "[OK] Updated README.md HTML/CSS compatibility table from " & ManifestPath

main()
