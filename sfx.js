/* YoRHa Terminal -- interface sounds.
   Three sources per sound, first found wins:
     1. the user's own file in the 'Sound folder' property, named after the sound (cursor.ogg, select.wav, ...)
     2. the NieR:Automata set (nier-sounds.js, made by tools/install.mjs from NieRSounds/), when the set is 'nier'
     3. an original sound synthesized here (the 'original' set, and the fallback when no NieR data ships,
        as on the GitHub copy)
   Sounds answer what the user does; the only ones that play on their own are alerts the user asked for.
   Code stays ASCII. */
(function () {
  'use strict';

  // Every sound the wallpaper can play, in the order SYSTEM > SOUND lists them.
  const SLOTS = ['cursor', 'tab', 'select', 'confirm', 'back', 'open', 'close', 'error', 'caution', 'key',
    'popup', 'popclose', 'notify', 'proposal', 'order', 'levelup', 'unlock', 'repair', 'warning', 'boot', 'bootline',
    // HACKING: BREACH, INTERCEPT and LOGIC LOCK
    'hkstart', 'hkspawn', 'hkshot', 'hkhit', 'hkpulse', 'hkenemy', 'hkdamage', 'hkdestroy', 'hkblock', 'hkshield',
    'hkcore', 'hkpower', 'hkclear', 'hkfail', 'hkalarm', 'hkrotate', 'hkpowered', 'hksolved'];
  // Shortest gap between two plays of one sound (ms): a sweep across the menu gives ticks, not a buzz,
  // and a volley of enemy shots one shot sound.
  const GAP = { cursor: 45, tab: 60, key: 20, bootline: 35, hkshot: 80, hkhit: 60, hkenemy: 140, hkdestroy: 50,
    hkblock: 50, hkdamage: 200, hkalarm: 250, hkrotate: 30 };
  const MAX_VOICES = 10;
  const AUDIO_EXT = /\.(ogg|oga|opus|wav|mp3|m4a|aac|flac|webm)$/i;

  // ---------- original sounds ----------
  // Each recipe gets (ctx, out, t0) and schedules oscillators and noise into out. Levels are matched by ear
  // to the NieR set at the same volume.

  let noiseBuf = null;
  function noiseBuffer(ctx) {
    if (!noiseBuf || noiseBuf.sampleRate !== ctx.sampleRate) {
      noiseBuf = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate);
      const d = noiseBuf.getChannelData(0);
      for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    }
    return noiseBuf;
  }

  // A tone: frequency f0 -> f1 over dur, attack then exponential fall to silence.
  function tone(ctx, out, o) {
    const osc = ctx.createOscillator(), g = ctx.createGain();
    const t = o.t, dur = o.dur, a = o.a || 0.2, atk = o.atk || 0.004;
    osc.type = o.type || 'sine';
    osc.frequency.setValueAtTime(o.f0, t);
    if (o.f1 && o.f1 !== o.f0) osc.frequency.exponentialRampToValueAtTime(o.f1, t + (o.glide || dur));
    if (o.vib) {
      const lfo = ctx.createOscillator(), lg = ctx.createGain();
      lfo.frequency.value = o.vib;
      lg.gain.value = o.f0 * 0.012;
      lfo.connect(lg);
      lg.connect(osc.frequency);
      lfo.start(t);
      lfo.stop(t + dur + 0.05);
    }
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(a, t + atk);
    if (o.hold) g.gain.setValueAtTime(a, t + atk + o.hold);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    let node = osc;
    if (o.lp) {
      const f = ctx.createBiquadFilter();
      f.type = 'lowpass';
      f.frequency.value = o.lp;
      osc.connect(f);
      node = f;
    }
    node.connect(g);
    g.connect(out);
    osc.start(t);
    osc.stop(t + dur + 0.05);
  }

  // Filtered noise: a band that moves from f0 to f1 (whooshes, clicks, air).
  function noise(ctx, out, o) {
    const src = ctx.createBufferSource(), f = ctx.createBiquadFilter(), g = ctx.createGain();
    const t = o.t, dur = o.dur, a = o.a || 0.1;
    src.buffer = noiseBuffer(ctx);
    src.loop = true;
    f.type = o.filter || 'bandpass';
    f.Q.value = o.q || 1.2;
    f.frequency.setValueAtTime(o.f0, t);
    if (o.f1 && o.f1 !== o.f0) f.frequency.exponentialRampToValueAtTime(o.f1, t + dur);
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(a, t + (o.atk || 0.003));
    if (o.peak) g.gain.exponentialRampToValueAtTime(a * 1.6, t + o.peak);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    src.connect(f);
    f.connect(g);
    g.connect(out);
    src.start(t, Math.random() * 0.5);
    src.stop(t + dur + 0.05);
  }

  const bell = (ctx, out, t, f, a, dur) => {
    tone(ctx, out, { t: t, f0: f, dur: dur, a: a, atk: 0.003 });
    tone(ctx, out, { t: t, f0: f * 2.01, dur: dur * 0.5, a: a * 0.3, atk: 0.003 });
  };

  const SYNTH = {
    cursor(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 2093, f1: 1568, glide: 0.03, dur: 0.07, a: 0.11 });
      noise(ctx, out, { t: t, dur: 0.02, a: 0.05, filter: 'highpass', f0: 5000 });
    },
    tab(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 1568, dur: 0.05, a: 0.1 });
      tone(ctx, out, { t: t + 0.045, f0: 2093, dur: 0.07, a: 0.1 });
    },
    select(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 1175, f1: 1760, glide: 0.04, dur: 0.09, a: 0.13 });
      bell(ctx, out, t + 0.05, 1760, 0.08, 0.35);
    },
    confirm(ctx, out, t) {
      [1319, 1661, 1976].forEach((f, i) => bell(ctx, out, t + i * 0.035, f, 0.08, 0.7));
      noise(ctx, out, { t: t, dur: 0.5, a: 0.025, f0: 6000, f1: 9000, q: 0.8 });
    },
    back(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 1568, f1: 880, glide: 0.09, dur: 0.14, a: 0.12 });
    },
    open(ctx, out, t) {
      noise(ctx, out, { t: t, dur: 0.6, a: 0.05, f0: 500, f1: 5000, q: 1.6, peak: 0.3 });
      tone(ctx, out, { t: t + 0.32, f0: 1319, dur: 0.5, a: 0.06 });
      tone(ctx, out, { t: t + 0.32, f0: 1976, dur: 0.4, a: 0.03 });
    },
    close(ctx, out, t) {
      noise(ctx, out, { t: t, dur: 0.5, a: 0.05, f0: 4000, f1: 500, q: 1.6, peak: 0.2 });
      tone(ctx, out, { t: t + 0.25, f0: 988, dur: 0.4, a: 0.05 });
    },
    error(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 233, dur: 0.09, a: 0.16, type: 'square', lp: 1400, hold: 0.05 });
      tone(ctx, out, { t: t + 0.12, f0: 196, dur: 0.12, a: 0.16, type: 'square', lp: 1400, hold: 0.07 });
    },
    caution(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 988, dur: 0.12, a: 0.11, type: 'triangle', hold: 0.06 });
      tone(ctx, out, { t: t + 0.14, f0: 740, dur: 0.16, a: 0.11, type: 'triangle', hold: 0.06 });
    },
    key(ctx, out, t) {
      noise(ctx, out, { t: t, dur: 0.018, a: 0.09, filter: 'highpass', f0: 3000 });
      tone(ctx, out, { t: t, f0: 2637, dur: 0.03, a: 0.04 });
    },
    popup(ctx, out, t) {
      noise(ctx, out, { t: t, dur: 0.3, a: 0.03, f0: 1500, f1: 6000, q: 1.4 });
      [1047, 1319, 1568].forEach((f, i) => tone(ctx, out, { t: t + 0.05 + i * 0.05, f0: f, dur: 0.25, a: 0.07 }));
    },
    popclose(ctx, out, t) {
      [1568, 1175].forEach((f, i) => tone(ctx, out, { t: t + i * 0.06, f0: f, dur: 0.22, a: 0.07 }));
      noise(ctx, out, { t: t, dur: 0.25, a: 0.025, f0: 5000, f1: 1200, q: 1.4 });
    },
    notify(ctx, out, t) {
      // the calendar chime the wallpaper has always played
      [[987.8, 0], [1318.5, 0.14], [1975.5, 0.28]].forEach((n) => tone(ctx, out, { t: t + n[1], f0: n[0], dur: 0.6, a: 0.16, atk: 0.012 }));
    },
    proposal(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 784, dur: 0.45, a: 0.1, vib: 6, atk: 0.02 });
      tone(ctx, out, { t: t + 0.18, f0: 1175, dur: 0.7, a: 0.1, vib: 6, atk: 0.02 });
    },
    order(ctx, out, t) {
      [880, 1109, 1319, 1760].forEach((f, i) => bell(ctx, out, t + i * 0.07, f, 0.08, 0.5));
    },
    levelup(ctx, out, t) {
      [784, 988, 1175, 1568, 1976].forEach((f, i) => bell(ctx, out, t + i * 0.09, f, 0.08, 0.9));
      noise(ctx, out, { t: t + 0.3, dur: 1.2, a: 0.02, f0: 7000, f1: 11000, q: 0.7 });
    },
    unlock(ctx, out, t) {
      [2637, 3136, 3951].forEach((f, i) => bell(ctx, out, t + i * 0.05, f, 0.05, 0.6));
    },
    repair(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 392, f1: 1568, glide: 0.5, dur: 0.6, a: 0.06, type: 'triangle', vib: 14, hold: 0.3, atk: 0.05 });
      bell(ctx, out, t + 0.5, 1568, 0.08, 0.6);
    },
    warning(ctx, out, t) {
      for (let i = 0; i < 3; i++) {
        tone(ctx, out, { t: t + i * 0.26, f0: 880, dur: 0.17, a: 0.1, type: 'square', lp: 2200, hold: 0.1 });
        tone(ctx, out, { t: t + i * 0.26, f0: 1320, dur: 0.17, a: 0.04, type: 'square', lp: 2200, hold: 0.1 });
      }
    },
    boot(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 55, f1: 110, glide: 1.2, dur: 1.6, a: 0.12, type: 'sawtooth', lp: 900, atk: 0.4, hold: 0.6 });
      tone(ctx, out, { t: t, f0: 110, f1: 220, glide: 1.2, dur: 1.6, a: 0.06, type: 'sawtooth', lp: 1200, atk: 0.4, hold: 0.6 });
      noise(ctx, out, { t: t, dur: 1.4, a: 0.03, f0: 300, f1: 3000, q: 1.2, peak: 1.0 });
      bell(ctx, out, t + 1.15, 1319, 0.07, 1.2);
    },
    bootline(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 3136, dur: 0.025, a: 0.035 });
    },

    // hacking: square-wave arcade tones through a lowpass, like an old terminal
    hkstart(ctx, out, t) {
      noise(ctx, out, { t: t, dur: 0.7, a: 0.04, f0: 400, f1: 6000, q: 2, peak: 0.5 });
      [523, 784, 1047, 1568].forEach((f, i) => tone(ctx, out, { t: t + 0.25 + i * 0.07, f0: f, dur: 0.18, a: 0.06, type: 'square', lp: 3000 }));
    },
    hkspawn(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 392, f1: 880, glide: 0.12, dur: 0.18, a: 0.08, type: 'triangle' });
    },
    hkshot(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 1400, f1: 700, glide: 0.04, dur: 0.05, a: 0.05, type: 'square', lp: 3500 });
    },
    hkhit(ctx, out, t) {
      noise(ctx, out, { t: t, dur: 0.05, a: 0.07, filter: 'highpass', f0: 2500 });
      tone(ctx, out, { t: t, f0: 1800, dur: 0.06, a: 0.05, type: 'square', lp: 4000 });
    },
    hkpulse(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 180, f1: 50, glide: 0.45, dur: 0.6, a: 0.2 });
      noise(ctx, out, { t: t, dur: 0.6, a: 0.06, filter: 'lowpass', f0: 4000, f1: 300 });
    },
    hkenemy(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 620, f1: 940, glide: 0.04, dur: 0.05, a: 0.04, type: 'triangle' });
    },
    hkdamage(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 320, f1: 110, glide: 0.2, dur: 0.25, a: 0.12, type: 'square', lp: 1600 });
      noise(ctx, out, { t: t, dur: 0.2, a: 0.07, filter: 'lowpass', f0: 3000 });
    },
    hkdestroy(ctx, out, t) {
      noise(ctx, out, { t: t, dur: 0.4, a: 0.1, f0: 2500, f1: 250, q: 0.9 });
      tone(ctx, out, { t: t, f0: 240, f1: 70, glide: 0.3, dur: 0.35, a: 0.12 });
    },
    hkblock(ctx, out, t) {
      noise(ctx, out, { t: t, dur: 0.18, a: 0.08, filter: 'highpass', f0: 900 });
      tone(ctx, out, { t: t, f0: 520, f1: 260, glide: 0.1, dur: 0.12, a: 0.05, type: 'square', lp: 2000 });
    },
    hkshield(ctx, out, t) {
      [2637, 1976, 1568, 1175].forEach((f, i) => tone(ctx, out, { t: t + i * 0.06, f0: f, dur: 0.3, a: 0.05, type: 'square', lp: 4500 }));
      noise(ctx, out, { t: t, dur: 0.5, a: 0.03, f0: 7000, f1: 2000, q: 0.8 });
    },
    hkcore(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 130, f1: 38, glide: 0.8, dur: 1.0, a: 0.25 });
      noise(ctx, out, { t: t, dur: 0.9, a: 0.1, filter: 'lowpass', f0: 3500, f1: 180 });
      bell(ctx, out, t + 0.12, 659, 0.06, 0.9);
    },
    hkpower(ctx, out, t) {
      [880, 1109, 1319, 1760].forEach((f, i) => tone(ctx, out, { t: t + i * 0.05, f0: f, dur: 0.12, a: 0.06, type: 'square', lp: 4000 }));
    },
    hkclear(ctx, out, t) {
      [1047, 1319, 1568, 2093].forEach((f, i) => bell(ctx, out, t + i * 0.11, f, 0.08, 0.8));
    },
    hkfail(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 440, f1: 110, glide: 0.8, dur: 0.95, a: 0.1, type: 'square', lp: 1800, hold: 0.4 });
      noise(ctx, out, { t: t + 0.1, dur: 1.2, a: 0.05, filter: 'lowpass', f0: 5000, f1: 400 });
    },
    hkalarm(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 1976, dur: 0.06, a: 0.06, type: 'square', lp: 4000, hold: 0.03 });
    },
    hkrotate(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 1400, f1: 1000, glide: 0.03, dur: 0.04, a: 0.06, type: 'triangle' });
      noise(ctx, out, { t: t, dur: 0.015, a: 0.04, filter: 'highpass', f0: 4000 });
    },
    hkpowered(ctx, out, t) {
      tone(ctx, out, { t: t, f0: 1319, dur: 0.12, a: 0.06, type: 'triangle' });
      tone(ctx, out, { t: t + 0.07, f0: 1976, dur: 0.2, a: 0.06, type: 'triangle' });
    },
    hksolved(ctx, out, t) {
      [784, 1047, 1319, 1568, 2093].forEach((f, i) => tone(ctx, out, { t: t + i * 0.07, f0: f, dur: 0.35, a: 0.06, type: 'square', lp: 3500 }));
      bell(ctx, out, t + 0.4, 2093, 0.06, 1.0);
    }
  };

  // dB added to each original sound so it sits at the loudness of its NieR counterpart (measured offline: RMS of
  // the rendered recipe against the decoded NieR file; the longest jumps capped at +12).
  const TRIM = { back: 6.5, boot: 10, bootline: 12, caution: 6, close: 8.5, confirm: 9, cursor: 0.5, error: -4, key: 10,
    levelup: 10, notify: 5, open: 10, order: 10, popclose: 10, popup: 9.5, proposal: 9, repair: 9, select: 10, tab: 1.5,
    unlock: 9, warning: -2,
    hkalarm: 8, hkblock: 11, hkclear: -0.7, hkcore: 1.3, hkdamage: 5, hkdestroy: 8.4, hkenemy: 12, hkfail: -3.3, hkhit: 8.3,
    hkpower: 4.5, hkpowered: 5.3, hkpulse: 3.6, hkrotate: -1.8, hkshield: 11.2, hkshot: 9.7, hksolved: 2.9, hkspawn: 9.4, hkstart: 12 };

  // ---------- the engine ----------

  window.YoRHaSfx = function () {
    const st = {
      on: true, // interface sounds
      alerts: true, // alert sounds (calendar chime); separate so alerts can stay on with the interface quiet
      set: 'nier',
      volume: 0.5,
      paused: false
    };
    let ctx = null, master = null;
    const nier = {}; // slot -> AudioBuffer, decoded from nier-sounds.js
    let nierAsked = false;
    const user = {}; // slot -> { url, pool: [Audio] }
    const last = {};
    let voices = 0, lastExplicit = 0;
    const data = (window.YoRHaNierSounds && window.YoRHaNierSounds.files) || {};
    const hasNier = SLOTS.some((s) => typeof data[s] === 'string' && data[s].length > 0);

    function context() {
      if (!ctx) {
        const AC = window.AudioContext || window.webkitAudioContext;
        if (!AC) return null;
        try {
          ctx = new AC();
        } catch (e) {
          return null;
        }
        master = ctx.createGain();
        master.gain.value = st.volume;
        master.connect(ctx.destination);
      }
      if (ctx.state === 'suspended') {
        const p = ctx.resume();
        if (p && p.catch) p.catch(() => {});
      }
      return ctx;
    }

    // nier[slot]: an AudioBuffer, 'pending' while it decodes, or 'failed' (that one plays the original sound).
    // A sound asked for while it still decodes plays when it is ready, if that is soon enough to make sense.
    const waiting = {};
    function decodeNier() {
      if (nierAsked || !hasNier || !context()) return;
      nierAsked = true;
      for (const s of SLOTS) {
        if (!data[s]) continue;
        nier[s] = 'pending';
        let settled = false;
        const done = (buf) => {
          if (settled) return;
          settled = true;
          nier[s] = buf || 'failed';
          if (waiting[s] && performance.now() - waiting[s].at < 600) {
            const w = waiting[s];
            delete waiting[s];
            play(s, w.opts);
          }
        };
        const fail = () => done(null);
        try {
          const bin = atob(data[s]);
          const bytes = new Uint8Array(bin.length);
          for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
          const p = ctx.decodeAudioData(bytes.buffer, done, fail);
          if (p && p.then) p.then(done, fail);
        } catch (e) {
          fail();
        }
      }
    }

    // Browsers start audio only after a click; the first press anywhere unlocks it.
    function unlock() {
      if (st.on || st.alerts) {
        context();
        if (st.set === 'nier') decodeNier();
      }
    }
    document.addEventListener('pointerdown', unlock, true);

    function source(slot) {
      if (user[slot]) return 'file';
      if (st.set === 'nier' && hasNier && data[slot]) return 'nier';
      return 'original';
    }

    function playFile(u, gain) {
      let el = u.pool.find((a) => a.paused || a.ended);
      if (!el) {
        if (u.pool.length >= 3) el = u.pool[0];
        else {
          el = new Audio();
          el.preload = 'auto';
          el.src = u.url;
          u.pool.push(el);
        }
      }
      try {
        el.volume = Math.max(0, Math.min(1, gain));
        el.currentTime = 0;
        const p = el.play();
        if (p && p.catch) p.catch(() => {});
      } catch (e) { /* a file that cannot play stays silent */ }
    }

    // opts.alert: plays under the alert switch instead of the interface switch.
    // opts.test: SYSTEM > SOUND preview, plays whatever the switches say.
    function play(slot, opts) {
      opts = opts || {};
      if (!SLOTS.includes(slot)) return false;
      if (!opts.test) {
        if (st.paused || document.hidden) return false;
        if (opts.alert ? !st.alerts : !st.on) return false;
      }
      const now = performance.now();
      if (!opts.auto) lastExplicit = now; // even when the gap below holds it back, the click has its sound
      if (!opts.test && now - (last[slot] || 0) < (GAP[slot] || 70)) return false;
      last[slot] = now;
      const kind = source(slot);
      if (kind === 'file') {
        playFile(user[slot], st.volume);
        return true;
      }
      const c = context();
      if (!c || c.state !== 'running') {
        if (c && st.set === 'nier') decodeNier();
        return false;
      }
      if (voices >= MAX_VOICES) return false;
      if (kind === 'nier') {
        decodeNier();
        if (nier[slot] === 'pending') {
          waiting[slot] = { at: now, opts: Object.assign({}, opts, { test: true }) }; // already let through once
          return true;
        }
      }
      const out = c.createGain();
      out.connect(master);
      voices++;
      let len = 0.4;
      const buf = kind === 'nier' && nier[slot] !== 'failed' ? nier[slot] : null;
      if (buf) {
        const src = c.createBufferSource();
        src.buffer = buf;
        src.connect(out);
        src.start();
        len = buf.duration;
      } else {
        out.gain.value = Math.pow(10, (TRIM[slot] || 0) / 20);
        SYNTH[slot](c, out, c.currentTime + 0.005);
        len = 1.8;
      }
      setTimeout(() => {
        voices--;
        try { out.disconnect(); } catch (e) { /* already gone */ }
      }, len * 1000 + 300);
      return true;
    }

    // The generic click sound: skipped when the click's own handler already played something.
    function auto(slot) {
      if (performance.now() - lastExplicit < 80) return false;
      return play(slot, { auto: true });
    }

    function set(opts) {
      if ('on' in opts) st.on = !!opts.on;
      if ('alerts' in opts) st.alerts = !!opts.alerts;
      if ('set' in opts) st.set = opts.set === 'original' ? 'original' : 'nier';
      if ('volume' in opts) {
        st.volume = Math.max(0, Math.min(1, Number(opts.volume) || 0));
        if (master) master.gain.value = st.volume;
      }
      if ('paused' in opts) st.paused = !!opts.paused;
      // Decode ahead, so the first sound (the boot screen's) is already the right one. A context made before
      // any click starts suspended in a browser; decoding works anyway.
      if ((st.on || st.alerts) && st.set === 'nier' && hasNier) decodeNier();
    }

    // files: urls or paths already turned into urls; a file named after a sound replaces it.
    function setFiles(urls) {
      const want = {};
      for (const url of urls || []) {
        const name = String(url).split(/[\\/]/).pop() || '';
        if (!AUDIO_EXT.test(name)) continue;
        let base = name.replace(AUDIO_EXT, '');
        try { base = decodeURIComponent(base); } catch (e) { /* keep it */ }
        base = base.trim().toLowerCase();
        if (SLOTS.includes(base) && !want[base]) want[base] = url;
      }
      for (const s of SLOTS) {
        if (want[s] && (!user[s] || user[s].url !== want[s])) {
          if (user[s]) for (const a of user[s].pool) a.removeAttribute('src');
          user[s] = { url: want[s], pool: [] };
        } else if (!want[s] && user[s]) {
          for (const a of user[s].pool) a.removeAttribute('src');
          delete user[s];
        }
      }
      return Object.keys(want).length;
    }

    return {
      SLOTS: SLOTS,
      play: play,
      auto: auto,
      set: set,
      setFiles: setFiles,
      source: source,
      hasNier: hasNier,
      userCount: () => Object.keys(user).length,
      ready: () => !!ctx && ctx.state === 'running'
    };
  };
})();
