import fs from 'node:fs';
import path from 'node:path';

const URL = 'https://raw.githubusercontent.com/makehumancommunity/makehuman/master/makehuman/data/3dobjs/base.obj';
const OUT = path.join(process.cwd(), 'assets', 'source_meshes', 'makehuman_base.obj');

async function main() {
  fs.mkdirSync(path.dirname(OUT), { recursive: true });
  console.log('Downloading official MakeHuman CC0 base human mesh...');
  const res = await fetch(URL, { redirect: 'follow' });
  if (!res.ok) throw new Error(`HTTP ${res.status} downloading ${URL}`);
  const text = await res.text();
  fs.writeFileSync(OUT, text, 'utf8');
  const vCount = (text.match(/^v /gm) || []).length;
  const fCount = (text.match(/^f /gm) || []).length;
  const vtCount = (text.match(/^vt /gm) || []).length;
  console.log(`Saved ${OUT} (${(text.length / 1024).toFixed(1)} KB | ${vCount} verts, ${vtCount} UVs, ${fCount} faces)`);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
