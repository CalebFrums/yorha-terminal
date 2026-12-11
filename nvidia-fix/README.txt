YoRHa Terminal -- NVIDIA overlay fix for Wallpaper Engine web wallpapers
=======================================================================

WHAT IT FIXES
While a Wallpaper Engine web wallpaper is running (this one or any other), the NVIDIA app's overlay can think
the wallpaper is a game:
  - "Press Alt+Z to open the NVIDIA overlay" pops up on the desktop, and
  - Game Filters (Alt+F3) turn grey in your real games and say "Run a supported game".

WHY
NVIDIA's driver has a built-in profile called "Wallpaper Engine" that lists webwallpaper64.exe, the program
Wallpaper Engine runs every web wallpaper in. NVIDIA treats programs in a profile as games. It blocks Wallpaper
Engine's main programs (wallpaper32.exe and wallpaper64.exe, which run scene and video wallpapers) but not
webwallpaper64.exe. This is NVIDIA's bug, not the wallpaper's.

HOW TO USE
1. Double-click Fix-NVIDIA-Overlay.cmd.
   If Windows asks whether to run a file from the internet, choose Run.
2. Restart Wallpaper Engine (or your PC).
To undo it, double-click Undo-NVIDIA-Overlay-Fix.cmd and restart Wallpaper Engine.
After a clean driver reinstall the problem can come back; just run the fix again.

WHAT IT CHANGES
Only one thing: it removes webwallpaper64.exe from NVIDIA's "Wallpaper Engine" driver profile, using NVIDIA's
own driver settings API (the same thing NVIDIA Profile Inspector does when you remove an application from a
profile). Web wallpapers then use your global NVIDIA settings like any normal program. It needs no admin
rights, installs nothing and sends nothing anywhere. Read NvidiaOverlayFix.ps1 to see exactly what it does.

PREFER A TOOL YOU KNOW?
NVIDIA Profile Inspector (github.com/Orbmu2k/nvidiaProfileInspector) does the same: open the profile
"Wallpaper Engine" and remove webwallpaper64.exe from its applications.

Part of https://github.com/CalebFrums/yorha-terminal (MIT license).
