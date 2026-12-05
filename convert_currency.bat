@echo off
chcp 65001 >nul
powershell -Command "& {Get-ChildItem 'd:\Power Play\lib' -Filter *.dart -Recurse | ForEach-Object {$content = Get-Content $_.FullName -Raw; $newContent = $content -replace '\u20B9', 'Rs '; if ($content -ne $newContent) {Set-Content -Path $_.FullName -Value $newContent -NoNewline; Write-Host \"Updated: $($_.Name)\"}}}"
echo.
echo Currency conversion complete!
pause
