// Rule checks: node test.js
const assert = require('node:assert');
const E = require('./engine.js');
const last = steps => steps[steps.length - 1].state;
const set = (over, hand) => ({ ...E.newRun(1), hand, ...over });

assert.deepEqual([0, 39, 40, 64, 65, 89, 90, 99].map(p => E.mult(E.newRun(1), p)), [1, 1, 2, 2, 3, 3, 5, 5]);

// A crew's cards number six, and a hand is five cards with three oxygen.
for (const crew of ['Marine', 'Medic']) assert.equal(Object.values(E.CARDS).filter(c => c.crew === crew && !c.from).length, 6);
let s = E.newRun(7);
assert.equal(s.hand.length, 5); assert.equal(s.oxygen, 3);

// Panic goes up first, so a push from 85 hits at x5.
s = last(E.play(set({ panic: 85 }, ['burst']), 0));
assert.equal(s.panic, 93); assert.equal(s.stats.best, E.CARDS.burst.damage * 5);

// Reaching 100 breaks the card's owner: no hit, cards gone from every pile, panic 50.
s = last(E.play(set({ panic: 92 }, ['burst', 'butt', 'sedate']), 0));
assert.equal(s.panic, 50); assert.deepEqual(s.crew, ['Medic']); assert.deepEqual(s.hand, ['sedate']);
assert(![...s.deck, ...s.discard].some(id => E.CARDS[id].crew === 'Marine'));
assert.equal(s.stats.best, 0); assert.equal(s.edge, 'Medic');

// The loss carries into fight two, and losing both crew ends the run.
assert.deepEqual(E.nextFight(s).crew, ['Medic']);
assert.equal([...E.nextFight(s).deck, ...E.nextFight(s).hand].length, 6);
assert.equal(last(E.play({ ...s, panic: 95, hand: ['adren'] }, 0)).status, 'lost');

// A threat that tips panic over breaks whoever acted last.
s = last(E.play(set({ panic: 95 }, ['rivet']), 0));
assert.deepEqual(E.forecast(s).breaks, ['Medic']);

// The Stalker uses your multiplier; block does not depend on panic.
const stalker = { id: 'stalker', hp: 60, max: 60, power: 1, step: 0 };
assert.equal(E.forecast(set({ panic: 95, threats: [stalker] }, [])).damage, 20);
assert.equal(E.forecast(set({ panic: 20, threats: [stalker] }, [])).damage, 4);
assert.equal(E.forecast(set({ panic: 95, block: 9, threats: [stalker] }, [])).damage, 11);

// Playing never changes the state it was given; no cards are lost without a break.
for (let seed = 0; seed < 300; seed++) {
  let r = E.newRun(seed);
  for (let n = 0; n < 200 && r.status === 'play'; n++) {
    const before = JSON.stringify(r);
    const i = r.hand.findIndex((_, k) => E.canPlay(r, (k + n) % r.hand.length));
    const f = E.forecast(r);
    const steps = i < 0 || n % 5 === 4 ? E.endTurn(r) : E.play(r, (i + n) % r.hand.length);
    assert.equal(JSON.stringify(r), before);
    if (steps[steps.length - 1].text === 'Your turn.') assert.equal(r.health - last(steps).health, f.damage);
    r = last(steps);
    assert.equal(r.hand.length + r.deck.length + r.discard.length, r.cards.length);
    assert(r.panic >= 0 && r.panic < E.limit(r));
    if (r.status === 'cleared') r = E.nextFight(r, E.offers(r)[seed % 3]);
  }
}
// Relics
s = last(E.play(set({ panic: 95, relics: ['redline'] }, ['breach']), 0));
assert.equal(s.panic, 115); assert.equal(s.stats.best, E.CARDS.breach.damage * 7); assert.equal(s.crew.length, 2);
assert.equal(last(E.play(set({ panic: 125, relics: ['redline'] }, ['burst']), 0)).panic, 50);
s = last(E.play(set({ panic: 99, relics: ['tags'] }, ['burst']), 0));
assert.equal(E.mult(s), 3); // x2 at 50 panic, and one crew member gone
s = last(E.play(set({ panic: 85, relics: ['wind'] }, ['burst']), 0));
assert.equal(s.oxygen, 3);
s = last(E.play({ ...s, panic: 85, hand: ['burst'] }, 0));
assert.equal(s.oxygen, 2); // once a turn
s = set({ panic: 80, relics: ['exhale'] }, ['burst']); s.threats[0].hp = 1;
assert.equal(last(E.play(s, 0)).panic, 73);
assert.equal(last(E.play(set({ panic: 85, relics: ['skin'] }, ['brace']), 0)).block, E.CARDS.brace.block * 2);

// Welds: two cards out, one in, and only while both parts are still in the deck.
s = E.nextFight(E.newRun(1), { kind: 'weld', id: 'steady' });
assert.equal(s.cards.length, 11); assert(!s.cards.includes('sedate') && s.cards.includes('steady'));
s = last(E.play({ ...s, panic: 95, hand: ['steady'] }, 0));
assert.equal(s.stats.best, 16); assert.equal(s.panic, 80);
s = last(E.endTurn(last(E.play(set({ panic: 10 }, ['fireball']), 0))));
assert.equal(s.oxygen, 2); assert.equal(last(E.endTurn(s)).oxygen, 3);
const broken = { ...E.newRun(1), fight: 1, crew: ['Marine'], cards: ['burst', 'butt', 'shotgun'] };
assert.deepEqual(E.offers(broken).map(o => o.id)[0], 'close'); assert.equal(E.offers(broken).length, 3);
assert.deepEqual(E.offers(broken), E.offers(broken));

console.log('All rule checks passed.');
