// Copies the numbers and pictures of the web ship deck into the Godot game, so a
// balance change there takes one command here. Rules that are code, not numbers,
// live in rules.gd and are checked by tests/check_rules.gd.
//   node game/tools/pull_web.js path/to/prototypes/ship-deck
const fs = require('node:fs'), path = require('node:path');
const from = path.resolve(process.argv[2]), to = path.resolve(__dirname, '..');
const source = fs.readFileSync(path.join(from, 'engine.js'), 'utf8')
  .replace('return { RULES,', 'return { PACKS, DECK_PLAN, TOUGH, POWER, RULES,');
const E = new Function(source + ';return Engine')();
const data = Object.fromEntries(['RULES', 'CREW', 'CARDS', 'RELICS', 'UNLOCKS', 'THREATS', 'ROOMS', 'DECK_PLAN', 'PACKS', 'TOUGH', 'POWER', 'LEVELS', 'RESTS', 'SIGNALS'].map(k => {
  if (!E[k]) throw new Error(`${k} is missing from engine.js`);
  return [k, E[k]];
}));
fs.writeFileSync(path.join(to, 'data.json'), JSON.stringify(data, null, '\t') + '\n');
for (const f of fs.readdirSync(path.join(from, 'art'))) if (f.endsWith('.png')) fs.copyFileSync(path.join(from, 'art', f), path.join(to, 'art', f));
console.log('Copied', Object.keys(data.CARDS).length, 'cards and', Object.keys(data.RELICS).length, 'relics.');
