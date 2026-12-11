@echo off
rem YoRHa Terminal -- NVIDIA overlay fix: takes webwallpaper64.exe out of NVIDIA's "Wallpaper Engine" driver profile.
rem Undo-NVIDIA-Overlay-Fix.cmd puts it back. See README.txt.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0NvidiaOverlayFix.ps1" -Remove
echo.
pause
