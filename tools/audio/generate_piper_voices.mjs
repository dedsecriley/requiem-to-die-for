import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';

const CACHE_DIR = path.join(process.cwd(), '.tools_cache', 'piper');
const PIPER_ZIP_URL = 'https://github.com/rhasspy/piper/releases/download/2023.11.14-2/piper_windows_amd64.zip';
const HF_BASE = 'https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/en/en_US';

const MODELS = {
  ryan: {
    onnx: `${HF_BASE}/ryan/medium/en_US-ryan-medium.onnx`,
    json: `${HF_BASE}/ryan/medium/en_US-ryan-medium.onnx.json`,
  },
  amy: {
    onnx: `${HF_BASE}/amy/medium/en_US-amy-medium.onnx`,
    json: `${HF_BASE}/amy/medium/en_US-amy-medium.onnx.json`,
  },
  joe: {
    onnx: `${HF_BASE}/joe/medium/en_US-joe-medium.onnx`,
    json: `${HF_BASE}/joe/medium/en_US-joe-medium.onnx.json`,
  },
};

function pickVoiceForCharacter(characterId) {
  if (characterId === 'char_wilhelm') return 'ryan';
  if (['char_elena', 'char_receptionist', 'char_shopkeeper_market'].includes(characterId)) return 'amy';
  return 'joe';
}

async function downloadFile(url, dest) {
  if (fs.existsSync(dest) && fs.statSync(dest).size > 1000) return;
  fs.mkdirSync(path.dirname(dest), { recursive: true });
  console.log(`Downloading ${path.basename(dest)}...`);
  const res = await fetch(url, { redirect: 'follow' });
  if (!res.ok) throw new Error(`HTTP ${res.status} downloading ${url}`);
  fs.writeFileSync(dest, Buffer.from(await res.arrayBuffer()));
}

async function ensurePiper() {
  fs.mkdirSync(CACHE_DIR, { recursive: true });
  const piperExe = path.join(CACHE_DIR, 'piper', 'piper.exe');
  if (!fs.existsSync(piperExe)) {
    const zipPath = path.join(CACHE_DIR, 'piper_windows_amd64.zip');
    await downloadFile(PIPER_ZIP_URL, zipPath);
    execFileSync('powershell', [
      '-NoProfile', '-Command',
      `Expand-Archive -Path '${zipPath}' -DestinationPath '${CACHE_DIR}' -Force`,
    ], { stdio: 'inherit' });
  }

  for (const [key, urls] of Object.entries(MODELS)) {
    await downloadFile(urls.onnx, path.join(CACHE_DIR, 'models', `${key}.onnx`));
    await downloadFile(urls.json, path.join(CACHE_DIR, 'models', `${key}.onnx.json`));
  }
  return piperExe;
}

function collectDialogueLines() {
  const files = [
    'data/dialogue/mission_01/prologue.json',
    'data/dialogue/mission_01/epilogue.json',
    'data/dialogue/mission_02/prologue.json',
    'data/dialogue/mission_02/epilogue.json',
  ];
  const all = [];
  for (const rel of files) {
    const full = path.join(process.cwd(), rel);
    if (!fs.existsSync(full)) continue;
    const parsed = JSON.parse(fs.readFileSync(full, 'utf8'));
    for (const line of parsed.lines || []) {
      all.push(line);
    }
  }
  return all;
}

async function main() {
  const piperExe = await ensurePiper();
  const lines = collectDialogueLines();
  const tmpWav = path.join(CACHE_DIR, 'tmp_line.wav');
  let generated = 0;

  for (const line of lines) {
    const resPath = String(line.audio_resource || '');
    if (!resPath.startsWith('res://')) continue;
    const relOut = resPath.replace(/^res:\/\//, '');
    const outFull = path.join(process.cwd(), relOut);
    fs.mkdirSync(path.dirname(outFull), { recursive: true });

    const voiceKey = pickVoiceForCharacter(line.character_id);
    const modelPath = path.join(CACHE_DIR, 'models', `${voiceKey}.onnx`);
    const lengthScale = (1.0 / Math.max(0.75, Math.min(1.2, Number(line.delivery_speed || 1.0)))).toFixed(2);

    execFileSync(piperExe, [
      '--model', modelPath,
      '--length_scale', lengthScale,
      '--output_file', tmpWav,
    ], {
      input: String(line.spoken_text || '') + '\n',
      stdio: ['pipe', 'ignore', 'ignore'],
    });

    // Convert to compact OGG Vorbis with accessibility peak limiter (-1.5 dBFS)
    execFileSync('ffmpeg', [
      '-y', '-i', tmpWav,
      '-ac', '1', '-ar', '22050',
      '-af', 'alimiter=limit=0.82',
      '-c:a', 'libvorbis', '-q:a', '3',
      outFull,
    ], { stdio: 'ignore' });

    generated++;
  }

  fs.rmSync(tmpWav, { force: true });
  console.log(`Piper Neural TTS complete: ${generated}/${lines.length} original OGG voice lines generated.`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
