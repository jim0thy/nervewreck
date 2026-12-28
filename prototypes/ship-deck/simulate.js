// Plays the deck with simple bots to check the balance.
// node simulate.js [runs] [style: hot, cold or flex] [crew left out, e.g. Android] [seed shift] [threat level]
// Bots see only what a player sees: a card that draws ends the plan, then they plan again.
// They pick routes and prizes at random, so the prizes can be compared.
const E = require('./engine.js');
const RUNS = +process.argv[2] || 100, OUT = process.argv[4], SHIFT = +process.argv[5] || 0, LEVEL = +process.argv[6] || 1;
const PUSH = +(process.env.PUSH || 28); // bots go through one more door at this much health or more
const last = steps => steps[steps.length - 1].state;
const STYLES = {
  hot: p => (p >= 90 ? 0 : p >= 65 ? 10 : p >= 40 ? 3 : 0),  // spikes, and rests just under 90
  cold: p => (p >= 40 ? -22 : 8),                             // stays calm all fight
  flex: p => (p >= 90 ? 4 : p >= 65 ? 5 : p >= 40 ? 2 : 4),
};
const BREAK_COST = 45;
function score(s, start, feel) {
  let v = -s.threats.reduce((n, t) => n + t.hp + (t.hp > 0 ? 14 + (t.shell || 0) * .6 : 0), 0);
  v -= BREAK_COST * (s.stats.breaks.length - start.stats.breaks.length);
  for (const id of s.devices) { const w = E.deviceWorth(s, id); v += 2.2 * (w.damage * (w.all ? 2 : 1) + w.block - w.panic * .6); }
  if (s.status === 'cleared' || s.status === 'won') return v + 500 + s.health * 2;
  if (s.status === 'lost') return -9999;
  const f = E.forecast(s);
  if (f.clears) return v + 480 + s.health * 2;
  if (f.last) return -400 + v - f.damage + feel(f.panic);
  if (f.dead || E.humans(s).length === f.breaks.length) return -5000 + v;
  return v - f.damage * 1.6 - BREAK_COST * f.breaks.length + feel(f.panic) + (f.close ? 8 : 0);
}
function plan(s, start, feel) {
  let best = { v: score(s, start, feel), first: null };
  const seen = new Set();
  s.hand.forEach((id, i) => {
    if (seen.has(id) || !E.canPlay(s, i)) return;
    seen.add(id);
    const c = E.CARDS[id];
    const targets = c.damage && !c.all ? s.threats.map((t, k) => (t.hp > 0 ? k : -1)).filter(k => k >= 0) : [s.target];
    for (const target of targets) {
      const n = last(E.play({ ...s, target }, i));
      let v;
      if (c.draw && n.status === 'play') v = plan({ ...n, hand: s.hand.filter((_, k) => k !== i) }, start, feel).v + 4 * c.draw;
      else v = n.status === 'play' ? plan(n, start, feel).v : score(n, start, feel);
      if (v > best.v) best = { v, first: { i, target } };
    }
  });
  return best;
}
function run(seed, feel, crew, level = LEVEL, gift) {
  let s = E.newRun(seed, crew, level), dice = seed, boss = null, pushed = 0, caught = 0;
  const picks = [], roll = n => (dice = (dice * 1103515245 + 12345) & 0x7fffffff, (dice >> 8) % n);
  if (gift) gift(s);
  while (s.status !== 'won' && s.status !== 'lost' && s.turns < 200) {
    if (s.status === 'map' && s.at && s.at[0] === 5) boss = s.health;
    if (s.status === 'map') { const e = E.exits(s); s = E.enter(s, e[roll(e.length)][1]); continue; }
    if (s.status !== 'play') {
      if (E.canPush(s) && s.health >= PUSH) { s = E.push(s); pushed++; continue; }
      caught += !!s.caught;
      const all = E.offers(s), o = all[roll(all.length)];
      if (o) { if (o.id !== undefined && o.kind !== 'choice') picks.push(o.id); if (o.relic) picks.push(o.relic); }
      s = E.take(s, o); continue;
    }
    const start = s;
    while (s.status === 'play') {
      const { first } = plan(s, start, feel);
      if (!first) break;
      s = last(E.play({ ...s, target: first.target }, first.i));
    }
    if (s.status === 'play') s = last(E.endTurn(s));
  }
  return { s, picks, boss, pushed, caught };
}
module.exports = { run, STYLES };
if (require.main === module) {
  for (const [name, feel] of Object.entries(STYLES)) {
    if (process.argv[3] && name !== process.argv[3]) continue;
    for (const out of Object.keys(E.CREW)) {
      if (OUT && out !== OUT) continue;
      const crew = Object.keys(E.CREW).filter(c => c !== out);
      const r = Array.from({ length: RUNS }, (_, i) => run((i + SHIFT) * 7919 + 1, feel, crew));
      const pct = f => Math.round(100 * r.filter(f).length / RUNS) + '%';
      const avg = f => (r.reduce((n, x) => n + f(x), 0) / RUNS).toFixed(1);
      console.log(name.padEnd(5), `no ${out}`.padEnd(12), 'win', pct(x => x.s.status === 'won').padStart(4), '| lost by row', [0, 1, 2, 3, 4, 5, 6].map(k => r.filter(x => x.s.at[0] === k && x.s.status !== 'won').length).join('/'),
        '| health at Captain', (r.filter(x => x.boss).reduce((n, x) => n + x.boss, 0) / r.filter(x => x.boss).length).toFixed(0), '| fights', avg(x => x.s.fights), '| turns', avg(x => x.s.turns), '| breaks', avg(x => x.s.stats.breaks.length), '| breath used', pct(x => x.s.saved), 'and won', pct(x => x.s.saved && x.s.status === 'won'), '| broken', avg(x => x.s.stats.broken || 0), '| pushed', avg(x => x.pushed), '| caught', avg(x => x.caught), '| turns 90+/<40', avg(x => x.s.stats.turnsHigh), avg(x => x.s.stats.turnsLow));
      if (process.argv[3]) {
        const by = {};
        for (const x of r) for (const id of new Set(x.picks)) { const b = by[id] ??= [0, 0]; b[0]++; if (x.s.status === 'won') b[1]++; }
        console.log('#' + JSON.stringify(by)); // { prize: [runs that took it, runs won with it] }
      }
    }
  }
}
