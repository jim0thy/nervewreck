// Plays random fights with the web prototype's rules and prints every state, so
// check_rules.gd can prove that the Godot rules match.
// node game/tests/trace.js path/to/panic-fight/engine.js > trace.json
const E = require(require('node:path').resolve(process.argv[2]));
E.FIGHTS.splice(0, E.FIGHTS.length, { threats: ['stalker', 'screamer'], hp: 1, damage: 1 });
const key = s => [s.status, s.turn, s.health, s.block, s.oxygen, s.panic, s.edge ?? '', s.target,
  s.threats.map(t => `${t.id}:${t.hp}:${t.step}`), s.hand, s.deck, s.discard, s.stats.breaks,
  s.stats.best, s.stats.peak, s.stats.turnsHigh].join('|');
let n = 9;
const rand = k => (n = (n * 48271) % 2147483647) % k;
const fights = [];
for (let seed = 0; seed < 500; seed++) {
  let s = E.newRun(seed * 7919);
  const f = { seed: seed * 7919, start: key(s), moves: [] };
  while (s.status === 'play') {
    const alive = s.threats.flatMap((t, i) => (t.hp > 0 ? [i] : []));
    s.target = alive[rand(alive.length)];
    const cards = s.hand.flatMap((_, i) => (E.canPlay(s, i) ? [i] : []));
    const card = cards.length && rand(6) ? cards[rand(cards.length)] : -1;
    const steps = card < 0 ? E.endTurn(s) : E.play(s, card);
    f.moves.push({ card, target: s.target, steps: steps.map(x => x.text + key(x.state)) });
    s = steps[steps.length - 1].state;
  }
  fights.push(f);
}
console.log(JSON.stringify(fights));
