YoRHa Helper -- optional companion for the YoRHa Terminal wallpaper
====================================================================

What it does
  Wallpaper Engine lets a wallpaper see what is playing but not control it, it sends
  wallpapers no key presses, and a wallpaper cannot start programs. This helper fills
  those gaps on your own PC:
  - INTEL music buttons: previous, play/pause and next press the Windows media keys, so
    Spotify, browsers and most players respond.
  - TYPE ON PC KEYBOARD in the calendar and schedule editors: a small text box where you
    type with your real keyboard (Chinese, Japanese and Korean input methods work too).
  - APPS (program shortcuts): click a shortcut on the wallpaper to open a program, a game
    shortcut or a file. ADD SHORTCUT opens the helper's own Windows file window, where you
    choose it; the helper keeps the list. The wallpaper can only ask it to open an entry
    from that list, never name a file or a command itself.
    Version 8 adds more kinds of shortcut:
    - Websites: ADD WEBSITE opens the helper's own box, where you type the address (for
      example youtube.com) and, if you like, a name for it (empty: the site's name, such as
      youtube.com). It opens in your default browser, and the helper fetches that site's
      icon once.
    - Scripts: .cmd, .bat and .ps1 files run (a .ps1 added now no longer opens in Notepad;
      one added with an older version keeps opening as before). EDIT > NO WINDOW runs one
      without a console window, after you confirm it in a helper box that names the file.
    - Your own icon for any shortcut: EDIT > CHANGE ICON opens the helper's file window for
      a picture (PNG, JPEG, GIF, BMP), an .ico, or a program whose icon you want.
      AUTO ICON goes back to the automatic one.
  - PC stats (version 6, idea and first version by SmolinskiP): INTEL > HARDWARE, the strip
    under every place screen and the hub box show processor, memory, graphics, disks,
    network, temperature and uptime. They are read from Windows performance counters (and
    nvidia-smi on NVIDIA cards) only while the wallpaper shows them. Graphics temperature
    works on AMD, Intel and NVIDIA cards whose driver reports it (the same reading Task
    Manager shows); power in watts needs nvidia-smi, so it shows on NVIDIA cards only.

Setup
  1. Keep these files in a folder you will not delete, such as Documents\YoRHaHelper.
  2. Double-click Install-YoRHaHelper.cmd. If Windows asks, choose Run
     (or More info, then Run anyway). It starts now and with every Windows sign-in.
  3. In the wallpaper, open SYSTEM > YORHA HELPER and press SWITCH ON.
  4. Press PAIR. The wallpaper shows a six-digit code and the helper opens a box:
     click the box, then type the code there. The status changes to ONLINE.

  Start-YoRHaHelper.cmd     runs it once, without starting it with Windows
  Uninstall-YoRHaHelper.cmd stops it, removes it from Windows startup and deletes the
                            pairing and the shortcut list; then you can delete this folder

Updating from an older copy
  Replace the files in your folder with the new ones and double-click
  Install-YoRHaHelper.cmd again: it stops the old helper and starts the new one.
  Version 3 (November 2026) needs the wallpaper to be paired once (step 4).
  Version 4 adds APPS (program shortcuts); the pairing from version 3 stays valid.
  Version 5 opens each of its windows on a thread of its own: while the pairing box, the
  text box or the file window is open, the music buttons and shortcuts keep working, and a
  window closes by itself when the wallpaper reloads. Pairings from version 3 and 4 stay valid.
  Version 6 adds PC stats (INTEL > HARDWARE), and starts hidden at Windows sign-in: no
  window stays open, also with Windows Terminal as the default terminal (run
  Install-YoRHaHelper.cmd again to update the Startup shortcut). Pairings from version 3 to 5
  stay valid.
  Version 7 shows graphics temperature on AMD and Intel cards too, not only NVIDIA, and
  counts the shared memory that integrated graphics use. Pairings and shortcuts stay valid.
  Version 8 adds websites, scripts and your own icons in APPS. Pairings and shortcuts stay
  valid. (Going back to an older version drops websites and scripts set to NO WINDOW from
  the list.)

Privacy
  - It listens on 127.0.0.1:47823, which only programs on this PC can reach.
  - It keeps no log. It connects to the internet only when you add a website or press
    AUTO ICON on one: it then asks that one site for its start page and icon, and nothing
    else. Without websites in APPS it never connects anywhere. A site on the internet
    cannot send it to this PC or your local network (by a redirect or an icon link).
  - It writes in %LOCALAPPDATA%\YoRHa Helper: keys.txt (the pairing key), shortcuts.txt (the
    name and location or address of each shortcut you added) and the icons folder (one small
    picture per website or custom icon). Uninstall-YoRHaHelper.cmd deletes them all.
  - It reads only what you type into its own text box, never keys typed anywhere else.
  - It opens only programs, scripts and files you chose in its own file window and websites
    you typed into its own box, and at most one a second (ten a minute).
  - Its text box and pairing box open on top but never take the keyboard by themselves:
    click one to type in it. So nothing can make a box pop up and catch keys you are typing
    in another program. (The file window is Windows' own and may come to the front, but it
    only ever gives back a file that exists.) Headings and buttons are always the helper's
    own words.
  - Wallpaper Engine keeps one shared storage for all web wallpapers, so another wallpaper you
    install could read the pairing key. It could then do only what YoRHa Terminal does:
    press media keys, open the text box, open or change shortcuts from your list, and read the
    PC stats. To cancel
    every key, run "YoRHaHelper.ps1 -Forget" (or Uninstall), then pair again.
  - It obeys only a wallpaper you paired with it. A website cannot pair, because it never
    sees the code, so websites cannot press keys, open the box, open programs or read the
    PC stats. A website
    can open the pairing box, but only one at a time, and after three tries that were not
    completed it stops opening it for 10 minutes. The helper keeps working meanwhile.
  - While the wallpaper's YORHA HELPER switch is off, the wallpaper never contacts it.

  YoRHaHelper.ps1 is a plain PowerShell script: open it in Notepad to read every line.

Source: https://github.com/CalebFrums/yorha-terminal (folder helper)
Fan-made, not affiliated with Square Enix.
