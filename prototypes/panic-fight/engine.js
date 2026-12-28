// Nervewreck, panic fight prototype: all rules and numbers. No DOM in here.
// play() and endTurn() are pure: they take a state and return a list of steps,
// each { text, kind, state, by }. The last step holds the new state; by is the
// index of the threat that acted, if one did.
const Engine = (() => {
  const RULES = {
    hand: 5, oxygen: 3, health: 40, startPanic: 40, breakReset: 50,
    healBetweenFights: 12, limit: 100,
    // [panic at or above, multiplier]. No x4: the step at 90 is meant to be a cliff.
    curve: [[90, 5], [65, 3], [40, 2], [0, 1]],
  };

  // panic applies first, then damage uses the new multiplier.
  const CARDS = {
    burst:   { crew: 'Marine', name: 'Burst Fire',     cost: 1, damage: 5, panic: 8 },
    shotgun: { crew: 'Marine', name: 'Shotgun',        cost: 2, damage: 9, panic: 14 },
    flare:   { crew: 'Marine', name: 'Flare',          cost: 1, damage: 2, all: true, panic: 10 },
    butt:    { crew: 'Marine', name: 'Rifle Butt',     cost: 0, damage: 1, panic: 4 },
    breach:  { crew: 'Marine', name: 'Breach Charge',  cost: 3, damage: 14, panic: 20 },
    brace:   { crew: 'Marine', name: 'Brace',          cost: 1, block: 9, panic: 5 },
    sedate:  { crew: 'Medic',  name: 'Sedative',       cost: 1, panic: -30 },
    adren:   { crew: 'Medic',  name: 'Adrenaline',     cost: 0, panic: 12, draw: 2 },
    dress:   { crew: 'Medic',  name: 'Field Dressing', cost: 1, heal: 6 },
    breath:  { crew: 'Medic',  name: 'Slow Breath',    cost: 1, panic: -12, block: 6 },
    rivet:   { crew: 'Medic',  name: 'Rivet Gun',      cost: 1, damage: 3 },
    pulse:   { crew: 'Medic',  name: 'Pulse Check',    cost: 1, setPanic: 85, draw: 1 },
    // Welded from two cards at a workbench. The two parts leave the deck.
    steady:   { crew: 'Medic',  name: 'Steady Hands',   cost: 1, damage: 16, ignore: true, panic: -15, from: ['sedate', 'rivet'] },
    fireball: { crew: 'Marine', name: 'Fireball',       cost: 2, damage: 7, all: true, panic: 16, debt: 1, from: ['flare', 'breach'] },
    berserk:  { crew: 'Marine', name: 'Berserk',        cost: 1, damage: 9, panic: 20, draw: 1, from: ['shotgun', 'adren'] },
    digin:    { crew: 'Marine', name: 'Dig In',         cost: 1, block: 15, panic: -8, from: ['brace', 'breath'] },
    stabil:   { crew: 'Medic',  name: 'Stabilise',      cost: 1, heal: 8, setPanic: 85, draw: 1, from: ['dress', 'pulse'] },
    close:    { crew: 'Marine', name: 'Close Quarters', cost: 0, damage: 5, panic: 9, from: ['burst', 'butt'] },
  };

  const RELICS = {
    redline: { name: 'Red Line',    text: 'Panic can reach 130 before anyone breaks. From 110 it multiplies damage by 7.' },
    tags:    { name: 'Dog Tags',    text: 'Every crew member who has broken adds 1 to your multiplier.' },
    wind:    { name: 'Second Wind', text: 'The first card each turn that lifts panic to 90 or more gives you 1 oxygen.' },
    exhale:  { name: 'Exhale',      text: 'Every kill lowers panic by 15.' },
    skin:    { name: 'Thick Skin',  text: 'Your block is doubled while panic is 65 or more.' },
  };

  // Moves repeat in order. fear: true means your multiplier applies to its damage.
  const THREATS = {
    crawler:  { name: 'Crawler',  hp: 40, moves: [{ name: 'Claw', damage: 7 }, { name: 'Skitter', damage: 5, panic: 5 }] },
    screamer: { name: 'Screamer', hp: 34, moves: [{ name: 'Wail', panic: 6 }, { name: 'Shriek', damage: 3, panic: 12 }] },
    stalker:  { name: 'Stalker',  hp: 60, moves: [{ name: 'Hunt', damage: 4, fear: true }, { name: 'Circle', damage: 2, fear: true, panic: 4 }] },
  };
  // Each room: who is in it, how tough they are, and what you choose after it.
  const FIGHTS = [
    { threats: ['crawler', 'screamer'], hp: 0.85, damage: 1, reward: 'relic' },
    { threats: ['stalker', 'screamer'], hp: 1, damage: 1, reward: 'weld' },
    { threats: ['stalker', 'screamer', 'crawler'], hp: 1.1, damage: 1, reward: 'relic' },
    { threats: ['stalker', 'crawler', 'stalker'], hp: 1, damage: 1 },
  ];

  const copy = s => JSON.parse(JSON.stringify(s));
  const has = (s, relic) => s.relics.includes(relic);
  const limit = s => (has(s, 'redline') ? 130 : RULES.limit);
  const curve = s => (has(s, 'redline') ? [[110, 7], ...RULES.curve] : RULES.curve);
  const mult = (s, panic = s.panic) => curve(s).find(([at]) => panic >= at)[1] + (has(s, 'tags') ? s.stats.breaks.length : 0);
  const living = s => s.threats.filter(t => t.hp > 0);
  const move = t => {
    const all = THREATS[t.id].moves, m = all[t.step % all.length];
    return m.damage ? { ...m, damage: Math.round(m.damage * t.power) } : m;
  };

  function random(s) {
    s.seed = (s.seed + 0x6D2B79F5) | 0;
    let t = Math.imul(s.seed ^ (s.seed >>> 15), 1 | s.seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }
  function shuffle(s, a) {
    for (let i = a.length - 1; i > 0; i--) {
      const j = Math.floor(random(s) * (i + 1));
      [a[i], a[j]] = [a[j], a[i]];
    }
    return a;
  }
  function draw(s, n) {
    while (n-- > 0) {
      if (!s.deck.length) { s.deck = shuffle(s, s.discard); s.discard = []; }
      if (!s.deck.length) return;
      s.hand.push(s.deck.pop());
    }
  }
  function startTurn(s) {
    s.turn++; s.turns++; s.oxygen = RULES.oxygen - s.debt; s.debt = 0; s.block = 0; s.winded = false;
    draw(s, RULES.hand);
  }
  function startFight(s) {
    const room = FIGHTS[s.fight];
    s.threats = room.threats.map((id, i) => {
      const max = Math.round(THREATS[id].hp * room.hp);
      // Two of a kind start on different moves.
      return { id, hp: max, max, power: room.damage, step: room.threats.indexOf(id) < i ? 1 : 0 };
    });
    s.deck = shuffle(s, s.cards.slice());
    s.hand = []; s.discard = []; s.turn = 0; s.target = 0; s.debt = 0;
    s.panic = RULES.startPanic; s.status = 'play';
    startTurn(s);
  }
  function newRun(seed) {
    const s = {
      v: 2, seed: seed | 0, cards: Object.keys(CARDS).filter(id => !CARDS[id].from), relics: [], fight: 0, turns: 0, health: RULES.health, crew: ['Marine', 'Medic'], edge: 'Marine',
      stats: { peak: 0, best: 0, bestName: '', turnsHigh: 0, breaks: [] },
    };
    startFight(s);
    return s;
  }
  // Up to three choices after a cleared room. The same state always gives the same three.
  function offers(prev) {
    const s = copy(prev);
    const relics = shuffle(s, Object.keys(RELICS).filter(id => !has(s, id))).map(id => ({ kind: 'relic', id }));
    const welds = shuffle(s, Object.keys(CARDS).filter(id => CARDS[id].from && CARDS[id].from.every(c => s.cards.includes(c)))).map(id => ({ kind: 'weld', id }));
    return (FIGHTS[s.fight].reward === 'weld' ? [...welds, ...relics] : relics).slice(0, 3);
  }
  function nextFight(prev, offer) {
    const s = copy(prev);
    if (offer && offer.kind === 'relic') s.relics.push(offer.id);
    if (offer && offer.kind === 'weld') {
      const parts = CARDS[offer.id].from;
      s.cards = [...s.cards.filter(id => !parts.includes(id)), offer.id];
    }
    s.fight++;
    s.health = Math.min(RULES.health, s.health + RULES.healBetweenFights);
    startFight(s);
    return s;
  }

  // Returns true if someone broke.
  function setPanic(s, value, log) {
    if (value < limit(s)) {
      s.panic = Math.max(0, value);
      s.stats.peak = Math.max(s.stats.peak, s.panic);
      return false;
    }
    const who = s.edge;
    const keep = id => CARDS[id].crew !== who;
    s.crew = s.crew.filter(c => c !== who);
    for (const pile of ['hand', 'deck', 'discard', 'cards']) s[pile] = s[pile].filter(keep);
    s.panic = RULES.breakReset;
    s.stats.peak = limit(s);
    s.stats.breaks.push(who);
    s.edge = s.crew[0] || null;
    if (!s.crew.length) s.status = 'lost';
    log(`${who} breaks. Their cards are gone.`, 'break');
    return true;
  }
  function hit(s, t, amount, name) {
    t.hp = Math.max(0, t.hp - amount);
    if (amount > s.stats.best) { s.stats.best = amount; s.stats.bestName = name; }
  }
  function recorder(s) {
    const steps = [];
    return [steps, (text, kind, by) => steps.push({ text, kind, state: copy(s), by })];
  }

  const canPlay = (s, i) => s.status === 'play' && !!s.hand[i] && CARDS[s.hand[i]].cost <= s.oxygen;

  // What a card is worth right now: panic lands first, then the multiplier applies.
  function worth(s, id) {
    const c = CARDS[id], panic = Math.max(0, c.setPanic ?? s.panic + (c.panic || 0));
    return {
      panic, breaks: panic >= limit(s),
      damage: (c.damage || 0) * (c.ignore ? 1 : mult(s, panic)),
      block: (c.block || 0) * (has(s, 'skin') && panic >= 65 ? 2 : 1),
    };
  }

  function play(prev, i) {
    const s = copy(prev), [steps, log] = recorder(s);
    if (!canPlay(s, i)) return steps;
    const id = s.hand.splice(i, 1)[0], c = CARDS[id], w = worth(s, id), before = s.panic;
    s.oxygen -= c.cost;
    s.edge = c.crew;
    if (setPanic(s, w.panic, log)) return steps; // the card is lost with its owner
    if (has(s, 'wind') && !s.winded && before < 90 && s.panic >= 90) { s.winded = true; s.oxygen++; }
    if (c.debt) s.debt += c.debt;
    s.discard.push(id);
    let said = `${c.name}.`;
    if (c.damage) {
      const amount = w.damage, alive = living(s).length;
      const targets = c.all ? living(s) : [s.threats[s.target]];
      for (const t of targets) hit(s, t, amount, c.name);
      if (has(s, 'exhale')) s.panic = Math.max(0, s.panic - 15 * (alive - living(s).length));
      said = `${c.name} hits for ${amount}${c.all ? ' each' : ''}.`;
    }
    s.block += w.block;
    if (c.heal) s.health = Math.min(RULES.health, s.health + c.heal);
    if (c.draw) draw(s, c.draw);
    if (s.threats[s.target].hp <= 0) s.target = Math.max(0, s.threats.findIndex(t => t.hp > 0));
    if (!living(s).length) s.status = s.fight + 1 < FIGHTS.length ? 'cleared' : 'won';
    log(said, c.damage ? 'hit' : 'card');
    return steps;
  }

  function endTurn(prev) {
    const s = copy(prev), [steps, log] = recorder(s);
    if (s.status !== 'play') return steps;
    if (s.panic >= 90) s.stats.turnsHigh++;
    s.discard.push(...s.hand); s.hand = [];
    for (const t of living(s)) {
      const m = move(t), by = s.threats.indexOf(t);
      t.step++;
      // Damage lands before the same move's panic, so the shown number holds.
      if (m.damage) {
        const raw = m.damage * (m.fear ? mult(s) : 1);
        const soaked = Math.min(s.block, raw);
        s.block -= soaked;
        s.health = Math.max(0, s.health - (raw - soaked));
        if (s.health <= 0) s.status = 'lost';
        log(`${THREATS[t.id].name}: ${m.name}, ${raw - soaked} damage${soaked ? ` (${soaked} blocked)` : ''}.`, 'hurt', by);
        if (s.status === 'lost') return steps;
      }
      if (m.panic) {
        if (!setPanic(s, s.panic + m.panic, log)) log(`${THREATS[t.id].name}: ${m.name}, +${m.panic} panic.`, 'fear', by);
        if (s.status === 'lost') return steps;
      }
    }
    startTurn(s);
    log('Your turn.', 'turn');
    return steps;
  }

  // What ending the turn now would do, with nothing hidden revealed.
  function forecast(s) {
    const steps = endTurn(s);
    if (!steps.length) return null;
    const end = steps[steps.length - 1].state;
    const from = s.stats.breaks.length;
    return { damage: s.health - end.health, panic: end.panic, dead: end.health <= 0, breaks: end.stats.breaks.slice(from) };
  }

  return { RULES, CARDS, RELICS, THREATS, FIGHTS, mult, curve, limit, worth, move, living, newRun, offers, nextFight, canPlay, play, endTurn, forecast, copy };
})();
if (typeof module !== 'undefined') module.exports = Engine;
