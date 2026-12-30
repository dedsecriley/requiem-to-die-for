import fs from 'node:fs';
import path from 'node:path';

const USER_AGENT = 'RequiemToDieForGameStudio/1.0 (https://github.com/dedsecriley/requiem-to-die-for)';
const OUT_ROOT = path.join(process.cwd(), 'assets', 'textures', 'pbr');

const TARGET_KEYWORDS = [
  { slot: 'coastal_asphalt', keywords: ['asphalt'] },
  { slot: 'coastal_sand', keywords: ['sand'] },
  { slot: 'wood_planks', keywords: ['wood_planks', 'wood_floor', 'planks'] },
  { slot: 'workshop_concrete', keywords: ['concrete', 'cinder'] },
];

async function fetchJson(url) {
  const res = await fetch(url, { headers: { 'User-Agent': USER_AGENT } });
  if (!res.ok) throw new Error(`HTTP ${res.status} for ${url}`);
  return res.json();
}

async function downloadFile(url, destPath) {
  fs.mkdirSync(path.dirname(destPath), { recursive: true });
  const res = await fetch(url, { headers: { 'User-Agent': USER_AGENT } });
  if (!res.ok) throw new Error(`Download HTTP ${res.status} for ${url}`);
  fs.writeFileSync(destPath, Buffer.from(await res.arrayBuffer()));
}

async function main() {
  console.log('Querying Poly Haven CC0 Texture API...');
  const allAssets = await fetchJson('https://api.polyhaven.com/assets?t=textures');
  const entries = Object.entries(allAssets);
  // Preserve separately prepared maps, including the Blender package.
  const manifestPath = path.join(ROOT, 'tools', 'textures', 'polyhaven_manifest.json');
  const manifest = fs.existsSync(manifestPath)
    ? JSON.parse(fs.readFileSync(manifestPath, 'utf8')).items : [];

  for (const target of TARGET_KEYWORDS) {
    const match = entries.find(([id, meta]) => {
      const hay = `${id} ${(meta.tags || []).join(' ')} ${(meta.categories || []).join(' ')}`.toLowerCase();
      return target.keywords.some((kw) => hay.includes(kw));
    });
    if (!match) {
      console.warn(`No Poly Haven texture matched ${target.slot}`);
      continue;
    }
    const [assetId, meta] = match;
    console.log(`Selected CC0 texture for ${target.slot}: ${assetId} (${meta.name})`);
    const files = await fetchJson(`https://api.polyhaven.com/files/${assetId}`);

    const mapTypes = [
      { key: 'Diffuse', outName: 'albedo.jpg' },
      { key: 'nor_gl', outName: 'normal.jpg' },
      { key: 'Rough', outName: 'roughness.jpg' },
    ];

    const savedFiles = [];
    for (const m of mapTypes) {
      const info = files?.[m.key]?.['1k']?.jpg || files?.[m.key]?.['1k']?.png;
      if (!info?.url) continue;
      const ext = info.url.endsWith('.png') ? '.png' : '.jpg';
      const rel = `assets/textures/pbr/${target.slot}/${m.outName.replace('.jpg', ext)}`;
      await downloadFile(info.url, path.join(process.cwd(), rel));
      savedFiles.push(rel);
      console.log(`  Downloaded ${rel}`);
    }

    const previous = manifest.findIndex(item => item.slot === target.slot);
    if (previous !== -1) manifest.splice(previous, 1);
    manifest.push({
      slot: target.slot,
      asset_id: assetId,
      name: meta.name,
      authors: Object.keys(meta.authors || {}).join(', ') || 'Poly Haven',
      license: 'CC0 1.0 Public Domain',
      source: 'Poly Haven Open API',
      source_url: `https://polyhaven.com/a/${assetId}`,
      files: savedFiles,
    });
  }

  fs.mkdirSync(path.join(process.cwd(), 'tools', 'textures'), { recursive: true });
  fs.writeFileSync(
    path.join(process.cwd(), 'tools', 'textures', 'polyhaven_manifest.json'),
    JSON.stringify({ fetched_at: new Date().toISOString(), items: manifest }, null, 2) + '\n'
  );
  console.log(`Poly Haven CC0 PBR fetch complete: ${manifest.length}/${TARGET_KEYWORDS.length} material sets.`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
