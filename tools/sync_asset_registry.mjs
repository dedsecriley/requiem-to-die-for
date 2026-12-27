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

const files = walk(ASSETS_DIR).sort();
const assets = files.map((abs) => {
  const rel = path.relative(ROOT, abs).replace(/\\/g, '/');
  const ext = path.extname(rel).toLowerCase();
  const isGlb = ext === '.glb';
  const cc0Info = cc0Map.get(rel);
  if (cc0Info) {
    return {
      id: cc0Info.id,
      path: rel,
      type: 'audio_wav',
      source: cc0Info.source,
      source_url: cc0Info.source_url,
      author: cc0Info.author,
      license: cc0Info.license,
      status: 'production_vertical_slice',
      bytes: fs.statSync(abs).size,
    };
  }
  return {
    id: path.basename(rel, ext),
    path: rel,
    type: isGlb ? '3d_model_glb' : 'audio_wav',
    source: isGlb ? 'blender_5.3_procedural_pipeline' : 'node_procedural_synthesis',
    license: 'Original Studio Asset (Requiem to Die For)',
    status: 'production_vertical_slice',
    bytes: fs.statSync(abs).size,
  };
});

const registry = {
  schema_version: '1.0.0',
  project: 'Requiem to Die For',
  last_updated: new Date().toISOString().slice(0, 10),
  voice_status: {
    web_build: 'Browser-native Web Speech API (window.speechSynthesis via JavaScriptBridge) with per-character pitch/rate profiles',
    desktop_build: 'Synchronized subtitles and facial expression/lip-sync hooks active; dedicated offline neural TTS voice pack planned for Milestone 02',
  },
  assets,
};

fs.writeFileSync(path.join(ROOT, 'ASSET_REGISTRY.json'), JSON.stringify(registry, null, 2) + '\n');

// Update LICENSES.md table with any third-party CC0/CC-BY assets
const thirdParty = assets.filter((a) => a.source_url);
const rows = thirdParty.length
  ? thirdParty.map((a) => `| \`${a.id}\` | [${a.source}](${a.source_url}) | ${a.author} | ${a.license} | Converted & peak-limited to -1.5 dBFS |`).join('\n')
  : '| *(None imported yet)* | — | — | — | — |';

const licensesMd = `# LICENSES.md — Requiem to Die For Asset & Dependency Provenance

Every external, procedural, and generated asset in this repository is tracked in \`ASSET_REGISTRY.json\` and documented here.

## Code & Original Narrative
- **Original GDScript, Tools, Screenplays, and Design Documents**: Original work created for **Requiem to Die For**.

## Procedural 3D & Synthesized Audio Assets
- All procedurally generated meshes, rigs, animations, PBR materials, and synthesized acoustic music cues produced by \`tools/blender/\` and \`tools/audio/\` are original studio assets with full redistribution rights.

## Third-Party Open-Source / CC0 Audio Assets
| Asset ID | Source | Author | License | Notes |
| :--- | :--- | :--- | :--- | :--- |
${rows}

## Voice Synthesis Status
- **WebGL2 Browser Build**: Uses the open-standard **Web Speech API** (\`window.speechSynthesis\`) via Godot \`JavaScriptBridge\` for live spoken dialogue with per-character pitch/rate profiles.
- **Desktop Build**: Retains full synchronized subtitles and facial expression/lip-sync hooks without fabricating pre-recorded voice files.
`;

fs.writeFileSync(path.join(ROOT, 'LICENSES.md'), licensesMd);
console.log(`Synced ASSET_REGISTRY.json (${assets.length} assets, ${thirdParty.length} Wikimedia CC0/CC-BY) and LICENSES.md.`);
