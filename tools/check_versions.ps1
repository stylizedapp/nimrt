$ErrorActionPreference = "Stop"
$errors = @()

function Get-Match($path, $pattern, $label) {
  $raw = Get-Content $path -Raw
  if ($raw -match $pattern) {
    return $Matches[1]
  }
  $script:errors += "Missing version pattern in $path ($label)"
  return $null
}

$nimbleVer = Get-Match "nim_ecosystem.nimble" '(?m)^version\s*=\s*"(\d+\.\d+\.\d+)"' "nimble"
$citationVer = Get-Match "CITATION.cff" '(?m)^version:\s*"(\d+\.\d+\.\d+)"' "CITATION.cff"
$dockerVer = Get-Match "Dockerfile" 'org\.opencontainers\.image\.version="(\d+\.\d+\.\d+)"' "Dockerfile"
$readmeBadgeVer = Get-Match "README.md" 'img\.shields\.io/badge/Release-v(\d+\.\d+\.\d+)-' "README Release badge"
$changelogVer = Get-Match "CHANGELOG.md" '(?m)^## \[(\d+\.\d+\.\d+)\]' "CHANGELOG top heading"
$nimSafeVer = Get-Match "compiler/safety_config.nim" 'NimSafeVersion\*\s*=\s*"(\d+\.\d+\.\d+)"' "NimSafeVersion"
$releaseYmlVer = Get-Match ".github/workflows/release.yml" "default:\s*'v(\d+\.\d+\.\d+)-manual'" "release.yml default tag"

$ecoVersions = @{
  "nim_ecosystem.nimble" = $nimbleVer
  "CITATION.cff" = $citationVer
  "Dockerfile" = $dockerVer
  "README.md badge" = $readmeBadgeVer
  "CHANGELOG.md" = $changelogVer
  "compiler/safety_config.nim" = $nimSafeVer
  ".github/workflows/release.yml" = $releaseYmlVer
}

foreach ($k in $ecoVersions.Keys) {
  if ($ecoVersions[$k] -ne $nimbleVer) {
    $errors += "Ecosystem version mismatch: $k has '$($ecoVersions[$k])', expected '$nimbleVer' (from nim_ecosystem.nimble)"
  }
}

# SDK API version check
$sdkMaj = Get-Match "src/nimui/sdk/contract.nim" 'SDK_API_VERSION\*\s*=\s*SemVer\(major:\s*(\d+)''u16' "SDK major"
$sdkMin = Get-Match "src/nimui/sdk/contract.nim" 'SDK_API_VERSION\*[^\)]*minor:\s*(\d+)''u16' "SDK minor"
$sdkPat = Get-Match "src/nimui/sdk/contract.nim" 'SDK_API_VERSION\*[^\)]*patch:\s*(\d+)''u16' "SDK patch"
$sdkVer = "$sdkMaj.$sdkMin.$sdkPat"
$sdkDocVer = Get-Match "docs/COMPONENT_SDK.md" 'SDK_API_VERSION\s*=\s*(\d+\.\d+\.\d+)' "docs/COMPONENT_SDK.md"
$verDocSdk = Get-Match "docs/VERSIONING.md" '\*\*Component SDK API\*\*\s*\|\s*`(\d+\.\d+\.\d+)`' "docs/VERSIONING.md SDK"
$verDocEco = Get-Match "docs/VERSIONING.md" '\*\*NimRT Ecosystem & Release\*\*\s*\|\s*`(\d+\.\d+\.\d+)`' "docs/VERSIONING.md Ecosystem"

if ($sdkVer -ne $sdkDocVer) { $errors += "SDK version mismatch: contract.nim=$sdkVer vs docs/COMPONENT_SDK.md=$sdkDocVer" }
if ($sdkVer -ne $verDocSdk) { $errors += "SDK version mismatch: contract.nim=$sdkVer vs docs/VERSIONING.md=$verDocSdk" }
if ($nimbleVer -ne $verDocEco) { $errors += "Ecosystem version mismatch: nim_ecosystem.nimble=$nimbleVer vs docs/VERSIONING.md=$verDocEco" }

# HTML/CSS manifest version check
$manifestNimVer = Get-Match "src/nimui/html/manifest.nim" 'ManifestEngineVersion\*\s*=\s*"(\d+\.\d+\.\d+)"' "ManifestEngineVersion"
$manifestJson = Get-Content "docs/html_css_manifest.json" -Raw | ConvertFrom-Json
if ($manifestNimVer -ne $manifestJson.version) {
  $errors += "Manifest version mismatch: manifest.nim=$manifestNimVer vs docs/html_css_manifest.json=$($manifestJson.version)"
}

if ($errors.Count -gt 0) {
  Write-Host "VERSION CHECK FAIL:"
  $errors | ForEach-Object { Write-Host "  $_" }
  exit 1
}

Write-Host "VERSION CHECK OK (Ecosystem=$nimbleVer, nim_safe=$nimSafeVer, SDK=$sdkVer, Manifest=$manifestNimVer)"
