# scripts/dev/status.ps1 - Piko dev status snapshot
param([switch]$SkipTests)
$ErrorActionPreference = 'Continue'
Set-Location 'C:\Users\fou40\Documents\GitHub\Piko'

$a = flutter analyze 2>&1 | Out-String
if ($a -match 'No issues found') { $analyze = 'analyze: CLEAN' } else { $analyze = 'analyze: ISSUES' }

if ($SkipTests) {
    $test = 'tests: skipped'
} else {
    $t = flutter test --reporter=compact 2>&1 | Select-Object -Last 1
    if ($t -match 'All tests passed') {
        $parts = $t -split '\+'
        $num = $parts[1].Split(':')[0].Trim()
        $test = 'tests: PASS +' + $num
    } else {
        $test = 'tests: FAIL'
    }
}

$stickers = @(Get-ChildItem 'assets/images/stickers/svg' -File -ErrorAction SilentlyContinue).Count
$ui = @(Get-ChildItem 'assets/images/ui/svg' -File -ErrorAction SilentlyContinue).Count
try { $q = (Get-Content 'assets/json/questions_pool.json' -Raw -Encoding UTF8 | ConvertFrom-Json).quizzes.Count } catch { $q = 'PARSE_FAIL' }
$dart = @(Get-ChildItem 'lib' -Recurse -File -Filter '*.dart').Count

$out = $analyze + ' | ' + $test + ' | stickers=' + $stickers + '/40 ui=' + $ui + '/15 quiz=' + $q + ' dartFiles=' + $dart
Write-Output $out