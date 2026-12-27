// What is each prize worth? Gives it from the start and compares the same runs without it.
// node measure.js [runs per prize] [threat level] [part] [parts]   (parts split the work between processes)
const E = require('./engine.js');
const { run, STYLES } = require('./simulate.js');
const [N, LEVEL, PART, PARTS] = [40, 2, 0, 1].map((d, i) => +(process.argv[i + 2] ?? d));
const crews = Object.keys(E.CREW).map(out => Object.keys(E.CREW).filter(c => c !== out)), styles = Object.values(STYLES);
const jobs = [];
for (const crew of crews) jobs.push([`none:${crews.indexOf(crew)}`, [crew], null]);
for (const id of Object.keys(E.RELICS)) jobs.push([id, crews, s => s.relics.push(id)]);
for (const [id, c] of Object.entries(E.CARDS)) {
  if (c.token) continue;
  // A weld replaces its parts, so it is only fair to crews who can own both.
  const need = [...new Set([c.crew, ...(c.from || []).map(p => E.CARDS[p].crew)])];
  jobs.push([id, crews.filter(k => need.every(n => k.includes(n))), s => {
    for (const p of c.from || []) if (s.cards.includes(p)) s.cards.splice(s.cards.indexOf(p), 1);
    s.cards.push(id);
  }]);
}
jobs.forEach(([name, able, gift], j) => {
  if (j % PARTS !== PART) return;
  const got = {};
  for (let i = 0; i < N; i++) {
    const crew = able[i % able.length], k = crews.indexOf(crew);
    const { s } = run(i * 7919 + 77, styles[Math.floor(i / able.length) % 3], crew, LEVEL, gift);
    const g = got[k] ??= [0, 0, 0];
    g[0]++; g[1] += s.status === 'won'; g[2] += s.status === 'won' ? 7 : s.at[0];
  }
  console.log(JSON.stringify([name, got]));
});
