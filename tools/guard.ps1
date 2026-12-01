param([string]$Base = "origin/main")
$ErrorActionPreference = "Stop"
$fail = @(); $allow = @()

# 1. Защищённые файлы
$guarded = '^(tools/guard\.ps1|tools/guard_baseline\.json|\.agent/|\.github/workflows/)'
git diff --name-only $Base | Where-Object { $_ -match $guarded } | ForEach-Object {
  if (-not $env:GUARD_ALLOW_SELF) { $fail += "Изменён защищённый файл: $_" } }

# 2. Удалённые тесты
git diff --diff-filter=D --name-only $Base -- tests | ForEach-Object { $fail += "Удалён тест: $_" }

# 3. Баланс assert'ов в tests/ (удалено не должно быть больше добавленного)
$rx = '\b(doAssert|check|expect|assert)\b|suite\s+"|\btest\s+"'
$rem = 0; $add = 0; $file = ""
foreach ($l in (git diff $Base -U0)) {
  if ($l -match '^\+\+\+ b/(.*)') { $file = $Matches[1]; continue }
  if ($file -like 'tests/*') {
    if ($l -match '^-(?!--)' -and $l -match $rx) { $rem++ }
    if ($l -match '^\+(?!\+\+)' -and $l -match $rx) { $add++ }
  }
}
if ($rem -gt $add) { $fail += "tests/: удалено assert/test-строк $rem, добавлено $add" }

# 4. Подозрительные добавления
$bad = @('when\s+false','\bskip\b','trustedUnsafe','checks:\s*off','--warning\[[^\]]*\]:off',
  '--hints:off','\|\|\s*true','continue-on-error','SilentlyContinue','except\s+\w*:\s*discard','-d:danger')
$file = ""
foreach ($l in (git diff $Base -U0)) {
  if ($l -match '^\+\+\+ b/(.*)') { $file = $Matches[1]; continue }
  if ($l -notmatch '^\+(?!\+\+)') { continue }
  if ($file -like 'docs/*' -or $file -like '*.md') { continue }
  if ($l -match 'guard-allow\((.+)\)') { $allow += "$file : $($Matches[1])"; continue }
  foreach ($p in $bad) { if ($l -match $p) { $fail += "$file : '$p' -> $($l.Trim())" } }
}

# 4b. Счётчик тестов в test_all не должен падать
$base_cnt = (git show "${Base}:nim_ecosystem.nimble" | Select-String 'exec "nim c').Count
$cur_cnt  = (Get-Content nim_ecosystem.nimble | Select-String 'exec "nim c').Count
if ($cur_cnt -lt $base_cnt) { $fail += "Число exec nim c в nimble упало: $base_cnt -> $cur_cnt" }

# 5. Каждый tests/test_*.nim должен быть в nimble или в tools/guard_baseline.json (allowlist с причиной)
$baselineJson = Get-Content tools/guard_baseline.json | ConvertFrom-Json
$allowList = $baselineJson.unreferencedTests
$nimble = Get-Content nim_ecosystem.nimble -Raw
Get-ChildItem tests -Filter test_*.nim | ForEach-Object {
  if ($nimble -notmatch [regex]::Escape($_.Name) -and ($allowList.PSObject.Properties.Name -notcontains $_.Name)) {
    $fail += "Тест не подключён к nimble: $($_.Name)" } }

# 6. Ратчет небезопасного кода (tools/count_unsafe.nim)
if (($baselineJson.PSObject.Properties.Name -contains 'unsafeCounts') -and (Test-Path tools/count_unsafe.nim)) {
  $prevEap = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  $cuOut = & nim c --verbosity:0 -r tools/count_unsafe.nim --check 2>&1
  $cuExit = $LASTEXITCODE
  $ErrorActionPreference = $prevEap
  if ($cuExit -ne 0) {
    $fail += "Рост счётчика небезопасного кода (count_unsafe.nim): $($cuOut -join ' | ')"
  }
}

if ($allow) { Write-Host "guard-allow (на ручной ревью):"; $allow | ForEach-Object { Write-Host "  $_" } }
if ($fail) { Write-Host "GUARD FAIL:"; $fail | ForEach-Object { Write-Host "  $_" }; exit 1 }
Write-Host "GUARD OK"
