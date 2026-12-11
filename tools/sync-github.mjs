// YoRHa Terminal -- copies the wallpaper into the GitHub repo folder (../YoRHaTerminal-GitHub by default).
//   node tools/sync-github.mjs [dest]
// The repo gets the runtime files, translations and dev tools, but never the NieRCharacters renders or the
// NieRSounds set: its bundled.js and nier-sounds.js are written empty, so the live demo asks for nothing it does not have.
// project.json comes from the installed Wallpaper Engine project when it exists (that copy is the source
// of truth). README.md, LICENSE, .nojekyll and .git in the repo folder are left alone. Also builds YoRHaHelper.zip
// and NvidiaOverlayFix.zip.
import fs from 'node:fs';
import { execFileSync } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const DEST = path.resolve(process.argv[2] || path.join(ROOT, '..', 'YoRHaTerminal-GitHub'));
const INSTALLED = 'C:\\Program Files (x86)\\Steam\\steamapps\\common\\wallpaper_engine\\projects\\myprojects\\yorha_terminal';

const list = ['index.html', 'style.css', 'i18n.js', 'main.js', 'games.js', 'breach3d.js', 'planner.js', 'pinyin.js', 'podlines.js', 'sfx.js', 'preview.gif'];
for (const dir of ['lang', 'i18n', 'vendor', 'tools', 'helper', 'nvidia-fix']) {
  for (const f of fs.readdirSync(path.join(ROOT, dir))) {
    if (fs.statSync(path.join(ROOT, dir, f)).isFile()) list.push(dir + '/' + f);
  }
}

for (const f of list) {
  fs.mkdirSync(path.dirname(path.join(DEST, f)), { recursive: true });
  fs.copyFileSync(path.join(ROOT, f), path.join(DEST, f));
}

const installedJson = path.join(INSTALLED, 'project.json');
fs.copyFileSync(fs.existsSync(installedJson) ? installedJson : path.join(ROOT, 'project.json'), path.join(DEST, 'project.json'));

fs.writeFileSync(path.join(DEST, 'bundled.js'),
  '/* YoRHa Terminal -- GitHub copy: no character set ships here (tools/sync-github.mjs). Point the\n' +
  '   Character folder property at your own images, or use #charfiles=a.png|b.png in the demo URL. */\n' +
  'window.YoRHaBundled = ' + JSON.stringify({ folder: 'NieRCharacters', files: [] }, null, 1) + ';\n');

// No NieR:Automata sounds on GitHub either: the demo plays the original set, and the Sound folder still works.
fs.writeFileSync(path.join(DEST, 'nier-sounds.js'),
  '/* YoRHa Terminal -- GitHub copy: the NieR:Automata sound set does not ship here (tools/sync-github.mjs).\n' +
  '   The wallpaper plays its original sounds; tools/nier_sounds.mjs makes the set from your own copy of the game. */\n' +
  'window.YoRHaNierSounds = { format: "ogg", files: {} };\n');

console.log('[OK] ' + (list.length + 3) + ' files -> ' + DEST);

// One-download zips built with Windows' own tar, which writes .zip files:
// YoRHaHelper.zip = the helper folder (the README and the wallpaper's SYSTEM > YORHA HELPER page link to it);
// NvidiaOverlayFix.zip = nvidia-fix (stops the NVIDIA overlay treating web wallpapers as games; the README links it).
function makeZip(name, dir) {
  const zip = path.join(DEST, name);
  if (fs.existsSync(zip)) fs.unlinkSync(zip);
  const files = fs.readdirSync(path.join(ROOT, dir)).filter((f) => fs.statSync(path.join(ROOT, dir, f)).isFile());
  execFileSync(path.join(process.env.SystemRoot || 'C:\\Windows', 'System32', 'tar.exe'), ['-a', '-c', '-f', zip, '-C', path.join(ROOT, dir)].concat(files));
  console.log('[OK] ' + name + ': ' + files.join(', '));
}
makeZip('YoRHaHelper.zip', 'helper');
makeZip('NvidiaOverlayFix.zip', 'nvidia-fix');
