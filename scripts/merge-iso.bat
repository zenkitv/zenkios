@echo off
setlocal
title Ghep & Kiem Tra SHA256 ISO ZenkiOS 2026.3
echo ====================================================================
echo   Dang ghep theo thu tu va kiem tra toan ven SHA256 cho zenkios-2026.3-x86_64.iso
echo ====================================================================
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference = 'Stop'; ^
   $out = 'zenkios-2026.3-x86_64.iso'; ^
   $parts = Get-ChildItem -Filter 'zenkios-2026.3-x86_64.iso.part.*' | Sort-Object Name; ^
   if ($parts.Count -eq 0) { Write-Host '[LOI] Khong tim thay file .iso.part.*' -ForegroundColor Red; exit 1 }; ^
   $fs = [System.IO.File]::Create($out); ^
   try { foreach ($p in $parts) { Write-Host ('  + Dang ghep: ' + $p.Name); $in = [System.IO.File]::OpenRead($p.FullName); try { $in.CopyTo($fs) } finally { $in.Dispose() } } } finally { $fs.Dispose() }; ^
   $actual = (Get-FileHash $out -Algorithm SHA256).Hash.ToLower(); ^
   if (Test-Path 'SHA256SUMS.txt') { ^
     $expected = ((Get-Content 'SHA256SUMS.txt' | Select-Object -First 1) -split '\s+')[0].Trim().ToLower(); ^
     if ($actual -eq $expected) { Write-Host ('[THANH CONG] SHA256 khop 100%: ' + $actual) -ForegroundColor Green } ^
     else { Write-Host ('[CANH BAO] SHA256 KHONG KHOP! Tai lai file bi hong.') -ForegroundColor Red; exit 2 } ^
   } else { Write-Host ('SHA256: ' + $actual) -ForegroundColor Yellow }"
echo.
echo Hay dung Ventoy hoac Rufus de chep file .iso ra USB cai dat may chinh!
pause
