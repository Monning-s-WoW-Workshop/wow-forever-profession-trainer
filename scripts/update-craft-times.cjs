// Run this when updating the guide spell list or Forever client build, then run
// build-addon.cjs. An optional directory supplies the same four DB2 CSV exports offline.
const { readFile, writeFile } = require('node:fs/promises');
const { resolve, join } = require('node:path');
const build = '1.60.1.71139';
const bookPath = resolve(__dirname, '../data/guide-recipe-book.json');
const skillLines = { Alchemy: 171, Blacksmithing: 164, Enchanting: 333, Engineering: 202,
  Leatherworking: 165, Tailoring: 197, Cooking: 185, 'First Aid': 129 };

async function table(name, ...columns) {
  let csv;
  if (process.argv[2]) {
    csv = await readFile(join(process.argv[2], name + '.csv'), 'utf8');
  } else {
    const response = await fetch('https://wago.tools/db2/' + name + '/csv?build=' + build);
    if (!response.ok) throw Error(name + ' export returned HTTP ' + response.status);
    csv = await response.text();
  }
  const [header, ...lines] = csv.trim().split(/\r?\n/);
  const indices = columns.map(column => header.split(',').indexOf(column));
  if (indices.includes(-1)) throw Error('Missing column in ' + name + ': ' + columns.join(', '));
  return lines.map(line => {
    const fields = [...(',' + line).matchAll(/,(?:"((?:[^"]|"")*)"|([^,]*))/g)]
      .map(match => match[1]?.replaceAll('""', '"') ?? match[2]);
    return indices.map(index => fields[index]);
  });
}

async function update() {
  const original = await readFile(bookPath, 'utf8');
  const book = JSON.parse(original);
  const [names, abilities, misc, times] = await Promise.all([
    table('SpellName', 'ID', 'Name_lang'),
    table('SkillLineAbility', 'SkillLine', 'Spell'),
    table('SpellMisc', 'SpellID', 'DifficultyID', 'CastingTimeIndex', 'Attributes_1'),
    table('SpellCastTimes', 'ID', 'Base'),
  ]);
  const spellNames = new Map(names);
  const professions = new Set(abilities.map(([skill, id]) => skill + '/' + id));
  const castTimes = new Map(times);
  const selected = new Set(Object.values(book.recipes).flatMap(recipes =>
    Object.values(recipes).map(recipe => String(recipe.spellID))));
  const defaults = new Map();
  for (const [id, difficulty, castIndex, attributes] of misc) {
    if (!selected.has(id)) continue;
    if (difficulty !== '0' || defaults.has(id)) throw Error('Review difficulty-specific cast times for spell ' + id);
    // A channeled spell can spend longer crafting than its initial cast time.
    if (Number(attributes) & (0x4 | 0x40)) throw Error('Review channel duration for spell ' + id);
    const base = castIndex === '0' ? '0' : castTimes.get(castIndex);
    if (!/^\d+$/.test(base)) throw Error('Missing or invalid base cast time for spell ' + id);
    defaults.set(id, Number(base));
  }
  for (const [profession, recipes] of Object.entries(book.recipes)) {
    for (const [name, recipe] of Object.entries(recipes)) {
      const id = String(recipe.spellID);
      if (spellNames.get(id)?.toLowerCase() !== name.toLowerCase() ||
          !professions.has(skillLines[profession] + '/' + id) || !defaults.has(id)) {
        throw Error('Check ' + profession + ' spell ' + id + ' (' + name + ') in build ' + build);
      }
      recipe.castTimeMS = defaults.get(id);
    }
  }
  book.sources.craftTimes = 'WoW Forever ' + build +
    ' DB2. SpellName and SkillLineAbility identify each craft. SpellMisc (DifficultyID 0) links CastingTimeIndex to SpellCastTimes.Base in milliseconds. One cast produces the listed yield. Regenerate with node scripts/update-craft-times.cjs.';
  const updated = JSON.stringify(book, null, 2) + '\n';
  if (updated !== original) await writeFile(bookPath, updated);
  console.log('Verified ' + defaults.size + ' guide craft durations against Forever ' + build);
}

update().catch(error => { console.error(error.message); process.exitCode = 1; });
