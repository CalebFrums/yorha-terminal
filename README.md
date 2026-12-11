# YoRHa Terminal

A fan-made NieR:Automata style desktop terminal for [Wallpaper Engine](https://store.steampowered.com/app/431960/Wallpaper_Engine/). It is plain HTML, CSS and canvas, with no game assets.

![YoRHa Terminal preview](preview.gif)

**[Try the live demo](https://calebfrums.github.io/yorha-terminal/)** · **[Subscribe on the Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3830732662)** · **[Download YoRHaHelper.zip](https://github.com/CalebFrums/yorha-terminal/raw/main/YoRHaHelper.zip)** (optional, [what it is](#yorha-helper-optional))

> Not affiliated with Square Enix. NieR:Automata and its characters belong to their owners.

## The hub and its places

The desktop is the hub. Hover a menu entry to preview it and click to go there. HUB brings you back, and the terminal also returns on its own when idle.

| Place | What's there |
| --- | --- |
| **MAP** | Drag the globe and click locations to survey them |
| **QUESTS** | Time progress, your own daily orders checklist, a calendar with alerts, a weekly schedule, a focus timer, and optional wellness reminders |
| **INTEL** | Now playing with music buttons, HARDWARE (live PC stats, needs [YoRHa Helper](#yorha-helper-optional)), an audio log and the Pod archive |
| **ARCHIVE** | A character grid. Click a record to put it on the desktop, set it as your unit, or give it your own affiliation (the pencil next to AFFILIATION) |
| **UNIT** | Look after your character, Tamagotchi style. Bond unlocks accessories; outfits switch freely |
| **HACKING** | BREACH, a 3D intrusion drill built on three.js. Also INTERCEPT, LOGIC LOCK and your records |
| **GARDEN** | Plant Lunar Tears and stir the wind with the cursor |
| **APPS** | Shortcuts to your programs, game shortcuts and files: click one to open it (needs [YoRHa Helper](#yorha-helper-optional)) |
| **SYSTEM** | Diagnostics, quick settings you can change from the desktop, SOUND, MENU ENTRIES (hide places you do not use), YoRHa Helper setup and REBOOT |

## Features

- A boot screen: on start the terminal types out a YoRHa system check, then shows YoRHa // UNIT ONLINE and slides away to the hub. It plays on every start, on the first start of the day, or never; its length (2 to 15 s) and its lines are yours to set (`{unit}`, `{time}`, `{days}`, `{records}` and `{audio}` show live values). Click to skip; SYSTEM > REBOOT plays it again
- Sounds for the menus, the Pod windows, UNIT, the boot screen and the three hacking drills (39 in all). SYSTEM > SOUND switches them on or off, picks the set, sets the volume and plays each one. The Workshop version ships NieR:Automata's own menu and hacking sounds; this repo has only the original set (synthesized in `sfx.js`), and `tools/nier_sounds.mjs` makes the NieR set from your own copy of the game (below). Any sound can also come from your own file: point **Sound folder** at a folder and name each file after a sound (`cursor.ogg`, `hkshot.wav`)
- MENU ENTRIES: hide the places you do not use from the hub menu and the tab bar. Hidden places keep working (their alerts and links), and SYSTEM always stays
- A live clock and date in the YoRHa menu style
- An audio visualizer and floating particles, with scanlines and glitches. A sensitivity setting and an auto-boost make quiet music show up too
- A Pod log with about 210 lines that react to the time, the music and what you do (try petting the Pod: move in slow circles over its log)
- Daylight, night or automatic theme, which switches by the clock
- Menu on the left or right. It works on ultrawide and portrait monitors
- Your own image or `.webm` video as a duotone background
- Characters from a folder of your PNGs. They stand beside the panel, breathe, emote, say your custom lines and react to clicks
- UNIT: care for one character. Integrity, energy and morale drift down in real time; repairs, sleep mode, pats and Lunar Tears from the GARDEN bring them back. Bond unlocks accessories from the game (Pink and Blue Ribbon, Lunar Tear, Fox Mask, Machine Head, Emil's Head), drawn here as simple originals. WARDROBE also switches between outfits: any images that share the unit's name
- WELLNESS: optional Pod proposals to rest your eyes (20-20-20), drink water, stretch, check your posture and eat at your meal times
- CALENDAR: a month view for birthdays, appointments and reminders, with repeats (weekly, monthly, yearly) and alerts (at the time, 10 min, 1 hour or 1 day before). Alerts show above the hub panel with a soft chime and wait until you acknowledge or snooze them
- WEEKLY SCHEDULE: a timetable of your week. Click an empty slot to add an activity; a line marks the current time
- A desktop agenda above the hub panel (never over the character): this week, what is on now, what is next and coming entries. It shows when something is planned, always, or never
- Titles are typed on an on-screen keyboard with a layout for each language (English QWERTY, German QWERTZ, French AZERTY, Spanish and Portuguese with their accents, Russian Cyrillic, Japanese kana, Korean Hangul, Chinese pinyin, plus extra accents and symbols), because Wallpaper Engine sends no key presses to wallpapers. With YoRHa Helper you can use your real keyboard
- PC stats by [SmolinskiP](https://github.com/SmolinskiP): INTEL > HARDWARE shows processor, memory, each graphics card (temperature on AMD, Intel and NVIDIA cards, power in watts on NVIDIA), disk activity, drive space, network, system temperature, uptime and a 2-minute load history. A compact strip sits under every place screen, and a HARDWARE // MONITOR box can sit above the Pod log on the hub. Needs YoRHa Helper 6 (7 for graphics temperature on AMD and Intel cards)
- 9 languages: English, 简体中文, 日本語, 한국어, Русский, Deutsch, Français, Español, Português (Brasil)

## YoRHa Helper (optional)

Wallpaper Engine lets a wallpaper see what is playing but not control it, it sends wallpapers no key presses, and a wallpaper cannot start programs. [`helper/`](helper) fills those gaps on your own PC:

- **Music buttons**: INTEL's previous, play/pause and next press the Windows media keys, so Spotify, browsers and most players respond
- **Real keyboard typing**: TYPE ON PC KEYBOARD in the calendar and schedule editors opens a small text box. You type there with your own keyboard, and input methods for Chinese, Japanese and Korean work too. It never reads keys typed anywhere else
- **APPS (program shortcuts)**: ADD SHORTCUT opens the helper's own Windows file window, where you choose a program, a game shortcut or a file; the helper keeps the list (`shortcuts.txt`, at most 24). The wallpaper shows names and icons and can only ask the helper to open, rename, move or remove an entry by its id: it never sends a path or a command line, so no page can make the helper start anything you did not choose. It opens at most one program a second, ten a minute. Needs version 4 or newer
- **Scripts and own icons in APPS** (by [SmolinskiP](https://github.com/SmolinskiP)): `.cmd`, `.bat` and `.ps1` files run instead of opening in Notepad, and EDIT > NO WINDOW starts one without a console once you confirm it in a helper box that names the file. EDIT > CHANGE ICON picks a picture, an `.ico` or a program's icon in the helper's file window; AUTO ICON goes back. The page still never sends a path or a command. Websites are left out on purpose: the helper never goes online, and your browser's bookmarks already do that job. Needs version 8 or newer
- **PC stats** (idea and first version by [SmolinskiP](https://github.com/SmolinskiP)): INTEL > HARDWARE, the strip under every place screen and the hub box. Readings come from Windows performance counters (and `nvidia-smi` on NVIDIA cards), taken every 2 s and only while one of these views is on screen; after 30 s without a request the helper stops reading. Graphics cards are listed through DXGI, so each shows its real name and memory size. Graphics temperature is the driver's own reading through Windows (the one Task Manager shows), so it works on any card whose driver reports it; power in watts needs `nvidia-smi`. Integrated graphics count the shared memory they work in. "System temp" is the ACPI thermal zone, not the CPU package sensor (that needs admin rights or a driver). Needs version 6 or newer

**Setup** (the same steps are inside the wallpaper under SYSTEM > YORHA HELPER):

1. **[Download YoRHaHelper.zip](https://github.com/CalebFrums/yorha-terminal/raw/main/YoRHaHelper.zip)** and unzip it into a folder you will keep, such as Documents.
2. Double-click `Install-YoRHaHelper.cmd`. If Windows asks, choose **Run** (or **More info**, then **Run anyway**): the file came from the internet. It starts now and with Windows.
3. In the wallpaper, open **SYSTEM > YORHA HELPER** and press **SWITCH ON**. The switch is off by default and shows a disclaimer first.
4. Press **PAIR**. The wallpaper shows a six-digit code and the helper opens a small box: click the box and type the code there. The status changes to ONLINE. You only do this once.

Updating from an older copy: replace the files in your folder and double-click `Install-YoRHaHelper.cmd` again (it stops the old helper and starts the new one). Version 3 (November 2026) is the first that needs pairing; pairings from version 3 on stay valid.

| Version | What changed |
| --- | --- |
| 8 | APPS gets scripts and own icons, contributed by [SmolinskiP](https://github.com/SmolinskiP) in [#3](https://github.com/CalebFrums/yorha-terminal/pull/3) (his website shortcuts are left out, so the helper stays offline). `POST /yorha/apps/icon?id=` opens the file window for a picture (PNG, JPEG, GIF, BMP), an `.ico`, an `.exe` or a `.lnk`; a picture is read only if its first bytes match one of those formats (no metafiles or TIFF), up to 8 MB and 30 megapixels, and every frame of an `.ico` is size-checked from its header before Windows decodes it; the result is a 32 px PNG in `icons\<id>.png`. `autoicon` deletes it. `hidden?id=&on=1` opens a confirmation box (the helper's own words plus the real file name, which no page can change; its NO WINDOW button wakes up after 1.5 s, so a click meant for something else cannot confirm it) before a `.cmd`/`.bat`/`.ps1` runs with a hidden console; `on=0` applies at once. A `.ps1` chosen with version 8 runs through `powershell.exe -ExecutionPolicy Bypass -File` (it is a file the user chose); one added by an older version keeps opening as before. Everything starts through `ShellExecute`, so no child inherits the helper's listening socket. `shortcuts.txt` lines get an optional fourth field (`r` runnable `.ps1`, `h` no window); lines without it stay readable by older helpers, and website lines (`w`) from #3's own build are kept in the file but not used. A shortcut whose program or icon is on another computer (a share, or a web address in a `.url`) gets the plain icon for its kind, so drawing the list never contacts anything. `ping` reports `"tools": true`; the list gives `"script"` and `"hidden"` |
| 7 | Graphics temperature for every vendor: `D3DKMTOpenAdapterFromLuid` + `D3DKMTQueryAdapterInfo` with `KMTQAITYPE_ADAPTERPERFDATA` (Task Manager's source; tenths of a degree, 0 = no sensor) for each DXGI adapter, read every 2 s without starting a program. AMD and Intel Arc cards now show their temperature; on NVIDIA it matches `nvidia-smi`, which stays for power in watts and as a fallback. Integrated graphics (under 1 GB of their own memory, such as Intel's 128 MB) report dedicated + shared usage against dedicated + shared size, like Task Manager's "GPU memory" |
| 6 | PC stats, contributed by [SmolinskiP](https://github.com/SmolinskiP) in [#1](https://github.com/CalebFrums/yorha-terminal/pull/1): `POST /yorha/stats` (pairing key needed, like every command) returns the latest reading from a background runspace that samples only while asked in the last 30 s. Adapters come from DXGI (no software renderer), load per adapter from the `GPU Engine` counters, temperature and power from `nvidia-smi` every 6 s. `ping` reports `"stats": true`. Also starts hidden at sign-in: with Windows Terminal as the default terminal, `-WindowStyle Hidden` left the Startup shortcut's window open, so the shortcut now opens minimized and runs `-Startup`, which starts a hidden copy (`Start-Process -WindowStyle Hidden`) and closes. Run `Install-YoRHaHelper.cmd` again to update the shortcut |
| 5 | Each window (pairing box, text box, file window) runs on its own STA thread, and the request loop watches every connection with `Socket.Select`. While a window is open, pings, music keys and shortcuts still answer at once, so a website that opens the pairing box can no longer hold the helper up. One window of each kind at a time (a second request gets `429 busy`/`wait`); a window closes as soon as the page that asked for it hangs up (a wallpaper reload, an aborted request); headers must arrive within 3 s (at most 16 half-read connections, the oldest is dropped). The text and pairing boxes are modeless and are never activated by their own thread, even when Windows would allow it. Fixed: version 4 never closed a forgotten file window that had not been clicked (`GetLastActivePopup` finds nothing for a dialog that was never active). `ping` reports `"threads": true`, and the wallpaper then stops holding requests back while a window is open |
| 4 | APPS (program shortcuts). Window headings and buttons are always the helper's own words (pages pick only the editor and the language); no more Alt-tap focus grab; rate limits use UTC; a damaged shortcut list cannot stop it from starting |
| 3 | Pairing: the wallpaper's requests carry `Origin: null`, which any website can also send from a sandboxed frame, so every command needs a key handed out by the pairing box |

`Uninstall-YoRHaHelper.cmd` stops it, removes it from startup and deletes the pairing key and the shortcut list; then delete the folder. `Start-YoRHaHelper.cmd` runs it once without adding it to startup. `YoRHaHelper.ps1 -Forget` cancels every pairing key at once. It is one readable PowerShell script (open it in Notepad) with no install, no admin rights and no extra downloads.

**Privacy.** The helper listens on `127.0.0.1:47823`, which only programs on your PC can reach. It never connects to the internet and keeps no log. It writes in `%LOCALAPPDATA%\YoRHa Helper`: `keys.txt` (the pairing key), `shortcuts.txt` (the name and location of each shortcut you added) and `icons\` (a small PNG of each icon you chose with CHANGE ICON). It obeys only a wallpaper you paired with it: a website never sees the code, so it cannot press keys, open the text box, start programs or read the PC stats. A website can open the pairing box, but only one at a time, and three tries that are not completed lock pairing for 10 minutes. The text box and pairing box come up on top but never take the keyboard by themselves (click one to type), and their headings and buttons are the helper's own words. The file window is Windows' own and may come to the front, but it only ever returns a file that exists. The wallpaper keeps your calendar, schedule and unit on your PC (Wallpaper Engine's local storage) and sends nothing to any server.

**The pairing key and other wallpapers.** Wallpaper Engine keeps one shared storage for all web wallpapers, so another wallpaper you install could read YoRHa Terminal's pairing key. With it, a page can do only what YoRHa Terminal does: press the media keys, open the text box (with the helper's own heading, and it only gets what you type into that box), open, rename, move or remove entries of your shortcut list, and read the PC stats. It cannot add a program to the list, name a file, or run a command (with version 8 it can open the file window to change a shortcut's icon, where only you choose, and ask to run a script without a window, which only happens if you confirm it in the helper's own box). Run `YoRHaHelper.ps1 -Forget` (or Uninstall) to cancel every key, then pair again.

## NVIDIA overlay thinks the wallpaper is a game

If you use the NVIDIA app, any Wallpaper Engine web wallpaper (this one included) can make its overlay think a game is running: "Press Alt+Z to open the NVIDIA overlay" pops up on the desktop, and Game Filters (Alt+F3) turn grey in your real games and say "Run a supported game".

The cause is on NVIDIA's side. Its driver has a built-in profile called "Wallpaper Engine" that lists `webwallpaper64.exe`, the program Wallpaper Engine runs every web wallpaper in, and the overlay treats programs in a profile as games. NVIDIA's block list covers Wallpaper Engine's main programs (`wallpaper32.exe` and `wallpaper64.exe`, which run scene and video wallpapers) but not this one.

**Fix:** **[download NvidiaOverlayFix.zip](https://github.com/CalebFrums/yorha-terminal/raw/main/NvidiaOverlayFix.zip)**, unzip it, double-click `Fix-NVIDIA-Overlay.cmd`, then restart Wallpaper Engine. It removes `webwallpaper64.exe` from that driver profile and changes nothing else; web wallpapers then use your global NVIDIA settings like any other program. It needs no admin rights and sends nothing anywhere. `Undo-NVIDIA-Overlay-Fix.cmd` puts the entry back. A clean driver reinstall can bring the problem back; run the fix again. If you prefer a tool you already know, [NVIDIA Profile Inspector](https://github.com/Orbmu2k/nvidiaProfileInspector) does the same: open the profile "Wallpaper Engine" and remove `webwallpaper64.exe` from its applications.

How we checked: a small test program that opens a GPU window counts as "not a game" in the NVIDIA overlay's log (`C:\ProgramData\NVIDIA Corporation\ShadowPlay\CaptureCore.log`) under any name or folder, but as a game once it is named `webwallpaper64.exe`. After the fix it is "not a game" under that name too.

## Demo notes

The demo runs the same files Wallpaper Engine does, but in a browser. Some parts need Wallpaper Engine:

- The visualizer shows simulated levels. Live audio and INTEL's now playing need Wallpaper Engine's audio and Media Integration feeds
- Property changes come from its settings panel. In the browser, use SYSTEM > QUICK SETTINGS, or URL hash keys:

```
#theme=dark                  light | dark | auto
#language=ja                 auto | en | zh | ja | ko | ru | de | fr | es | pt
#place=hacking               map | quests | intel | archive | unit | hacking | garden | apps | system
#bootscreen=off              always | daily | off (the boot screen)
#place=quests&sub=wellness&wellness=true
#place=quests&sub=calendar   (also sub=schedule)
#audiogain=300&audioauto=false
#layout=right&uiscale=110
#place=system&sub=sound      (also sub=menu for MENU ENTRIES)
#sounds=false                interface sounds off (soundset=original, soundvolume=30)
#soundfiles=https://example.com/cursor.ogg|https://example.com/select.wav
#charfiles=https://example.com/a.png|https://example.com/b.png
```

Browsers start audio only after the first click on the page, so the demo is silent until then.

**The NieR:Automata sound set.** It is not in this repo. To make it from the game installed on your PC (it needs [vgmstream](https://github.com/vgmstream/vgmstream/releases)'s `vgmstream-cli.exe` and [ffmpeg](https://ffmpeg.org/)):

```
node tools/nier_sounds.mjs --game "C:\...\steamapps\common\NieRAutomata" --vgmstream vgmstream-cli.exe --ffmpeg ffmpeg.exe
node tools/install.mjs
```

It reads `core.bnk` (in `data/data002.cpk` > `core/core.dat`) and `plffff.bnk` (in `data/data006.cpk` > `pl/plffff.dat`), finds the sound each menu and hacking event plays (event names from `NieRAutomata.exe`, Wwise FNV-1 hashes) and writes `NieRSounds/<sound>.ogg`; `install.mjs` then packs them into `nier-sounds.js`. `--all <folder>` also writes every named event, to audition alternatives.

This repo does not include character images or the NieR sounds. The Workshop version includes a character set, and you can set **Character folder** to your own PNG renders. The file name becomes the on-screen name, so `01 - 2B - YoRHa No.2 Type B.png` shows 2B with that subtitle. The affiliation comes from words in the name (YoRHa, Operator, Commander, Pod: YORHA; Resistance; Machine; Android; Reincarnation: ALTERNATE RECORD; anything else: UNCLASSIFIED). To choose your own, end the name with it in brackets (`01 - 2B - YoRHa No.2 Type B [Bunker].png`), or press the pencil next to AFFILIATION in ARCHIVE > CHARACTERS and type one (saved on this PC per file; AUTOMATIC goes back). A typed one wins over the brackets. Tall transparent PNGs (600 px or more) stand on the desktop. Other images appear only in ARCHIVE.

## Running it locally

Open `index.html` in a browser, or serve the folder:

```
npx serve .
```

To use it in Wallpaper Engine, subscribe on the Workshop. Or open the editor, create a web wallpaper and point it at `index.html`.

## Files

| Path | Purpose |
| --- | --- |
| `index.html`, `style.css`, `main.js` | The terminal, its panels, places and settings |
| `games.js`, `breach3d.js` | HACKING drills (BREACH uses `vendor/three.min.js`, MIT) |
| `planner.js` | CALENDAR, WEEKLY SCHEDULE, alerts, the desktop agenda and the on-screen keyboard |
| `sfx.js`, `nier-sounds.js` | The sound engine with the original sounds; `nier-sounds.js` is empty here (the NieR set, made by `tools/nier_sounds.mjs`) |
| `helper/` | YoRHa Helper: music buttons, real-keyboard typing, program shortcuts and PC stats (optional, runs on your PC only) |
| `nvidia-fix/` | Stops the NVIDIA overlay treating web wallpapers as games (also as `NvidiaOverlayFix.zip`, see [above](#nvidia-overlay-thinks-the-wallpaper-is-a-game)) |
| `podlines.js` | The Pod's dialogue banks |
| `i18n.js`, `i18n/*.txt`, `lang/*.js` | Translations. Edit `i18n/<code>.txt`, then run `node tools/build_i18n.mjs` |
| `project.json` | Wallpaper Engine project and its properties |
| `tools/` | Dev helpers: translation build, the NieR sound extractor, the preview GIF capture, the BREACH test page |

## Credits

- **PC stats** (INTEL > HARDWARE, the stats strip, the hub hardware monitor and YoRHa Helper's stats reader, with translations into all 8 languages): idea and first version by [SmolinskiP](https://github.com/SmolinskiP), [#1](https://github.com/CalebFrums/yorha-terminal/pull/1).
- **Scripts and own icons in APPS** (YoRHa Helper 8: running `.cmd`/`.bat`/`.ps1`, NO WINDOW, CHANGE ICON / AUTO ICON and their editor rows, with translations): by [SmolinskiP](https://github.com/SmolinskiP), [#3](https://github.com/CalebFrums/yorha-terminal/pull/3). Thank you for both!

## License

The code is [MIT licensed](LICENSE): use it, change it and share it, as long as the copyright notice stays with it. three.js in `vendor/` keeps its own MIT license (`vendor/three.LICENSE.txt`). The license covers this project's code only: NieR:Automata, its names and its characters belong to Square Enix, and no game assets or character images are in this repository.
