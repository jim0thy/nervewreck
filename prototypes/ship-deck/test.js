// Rule checks: node test.js
const assert = require('node:assert');
const E = require('./engine.js');
const last = steps => steps[steps.length - 1].state;
const ALL = Object.keys(E.CREW), M = ['Marine', 'Medic', 'Engineer'], A = ['Marine', 'Medic', 'Android'];
const fight = (over = {}, hand = [], crew = M) => ({ ...E.enter(E.newRun(1, crew), 0), hand, devices: [], ...over });
const foe = (id, more) => ({ id, hp: 100, max: 100, power: 1, step: 0, ...more });

// Crew: four core cards each, three crew, twelve cards.
for (const c of ALL) assert.equal(Object.values(E.CARDS).filter(x => x.crew === c && x.core).length, 4);
assert.equal(E.newRun(1, M).cards.length, 12);
for (const [id, c] of Object.entries(E.CARDS)) if (c.from) assert(c.from.every(p => E.CARDS[p]) && c.from.some(p => E.CARDS[p].crew === c.crew), id);

// Panic first, then the hit. A break takes the owner's cards from every pile.
assert.deepEqual([0, 39, 40, 64, 65, 89, 90, 99].map(p => E.mult(fight(), p)), [1, 1, 2, 2, 3, 3, 5, 5]);
let s = last(E.play(fight({ panic: 85, threats: [foe('crawler')] }, ['burst']), 0));
assert.equal(s.panic, 93); assert.equal(s.stats.best, E.CARDS.burst.damage * 5);
s = last(E.play(fight({ panic: 95 }, ['burst', 'sedate', 'flare']), 0));
assert.deepEqual(s.crew, ['Medic', 'Engineer']); assert.equal(s.panic, 50); assert.deepEqual(s.hand, ['sedate']);
assert(![...s.deck, ...s.discard, ...s.cards].some(id => E.CARDS[id].crew === 'Marine'));

// The Android: no multiplier, no break, never the one at risk. Losing every human ends the run.
s = fight({ panic: 95, edge: 'Medic', threats: [foe('crawler')] }, ['servo'], A);
s = last(E.play(s, 0));
assert.equal(s.stats.best, E.CARDS.servo.damage); assert.equal(s.edge, 'Medic');
assert.equal(last(E.play(fight({ panic: 95, crew: ['Medic', 'Android'] }, ['adren'], A), 0)).status, 'lost');

// The Engineer: devices act every turn, double when calm, are spent for the fight, and go when they break.
s = last(E.play(fight({ panic: 20, threats: [foe('crawler')] }, ['turret']), 0));
assert.deepEqual(s.devices, ['turret']); assert(!s.discard.includes('turret'));
assert.equal(last(E.endTurn(s)).threats[0].hp, 100 - E.CARDS.turret.device.damage * 2);
assert.equal(last(E.endTurn({ ...s, panic: 50 })).threats[0].hp, 100 - E.CARDS.turret.device.damage);
assert.equal(E.forecast({ ...s, threats: [foe('crawler', { hp: 5 })] }).clears, true);
assert.deepEqual(last(E.play({ ...s, panic: 99, edge: 'Engineer', hand: ['sentry'], oxygen: 3 }, 0)).devices, []);
s = last(E.play(fight({ panic: 20, devices: ['turret'], threats: [foe('crawler')] }, ['over']), 0));
assert.equal(s.threats[0].hp, 100 - E.CARDS.over.damage * 2 - E.CARDS.turret.device.damage * 2);

// A played card can't be drawn again in the same turn, so free draws never loop.
s = fight({ deck: [], discard: ['scan'] }, ['scan'], A);
s = last(E.play(last(E.play(s, 0)), 0));
assert.deepEqual(s.hand, []); assert.equal(last(E.endTurn(s)).hand.length, 2);

// Threats
assert.equal(E.forecast(fight({ panic: 95, threats: [foe('stalker')] })).damage, 20);
assert.equal(E.forecast(fight({ panic: 20, threats: [foe('stalker')] })).damage, 4);
assert.equal(E.forecast(fight({ threats: [foe('bloom', { step: 4 })] })).damage, 4 + 8);
// What each kind of attack does: two hits, a shell that lasts one turn, lost oxygen, healing.
for (const t of Object.values(E.THREATS)) assert(t.moves.length >= 3);
assert.equal(E.forecast(fight({ panic: 40, threats: [foe('stalker', { step: 3 })] })).damage, 2 * 2 * 2);
s = last(E.endTurn(fight({ panic: 0, threats: [foe('crawler', { step: 3 })] })));
assert.equal(s.threats[0].shell, 8);
let soak = last(E.play({ ...s, panic: 0, hand: ['burst'] }, 0));
assert.equal(soak.threats[0].hp, 100); assert.equal(soak.threats[0].shell, 2);
assert.equal(last(E.play({ ...soak, panic: 0, hand: ['burst'], oxygen: 1 }, 0)).threats[0].hp, 96);
assert.equal(last(E.endTurn(soak)).threats[0].shell, 0);
s = last(E.endTurn(fight({ panic: 0, threats: [foe('screamer', { step: 3 }), foe('bloom', { step: 1, hp: 50 })] })));
assert.equal(s.oxygen, 2); assert.equal(s.threats[1].hp, 55);

// A charging attack: enough damage in time stops it and the threat loses its turn. Too little and it lands.
const charging = () => { const t = foe('crawler', { max: 40, step: 2 }); return { ...t, charge: E.move(t).charge }; };
s = last(E.play(fight({ panic: 60, threats: [charging()] }, ['burst']), 0));
assert.equal(s.threats[0].charge, 0); assert(s.threats[0].stunned); assert.equal(E.forecast(s).damage, 0);
s = last(E.endTurn(s)); assert(!s.threats[0].stunned); assert.equal(s.threats[0].step, 3); assert.equal(s.health, 40);
s = last(E.play(fight({ panic: 0, threats: [charging()] }, ['burst']), 0));
assert.equal(s.threats[0].charge, 12); assert.equal(E.forecast(s).damage, 14);
assert.equal(last(E.endTurn(fight({ panic: 0, threats: [foe('crawler', { max: 40, step: 1 })] }))).threats[0].charge, 18);
for (const t of ['crawler', 'screamer', 'stalker', 'bloom', 'captain']) assert.equal(E.THREATS[t].moves.filter(m => m.charge).length, 1);

// Last breath: once a run, one turn, and only a win gets you out.
s = E.endTurn(fight({ health: 3, threats: [foe('crawler')] }));
assert.deepEqual(s.map(x => x.kind), ['hurt', 'last']); s = last(s);
assert.equal(s.health, 1); assert.equal(s.status, 'play'); assert.equal(s.oxygen, 3 + E.RULES.lastOxygen);
assert(E.forecast(s).dead); assert.equal(last(E.endTurn(s)).status, 'lost');
let won = last(E.play({ ...s, panic: 0, hand: ['burst'], threats: [foe('crawler', { hp: 1 })], target: 0 }, 0));
assert.equal(won.status, 'cleared'); assert(!won.last); assert.equal(won.health, 7);
assert.equal(last(E.endTurn({ ...won, status: 'play', health: 3, threats: [foe('crawler')] })).status, 'lost');

// The Runner: gone after three turns with nothing gained, or caught for better prizes.
s = fight({ threats: [foe('runner', { hp: 26 })] });
s = last(E.endTurn(last(E.endTurn(s)))); assert.equal(s.status, 'play'); assert.equal(s.health, 40);
s = last(E.endTurn(s)); assert.equal(s.status, 'cleared'); assert(!s.caught); assert(s.threats[0].fled);
s = last(E.play(fight({ panic: 0, threats: [foe('runner', { hp: 1 })] }, ['burst']), 0));
assert(s.caught); assert(!E.canPush(s)); assert.deepEqual(E.offers(s).map(o => o.kind), ['card', 'card', 'relic', 'patch']);
assert(E.offers(s).slice(0, 2).every(o => E.CARDS[o.id].rare));

// One more door: panic stays, once a room, and the prizes are better.
s = { ...fight({ panic: 77 }), status: 'cleared' };
assert(E.canPush(s)); const behind = E.beyond(s); s = E.push(s);
assert.equal(s.status, 'play'); assert.equal(s.panic, 77); assert.deepEqual(s.threats.map(t => t.id), [behind]);
s = { ...s, status: 'cleared' }; assert(!E.canPush(s)); assert.deepEqual(E.offers(s).map(o => o.kind), ['card', 'card', 'relic', 'patch']);
assert(!E.enter(E.take(s, null), E.exits(E.take(s, null))[0][1]).pushed);

// Threat levels raise damage and panic together.
const claw = level => E.move({ ...E.enter(E.newRun(1, M, level), 0).threats[0], id: 'screamer', step: 1 });
for (let l = 2; l <= E.LEVELS.length; l++) { assert(claw(l).damage >= claw(l - 1).damage); assert(claw(l).panic > claw(l - 1).panic); }

// Relics
s = last(E.play(fight({ panic: 95, relics: ['redline'], threats: [foe('crawler')] }, ['breach']), 0));
assert.equal(s.panic, 115); assert.equal(s.stats.best, E.CARDS.breach.damage * 5);
s = last(E.play(fight({ panic: 99, relics: ['tags'], threats: [foe('crawler')] }, ['burst']), 0));
assert.equal(s.threats[0].hp, 65); assert.equal(E.mult(s), 3);
s = last(E.play(fight({ panic: 99, relics: ['tags'], threats: [foe('crawler', { hp: 9 })] }, ['burst']), 0));
assert.equal(s.status, 'cleared');
assert.equal(E.mult(fight({ relics: ['ice'] }), 39), 4); assert.equal(E.mult(fight({ relics: ['ice'] }), 40), 2);
s = last(E.endTurn(fight({ panic: 10, relics: ['quiet'], threats: [foe('crawler')] })));
assert.equal(s.oxygen, 4);

// Close call: once a fight, for ending a turn at 90 or more and not breaking.
s = E.endTurn(fight({ panic: 92, threats: [foe('stalker')] }));
assert(s.some(x => x.kind === 'close')); assert.equal(last(s).oxygen, 4);
assert(!E.endTurn({ ...last(s), panic: 92 }).some(x => x.kind === 'close'));
assert.equal(last(E.endTurn(fight({ panic: 89, threats: [foe('stalker')] }))).oxygen, 3);
s = E.endTurn(fight({ panic: 99, threats: [foe('screamer')] }));
assert(s.some(x => x.kind === 'break') && !s.some(x => x.kind === 'close'));
// A hit says what it is made of.
assert.deepEqual(E.play(fight({ panic: 60 }, ['burst']), 0)[0].hit, { base: E.CARDS.burst.damage, times: 3, damage: E.CARDS.burst.damage * 3, at: 0 });

// A kill gives back an oxygen now, or next turn if a device does it after yours.
s = last(E.play(fight({ panic: 0, threats: [foe('crawler', { hp: 1 }), foe('crawler')] }, ['burst']), 0));
assert.equal(s.oxygen, 3);
s = last(E.endTurn(fight({ panic: 0, devices: ['turret'], threats: [foe('bloom', { hp: 1 }), foe('bloom')] })));
assert.equal(s.oxygen, 4);
// All together: all three crew in one turn, once, and never again once someone is lost.
s = fight({ panic: 45, oxygen: 9, threats: [foe('crawler'), foe('crawler')] }, ['brace', 'brace', 'sedate', 'plate', 'plate']);
for (let n = 0; n < 3; n++) s = last(E.play(s, 0));
assert.equal(s.threats[0].hp, 100);
let team = E.play(s, 0);
assert.equal(team[1].kind, 'team'); assert.deepEqual(last(team).threats.map(t => t.hp), [100 - 4 * E.RULES.team, 100 - 4 * E.RULES.team]);
assert.equal(E.play(last(team), 0).length, 1); assert.equal(last(E.endTurn(last(team))).chain, 0);
s = fight({ crew: ['Medic', 'Engineer'], oxygen: 9, threats: [foe('crawler')] }, ['sedate', 'plate']);
assert.equal(last(E.play(last(E.play(s, 0)), 0)).threats[0].hp, 100);

// Rare cards are stronger in what the card already does, and never cost more panic.
for (const [id, c] of Object.entries(E.CARDS)) if (c.rare) {
  const plain = E.CARDS[id.slice(0, -1)], worth = x => (x.damage || 0) + (x.block || 0) + (x.heal || 0) + (x.draw || 0) - Math.min(0, x.panic || 0) + (x.device ? (x.device.damage || 0) + (x.device.block || 0) - (x.device.panic || 0) : 0);
  assert(worth(c) > worth(plain), id); assert(!c.core && c.cost === plain.cost && (c.panic || 0) <= (plain.panic || 0), id);
}
// Relics that set each other off.
s = E.play(fight({ panic: 95, relics: ['spill', 'airline', 'exhale'], deck: ['brace', 'brace'], threats: [foe('crawler', { hp: 3 }), foe('crawler', { hp: 5 }), foe('stalker')] }, ['rivet']), 0);
assert.deepEqual(last(s).threats.map(t => t.hp), [0, 0, 100 - 17]); assert.deepEqual(s[0].fired.map(f => f.id), ['spill', 'spill', 'airline', 'exhale']);
assert.equal(last(s).hand.length, 2); assert.equal(last(s).oxygen, 4); assert.equal(last(s).panic, 55);
s = E.play(fight({ panic: 45, chain: 2, acted: ['Marine', 'Medic'], relics: ['fuse', 'chorus'], threats: [foe('crawler')] }, ['plate']), 0);
assert.deepEqual(s.map(x => x.kind), ['card', 'relic', 'team', 'team']); assert.equal(last(s).threats[0].hp, 100 - 4 - 9 - 4);
// Locked prizes stay out of the offers until they have been earned.
for (const u of E.UNLOCKS) assert((E.CARDS[u.id] || E.RELICS[u.id]).extra);
for (let seed = 0, seen = new Set(); seed < 300; seed++) {
  let r = { ...E.enter(E.newRun(seed, M, 1, seed % 2 ? E.UNLOCKS.map(u => u.id) : []), 0), status: 'cleared' };
  for (const o of E.offers(r)) if (o.kind === 'card' && E.CARDS[o.id].extra) { assert(seed % 2); seen.add(o.id); }
  if (seed === 299) assert(seen.size >= 3);
}

// Healing: a dressing works once a fight, and every route offers it.
s = last(E.play(fight({ health: 10 }, ['dress']), 0));
assert.equal(s.health, 18); assert.deepEqual(s.spent, ['dress']); assert(!s.discard.includes('dress'));
assert(E.newRun(1, A).cards.includes('dress'));

// Rooms
const at = (type, over) => { // any run standing in a room of this type
  for (let seed = 1; seed < 400; seed++) {
    let r = E.newRun(seed, M);
    while (r.status === 'map' && E.exits(r).length) { r = E.enter(r, E.exits(r)[0][1]); if (E.room(r).type === type) return { ...r, ...over }; r = E.take(r, null); }
  }
};
s = at('airlock', { health: 10, base: 40 });
assert.equal(E.take(s, { kind: 'rest', id: 'sleep' }).health, 26);
assert.equal(E.take(s, { kind: 'rest', id: 'settle' }).base, 20);
s = at('fight', { health: 10, status: 'cleared' });
assert.equal(E.offers(s).length, 4); assert.equal(E.take(s, E.offers(s)[3]).health, 18);
assert(E.newRun(5).map[5].every(x => x.type === 'airlock'));
s = at('salvage', { cards: ['sedate', 'rivet', 'burst', 'burst'], relics: [] });
assert.deepEqual(E.offers(s).map(o => o.kind), ['weld', 'relic', 'relic']);
assert.deepEqual(E.take(s, { kind: 'weld', id: 'steady' }).cards, ['burst', 'burst', 'steady']);
for (const o of E.offers(at('signal'))) assert.equal(E.take(at('signal'), o).status, 'map');
assert(E.take(at('signal', { health: 3 }), { kind: 'choice', id: 0 }).health >= 1);

// Whole runs with careless play: every map can be walked, state is never changed in place, no card goes missing.
let ends = {};
for (let seed = 0; seed < 400; seed++) {
  let r = E.newRun(seed, ALL.filter((_, i) => i !== seed % 4));
  assert.equal(r.map.length, 7);
  r.map.slice(0, 6).forEach((row, k) => { // every room can be reached and left
    assert(row.every(x => x.to.length >= 1 && x.to.every(t => r.map[k + 1][t])));
    if (k < 5) assert.equal(new Set(row.flatMap(x => x.to)).size, 3);
  });
  if (seed % 2) r.health = 900; // let half of them get far
  for (let n = 0; n < 900 && !['won', 'lost'].includes(r.status); n++) {
    const before = JSON.stringify(r);
    let next;
    if (r.status === 'map') { const e = E.exits(r); next = E.enter(r, e[n % e.length][1]); if (seed % 2) next.threats.forEach(t => { t.hp = Math.ceil(t.hp / 6); }); }
    else if (r.status !== 'play') { const o = E.offers(r); assert(o.length >= 2); assert.deepEqual(o, E.offers(r)); next = E.take(r, o[n % o.length]); }
    else {
      const i = r.hand.findIndex((_, k) => E.canPlay(r, k)), f = E.forecast(r);
      const steps = i < 0 || n % 5 === 4 ? E.endTurn(r) : E.play(r, i);
      next = last(steps);
      if (steps[steps.length - 1].text === 'Your turn.') assert.equal(r.health - next.health, f.damage);
      if (next.status === 'play') assert.equal([...next.hand, ...next.deck, ...next.discard, ...next.played, ...next.spent].length, next.cards.length);
      assert(next.panic >= 0 && next.panic < E.limit(next));
    }
    assert.equal(JSON.stringify(r), before);
    r = next;
  }
  ends[r.status] = (ends[r.status] || 0) + 1;
}
assert(ends.won > 20 && ends.lost > 20 && !ends.play, JSON.stringify(ends));
console.log('All rule checks passed.', ends);
