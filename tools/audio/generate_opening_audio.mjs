/**
 * Requiem to Die For — Original Opening Cinematic Audio Synthesizer (Node.js)
 * Generates peak-limited (-1.5 dBFS) 44.1kHz 16-bit WAV cues in cinematics/opening/audio/:
 *   - cello_requiem_motif.wav (original D-minor solo cello & low drone for Sequence 6 Title Reveal)
 *   - heartbeat_tinnitus.wav (muffled heartbeat + gentle tinnitus decay for Sequence 1)
 *   - huey_rotor_loop.wav (authentic 2-blade UH-1 Huey rhythmic blade-slap loop)
 *   - battlefield_ambience.wav (distant muffled rain, valley wind & low rumbles)
 *   - mud_footsteps_flee.wav (wet mud splash & sprint steps)
 *   - climax_scream_cut.wav (dramatic restrained vocal distress cry cutting sharply to silence)
 */

import fs from "node:fs";
import path from "node:path";

const OUT_DIR = path.resolve("cinematics/opening/audio");
fs.mkdirSync(OUT_DIR, { recursive: true });

const SR = 44100;
const PEAK_CEIL = 0.84; // -1.5 dBFS hard peak ceiling

function writeWav(filename, samples) {
  let maxAbs = 0.0001;
  for (let i = 0; i < samples.length; i++) {
    const a = Math.abs(samples[i]);
    if (a > maxAbs) maxAbs = a;
  }
  const scale = maxAbs > PEAK_CEIL ? PEAK_CEIL / maxAbs : 1.0;
  const numSamples = samples.length;
  const buf = Buffer.alloc(44 + numSamples * 2);
  buf.write("RIFF", 0);
  buf.writeUInt32LE(36 + numSamples * 2, 4);
  buf.write("WAVE", 8);
  buf.write("fmt ", 12);
  buf.writeUInt32LE(16, 16);
  buf.writeUInt16LE(1, 20);
  buf.writeUInt16LE(1, 22);
  buf.writeUInt32LE(SR, 24);
  buf.writeUInt32LE(SR * 2, 28);
  buf.writeUInt16LE(2, 32);
  buf.writeUInt16LE(16, 34);
  buf.write("data", 36);
  buf.writeUInt32LE(numSamples * 2, 40);
  for (let i = 0; i < numSamples; i++) {
    const v = Math.max(-1, Math.min(1, samples[i] * scale));
    buf.writeInt16LE(Math.round(v * 32767), 44 + i * 2);
  }
  const out = path.join(OUT_DIR, filename);
  fs.writeFileSync(out, buf);
  console.log(`Generated audio: ${out} (${(numSamples / SR).toFixed(1)}s)`);
}

// 1. Original D-minor Restrained Cello Motif + Low Drone (14.0s)
{
  const dur = 14.0;
  const n = Math.floor(SR * dur);
  const s = new Float32Array(n);
  // Melancholic cello notes (Hz): D3 -> F3 -> E3 -> C3 -> D3 (held)
  const notes = [
    { t0: 0.4, t1: 3.2, f: 146.83 },
    { t0: 3.1, t1: 5.8, f: 174.61 },
    { t0: 5.7, t1: 8.2, f: 164.81 },
    { t0: 8.1, t1: 10.6, f: 130.81 },
    { t0: 10.4, t1: 13.8, f: 146.83 },
  ];
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    // Deep warm D2 drone + faint heartbeat pulse
    let v = 0.18 * Math.sin(2 * Math.PI * 73.42 * t) + 0.08 * Math.sin(2 * Math.PI * 110.0 * t);
    const hb = t % 1.15;
    if (hb < 0.12) v += 0.14 * Math.sin(Math.PI * hb / 0.12) * Math.sin(2 * Math.PI * 52 * hb);
    for (const nt of notes) {
      if (t >= nt.t0 && t <= nt.t1) {
        const lt = t - nt.t0;
        const len = nt.t1 - nt.t0;
        const env = Math.min(1, lt / 0.45) * Math.min(1, (len - lt) / 0.55);
        const vib = 1.0 + 0.004 * Math.sin(2 * Math.PI * 5.2 * lt);
        const f = nt.f * vib;
        // Bowed cello harmonic series (rich 1st, 2nd, 3rd, 5th harmonics)
        const bow = 0.55 * Math.sin(2 * Math.PI * f * t)
          + 0.28 * Math.sin(2 * Math.PI * f * 2 * t)
          + 0.14 * Math.sin(2 * Math.PI * f * 3 * t)
          + 0.05 * Math.sin(2 * Math.PI * f * 5 * t);
        v += bow * env * 0.48;
      }
    }
    const fadeOut = Math.min(1, (dur - t) / 1.2);
    s[i] = v * Math.min(1, t / 0.6) * fadeOut;
  }
  writeWav("cello_requiem_motif.wav", s);
}

// 2. Muffled Heartbeat & Gentle Tinnitus Decay (8.0s)
{
  const dur = 8.0;
  const n = Math.floor(SR * dur);
  const s = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    const tinEnv = Math.max(0, 1.0 - t / 7.2) * 0.07; // Restrained, non-piercing 2.6kHz ring
    let v = tinEnv * Math.sin(2 * Math.PI * 2650 * t);
    const cyc = t % 0.92;
    if (cyc < 0.10) v += 0.42 * Math.sin(Math.PI * cyc / 0.10) * Math.sin(2 * Math.PI * 58 * cyc);
    else if (cyc > 0.18 && cyc < 0.27) v += 0.26 * Math.sin(Math.PI * (cyc - 0.18) / 0.09) * Math.sin(2 * Math.PI * 48 * (cyc - 0.18));
    s[i] = v;
  }
  writeWav("heartbeat_tinnitus.wav", s);
}

// 3. UH-1 Huey 2-Blade Rotor Slap Loop (6.0s)
{
  const dur = 6.0;
  const n = Math.floor(SR * dur);
  const s = new Float32Array(n);
  let lp = 0;
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    const chop = Math.pow(0.5 + 0.5 * Math.sin(2 * Math.PI * 10.8 * t), 3.0);
    const noise = (Math.random() * 2 - 1);
    lp = lp * 0.88 + noise * 0.12;
    const turbine = 0.08 * Math.sin(2 * Math.PI * 420 * t);
    s[i] = (lp * (0.25 + 0.75 * chop) * 0.8 + turbine) * 0.65;
  }
  writeWav("huey_rotor_loop.wav", s);
}

// 4. Battlefield Rain, Distant Thunder & Valley Wind (12.0s)
{
  const dur = 12.0;
  const n = Math.floor(SR * dur);
  const s = new Float32Array(n);
  let lp1 = 0, lp2 = 0;
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    const wn = Math.random() * 2 - 1;
    lp1 = lp1 * 0.96 + wn * 0.04;
    lp2 = lp2 * 0.992 + wn * 0.008;
    const rumble = (Math.sin(2 * Math.PI * 0.22 * t) > 0.6) ? lp2 * 2.2 : lp2 * 0.7;
    s[i] = (lp1 * 0.45 + rumble * 0.55) * 0.65;
  }
  writeWav("battlefield_ambience.wav", s);
}

// 5. Wet Mud Footsteps & Exertion Breath (6.0s)
{
  const dur = 6.0;
  const n = Math.floor(SR * dur);
  const s = new Float32Array(n);
  let lp = 0;
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    const wn = Math.random() * 2 - 1;
    lp = lp * 0.82 + wn * 0.18;
    const step = t % 0.38;
    const splash = step < 0.11 ? Math.sin(Math.PI * step / 0.11) * lp * 0.75 : 0;
    const breath = Math.pow(Math.max(0, Math.sin(2 * Math.PI * 0.85 * t)), 2) * lp * 0.22;
    s[i] = splash + breath;
  }
  writeWav("mud_footsteps_flee.wav", s);
}

// 6. Climax Fall Impact & Sharp Cut-to-Silence Sting (2.2s)
{
  const dur = 2.2;
  const n = Math.floor(SR * dur);
  const s = new Float32Array(n);
  let lp = 0;
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    const wn = Math.random() * 2 - 1;
    lp = lp * 0.90 + wn * 0.10;
    if (t < 1.35) {
      const f = 310 - t * 65;
      const vocal = (Math.sin(2 * Math.PI * f * t) + 0.5 * Math.sin(2 * Math.PI * f * 2 * t) + 0.3 * lp) * Math.min(1, t / 0.12);
      const thud = t < 0.25 ? Math.sin(2 * Math.PI * 55 * t) * (1 - t / 0.25) * 0.8 : 0;
      s[i] = (vocal * 0.38 + thud * 0.55);
    } else {
      // Sharp decay into silence for Sequence 6
      s[i] = lp * Math.max(0, 1.0 - (t - 1.35) / 0.25) * 0.15;
    }
  }
  writeWav("climax_scream_cut.wav", s);
}
