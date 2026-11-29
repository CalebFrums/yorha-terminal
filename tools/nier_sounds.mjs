// YoRHa Terminal -- pulls the menu sounds out of your own NieR:Automata install into NieRSounds/.
//   node tools/nier_sounds.mjs --game "D:\SteamLibrary\steamapps\common\NieRAutomata" --vgmstream <vgmstream-cli.exe> --ffmpeg <ffmpeg.exe> [--all <dir>]
// Path: data/data002.cpk -> core/core.dat -> core.bnk (Wwise bank; hacking sounds: data006.cpk -> pl/plffff.dat
// -> plffff.bnk) -> the sound each event plays
// (event names from NieRAutomata.exe, hashed with Wwise's FNV-1) -> .wem -> vgmstream -> .wav -> ffmpeg -> .ogg.
// Writes NieRSounds/<slot>.ogg for every slot in SLOTS (the slot names main.js and sfx.js use).
// --all also writes every named event of the bank to <dir>/<event>.ogg, for auditioning alternatives.
// Holds no game data itself: it only reads the copy installed on this PC. Then run tools/install.mjs.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const OUT = path.join(ROOT, 'NieRSounds');

// slot -> NieR:Automata sound event (core.bnk). Keep in step with SLOTS in sfx.js.
export const SLOTS = {
  cursor: 'core_main_cursor',
  tab: 'core_menu_cursor_toptab',
  select: 'core_main_disicion',
  confirm: 'core_main_disicion_l',
  back: 'core_main_cancel',
  open: 'core_menu_in',
  close: 'core_menu_out',
  error: 'core_menu_error',
  caution: 'core_main_alart',
  key: 'core_novel_click_nomal',
  popup: 'core_pod_window_open',
  popclose: 'core_pod_window_close',
  notify: 'core_pod_window_alart',
  proposal: 'core_pod_window_call',
  order: 'core_quest_update',
  levelup: 'core_level_up',
  unlock: 'core_item_found',
  repair: 'core_menu_recovery_items_use_m',
  warning: 'core_warning',
  boot: 'core_game_start',
  bootline: 'core_novel_click_loading',
  // HACKING (BREACH, INTERCEPT, LOGIC LOCK): 9S's hacking sounds, in the player bank plffff.bnk
  hkstart: 'core_hak_in',
  hkspawn: 'core_hak_em_appear',
  hkshot: 'core_hak_pl_shot',
  hkhit: 'core_hak_pl_shot_hit',
  hkpulse: 'core_hak_pl_bom',
  hkenemy: 'core_hak_em_shot',
  hkdamage: 'core_hak_em_shot_hit',
  hkdestroy: 'core_hak_em_bom',
  hkblock: 'core_hak_block_bom',
  hkshield: 'core_hack_em_barrier_release',
  hkcore: 'core_hak_emcore_bom',
  hkpower: 'core_hak_get_3way_shoot',
  hkclear: 'core_hak_complete',
  hkfail: 'core_hak_whiteout',
  hkalarm: 'core_hak_alarm_timeout_count',
  hkrotate: 'core_hak_target_lockon',
  hkpowered: 'core_hak_record_data_on',
  hksolved: 'core_hack_release_compleat'
};

const args = {};
for (let i = 2; i < process.argv.length; i += 2) args[process.argv[i].replace(/^--/, '')] = process.argv[i + 1];
for (const k of ['game', 'vgmstream', 'ffmpeg']) {
  if (!args[k]) {
    console.error('[ERROR] missing --' + k);
    process.exit(1);
  }
}

// ---------- CRI CPK ----------

function readAt(fd, pos, len) {
  const b = Buffer.alloc(len);
  let got = 0;
  while (got < len) {
    const n = fs.readSync(fd, b, got, len - got, pos + got);
    if (n <= 0) break;
    got += n;
  }
  return b;
}

function parseUtf(raw) {
  let b = raw;
  if (b.toString('latin1', 0, 4) !== '@UTF') { // the table is XOR-masked
    b = Buffer.alloc(raw.length);
    let m = 0x655f;
    for (let i = 0; i < raw.length; i++) {
      b[i] = raw[i] ^ (m & 0xff);
      m = Math.imul(m, 0x4115) >>> 0;
    }
  }
  if (b.toString('latin1', 0, 4) !== '@UTF') throw new Error('not a CRI @UTF table');
  const rowsOff = b.readUInt16BE(0x0a) + 8, strOff = b.readUInt32BE(0x0c) + 8, dataOff = b.readUInt32BE(0x10) + 8;
  const nCols = b.readUInt16BE(0x18), rowLen = b.readUInt16BE(0x1a), nRows = b.readUInt32BE(0x1c);
  const str = (o) => {
    let e = strOff + o;
    while (e < b.length && b[e] !== 0) e++;
    return b.toString('latin1', strOff + o, e);
  };
  const SIZE = [1, 1, 2, 2, 4, 4, 8, 8, 4, 8, 4, 8];
  const val = (type, p) => {
    switch (type) {
      case 0: return b.readUInt8(p);
      case 1: return b.readInt8(p);
      case 2: return b.readUInt16BE(p);
      case 3: return b.readInt16BE(p);
      case 4: return b.readUInt32BE(p);
      case 5: return b.readInt32BE(p);
      case 6: return Number(b.readBigUInt64BE(p));
      case 7: return Number(b.readBigInt64BE(p));
      case 8: return b.readFloatBE(p);
      case 9: return b.readDoubleBE(p);
      case 10: return str(b.readUInt32BE(p));
      case 11: return b.subarray(dataOff + b.readUInt32BE(p), dataOff + b.readUInt32BE(p) + b.readUInt32BE(p + 4));
    }
    throw new Error('unknown column type ' + type);
  };
  const cols = [];
  let p = 0x20;
  for (let i = 0; i < nCols; i++) {
    const flags = b[p];
    const col = { name: str(b.readUInt32BE(p + 1)), storage: flags & 0xf0, type: flags & 0x0f };
    p += 5;
    if (col.storage === 0x30 || col.storage === 0x70) {
      col.value = val(col.type, p);
      p += SIZE[col.type];
    }
    cols.push(col);
  }
  const rows = [];
  for (let r = 0; r < nRows; r++) {
    let q = rowsOff + r * rowLen;
    const row = {};
    for (const c of cols) {
      if (c.storage === 0x50) {
        row[c.name] = val(c.type, q);
        q += SIZE[c.type];
      } else row[c.name] = c.value === undefined ? null : c.value;
    }
    rows.push(row);
  }
  return rows;
}

function crilayla(input) {
  const usize = input.readUInt32LE(8), hoff = input.readUInt32LE(12);
  const out = Buffer.alloc(usize + 0x100);
  input.copy(out, 0, hoff + 0x10, hoff + 0x110);
  let at = input.length - 0x101, pool = 0, left = 0, done = 0;
  const end = 0x100 + usize - 1;
  const bits = (count) => {
    let v = 0, got = 0;
    while (got < count) {
      if (!left) {
        pool = input[at--];
        left = 8;
      }
      const take = Math.min(left, count - got);
      v = (v << take) | ((pool >> (left - take)) & ((1 << take) - 1));
      left -= take;
      got += take;
    }
    return v;
  };
  const VLE = [2, 3, 5, 8];
  while (done < usize) {
    if (bits(1)) {
      let ref = end - done + bits(13) + 3, len = 3, lv;
      for (lv = 0; lv < 4; lv++) {
        const v = bits(VLE[lv]);
        len += v;
        if (v !== (1 << VLE[lv]) - 1) break;
      }
      if (lv === 4) {
        let v;
        do {
          v = bits(8);
          len += v;
        } while (v === 255);
      }
      for (let i = 0; i < len; i++, done++) out[end - done] = out[ref--];
    } else {
      out[end - done] = bits(8);
      done++;
    }
  }
  return out;
}

function cpkFile(cpkPath, name) {
  const fd = fs.openSync(cpkPath, 'r');
  try {
    const head = readAt(fd, 0, 16);
    if (head.toString('latin1', 0, 4) !== 'CPK ') throw new Error('not a CPK: ' + cpkPath);
    const hdr = parseUtf(readAt(fd, 16, Number(head.readBigUInt64LE(8))))[0];
    const tocHead = readAt(fd, hdr.TocOffset, 16);
    const toc = parseUtf(readAt(fd, hdr.TocOffset + 16, Number(tocHead.readBigUInt64LE(8))));
    let add = hdr.TocOffset;
    if (hdr.ContentOffset && hdr.ContentOffset < add) add = hdr.ContentOffset;
    const f = toc.find((r) => ((r.DirName ? r.DirName + '/' : '') + r.FileName).toLowerCase() === name.toLowerCase());
    if (!f) throw new Error(name + ' not found in ' + cpkPath);
    let data = readAt(fd, f.FileOffset + add, f.FileSize);
    if (data.toString('latin1', 0, 8) === 'CRILAYLA') data = crilayla(data);
    return data;
  } finally {
    fs.closeSync(fd);
  }
}

// ---------- Platinum DAT ----------

function datFile(b, name) {
  if (b.toString('latin1', 0, 4) !== 'DAT\0') throw new Error('not a DAT container');
  const n = b.readUInt32LE(4), offTab = b.readUInt32LE(8), nameTab = b.readUInt32LE(0x10), sizeTab = b.readUInt32LE(0x14);
  const nameLen = b.readUInt32LE(nameTab);
  for (let i = 0; i < n; i++) {
    const s = nameTab + 4 + i * nameLen;
    let e = s;
    while (e < s + nameLen && b[e] !== 0) e++;
    if (b.toString('latin1', s, e) === name) {
      const off = b.readUInt32LE(offTab + i * 4);
      return b.subarray(off, off + b.readUInt32LE(sizeTab + i * 4));
    }
  }
  throw new Error(name + ' not found in DAT');
}

// ---------- Wwise bank ----------

function fnv1(name) {
  let h = 2166136261;
  for (const ch of name.toLowerCase()) h = (Math.imul(h, 16777619) ^ ch.charCodeAt(0)) >>> 0;
  return h;
}

function readBank(b) {
  const sec = {};
  for (let p = 0; p + 8 <= b.length; p += 8 + b.readUInt32LE(p + 4)) sec[b.toString('latin1', p, p + 4)] = { at: p + 8, size: b.readUInt32LE(p + 4) };
  const version = b.readUInt32LE(sec.BKHD.at);
  const media = new Map();
  for (let p = sec.DIDX.at; p < sec.DIDX.at + sec.DIDX.size; p += 12) {
    const off = sec.DATA.at + b.readUInt32LE(p + 4);
    media.set(b.readUInt32LE(p), b.subarray(off, off + b.readUInt32LE(p + 8)));
  }
  const objs = new Map();
  for (let i = 0, n = b.readUInt32LE(sec.HIRC.at), p = sec.HIRC.at + 4; i < n; i++) {
    const size = b.readUInt32LE(p + 1);
    objs.set(b.readUInt32LE(p + 5), { type: b[p], at: p + 9, end: p + 5 + size });
    p += 5 + size;
  }
  const sounds = new Map(); // Sound object id -> source (wem) id
  for (const [id, o] of objs) if (o.type === 2) sounds.set(id, b.readUInt32LE(o.at + (version <= 88 ? 8 : 5)));
  // Sources under an object: a Sound directly; containers by the child ids found in their body.
  function sources(id, seen) {
    if (seen.has(id)) return [];
    seen.add(id);
    if (sounds.has(id)) return [sounds.get(id)];
    const o = objs.get(id);
    if (!o) return [];
    if (o.type === 3) return sources(b.readUInt32LE(o.at + 2), seen); // action -> its target
    if (![5, 6, 7].includes(o.type)) return [];
    const out = [];
    for (let p = o.at; p + 4 <= o.end; p++) {
      const v = b.readUInt32LE(p);
      if (v !== id && (sounds.has(v) || (objs.has(v) && [5, 6, 7].includes(objs.get(v).type)))) out.push(...sources(v, seen));
    }
    return out;
  }
  function event(name) {
    const o = objs.get(fnv1(name));
    if (!o || o.type !== 4) return null;
    const n = version >= 125 ? b[o.at] : b.readUInt32LE(o.at);
    const first = version >= 125 ? o.at + 1 : o.at + 4;
    const out = [];
    for (let i = 0; i < n; i++) {
      const aid = b.readUInt32LE(first + i * 4), a = objs.get(aid);
      if (a && (b.readUInt16LE(a.at) & 0xff00) === 0x0400) out.push(...sources(aid, new Set())); // play actions
    }
    return [...new Set(out)].filter((s) => media.has(s));
  }
  return { event, media };
}

// ---------- run ----------

const game = args.game;
// core.bnk holds the menu, Pod and item sounds; plffff.bnk (the shared player bank) the hacking ones.
const banks = [
  readBank(datFile(cpkFile(path.join(game, 'data', 'data002.cpk'), 'core/core.dat'), 'core.bnk')),
  readBank(datFile(cpkFile(path.join(game, 'data', 'data006.cpk'), 'pl/plffff.dat'), 'plffff.bnk'))
];
const media = new Map();
for (const b of banks) for (const [k, v] of b.media) if (!media.has(k)) media.set(k, v);
const bank = {
  media: media,
  event(name) {
    for (const b of banks) {
      const r = b.event(name);
      if (r && r.length) return r;
    }
    return null;
  }
};
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'yorha-snd-'));

// Level change in dB. The menu sounds keep the game's own mix with one common lift. The hacking files are
// stored about 9 dB hotter than the menu ones (the game turns them down when it plays them), so they come down
// to sit with the menu set, and the sounds that repeat many times a second a little further.
const LIFT = { hkshot: -7, hkenemy: -8, hkhit: -6 };
const liftFor = (name) => (LIFT[name] !== undefined ? LIFT[name] : /^(hk|core_hac?k_)/.test(name) ? -3 : 6);

function toOgg(src, dest, lift) {
  const wem = path.join(tmp, src + '.wem'), wav = path.join(tmp, src + '.wav');
  if (!fs.existsSync(wav)) {
    fs.writeFileSync(wem, bank.media.get(src));
    execFileSync(args.vgmstream, ['-o', wav, wem], { stdio: 'ignore' });
  }
  // A limiter only catches the loudest peaks.
  execFileSync(args.ffmpeg, ['-hide_banner', '-loglevel', 'error', '-y', '-i', wav, '-af', 'volume=' + lift + 'dB,alimiter=limit=0.9:level=false',
    '-ar', '48000', '-c:a', 'libvorbis', '-q:a', '4', '-map_metadata', '-1', dest]);
}

fs.mkdirSync(OUT, { recursive: true });
const report = [];
for (const [slot, ev] of Object.entries(SLOTS)) {
  const src = bank.event(ev);
  if (!src || !src.length) throw new Error('[ERROR] event ' + ev + ' (slot ' + slot + ') has no sound in core.bnk');
  toOgg(src[0], path.join(OUT, slot + '.ogg'), liftFor(slot));
  report.push(slot.padEnd(10) + ev + (src.length > 1 ? '  (' + src.length + ' variations, first used)' : ''));
}
console.log(report.join('\n'));
console.log('[OK] ' + Object.keys(SLOTS).length + ' sounds -> ' + OUT);

if (args.all) {
  const exe = fs.readFileSync(path.join(game, 'NieRAutomata.exe')).toString('latin1');
  const names = [...new Set(exe.match(/(?<![A-Za-z0-9_])core_[a-z][A-Za-z0-9_]{1,60}/g) || [])].sort();
  fs.mkdirSync(args.all, { recursive: true });
  let n = 0;
  for (const ev of names) {
    const src = bank.event(ev);
    if (!src || !src.length) continue;
    toOgg(src[0], path.join(args.all, ev + '.ogg'), liftFor(ev));
    n++;
  }
  console.log('[OK] ' + n + ' named events -> ' + args.all);
}
fs.rmSync(tmp, { recursive: true, force: true });
