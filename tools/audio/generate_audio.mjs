import fs from 'node:fs';
import path from 'node:path';

const SAMPLE_RATE = 44100;

function writeWav(outPath, samples) {
  fs.mkdirSync(path.dirname(outPath), { recursive: true });
  const numSamples = samples.length;
  const buffer = Buffer.alloc(44 + numSamples * 2);

  buffer.write('RIFF', 0);
  buffer.writeUInt32LE(36 + numSamples * 2, 4);
  buffer.write('WAVE', 8);
  buffer.write('fmt ', 12);
  buffer.writeUInt32LE(16, 16);
  buffer.writeUInt16LE(1, 20); // PCM
  buffer.writeUInt16LE(1, 22); // Mono
  buffer.writeUInt32LE(SAMPLE_RATE, 24);
  buffer.writeUInt32LE(SAMPLE_RATE * 2, 28);
  buffer.writeUInt16LE(2, 32);
  buffer.writeUInt16LE(16, 34);
  buffer.write('data', 36);
  buffer.writeUInt32LE(numSamples * 2, 40);

  // Accessibility peak limiter: clamp safely below -2 dBFS (0.78)
  for (let i = 0; i < numSamples; i++) {
    const s = Math.max(-0.75, Math.min(0.75, samples[i]));
    buffer.writeInt16LE(Math.round(s * 32767), 44 + i * 2);
  }
  fs.writeFileSync(outPath, buffer);
  console.log(`Generated audio: ${outPath}`);
}

function pluckedNote(freq, durationSec, amp = 0.28) {
  const n = Math.floor(durationSec * SAMPLE_RATE);
  const out = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    const t = i / SAMPLE_RATE;
    const env = Math.min(1.0, t / 0.015) * Math.exp(-t * 2.4);
    out[i] = amp * env * (
      0.65 * Math.sin(2 * Math.PI * freq * t) +
      0.25 * Math.sin(2 * Math.PI * freq * 2 * t) * Math.exp(-t * 4.0) +
      0.10 * Math.sin(2 * Math.PI * freq * 3 * t) * Math.exp(-t * 6.0)
    );
  }
  return out;
}

function mixInto(dest, src, offsetSec) {
  const start = Math.floor(offsetSec * SAMPLE_RATE);
  for (let i = 0; i < src.length && start + i < dest.length; i++) {
    dest[start + i] += src[i];
  }
}

function genAcousticTheme(filename, chordSeq, tempoSec = 0.48) {
  const totalSec = chordSeq.length * 4 * tempoSec + 2.0;
  const buf = new Float32Array(Math.floor(totalSec * SAMPLE_RATE));
  let cursor = 0.2;
  for (const chord of chordSeq) {
    // Soft warm string pad underneath
    const padLen = Math.floor(4 * tempoSec * SAMPLE_RATE);
    const padStart = Math.floor(cursor * SAMPLE_RATE);
    for (let i = 0; i < padLen && padStart + i < buf.length; i++) {
      const t = i / SAMPLE_RATE;
      const env = Math.sin(Math.PI * (i / padLen));
      buf[padStart + i] += 0.06 * env * Math.sin(2 * Math.PI * (chord[0] * 0.5) * t);
    }
    for (const freq of chord) {
      mixInto(buf, pluckedNote(freq, 1.8, 0.22), cursor);
      cursor += tempoSec;
    }
  }
  writeWav(path.join('assets/audio/music', filename), buf);
}

function genSoftPiano(filename) {
  const chords = [
    [293.66, 369.99, 440.0], // D major
    [246.94, 293.66, 369.99], // B minor
    [196.00, 246.94, 293.66], // G major
    [220.00, 277.18, 329.63], // A major
  ];
  const totalSec = 16.0;
  const buf = new Float32Array(Math.floor(totalSec * SAMPLE_RATE));
  chords.forEach((ch, idx) => {
    const start = idx * 3.8 + 0.2;
    for (const f of ch) {
      mixInto(buf, pluckedNote(f, 3.6, 0.14), start);
    }
  });
  writeWav(path.join('assets/audio/music', filename), buf);
}

function genNightmarePad(filename) {
  const totalSec = 12.0;
  const buf = new Float32Array(Math.floor(totalSec * SAMPLE_RATE));
  for (let i = 0; i < buf.length; i++) {
    const t = i / SAMPLE_RATE;
    const env = Math.min(1, t / 1.5) * Math.min(1, (totalSec - t) / 1.5);
    buf[i] = 0.14 * env * (
      0.6 * Math.sin(2 * Math.PI * 73.42 * t) +
      0.4 * Math.sin(2 * Math.PI * 110.0 * t + 0.5 * Math.sin(t * 0.6))
    );
  }
  writeWav(path.join('assets/audio/music', filename), buf);
}

function genAmbience(filename, mode) {
  const totalSec = 10.0;
  const buf = new Float32Array(Math.floor(totalSec * SAMPLE_RATE));
  let lp = 0.0;
  const alpha = mode === 'waves' ? 0.04 : (mode === 'rain' ? 0.09 : 0.02);
  for (let i = 0; i < buf.length; i++) {
    const t = i / SAMPLE_RATE;
    const white = Math.random() * 2 - 1;
    lp = lp + alpha * (white - lp);
    let mod = 1.0;
    if (mode === 'waves') mod = 0.45 + 0.55 * (0.5 + 0.5 * Math.sin(2 * Math.PI * 0.18 * t));
    else if (mode === 'interior') mod = 0.25 + 0.1 * Math.sin(2 * Math.PI * 1.6 * t);
    else if (mode === 'rain') mod = 0.55;
    buf[i] = lp * mod * 0.42;
  }
  writeWav(path.join('assets/audio/ambience', filename), buf);
}

// Generate restrained original music & coastal ambience
genAcousticTheme('warsaw_main_theme.wav', [
  [293.66, 369.99, 440.0, 587.33],
  [246.94, 369.99, 440.0, 493.88],
  [196.00, 293.66, 369.99, 440.0],
  [220.00, 329.63, 440.0, 554.37],
], 0.52);

genAcousticTheme('puerto_solis_radio_1976.wav', [
  [261.63, 329.63, 392.0, 523.25],
  [220.00, 261.63, 329.63, 440.0],
  [174.61, 220.00, 261.63, 349.23],
  [196.00, 246.94, 293.66, 392.0],
], 0.36);

genSoftPiano('warsaw_soft_piano.wav');
genNightmarePad('nightmare_pad_soft.wav');
if (!fs.existsSync('assets/audio/ambience/coastal_waves.wav')) genAmbience('coastal_waves.wav', 'waves');
genAmbience('interior_quiet.wav', 'interior');
if (!fs.existsSync('assets/audio/ambience/monsoon_rain.wav')) genAmbience('monsoon_rain.wav', 'rain');

// Synthesize 1974 classic sedan idle hum & crisp pavement footstep if not fetched
if (!fs.existsSync('assets/audio/sfx/car_engine_1974.wav')) {
  const n = Math.floor(6.0 * SAMPLE_RATE);
  const buf = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    const t = i / SAMPLE_RATE;
    buf[i] = 0.20 * (
      0.55 * Math.sin(2 * Math.PI * 52.0 * t) +
      0.30 * Math.sin(2 * Math.PI * 104.0 * t) +
      0.15 * Math.sin(2 * Math.PI * 156.0 * t)
    ) * (0.9 + 0.1 * Math.sin(2 * Math.PI * 6.5 * t));
  }
  writeWav('assets/audio/sfx/car_engine_1974.wav', buf);
}

if (!fs.existsSync('assets/audio/sfx/footstep_walk.wav')) {
  const n = Math.floor(0.18 * SAMPLE_RATE);
  const buf = new Float32Array(n);
  let lp = 0.0;
  for (let i = 0; i < n; i++) {
    const t = i / SAMPLE_RATE;
    const env = Math.exp(-t * 36.0);
    lp = lp + 0.25 * ((Math.random() * 2 - 1) - lp);
    buf[i] = env * (0.45 * lp + 0.35 * Math.sin(2 * Math.PI * 130.0 * t));
  }
  writeWav('assets/audio/sfx/footstep_walk.wav', buf);
}
