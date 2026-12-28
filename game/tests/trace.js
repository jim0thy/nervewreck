// Plays random whole runs with the web version's rules and prints every state, so
// check_rules.gd can prove that the Godot rules match.
//   node game/tests/trace.js path/to/prototypes/ship-deck/engine.js > trace.json
const E = require(require('node:path').resolve(process.argv[2]));
const flat = v => (v && typeof v === 'object' ? (Array.isArray(v) ? `[${v.map(flat)}]` : `{${Object.keys(v).sort().map(k => k + ':' + flat(v[k]))}}`) : String(v));
const key = s => [s.status, s.seed >>> 0, s.health, s.block, s.oxygen, s.panic, s.edge ?? '', s.target, s.debt, s.bonus, s.base, s.rush, s.next ?? -1,
  s.turn, s.turns, s.fights, s.chain || 0, s.felled || 0, !!s.called, !!s.teamed, !!s.winded, (s.acted || []).join(),
  s.threats.map(t => `${t.id}:${t.hp}:${t.step}:${t.shell || 0}`).join(), ...['crew', 'hand', 'deck', 'discard', 'played', 'spent', 'devices', 'cards', 'relics', 'path'].map(k => s[k].join()),
  s.stats.breaks.join(), ...['best', 'bestName', 'peak', 'turnsHigh', 'turnsLow', 'multi', 'team', 'chain', 'close'].map(k => s.stats[k] || 0)].join('|');
const step = x => [x.text, x.kind, x.by ?? -1, x.hit ? flat({ ...x.hit, at: x.hit.at ?? -1 }) : '{}', x.move ? x.move.name : '', x.fired.map(f => f.id + ' ' + f.text).join(), key(x.state)].join('~');
let n = 9;
const rand = k => (n = (n * 48271) % 2147483647) % k;
const ALL = Object.keys(E.CREW), goals = E.UNLOCKS.map(u => u.id), runs = [];
for (let i = 0; i < 400; i++) {
  const setup = { seed: i * 7919, crew: ALL.filter((_, k) => k !== i % 4), level: 1 + (i >> 2) % 4, extra: i % 3 ? goals : [] };
  let s = E.newRun(setup.seed, setup.crew, setup.level, setup.extra);
  if (i % 2) s.health = setup.health = 400; // let half of them get far
  const run = { ...setup, map: flat(s.map), start: key(s), moves: [] };
  while (!['won', 'lost'].includes(s.status)) {
    let m;
    if (s.status === 'map') { const e = E.exits(s); m = { do: 'enter', n: e[rand(e.length)][1] }; s = E.enter(s, m.n); m.key = key(s); }
    else if (s.status !== 'play') { const o = E.offers(s); m = { do: 'take', n: rand(o.length + 1) - 1, offers: flat(o.map(x => (x.relic ? x : { ...x, relic: undefined }))).replaceAll(',relic:undefined', '') }; s = E.take(s, o[m.n]); m.key = key(s); }
    else {
      const alive = s.threats.flatMap((t, k) => (t.hp > 0 ? [k] : [])), cards = s.hand.flatMap((_, k) => (E.canPlay(s, k) ? [k] : []));
      s.target = alive[rand(alive.length)];
      const card = cards.length && rand(8) ? cards[rand(cards.length)] : -1, f = E.forecast(s);
      const steps = card < 0 ? E.endTurn(s) : E.play(s, card);
      m = { do: 'play', n: card, target: s.target, forecast: [f.damage, f.panic, f.dead, f.clears, f.breaks.join(), f.close].join('|'), steps: steps.map(step) };
      s = steps[steps.length - 1].state;
      if (i % 2 && s.status === 'play' && s.health < 200) s.health = m.health = 400;
    }
    m.goals = E.UNLOCKS.filter(u => u.done(s)).map(u => u.id).join();
    run.moves.push(m);
  }
  runs.push(run);
}
console.log(JSON.stringify(runs));
