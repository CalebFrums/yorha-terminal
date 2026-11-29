@echo off
rem YoRHa Helper -- starts the helper hidden in the background (music buttons, keyboard typing, program
rem shortcuts and PC stats for the YoRHa Terminal wallpaper). To start it with Windows instead, run
rem Install-YoRHaHelper.cmd.
start "" /min powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0YoRHaHelper.ps1" -Startup
