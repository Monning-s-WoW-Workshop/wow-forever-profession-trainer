const { readFileSync, writeFileSync } = require('node:fs');
const { resolve } = require('node:path');
const guides = require('../data/guide-routes.cjs');
const guidePaths = require('../data/guide-paths.cjs');
function lua(value, depth = 0) {
  if (typeof value === 'string') {
    return '"' + value.replaceAll('\\', '\\\\').replaceAll('"', '\\"')
      .replaceAll('\n', '\\n').replaceAll('\r', '\\r') + '"';
  }
  if (typeof value === 'boolean' || typeof value === 'number' && Number.isFinite(value)) return String(value);
  if (typeof value !== 'object' || value === null) throw new Error('Unsupported Lua value');
  const indent = '  '.repeat(depth);
  const lines = Array.isArray(value)
    ? value.map(entry => lua(entry, depth + 1))
    : Object.entries(value).map(([key, entry]) =>
      '[' + lua(/^\d+$/.test(key) ? Number(key) : key) + '] = ' + lua(entry, depth + 1));
  return '{\n' + lines.map(line => indent + '  ' + line + ',\n').join('') + indent + '}';
}

const book = require('../data/guide-recipe-book.json');
const locations = require('../data/guide-npcs.json');
const trainerRosters = require('../data/guide-trainer-evidence.json').rosters;
const documentedTrainers = new Set(trainerRosters.flatMap(roster => roster.spellIDs));
const itemNames = new Map(Object.entries(book.items).map(([name, item]) => [item.id, name]));
const questThorium = { 'Imperial Plate Belt': 20, 'Imperial Plate Bracers': 20,
  'Imperial Plate Boots': 40, 'Imperial Plate Leggings': 60 };
const choicePrefix = { Alchemy: 'alchemy', Blacksmithing: 'smith', Enchanting: 'enchant',
  Engineering: 'eng', Leatherworking: 'leather', Tailoring: 'tailor', Cooking: 'cook', 'First Aid': 'aid' };

function expected(row, from, to) {
  let count = 0;
  for (let skill = from; skill < to; skill++) {
    if (skill >= row.gray) throw Error(row.spellID + ' is gray at ' + skill);
    count += skill <= row.yellow ? 1 : (row.gray - row.yellow) / (row.gray - skill);
  }
  return count;
}

function stepFor(name, [start, end, recipe, count], from = start, to = end) {
  const data = book.recipes[name][recipe];
  if (!data || from < data.skill) throw Error('Cannot learn ' + recipe + ' at ' + from);
  if (to > data.gray) throw Error(recipe + ' is gray before ' + to);
  const { spellID, outputID, patternID, yellow, green, gray, mat, yield: output, sellPrice, pattern } = data;
  // Distribute the published allowance by skill-up odds when another path divides this span.
  const published = count ?? Math.ceil(expected(data, start, end) - 1e-8);
  function budget(at) {
    if (at === start) return 0;
    if (at === end) return published;
    const fraction = expected(data, start, at) / expected(data, start, end);
    return Math.min(published - (end - at), Math.max(at - start, Math.round(published * fraction)));
  }
  const step = { from, to, recipe, spellID, crafts: Math.max(to - from, budget(to) - budget(from)),
    yellow, green, gray, mat, yield: output, sellPrice };
  if (outputID) {
    step.outputID = outputID;
    const itemName = itemNames.get(outputID);
    if (itemName !== recipe) step.outputName = itemName;
  }
  if (patternID) step.patternID = patternID;
  if (pattern) step.pattern = pattern;
  if (recipe.startsWith('Transmute:')) step.tool = "Philosopher's Stone";
  if (questThorium[recipe]) step.turnIn = { 'Thorium Bar': questThorium[recipe] };
  const fallback = guides[name].fallbacks?.find(([target, action]) => target === to && action === recipe);
  if (fallback) {
    step.fallbackAt = to;
    step.fallbackHint = 'Start next step';
  }
  return step;
}

function ingredients(name, steps, extras = []) {
  const auction = [], vendor = [], manualRecipes = {};
  const materials = new Set(extras);
  for (const step of steps) {
    for (const material of Object.keys(step.mat)) materials.add(material);
    if (step.pattern) {
      materials.add(step.pattern);
      manualRecipes[step.pattern] = step.spellID;
    }
  }
  for (const material of materials) {
    const data = book.items[material];
    if (!data?.id) throw Error(name + ' has no item ID for ' + material);
    const row = { name: material, id: data.id, quantity: 0, price: data.vendor ?? 0 };
    (data.vendor ? vendor : auction).push(row);
  }
  return { auction, vendor, intermediates: [], manualRecipes };
}

function compileGroup(profession, definition, baseline, catalog, all) {
  const { options, ...group } = definition;
  group.options = options.map(({ rows, groups, ...option }) => {
    const from = option.from ?? group.from, to = option.to ?? group.to;
    const cuts = new Set([from, to]);
    for (const [a,b] of [...baseline, ...rows, ...catalog]) {
      if (a > from && a < to) cuts.add(a);
      if (b > from && b < to) cuts.add(b);
    }
    const edges = [...cuts].sort((a,b) => a-b), steps = [];
    for (let i=1; i<edges.length; i++) {
      const a = edges[i-1], b = edges[i], covers = row => row[0] <= a && row[1] >= b;
      const override = rows.find(covers);
      let row = override ?? baseline.find(covers);
      if (!row) throw Error('Gap in ' + group.id + '/' + option.id + ' at ' + a);
      if (override && row[3] === undefined) {
        row = catalog.find(original => original[2] === row[2] && covers(original)) ?? row;
      }
      const step = stepFor(profession, row, a, b), last = steps.at(-1);
      if (last?.recipe === step.recipe) {
        last.to = b;
        last.crafts += step.crafts;
        if (step.fallbackHint) {
          last.fallbackAt = step.fallbackAt;
          last.fallbackHint = step.fallbackHint;
        }
      } else steps.push(step);
    }
    const iconRecipe = option.iconRecipe ?? rows[0]?.[2] ?? steps[0].recipe;
    if (!steps.some(step => step.recipe === iconRecipe)) throw Error('Missing icon recipe in ' + group.id + '/' + option.id);
    const result = { ...option, from, to, steps, iconRecipe,
      description: steps.map(s => s.from + '–' + s.to + ' ' + s.recipe).join(' → ') };
    all.push(...steps);
    if (groups) {
      const parent = steps.map(s => [s.from,s.to,s.recipe,s.crafts]);
      result.groups = groups.map(child => compileGroup(profession,child,parent,catalog,all));
    }
    return result;
  });
  return group;
}

function buildProfession([name, guide]) {
  const boundaries = [...new Set([...guide.steps, ...guide.alternatives].flatMap(r => r.slice(0, 2)))].sort((a,b) => a-b);
  const steps = [], choices = {}, all = [];
  for (let i = 1; i < boundaries.length; i++) {
    const from = boundaries[i - 1], to = boundaries[i];
    const covers = row => row[0] <= from && row[1] >= to;
    const primary = stepFor(name, guide.steps.find(covers), from, to);
    steps.push(primary);
    all.push(primary);
    const alternatives = guide.alternatives.filter(row => covers(row) && row[2] !== primary.recipe)
      .map(row => stepFor(name, row, from, to));
    if (alternatives.length) {
      const id = choicePrefix[name] + '-' + (name === 'Blacksmithing' && from === 235 ? 230 : from);
      choices[id] = alternatives.length === 1 ? alternatives[0] : alternatives;
      all.push(...alternatives);
    }
  }
  const extras = Object.values(guide.rankMaterials ?? {}).flatMap(Object.keys);
  if (name === 'Engineering' || name === 'Blacksmithing') extras.push('Blacksmith Hammer');
  const profession = { name, url: 'https://www.wow-professions.com/forever/' +
    name.toLowerCase().replaceAll(' ','-') + '-leveling-guide' };
  if (guide.potionSections) {
    let potionSteps = steps;
    for (const rows of guide.potionSections) {
      const from = rows[0][0], to = rows.at(-1)[1];
      const replacement = rows.map(row => stepFor(name, row));
      potionSteps = [...potionSteps.filter(s => s.to <= from), ...replacement, ...potionSteps.filter(s => s.from >= to)];
      all.push(...replacement);
    }
    profession.potionSteps = potionSteps;
  }
  const catalog = [...guide.steps, ...guide.alternatives];
  const pathGroups = guidePaths[name].map(group => compileGroup(name,group,guide.steps,catalog,all));
  const optionalPathGroups = (guidePaths.optional[name] ?? []).map(group =>
    compileGroup(name,group,guide.steps,catalog,all));
  const prep = {};
  for (const recipe of guide.prepRecipes ?? []) {
    const { mat, spellID, outputID, yield: produced } = book.recipes[name][recipe];
    const component = { recipe, mat, spellID, outputID, yield: produced };
    prep[recipe] = component;
    all.push(component);
  }
  profession.full = { steps, choices, pathGroups, optionalPathGroups, ...ingredients(name, all, extras), notes: guide.notes };
  if (guide.prepRecipes) profession.full.prep = prep;
  if (all.some(step => step.tool)) {
    profession.full.tools = {};
    for (const tool of new Set(all.map(step => step.tool).filter(Boolean))) {
      const { mat, pattern, spellID, outputID, patternID, yield: output } = book.recipes[name][tool];
      profession.full.tools[tool] = { recipe: tool, id: outputID, outputID, spellID, mat, pattern, patternID, yield: output };
    }
  }
  if (guide.rankMaterials) profession.full.rankMaterials = guide.rankMaterials;
  return profession;
}

// Preserve authored allowances before the planner divides steps at route and rank boundaries.
function publishedCraftRows() {
  const records = new Map();
  for (const [profession, guide] of Object.entries(guides)) {
    const rows = [...guide.steps, ...guide.alternatives, ...(guide.potionSections ?? []).flat()];
    function collect(groups) {
      for (const group of groups) for (const option of group.options) {
        rows.push(...option.rows);
        collect(option.groups ?? []);
      }
    }
    collect(guidePaths[profession]);
    collect(guidePaths.optional[profession] ?? []);
    for (const [from, to, recipe, count, range] of rows) {
      if (count === undefined || range) continue;
      const id = book.recipes[profession][recipe].spellID;
      const key = [id, from, to].join(',');
      if (records.has(key) && records.get(key)[3] !== count) throw Error('Conflicting guide counts for ' + key);
      records.set(key, [id, from, to, count]);
    }
  }
  // GetGuideSteps merges adjacent rows for the same spell. An exact sum of whole
  // published intervals also gives a projection for that combined display row.
  const authored = [...records.values()];
  const combined = new Map();
  function extend(id, first, last, total) {
    for (const [spell, from, to, count] of authored) {
      if (spell !== id || from !== last) continue;
      const key = [id, first, to].join(',');
      const sum = total + count;
      if (!records.has(key)) {
        if (!combined.has(key)) combined.set(key, [id, first, to, sum]);
        else if (combined.get(key)?.[3] !== sum) combined.set(key, null);
      }
      extend(id, first, to, sum);
    }
  }
  for (const row of authored) extend(...row);
  const ranges = [...authored, ...[...combined.values()].filter(Boolean)];
  return ranges.map(row => '  { ' + row.join(', ') + ' },').join('\n');
}

const professions = Object.entries(guides).map(buildProfession);
const acquisition = Object.fromEntries(Object.entries(book.recipes).map(([profession, entries]) => [
  profession, Object.fromEntries(Object.entries(entries).map(([name, entry]) => {
    const { spellID, outputID, patternID, skill, characterLevel, source, alliance, horde, shortSource,
      allianceShort, hordeShort, sourceKind, trainerScope, npcIDs, allianceNPCs, hordeNPCs } = entry;
    const learnPrice = sourceKind === 'vendor' ? book.items[entry.pattern]?.vendor : entry.trainerFee;
    const tradable = entry.tradable;
    if (!sourceKind) throw Error('Missing acquisition type for ' + name);
    if (sourceKind === 'trainer' && (!documentedTrainers.has(spellID) || !['broad', 'restricted', 'unknown'].includes(trainerScope))) {
      throw Error('Missing trainer classification or evidence for ' + name);
    }
    for (const refs of source ? [npcIDs] : [allianceNPCs, hordeNPCs]) {
      const generic = trainerScope === 'broad' || trainerScope === 'unknown' || sourceKind === 'world';
      if (generic ? refs?.length : (!refs?.length || refs.some(id => !locations.npcs[id]))) {
        throw Error('Missing acquisition source for ' + name);
      }
    }
    return [name, Object.fromEntries(Object.entries({ spellID, outputID, patternID, skill, characterLevel, source, alliance, horde,
      yellow: entry.yellow, gray: entry.gray, shortSource, allianceShort, hordeShort, sourceKind, trainerScope,
      npcIDs, allianceNPCs, hordeNPCs, learnPrice, tradable,
      estimatedTrainerFee: entry.estimatedTrainerFee, questThorium: questThorium[name] })
      .filter(([, value]) => value !== undefined))];
  })),
]));
const itemIcons = Object.fromEntries(Object.values(book.items).map(item => [item.id, item.iconFileID]));
const vendorFactions = Object.fromEntries(Object.values(book.items).filter(item => item.vendorFaction)
  .map(item => [item.id, item.vendorFaction]));
const spellIcons = Object.fromEntries(Object.values(book.recipes).flatMap(recipes =>
  Object.values(recipes).map(recipe => [recipe.spellID, recipe.iconFileID])));
const craftTimes = Object.fromEntries(Object.values(book.recipes).flatMap(recipes =>
  Object.values(recipes).map(recipe => {
    if (!Number.isInteger(recipe.castTimeMS) || recipe.castTimeMS < 0) {
      throw Error('Update craft time for spell ' + recipe.spellID + ' with scripts/update-craft-times.cjs');
    }
    return [recipe.spellID, recipe.castTimeMS];
  })));
writeFileSync(resolve(__dirname, '../addon/ForeverProfessionPlanner/Routes.lua'),
  '-- Generated by scripts/build-addon.cjs. Do not edit by hand.\n' +
  'local _, addon = ...\naddon.routes = ' + lua(professions) +
  '\naddon.publishedCrafts = {\n' + publishedCraftRows() + '\n}\naddon.acquisition = ' + lua(acquisition) +
  '\naddon.itemIconTextures = ' + lua(itemIcons) + '\naddon.recipeIconTextures = ' + lua(spellIcons) +
  '\naddon.craftTimesMS = ' + lua(craftTimes) +
  '\naddon.vendorFactions = ' + lua(vendorFactions) + '\n' +
  'local sourceNPCs = ' + lua(locations.npcs) + '\nlocal guideNoteNPCs = ' + lua(locations.guideNotes) + '\n' +
  readFileSync(resolve(__dirname, '../data/guide-source-lookup.lua'), 'utf8'));
