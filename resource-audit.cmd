@echo off
setlocal

:: resource-audit.cmd [server-data folder]
:: Checks a FiveM server's resources before you start it:
::   - resources with no fxmanifest.lua / __resource.lua
::   - the same resource name in two places (only one will load)
::   - "ensure" lines in server.cfg that point at missing resources
::   - resources on disk that server.cfg never ensures
::   - deprecated __resource.lua manifests
::   - dependencies listed in fxmanifest that don't exist
::   - streamed assets over 16 MB (cause texture loss / long loads)

set "DATA=%~1"
if "%DATA%"=="" set "DATA=%CD%"
if not exist "%DATA%\resources\" (
    echo no resources folder in "%DATA%"
    echo usage: %~n0 [server-data folder]
    exit /b 1
)
set "DATA=%DATA%"

powershell -NoProfile -Command ^
  "$root = $env:DATA; $res = Join-Path $root 'resources'; $cfg = Join-Path $root 'server.cfg'; $issues = 0;" ^
  "function Warn($t, $m) { $script:issues++; Write-Host ('  [{0}] {1}' -f $t, $m) -ForegroundColor Yellow }" ^
  "$mans = Get-ChildItem -LiteralPath $res -Recurse -File -Include 'fxmanifest.lua','__resource.lua' -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\node_modules\\' };" ^
  "$all = @{}; foreach ($m in $mans) { $n = $m.Directory.Name; if (-not $all[$n]) { $all[$n] = @() }; $all[$n] += $m.Directory.FullName; if ($m.Name -eq '__resource.lua') { Warn 'old' ($n + ' uses __resource.lua - switch to fxmanifest.lua') } }" ^
  "foreach ($k in $all.Keys) { if ($all[$k].Count -gt 1) { Warn 'dupe' ($k + ' exists ' + $all[$k].Count + 'x: ' + ($all[$k] -join ' | ')) } }" ^
  "Get-ChildItem -LiteralPath $res -Recurse -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '^\[.*\]$' -and $_.Parent.Name -match '^\[.*\]$|^resources$' } | ForEach-Object { if (-not (Test-Path -LiteralPath (Join-Path $_.FullName 'fxmanifest.lua')) -and -not (Test-Path -LiteralPath (Join-Path $_.FullName '__resource.lua'))) { Warn 'nomanifest' ($_.FullName.Substring($res.Length + 1)) } };" ^
  "if (Test-Path -LiteralPath $cfg) { $ens = Select-String -LiteralPath $cfg -Pattern '^\s*(ensure|start)\s+(\S+)' | ForEach-Object { $_.Matches[0].Groups[2].Value };" ^
  "  $ensured = @{}; foreach ($e in $ens) { if ($e -match '^\[.*\]$') { $ensured[$e] = 1; continue }; $ensured[$e] = 1; if (-not $all[$e]) { Warn 'missing' ('server.cfg ensures ' + $e + ' but it is not in resources') } }" ^
  "  $cats = $ens | Where-Object { $_ -match '^\[.*\]$' };" ^
  "  foreach ($k in $all.Keys) { if (-not $ensured[$k]) { $inCat = $false; foreach ($c in $cats) { if ($all[$k] | Where-Object { $_ -like ('*\' + $c + '\*') }) { $inCat = $true } }; if (-not $inCat) { Write-Host ('  [unused] ' + $k + ' is never ensured') -ForegroundColor DarkGray } } } }" ^
  "else { Write-Host '  (no server.cfg found - skipping ensure checks)' };" ^
  "foreach ($m in $mans) { $txt = Get-Content -LiteralPath $m.FullName -Raw; $deps = [regex]::Matches($txt, '(?s)dependenc(?:y|ies)\s*\{?(.*?)(\}|\n\n)') | ForEach-Object { [regex]::Matches($_.Groups[1].Value, '[''\x22]([^''\x22/]+)[''\x22]') | ForEach-Object { $_.Groups[1].Value } };" ^
  "  foreach ($d in $deps) { if ($d -notmatch '^/' -and -not $all[$d]) { Warn 'dep' ($m.Directory.Name + ' needs ' + $d + ' (not found)') } } }" ^
  "Get-ChildItem -LiteralPath $res -Recurse -File -Include '*.ytd','*.yft','*.ydr','*.ybn' -ErrorAction SilentlyContinue | Where-Object Length -gt 16MB | ForEach-Object { Warn 'big' ('{0} is {1:N1} MB' -f $_.FullName.Substring($res.Length + 1), ($_.Length/1MB)) };" ^
  "''; '  {0} resources scanned, {1} issues' -f $all.Count, $issues; if ($issues) { exit 1 }"
exit /b %errorlevel%
