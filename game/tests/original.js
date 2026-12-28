// How tests/original.txt was made. It plays 400 random whole runs with the rules of the first
// web version (prototypes/ship-deck/engine.js, commit acacff1) and prints one checksum for each,
// covering every state, step, offer and forecast. rules.gd plays the same runs and compares.
//   node game/tests/original.js path/to/prototypes/ship-deck/engine.js > game/tests/original.txt
const E = require(require('node:path').resolve(process.argv[2]));
const md5 = text => require('node:crypto').createHash('md5').update(text).digest('hex');
const flat = v => (v && typeof v === 'object' ? (Array.isArray(v) ? `[${v.map(flat)}]` : `{${Object.keys(v).filter(k => v[k] !== undefined).sort().map(k => k + ':' + flat(v[k]))}}`) : String(v));
const key = s => [s.status, s.seed >>> 0, s.health, s.block, s.oxygen, s.panic, s.edge ?? '', s.target, s.debt, s.bonus, s.base, s.rush, s.next ?? -1,
  s.turn, s.turns, s.fights, s.chain || 0, s.felled || 0, !!s.called, !!s.teamed, !!s.winded, (s.acted || []).join(),
  s.threats.map(t => `${t.id}:${t.hp}:${t.step}:${t.shell || 0}`).join(), ...['crew', 'hand', 'deck', 'discard', 'played', 'spent', 'devices', 'cards', 'relics', 'path'].map(k => s[k].join()),
  s.stats.breaks.join(), ...['best', 'bestName', 'peak', 'turnsHigh', 'turnsLow', 'multi', 'team', 'chain', 'close'].map(k => s.stats[k] || 0)].join('|');
const step = x => [x.text, x.kind, x.by ?? -1, x.hit ? flat({ ...x.hit, at: x.hit.at ?? -1 }) : '{}', x.move ? x.move.name : '', x.fired.map(f => f.id + ' ' + f.text).join(), key(x.state)].join('~');
let n = 9;
const rand = k => (n = (n * 48271) % 2147483647) % k;
const ALL = Object.keys(E.CREW), goals = E.UNLOCKS.map(u => u.id);
for (let i = 0; i < 400; i++) {
  let s = E.newRun(i * 7919, ALL.filter((_, k) => k !== i % 4), 1 + (i >> 2) % 4, i % 3 ? goals : []);
  const log = [flat(s.map)];
  while (!['won', 'lost'].includes(s.status)) {
    if (i % 2) s.health = 400; // lets half of them get far
    if (s.status === 'map') { const e = E.exits(s); s = E.enter(s, e[rand(e.length)][1]); log.push(key(s)); }
    else if (s.status !== 'play') { const o = E.offers(s); log.push(flat(o)); s = E.take(s, o[rand(o.length + 1) - 1]); log.push(key(s)); }
    else {
      const alive = s.threats.flatMap((t, k) => (t.hp > 0 ? [k] : [])), cards = s.hand.flatMap((_, k) => (E.canPlay(s, k) ? [k] : []));
      s.target = alive[rand(alive.length)];
      const card = cards.length && rand(8) ? cards[rand(cards.length)] : -1, f = E.forecast(s);
      const steps = card < 0 ? E.endTurn(s) : E.play(s, card);
      log.push([f.damage, f.panic, f.dead, f.clears, f.breaks.join(), f.close].join('|'), ...steps.map(step));
      s = steps[steps.length - 1].state;
    }
    log.push(E.UNLOCKS.filter(u => u.done(s)).map(u => u.id).join());
  }
  console.log(md5(log.join('\n')), log.length);
}
