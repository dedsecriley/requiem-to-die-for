import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

const ROOT = process.cwd();
let errors = [];
let warnings = [];

const REQUIRED_DOCS = [
  'AGENTS.md',
  'GAME_DESIGN.md',
  'CHARACTER_BIBLE.md',
  'STORY_BIBLE.md',
  'WORLD_BIBLE.md',
  'CINEMATIC_DIRECTION.md',
  'ROADMAP.md',
  'ARCHITECTURE.md',
  'ASSET_REGISTRY.json',
  'LICENSES.md',
  'PERFORMANCE_BUDGET.md',
  'TEST_PLAN.md',
  'PROGRESS.md',
  'narrative/missions/mission_01_prelude_before_storm.md',
  'data/campaign/campaign_manifest.json',
];

for (const doc of REQUIRED_DOCS) {
  const full = path.join(ROOT, doc);
  if (!fs.existsSync(full) || fs.statSync(full).size === 0) {
    errors.push(`Missing or empty required document: ${doc}`);
  }
}

const REQUIRED_DIALOGUE_FIELDS = [
  'dialogue_id',
  'character_id',
  'spoken_text',
  'subtitle_text',
  'emotion',
  'vocal_intensity',
  'delivery_speed',
  'pause_duration',
  'facial_expression',
  'gesture',
  'camera_ref',
  'audio_resource',
  'localization_key',
  'cinematic_event_trigger',
];

const FORBIDDEN_WILHELM_TERMS = [
  /\bfuck\b/i,
  /\bshit\b/i,
  /\bbitch\b/i,
  /\basshole\b/i,
  /\bdamn\b/i,
  /\bhell\b/i,
  /\bbastard\b/i,
];

const seenDialogueIds = new Set();

function walkJson(dir) {
  if (!fs.existsSync(dir)) return [];
  const results = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, entry.name);
    if (entry.isDirectory()) results.push(...walkJson(p));
    else if (entry.name.endsWith('.json')) results.push(p);
  }
  return results;
}

for (const file of walkJson(path.join(ROOT, 'data/dialogue'))) {
  const rel = path.relative(ROOT, file);
  const parsed = JSON.parse(fs.readFileSync(file, 'utf8'));
  if (!Array.isArray(parsed.lines)) {
    errors.push(`${rel}: missing 'lines' array`);
    continue;
  }
  for (const line of parsed.lines) {
    for (const field of REQUIRED_DIALOGUE_FIELDS) {
      if (!(field in line)) {
        errors.push(`${rel}: line ${line.dialogue_id || '?'} missing field '${field}'`);
      }
    }
    if (seenDialogueIds.has(line.dialogue_id)) {
      errors.push(`${rel}: duplicate dialogue_id '${line.dialogue_id}'`);
    }
    seenDialogueIds.add(line.dialogue_id);

    if (line.character_id === 'char_wilhelm') {
      for (const rx of FORBIDDEN_WILHELM_TERMS) {
        if (rx.test(line.spoken_text) || rx.test(line.subtitle_text)) {
          errors.push(`${rel}: canonical Wilhelm rule violation in ${line.dialogue_id}`);
        }
      }
    }
  }
}

// Validate ambient dialogue
for (const file of walkJson(path.join(ROOT, 'data/ambient_dialogue'))) {
  const rel = path.relative(ROOT, file);
  const parsed = JSON.parse(fs.readFileSync(file, 'utf8'));
  for (const pool of parsed.pools || []) {
    for (const line of pool.lines || []) {
      for (const rx of FORBIDDEN_WILHELM_TERMS) {
        if (rx.test(line.wilhelm_reply || '')) {
          errors.push(`${rel}: canonical Wilhelm rule violation in ${line.dialogue_id}`);
        }
      }
    }
  }
}

// Validate cinematics reference valid dialogue IDs and end_state
for (const file of walkJson(path.join(ROOT, 'data/cinematics'))) {
  const rel = path.relative(ROOT, file);
  const parsed = JSON.parse(fs.readFileSync(file, 'utf8'));
  if (!parsed.end_state) {
    errors.push(`${rel}: missing end_state for deterministic skip restoration`);
  }
  for (const beat of parsed.beats || []) {
    if (beat.dialogue_id && !seenDialogueIds.has(beat.dialogue_id)) {
      errors.push(`${rel}: beat '${beat.id}' references unknown dialogue_id '${beat.dialogue_id}'`);
    }
  }
}

// Validate ASSET_REGISTRY.json
const registryPath = path.join(ROOT, 'ASSET_REGISTRY.json');
if (fs.existsSync(registryPath)) {
  const reg = JSON.parse(fs.readFileSync(registryPath, 'utf8'));
  const registeredPaths = new Set((reg.assets || []).map((a) => a.path.replace(/\\/g, '/')));
  if (reg.total_assets !== reg.assets.length) errors.push('Asset count mismatch');
  const ids = new Set(), paths = new Set(), hashes = new Map();
  for (const entry of [...reg.assets, ...(reg.runtime_assets || [])]) {
    const key = entry.path.replaceAll('\\', '/').toLowerCase();
    if (ids.has(entry.id)) errors.push('Duplicate asset ID: ' + entry.id);
    if (paths.has(key)) errors.push('Duplicate asset path: ' + entry.path);
    ids.add(entry.id);
    paths.add(key);
    if (!fs.existsSync(path.join(ROOT, entry.path))) errors.push('Missing asset: ' + entry.path);
  }
  const assetsDir = path.join(ROOT, 'assets');
  if (fs.existsSync(assetsDir)) {
    const walkFiles = (d) => {
      const out = [];
      for (const e of fs.readdirSync(d, { withFileTypes: true })) {
        const p = path.join(d, e.name);
        if (e.isDirectory()) out.push(...walkFiles(p));
        else if (!e.name.endsWith('.import')) out.push(path.relative(ROOT, p).replace(/\\/g, '/'));
      }
      return out;
    };
    for (const assetFile of walkFiles(assetsDir)) {
      const hash = createHash('sha256').update(fs.readFileSync(path.join(ROOT, assetFile))).digest('hex');
      if (!assetFile.endsWith('_Sushi_Atlas.png')) {
        if (hashes.has(hash)) errors.push(`Duplicate asset content: ${hashes.get(hash)} and ${assetFile}`);
        hashes.set(hash, assetFile);
      }
      if (!registeredPaths.has(assetFile)) {
        errors.push(`Unregistered asset file: ${assetFile}`);
      }
    }
  }
}

console.log(`Requiem to Die For Project Validation: ${seenDialogueIds.size} dialogue lines checked.`);
if (warnings.length) {
  console.warn(`Warnings (${warnings.length}):`);
  for (const w of warnings) console.warn(`  - ${w}`);
}
if (errors.length) {
  console.error(`Errors (${errors.length}):`);
  for (const e of errors) console.error(`  - ${e}`);
  process.exit(1);
}
console.log('ALL VALIDATION CHECKS PASSED.');
