// Plays the prototype with simple bots to check the balance: node simulate.js [runs] [bot name starts with]
// Bots see only what a player sees: a card that draws ends the plan, then they plan again.
const E = require('./engine.js');
const RUNS = +process.argv[2] || 400;
const last = steps => steps[steps.length - 1].state;

// How each bot feels about a panic level at the end of its turn.
const BOTS = {
  'calm, stays under 65':  p => (p >= 65 ? -60 : 0),
  'timid, never touches 90': Object.assign(p => (p >= 65 ? 8 : 0), { cap: 89 }),
  'middle, sits at 65-89': p => (p >= 90 ? -40 : p >= 65 ? 8 : 0),
  'hover, sits at 90+':    p => (p >= 90 ? 30 : p >= 65 ? 10 : 0),
  'flexible':              p => [0, 0, 3, 6, 0, 9][E.mult(p)],
};
const BREAK_COST = 45;

function score(s, start, feel) {
  let v = -s.threats.reduce((n, t) => n + t.hp + (t.hp > 0 ? 14 : 0), 0);
  v -= BREAK_COST * (s.stats.breaks.length - start.stats.breaks.length);
  if (s.status === 'cleared' || s.status === 'won') return v + 500 + s.health * 2;
  if (s.status === 'lost') return -9999;
  const f = E.forecast(s);
  if (f.dead) return -5000 + v;
  v -= f.damage * 1.6 + BREAK_COST * f.breaks.length;
  if (s.crew.length === f.breaks.length) return -5000 + v;
  return v + feel(f.panic) + (s.panic >= 90 ? feel(s.panic) * 0.3 : 0);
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
      if (feel.cap && n.panic > feel.cap) continue;
      let v;
      if (c.draw && n.status === 'play') {
        const blind = { ...n, hand: s.hand.filter((_, k) => k !== i) };
        v = plan(blind, start, feel).v + 4 * c.draw;
      } else v = n.status === 'play' ? plan(n, start, feel).v : score(n, start, feel);
      if (v > best.v) best = { v, first: { i, target } };
    }
  });
  return best;
}
function run(seed, feel) {
  let s = E.newRun(seed);
  const at90 = { plays: 0, all: 0 };
  while (s.status === 'play' && s.turns < 60) {
    const start = s;
    for (;;) {
      const { first } = plan(s, start, feel);
      if (!first) break;
      s = last(E.play({ ...s, target: first.target }, first.i));
      at90.all++; if (s.panic >= 90) at90.plays++;
      if (s.status !== 'play') break;
    }
    if (s.status === 'cleared') { s = E.nextFight(s); continue; }
    if (s.status === 'play') s = last(E.endTurn(s));
  }
  return { s, at90 };
}
for (const [name, feel] of Object.entries(BOTS)) {
  if (!name.startsWith(process.argv[3] || '')) continue;
  const r = Array.from({ length: RUNS }, (_, i) => run(i * 7919 + 1, feel));
  const pct = f => Math.round(100 * r.filter(f).length / RUNS) + '%';
  const avg = f => (r.reduce((n, x) => n + f(x), 0) / RUNS).toFixed(1);
  console.log(name.padEnd(24), 'win', pct(x => x.s.status === 'won'), '| reach fight 2', pct(x => x.s.fight > 0),
    '| turns', avg(x => x.s.turns), '| cards at 90+', avg(x => x.at90.plays), '| any break', pct(x => x.s.stats.breaks.length),
    '| break then win', pct(x => x.s.stats.breaks.length && x.s.status === 'won'), '| health left', avg(x => x.s.health));
}
