import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

const ROOT = process.cwd();
const ASSETS_DIR = path.join(ROOT, 'assets');

function walk(dir) {
  if (!fs.existsSync(dir)) return [];
  const out = [];
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) out.push(...walk(p));
    else if (!e.name.endsWith('.import')) out.push(p);
  }
  return out;
}

const cc0Map = new Map();
const cc0ManifestPath = path.join(ROOT, 'tools', 'audio', 'cc0_manifest.json');
if (fs.existsSync(cc0ManifestPath)) {
  const cc0 = JSON.parse(fs.readFileSync(cc0ManifestPath, 'utf8'));
  for (const item of cc0.items || []) {
    cc0Map.set(item.path.replace(/\\/g, '/'), item);
  }
}

const pbrMap = new Map();
const pbrManifestPath = path.join(ROOT, 'tools', 'textures', 'polyhaven_manifest.json');
if (fs.existsSync(pbrManifestPath)) {
  const pbr = JSON.parse(fs.readFileSync(pbrManifestPath, 'utf8'));
  for (const item of pbr.items || []) {
    for (const f of item.files || []) {
      pbrMap.set(f.replace(/\\/g, '/'), item);
    }
  }
}

// Keep hand-reviewed provenance for studio assets when regenerating the inventory.
const existing = JSON.parse(fs.readFileSync(path.join(ROOT, 'ASSET_REGISTRY.json'), 'utf8'));
const reviewed = new Map(existing.assets.filter(a => a.sha256 || a.status === 'temporary').map(a => [a.path, a]));
const files = walk(ASSETS_DIR).sort();
let piperVoiceCount = 0;

const assets = files.map((abs) => {
  const rel = path.relative(ROOT, abs).replace(/\\/g, '/');
  const ext = path.extname(rel).toLowerCase();
  const bytes = fs.statSync(abs).size;

  if (reviewed.has(rel)) {
    const prior = reviewed.get(rel);
    if (prior.sha256 && createHash('sha256').update(fs.readFileSync(abs)).digest('hex') !== prior.sha256)
      throw new Error('Update studio revision and provenance for ' + rel);
    if (prior.type === 'voice_ogg') piperVoiceCount++;
    return {...prior, bytes};
  }
  if (rel.startsWith('assets/kits/')) {
    const city = rel.startsWith('assets/kits/downtown/');
    return {
      id: path.basename(rel, ext) + (ext === '.bin' ? '_buffer' : ''), path: rel,
      type: {'.glb': '3d_model_glb', '.gltf': '3d_model_gltf', '.bin': 'gltf_buffer', '.png': 'texture_atlas'}[ext],
      source: city ? 'Downtown City MegaKit Standard' : 'Auto Garage & Gas Station Kit Sampler',
      author: city ? 'Quaternius' : 'Uncredited in supplied sampler',
      license: 'CC0 1.0 Universal', status: 'integrated', bytes,
    };
  }
  if (cc0Map.has(rel)) {
    const c = cc0Map.get(rel);
    return {
      id: c.id,
      path: rel,
      type: 'audio_wav',
      source: c.source,
      source_url: c.source_url,
      author: c.author,
      license: c.license,
      status: 'production_v0.2',
      bytes,
    };
  }
  if (pbrMap.has(rel)) {
    const p = pbrMap.get(rel);
    return {
      id: `${p.slot}_${path.basename(rel, ext)}`,
      path: rel,
      type: 'texture_pbr',
      source: p.source,
      source_url: p.source_url,
      author: p.authors,
      license: p.license,
      status: 'production_v0.2',
      bytes,
    };
  }
  if (rel.startsWith('assets/audio/voice/') && ext === '.ogg') {
    piperVoiceCount++;
    return {
      id: path.basename(rel, ext),
      path: rel,
      type: 'voice_ogg',
      source: 'Rhasspy Piper Neural TTS (en_US ONNX: ryan/amy/joe)',
      license: 'Open-Source Neural Synthesis (MIT / CC0)',
      status: 'production_v0.2',
      bytes,
    };
  }

  const isGlb = ext === '.glb';
  return {
    id: path.basename(rel, ext),
    path: rel,
    type: isGlb ? '3d_model_glb' : 'audio_wav',
    source: isGlb ? 'blender_5.3_procedural_pipeline' : 'node_procedural_synthesis',
    license: 'Original Studio Asset (Requiem to Die For)',
    status: 'production_v0.2',
    bytes,
  };
});

const registry = {
  schema_version: '1.1.0',
  project: 'Requiem to Die For',
  last_updated: new Date().toISOString().slice(0, 10),
  voice_status: {
    offline_neural_ogg_count: piperVoiceCount,
    engine: existing.voice_status.engine,
    web_fallback: 'Browser Web Speech API (window.speechSynthesis via JavaScriptBridge)',
  },
  assets,
};

fs.writeFileSync(path.join(ROOT, 'ASSET_REGISTRY.json'), JSON.stringify(registry, null, 2) + '\n');

// Build LICENSES.md table
const externalRows = [];
for (const c of cc0Map.values()) {
  externalRows.push(`| \`${c.id}\` | [${c.source}](${c.source_url}) | ${c.author} | ${c.license} | Audio field recording, peak-limited to -1.5 dBFS |`);
}
const seenPbr = new Set();
for (const p of pbrMap.values()) {
  if (seenPbr.has(p.slot)) continue;
  seenPbr.add(p.slot);
  externalRows.push(`| \`pbr_${p.slot}\` | [Poly Haven: ${p.name}](${p.source_url}) | ${p.authors} | ${p.license} | ${p.resolution || "1K PBR albedo, normal, roughness maps"} |`);
}

const licensesMd = `# LICENSES.md — Requiem to Die For Asset & Dependency Provenance

Every external, procedural, and generated asset in this repository is tracked in \`ASSET_REGISTRY.json\` and documented here.

## Code & Original Narrative
- **Original GDScript, Tools, Screenplays (Missions 01 & 02), and Design Documents**: Original work created for **Requiem to Die For**.

## Procedural 3D & Synthesized Music Assets
- All procedurally generated 3D characters, vehicles, workshop equipment, and acoustic music cues produced by \`tools/blender/\` and \`tools/audio/\` are original studio assets.

## Offline Neural Voice Acting
- **${piperVoiceCount} OGG Voice Lines** synthesized locally using open-source **Rhasspy Piper** (\`en_US-ryan-medium\`, \`en_US-amy-medium\`, \`en_US-joe-medium\`), peak-limited to \`-1.5 dBFS\` via \`ffmpeg\`, with browser **Web Speech API** fallback.

## Puerto Solís environment kits

- **Downtown City MegaKit Standard** by Quaternius. The supplied License_Standard.txt dedicates the models to [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Six models use replacement materials. Two road markings share the original decal atlas in assets/kits/downtown.
- **Auto Garage & Gas Station Kit Sampler**. The supplied LICENSE.txt specifies [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Four recolored models in assets/kits/garage retain the original animations. The game adds a period meter.

## Third-Party Open-Source / CC0 Assets
| Asset ID | Source | Author | License | Notes |
| :--- | :--- | :--- | :--- | :--- |
${externalRows.join('\n')}
`;

const licenseFile = path.join(ROOT, 'LICENSES.md');
const notes = fs.readFileSync(licenseFile, 'utf8').match(/^## Chapter I airport preview[\s\S]*/m);
fs.writeFileSync(licenseFile, licensesMd.trimEnd() + '\n' + (notes ? '\n' + notes[0] : ''));
console.log(`Synced ASSET_REGISTRY.json (${assets.length} total assets, ${piperVoiceCount} Piper voice OGGs) and LICENSES.md.`);
