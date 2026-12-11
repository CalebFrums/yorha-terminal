@echo off
rem YoRHa Terminal -- undoes the NVIDIA overlay fix: puts webwallpaper64.exe back into NVIDIA's "Wallpaper Engine" profile.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0NvidiaOverlayFix.ps1" -Restore
echo.
pause
