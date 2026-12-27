import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';

const USER_AGENT = 'RequiemToDieForGameStudio/1.0 (https://github.com/pathakanurag437-droid/requiem-to-die-for)';

const TARGETS = [
  {
    id: 'coastal_waves_cc',
    query: 'ocean waves',
    outRel: 'assets/audio/ambience/coastal_waves.wav',
    maxSec: 12,
    gainDb: -4,
  },
  {
    id: 'monsoon_rain_cc',
    query: 'rain',
    outRel: 'assets/audio/ambience/monsoon_rain.wav',
    maxSec: 10,
    gainDb: -6,
  },
  {
    id: 'car_engine_1974_cc',
    query: 'car engine',
    outRel: 'assets/audio/sfx/car_engine_1974.wav',
    maxSec: 8,
    gainDb: -8,
  },
  {
    id: 'footstep_walk_cc',
    query: 'footsteps',
    outRel: 'assets/audio/sfx/footstep_walk.wav',
    maxSec: 1.2,
    gainDb: -6,
  },
  {
    id: 'door_latch_cc',
    query: 'door closing',
    outRel: 'assets/audio/sfx/door_latch.wav',
    maxSec: 1.5,
    gainDb: -4,
  },
];

async function searchWikimediaCC0(query) {
  const url = new URL('https://commons.wikimedia.org/w/api.php');
  url.searchParams.set('action', 'query');
  url.searchParams.set('format', 'json');
  url.searchParams.set('generator', 'search');
  url.searchParams.set('gsrnamespace', '6');
  url.searchParams.set('gsrsearch', `${query} filetype:audio`);
  url.searchParams.set('gsrlimit', '20');
  url.searchParams.set('prop', 'imageinfo');
  url.searchParams.set('iiprop', 'url|mime|extmetadata|size');

  const res = await fetch(url, { headers: { 'User-Agent': USER_AGENT } });
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  const data = await res.json();
  const pages = Object.values(data?.query?.pages || {});

  for (const page of pages) {
    const info = page?.imageinfo?.[0];
    if (!info || !info.url) continue;
    const mime = info.mime || '';
    if (!mime.startsWith('audio/') && !mime.includes('ogg')) continue;
    if ((info.size || 0) > 8 * 1024 * 1024) continue;

    const meta = info.extmetadata || {};
    const licShort = (meta.LicenseShortName?.value || '').trim();
    const isPermissive = /^(CC0|Public domain|CC BY)/i.test(licShort) && !/NC|ND/i.test(licShort);
    if (!isPermissive) continue;

    return {
      title: page.title,
      url: info.url,
      descriptionUrl: info.descriptionurl || '',
      license: licShort,
      author: (meta.Artist?.value || 'Wikimedia Commons Contributor').replace(/<[^>]+>/g, '').trim().slice(0, 120),
    };
  }
  return null;
}

async function downloadAndConvert(item, target) {
  const tmpDir = path.join(process.cwd(), 'tools', 'audio', 'tmp');
  fs.mkdirSync(tmpDir, { recursive: true });
  const ext = path.extname(new URL(item.url).pathname) || '.ogg';
  const tmpFile = path.join(tmpDir, `${target.id}${ext}`);

  const res = await fetch(item.url, { headers: { 'User-Agent': USER_AGENT } });
  if (!res.ok) throw new Error(`Download failed HTTP ${res.status}`);
  const arrBuf = await res.arrayBuffer();
  fs.writeFileSync(tmpFile, Buffer.from(arrBuf));

  const outFull = path.join(process.cwd(), target.outRel);
  fs.mkdirSync(path.dirname(outFull), { recursive: true });

  // Peak-limit to -1.5 dBFS for accessibility & convert to Godot-ready 44.1kHz mono WAV
  execFileSync('ffmpeg', [
    '-y',
    '-i', tmpFile,
    '-t', String(target.maxSec),
    '-ac', '1',
    '-ar', '44100',
    '-af', `volume=${target.gainDb}dB,alimiter=limit=0.82`,
    outFull,
  ], { stdio: 'ignore' });

  fs.rmSync(tmpFile, { force: true });
  return outFull;
}

async function main() {
  const manifest = [];
  for (const target of TARGETS) {
    try {
      console.log(`Searching Wikimedia Commons API for: ${target.query}`);
      const match = await searchWikimediaCC0(target.query);
      if (!match) {
        console.warn(`  No permissive CC0/CC-BY audio match found for ${target.id}; keeping fallback.`);
        continue;
      }
      await downloadAndConvert(match, target);
      console.log(`  Acquired [${match.license}] ${match.title} -> ${target.outRel}`);
      manifest.push({
        id: target.id,
        path: target.outRel,
        source: 'Wikimedia Commons Open API',
        source_url: match.descriptionUrl || match.url,
        author: match.author,
        license: match.license,
      });
    } catch (err) {
      console.warn(`  Skipped ${target.id}: ${err.message}`);
    }
  }

  fs.rmSync(path.join(process.cwd(), 'tools', 'audio', 'tmp'), { recursive: true, force: true });
  fs.writeFileSync(
    path.join(process.cwd(), 'tools', 'audio', 'cc0_manifest.json'),
    JSON.stringify({ fetched_at: new Date().toISOString(), items: manifest }, null, 2) + '\n'
  );
  console.log(`CC0 audio fetch complete: ${manifest.length}/${TARGETS.length} acquired from Wikimedia Commons.`);
}

main();
