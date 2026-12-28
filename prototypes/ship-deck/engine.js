// Nervewreck, one full deck of the ship: all rules and numbers. No DOM in here.
// Every function that changes a run is pure: it takes a state and returns a new one,
// or a list of steps { text, kind, state, by }. The last step holds the new state;
// by is the index of the threat that acted, if one did.
const Engine = (() => {
  const RULES = {
    hand: 5, oxygen: 3, health: 40, startPanic: 40, breakReset: 50, limit: 100, crewSize: 3,
    healAfterFight: 6,
    patch: 8, // health for taking no card after a fight
    team: 3, // when all three crew act in one turn, every threat takes this for each card played so far
    runner: .22, // how often a fight has a Runner in it, if there is space
    deeper: 1.3, // how much tougher the threat behind one more door is
    lastOxygen: 2, // extra oxygen for the last breath
    rare: 1 / 8, // how often a found card is its rare version
    calm: 40, // below this, cards and devices marked calm count double
    curve: [[90, 5], [65, 3], [40, 2], [0, 1]], // [panic at or above, multiplier]
  };

  const CREW = {
    Marine:   { role: 'Lands big hits. Spikes panic.' },
    Medic:    { role: 'Raises or lowers panic precisely.' },
    Engineer: { role: 'Builds devices that act every turn. Best below 40 panic.' },
    Android:  { role: 'Same numbers at any panic. Never breaks, never multiplied.', immune: true },
  };

  // Panic applies first, then damage uses the new multiplier.
  // calm: damage and block double below 40 panic. device: stays for the fight and acts every turn.
  // once: gone until the next fight, so nobody stalls to heal.
  // flat: the multiplier never applies. core: in the deck from the start; the rest are found.
  const CARDS = {
    burst:   { crew: 'Marine', core: 1, name: 'Burst Fire',     cost: 1, damage: 6, panic: 8 },
    shotgun: { crew: 'Marine', core: 1, name: 'Shotgun',        cost: 2, damage: 11, panic: 14 },
    flare:   { crew: 'Marine', core: 1, name: 'Flare',          cost: 1, damage: 2, all: true, panic: 10 },
    brace:   { crew: 'Marine', core: 1, name: 'Brace',          cost: 1, block: 9, panic: 5 },
    butt:    { crew: 'Marine', name: 'Rifle Butt',     cost: 0, damage: 2, panic: 4 },
    breach:  { crew: 'Marine', name: 'Breach Charge',  cost: 3, damage: 18, panic: 20 },

    sedate:  { crew: 'Medic', core: 1, name: 'Sedative',       cost: 1, panic: -30 },
    adren:   { crew: 'Medic', core: 1, name: 'Adrenaline',     cost: 0, panic: 12, draw: 2 },
    pulse:   { crew: 'Medic', name: 'Pulse Check',    cost: 1, setPanic: 85, draw: 1 },
    rivet:   { crew: 'Medic', core: 1, name: 'Rivet Gun',      cost: 1, damage: 5 },
    dress:   { crew: 'Medic', core: 1, name: 'Field Dressing', cost: 1, heal: 8, once: true },
    breath:  { crew: 'Medic', name: 'Slow Breath',    cost: 1, panic: -12, block: 7 },

    turret:  { crew: 'Engineer', core: 1, name: 'Turret',     cost: 1, device: { damage: 3, calm: true } },
    vent:    { crew: 'Engineer', core: 1, name: 'Vent',       cost: 1, device: { panic: -9 } },
    plate:   { crew: 'Engineer', core: 1, name: 'Hull Plate', cost: 1, block: 6, calm: true },
    over:    { crew: 'Engineer', core: 1, name: 'Overclock',  cost: 1, damage: 4, calm: true, fire: true },
    coil:    { crew: 'Engineer', name: 'Arc Coil',   cost: 2, device: { damage: 4, all: true, calm: true } },
    shield:  { crew: 'Engineer', name: 'Shield Rig', cost: 2, device: { block: 3 } },

    servo:   { crew: 'Android', core: 1, flat: true, name: 'Servo Punch', cost: 1, damage: 11 },
    rail:    { crew: 'Android', core: 1, flat: true, name: 'Rail Shot',   cost: 2, damage: 24 },
    frame:   { crew: 'Android', core: 1, flat: true, name: 'Hold Frame',  cost: 1, block: 9 },
    scan:    { crew: 'Android', core: 1, flat: true, name: 'Scan',        cost: 0, draw: 1, block: 1 },
    sweep:   { crew: 'Android', flat: true, name: 'Cold Sweep',  cost: 2, damage: 11, all: true },
    coolant: { crew: 'Android', flat: true, name: 'Coolant',     cost: 1, panic: -14, block: 5 },

    // extra: offered only once it has been unlocked.
    suppress: { crew: 'Marine',   extra: true, name: 'Suppress',  cost: 2, damage: 5, all: true, block: 6, panic: 9 },
    defib:    { crew: 'Medic',    extra: true, name: 'Defib',     cost: 1, heal: 5, setPanic: 65, once: true },
    mine:     { crew: 'Engineer', extra: true, name: 'Trip Mine', cost: 1, damage: 8, calm: true },
    core:     { crew: 'Android',  extra: true, flat: true, name: 'Cold Core', cost: 1, damage: 10, draw: 1 },

    // Never offered: the Spare Battery's own device.
    drone:   { crew: 'Engineer', token: true, name: 'Drone', cost: 1, device: { damage: 3 } },

    // Welded from two cards at a workbench. The two parts leave the deck.
    steady:   { crew: 'Medic',    name: 'Steady Hands',   cost: 1, damage: 14, ignore: true, panic: -15, from: ['sedate', 'rivet'] },
    fireball: { crew: 'Marine',   name: 'Fireball',       cost: 2, damage: 7, all: true, panic: 16, debt: 1, from: ['flare', 'breach'] },
    berserk:  { crew: 'Marine',   name: 'Berserk',        cost: 1, damage: 9, panic: 20, draw: 1, from: ['shotgun', 'adren'] },
    digin:    { crew: 'Marine',   name: 'Dig In',         cost: 1, block: 13, panic: -5, from: ['brace', 'breath'] },
    stabil:   { crew: 'Medic',    name: 'Stabilise',      cost: 1, heal: 10, setPanic: 85, draw: 1, once: true, from: ['dress', 'pulse'] },
    close:    { crew: 'Marine',   name: 'Close Quarters', cost: 0, damage: 5, panic: 9, from: ['burst', 'butt'] },
    sentry:   { crew: 'Engineer', name: 'Hot Sentry',     cost: 1, panic: 8, device: { damage: 3, hot: true }, from: ['turret', 'burst'] },
    freezer:  { crew: 'Engineer', name: 'Deep Freeze',    cost: 1, device: { panic: -9, block: 2 }, from: ['vent', 'frame'] },
    bulwark:  { crew: 'Engineer', name: 'Bulwark',        cost: 1, block: 8, calm: true, draw: 1, from: ['plate', 'scan'] },
    drive:    { crew: 'Engineer', name: 'Overdrive',      cost: 0, damage: 4, calm: true, fire: true, from: ['over', 'adren'] },
    execute:  { crew: 'Android',  flat: true, name: 'Railgun', cost: 2, damage: 31, from: ['rail', 'servo'] },
  };

  // Every card you can find has a rare version, id plus '+'. It is stronger in what the card already does.
  function rare({ core, ...c }) {
    const more = n => Math.ceil(n * 1.5), r = { ...c, rare: true };
    if (c.damage) r.damage = more(c.damage);
    if (c.block) r.block = more(c.block);
    if (c.heal) r.heal = c.heal + 4;
    if (c.draw) r.draw = c.draw + 1;
    if (c.panic < 0 && !c.block) r.panic = Math.round(c.panic * 1.3);
    if (c.device) r.device = { ...c.device, ...(c.device.damage && { damage: c.device.damage + 2 }), ...(c.device.block && { block: c.device.block + 2 }), ...(c.device.panic && { panic: c.device.panic - 5 }) };
    return r;
  }
  for (const [id, c] of Object.entries(CARDS)) if (!c.from && !c.token) CARDS[id + '+'] = rare(c);

  const RELICS = {
    redline: { name: 'Red Line',      text: 'Panic can reach 130 before anyone breaks. The multiplier still stops at 5.' },
    tags:    { name: 'Dog Tags',      text: 'When someone breaks, every threat takes 35 damage. From then on your multiplier is 1 higher for each crew member lost.' },
    wind:    { name: 'Second Wind',   text: 'The first card each turn that lifts panic to 90 or more gives you 1 oxygen.' },
    exhale:  { name: 'Exhale',        text: 'Every kill lowers panic by 20 and heals 3.' },
    skin:    { name: 'Thick Skin',    text: 'At 65 panic or more, each block card blocks 3 more.' },
    ice:     { name: 'Ice Water',     text: 'Below 40 panic your multiplier is 4.' },
    battery: { name: 'Spare Battery', text: 'Every fight starts with a Drone running. It deals 3 damage every turn.' },
    quiet:   { name: 'Quiet Boots',   text: 'End your turn below 40 panic and you start the next with 1 more oxygen.' },
    spill:   { extra: true, name: 'Spillover',  text: 'Damage beyond a kill carries on into the next threat.' },
    fuse:    { extra: true, name: 'Short Fuse', text: 'Every third card in a turn deals 4 damage to every threat.' },
    chorus:  { extra: true, name: 'Chorus',     text: 'All together strikes a second time for almost half the damage.' },
    airline: { extra: true, name: 'Air Line',   text: 'Every kill on your turn draws a card.' },
  };

  // Earned in one run, offered from the next. They add variety more than strength.
  const UNLOCKS = [
    { id: 'spill', text: 'Deal 60 damage in one hit.', done: s => s.stats.best >= 60 },
    { id: 'fuse', text: 'Play 6 cards in one turn.', done: s => s.stats.chain >= 6 },
    { id: 'chorus', text: 'Set off All together 6 times in one run.', done: s => s.stats.team >= 6 },
    { id: 'airline', text: 'Kill two threats in one turn.', done: s => s.stats.multi >= 2 },
    { id: 'suppress', text: 'Make two close calls in one run.', done: s => s.stats.close >= 2 },
    { id: 'defib', text: 'Clear a room with 10 health or less.', done: s => s.status === 'cleared' && s.health <= 10 + RULES.healAfterFight },
    { id: 'mine', text: 'Run three devices at once.', done: s => s.devices.length >= 3 },
    { id: 'core', text: 'Reach the Captain with all three crew.', done: s => !!s.at && s.at[0] === DECK_PLAN.length - 1 && s.crew.length === RULES.crewSize },
  ];

  // Moves repeat in order. charge: dealing this much damage while it is the next move stops it, and the threat loses its turn.
  // fear: your multiplier applies to its damage. grow: hits harder each time. hits: lands that many times.
  // shell: soaks up damage until its next move. choke: you start your next turn with less oxygen. heal: it recovers.
  const THREATS = {
    crawler:  { name: 'Crawler',  hp: 40, moves: [{ name: 'Claw', damage: 7 }, { name: 'Skitter', damage: 5, panic: 5 }, { name: 'Pounce', damage: 14, charge: 18 }, { name: 'Shell up', damage: 3, shell: 8 }] },
    screamer: { name: 'Screamer', hp: 34, moves: [{ name: 'Wail', panic: 8 }, { name: 'Shriek', damage: 4, panic: 13 }, { name: 'Howl', damage: 6, panic: 22, charge: 15 }, { name: 'Stifle', panic: 4, choke: 1 }] },
    stalker:  { name: 'Stalker',  hp: 60, moves: [{ name: 'Hunt', damage: 4, fear: true }, { name: 'Circle', damage: 2, fear: true, panic: 4 }, { name: 'Lunge', damage: 7, fear: true, charge: 22 }, { name: 'Rend', damage: 2, hits: 2, fear: true }] },
    bloom:    { name: 'Bloom',    hp: 46, moves: [{ name: 'Spread', damage: 4, grow: 2 }, { name: 'Spores', panic: 7, heal: 5 }, { name: 'Burst', damage: 10, grow: 1, choke: 1, charge: 18 }, { name: 'Strangle', damage: 3, grow: 1, choke: 1 }] },
    captain:  { name: 'Captain',  hp: 152, moves: [{ name: 'Roll call', damage: 11, grow: 1 }, { name: 'Stare', damage: 3, fear: true, panic: 8 }, { name: 'Reel in', damage: 8, hits: 3, charge: 34 }, { name: 'Order', damage: 6, panic: 12 }, { name: 'Close ranks', shell: 20, panic: 5 }] },
    // Never attacks. Caught in time, it leaves better prizes behind.
    runner:   { name: 'Runner',   hp: 26, moves: [{ name: 'Escapes in 3' }, { name: 'Escapes in 2' }, { name: 'Escapes next', flee: true }] },
  };
  const ROOMS = {
    fight:   { name: 'Threats', prize: 'a new card' },
    nest:    { name: 'Nest', prize: 'a relic' },
    salvage: { name: 'Salvage', prize: 'weld two cards, or a relic' },
    airlock: { name: 'Airlock', prize: 'rest' },
    signal:  { name: 'Signal', prize: 'unknown' },
    bridge:  { name: 'Bridge', prize: 'the way out of this deck' },
  };
  // The ship, from the room you enter by up to the bridge. Each row is shuffled across three lanes.
  const DECK_PLAN = [
    ['fight', 'fight', 'fight'],
    ['salvage', 'signal', 'fight'],
    ['fight', 'nest', 'fight'],
    ['airlock', 'signal', 'salvage'],
    ['fight', 'nest', 'fight'],
    ['airlock', 'airlock', 'airlock'], // every route can rest before the Captain
    ['bridge'],
  ];
  const PACKS = {
    early: [['crawler', 'screamer'], ['stalker'], ['bloom', 'screamer'], ['crawler', 'crawler']],
    late: [['stalker', 'screamer'], ['stalker', 'bloom'], ['crawler', 'bloom'], ['crawler', 'screamer', 'crawler']],
    nest: [['stalker', 'screamer', 'crawler'], ['stalker', 'bloom', 'crawler'], ['bloom', 'screamer', 'bloom']],
  };
  // How threats scale by row.
  const TOUGH = [0.85, 0.95, 1.1, 1.1, 1.2, 1.2, 1.1];
  const POWER = [1, 1, 1.1, 1.1, 1.15, 1.15, 1.1];

  // Threat levels hit harder and frighten more. Health moves less, so fights don't get longer.
  const LEVELS = [
    { name: 'Static', damage: 1.26, panic: 0, hp: 1.2, text: 'For a first run.' },
    { name: 'Mayday', damage: 1.35, panic: 1, hp: 1.25, text: 'They hit harder and frighten more.' },
    { name: 'Last Words', damage: 1.51, panic: 2, hp: 1.32, text: 'A mistake costs you someone.' },
    { name: 'Nervewreck', damage: 1.72, panic: 4, hp: 1.38, text: 'Nobody should come back from this.' },
  ];

  const RESTS = {
    sleep:  { name: 'Sleep', text: 'Recover 16 health.', heal: 16 },
    settle: { name: 'Settle', text: 'Start every fight on this deck with 20 less panic.', base: -20 },
    wire:   { name: 'Stay Wired', text: 'Start every fight on this deck with 25 more panic, and 1 more oxygen on the first turn.', base: 25, rush: 1 },
  };
  // Every outcome is shown before you choose. Nothing here is rolled in secret.
  const SIGNALS = {
    voice: { title: 'It knows your name', text: 'The radio has been off for an hour. It says the {who}’s name, twice, in a voice from home.', choices: [
      { name: 'Answer it', text: 'Your next fight starts at 85 panic.', next: 85, relic: true },
      { name: 'Pull the battery', text: 'Recover 8 health.', heal: 8 }] },
    knocking: { title: 'Knocking', text: 'Something is knocking on the inside of a locked cabin. It stops when you stop walking.', choices: [
      { name: 'Open it', text: 'Lose 9 health.', heal: -9, relic: true },
      { name: 'Keep walking', text: 'Your next fight starts at 20 panic.', next: 20 }] },
    distress: { title: 'Your own distress call', text: 'It is the {who}’s voice, calling for help. The recording is dated tomorrow.', choices: [
      { name: 'Listen to the end', text: 'Start every fight on this deck with 15 more panic.', base: 15, relic: true },
      { name: 'Wipe the tape', text: 'Start every fight on this deck with 10 less panic.', base: -10 }] },
    pods: { title: 'The sleeping pods', text: 'Four pods. Three hold people who look like you. The fourth is open, and warm.', choices: [
      { name: 'Climb in', text: 'Recover all health. Your next fight starts at 85 panic.', heal: 99, next: 85 },
      { name: 'Strip the pod', text: 'Lose 5 health.', heal: -5, relic: true }] },
  };

  const copy = s => JSON.parse(JSON.stringify(s));
  const has = (s, relic) => s.relics.includes(relic);
  const humans = s => s.crew.filter(c => !CREW[c].immune);
  const limit = s => (has(s, 'redline') ? 130 : RULES.limit);
  const mult = (s, panic = s.panic) => (has(s, 'ice') && panic < RULES.calm ? 4 : RULES.curve.find(([at]) => panic >= at)[1])
    + (has(s, 'tags') ? s.stats.breaks.length : 0);
  const living = s => s.threats.filter(t => t.hp > 0);
  const move = (t, ahead = 0) => { // ahead: how many turns further on
    t = { ...t, step: t.step + ahead };
    const all = THREATS[t.id].moves, m = all[t.step % all.length];
    return {
      ...m,
      hits: m.hits || 1,
      damage: m.damage && Math.round(m.damage * t.power) + (m.grow || 0) * t.step, // for each hit
      shell: m.shell && Math.round(m.shell * t.power), heal: m.heal && Math.round(m.heal * t.power),
      panic: m.panic && m.panic + (t.fright || 0),
      charge: m.charge && Math.round(m.charge * t.max / THREATS[t.id].hp),
    };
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

  // The run
  function buildMap(s) {
    const signals = shuffle(s, Object.keys(SIGNALS));
    const packs = Object.fromEntries(Object.entries(PACKS).map(([k, v]) => [k, shuffle(s, v.slice())]));
    const deal = k => { const p = packs[k].shift(); packs[k].push(p); return p; };
    return DECK_PLAN.map((plan, row) => shuffle(s, plan.slice()).map((type, lane) => {
      const room = { type, to: [] };
      if (type === 'fight') room.threats = deal(row < 2 ? 'early' : 'late');
      if (type === 'nest') room.threats = deal('nest');
      if (type === 'bridge') room.threats = ['captain'];
      if (type === 'signal') { room.signal = signals.shift(); }
      if (row + 1 < DECK_PLAN.length) {
        const wide = DECK_PLAN[row + 1].length;
        if (wide === 1) room.to = [0];
        else room.to = lane === 1 ? [1, random(s) < 0.5 ? 0 : 2].sort() : [lane, 1].sort();
      }
      return room;
    }));
  }
  function newRun(seed, crew = ['Marine', 'Medic', 'Engineer'], level = 1, extra = []) {
    const s = {
      v: 3, level, extra: extra.slice(), seed: seed | 0, crew: crew.slice(), started: crew.slice(),
      cards: Object.keys(CARDS).filter(id => CARDS[id].core && crew.includes(CARDS[id].crew)),
      relics: [], health: RULES.health, base: RULES.startPanic, rush: 0, next: null, at: null, path: [], status: 'map',
      threats: [], hand: [], deck: [], discard: [], played: [], devices: [], spent: [], panic: RULES.startPanic,
      oxygen: 0, block: 0, debt: 0, bonus: 0, winded: false, target: 0, turn: 0, turns: 0, fights: 0,
      stats: { peak: 0, best: 0, bestName: '', turnsHigh: 0, turnsLow: 0, breaks: [] },
    };
    s.edge = humans(s)[0];
    s.map = buildMap(s);
    return s;
  }
  const room = s => s.map[s.at[0]][s.at[1]];
  const exits = s => (s.at ? room(s).to.map(lane => [s.at[0] + 1, lane]) : s.map[0].map((_, lane) => [0, lane]));
  function enter(prev, lane) {
    const s = copy(prev);
    s.at = exits(s).find(e => e[1] === lane);
    s.path.push(lane); s.pushed = s.caught = false;
    if (room(s).threats) startFight(s); else Object.assign(s, { status: room(s).type, hand: [], devices: [], block: 0 });
    return s;
  }
  const clampStart = p => Math.max(0, Math.min(95, p));
  // Behind the next door: one tougher threat, known before you choose. Your panic stays where it is.
  const beyond = s => ({ early: ['stalker', 'bloom', 'crawler'], late: ['stalker', 'bloom', 'stalker'] })[s.at[0] < 2 ? 'early' : 'late'][Math.abs(s.seed) % 3];
  const canPush = s => s.status === 'cleared' && room(s).type === 'fight' && !s.pushed && !s.caught;
  function push(prev) {
    const s = copy(prev);
    if (!canPush(s)) return s;
    s.next = s.panic; s.pushed = true;
    startFight(s, [beyond(s)], RULES.deeper);
    return s;
  }
  function startFight(s, threats = room(s).threats, extra = 1) {
    const level = LEVELS[(s.level || 1) - 1], tough = TOUGH[s.at[0]] * level.hp * extra;
    s.fights++;
    if (room(s).type === 'fight' && extra === 1 && threats.length < 3 && random(s) < RULES.runner) threats = [...threats, 'runner'];
    s.threats = threats.map((id, i) => {
      const max = Math.round(THREATS[id].hp * tough);
      // Two of a kind start on different moves; a Bloom always starts small.
      return { id, hp: max, max, power: POWER[s.at[0]] * level.damage, fright: level.panic, step: id !== 'bloom' && threats.indexOf(id) < i ? 1 : 0 };
    });
    s.deck = shuffle(s, s.cards.slice());
    s.hand = []; s.discard = []; s.played = []; s.spent = []; s.devices = has(s, 'battery') ? ['drone'] : [];
    s.turn = 0; s.target = 0; s.debt = 0; s.bonus = s.rush; s.called = false;
    s.panic = clampStart(s.next ?? s.base); s.next = null;
    s.edge = humans(s).includes(s.edge) ? s.edge : humans(s)[0];
    s.status = 'play';
    startTurn(s);
  }
  function startTurn(s) {
    s.turn++; s.turns++;
    s.oxygen = RULES.oxygen - s.debt + s.bonus; s.debt = 0; s.bonus = 0;
    s.block = 0; s.winded = false; s.ending = false;
    s.chain = 0; s.acted = []; s.teamed = false; s.felled = 0;
    for (const t of living(s)) t.charge = move(t).charge || 0;
    draw(s, RULES.hand);
  }

  // The choices waiting in this room. The same state always gives the same choices.
  function offers(prev) {
    const s = copy(prev);
    const known = (list, id) => !list[id].extra || (s.extra || []).includes(id);
    const relics = shuffle(s, Object.keys(RELICS).filter(id => !has(s, id) && known(RELICS, id))).map(id => ({ kind: 'relic', id }));
    const of = room(s).type;
    if (of === 'nest') return relics.slice(0, 3);
    if (of === 'fight') {
      const pool = Object.keys(CARDS).filter(id => !CARDS[id].from && !CARDS[id].token && !CARDS[id].rare && known(CARDS, id) && s.crew.includes(CARDS[id].crew)), have = id => s.cards.includes(id) || s.cards.includes(id + '+');
      // Cards you don't have yet come up first.
      const order = [...shuffle(s, pool.filter(id => !have(id))), ...shuffle(s, pool.filter(have))];
      // Another door or a caught Runner: rare cards and a relic.
      if (s.pushed || s.caught) return [...order.slice(0, 2).map(id => ({ kind: 'card', id: id + '+' })), ...relics.slice(0, 1), { kind: 'patch' }];
      return [...order.slice(0, 2), ...shuffle(s, order.slice(2)).slice(0, 1)].map(id => ({ kind: 'card', id: random(s) < RULES.rare ? id + '+' : id })).concat({ kind: 'patch' });
    }
    if (of === 'salvage') {
      const welds = shuffle(s, Object.keys(CARDS).filter(id => CARDS[id].from && CARDS[id].from.every(c => s.cards.includes(c)))).map(id => ({ kind: 'weld', id }));
      return [...welds.slice(0, 2), ...relics].slice(0, 3);
    }
    if (of === 'airlock') return Object.keys(RESTS).map(id => ({ kind: 'rest', id }));
    if (of === 'signal') return SIGNALS[room(s).signal].choices.map((c, i) => ({ kind: 'choice', id: i, relic: c.relic && relics.length ? relics[0].id : undefined }));
    return [];
  }
  function take(prev, offer) {
    const s = copy(prev);
    if (offer) {
      const { kind, id } = offer;
      if (kind === 'relic') s.relics.push(id);
      if (kind === 'card') s.cards.push(id);
      if (kind === 'patch') s.health = Math.min(RULES.health, s.health + RULES.patch);
      if (kind === 'weld') {
        for (const part of CARDS[id].from) s.cards.splice(s.cards.indexOf(part), 1);
        s.cards.push(id);
      }
      const does = kind === 'rest' ? RESTS[id] : kind === 'choice' ? SIGNALS[room(s).signal].choices[id] : {};
      if (does.heal) s.health = Math.max(1, Math.min(RULES.health, s.health + does.heal));
      if (does.base) s.base = clampStart(s.base + does.base);
      if (does.rush) s.rush += does.rush;
      if (does.next) s.next = does.next;
      if (offer.relic) s.relics.push(offer.relic);
    }
    s.status = 'map'; s.threats = [];
    return s;
  }

  // The fight
  function hit(s, t, amount, name) {
    const soaked = Math.min(t.shell || 0, amount);
    if (soaked) t.shell -= soaked;
    t.hp = Math.max(0, t.hp - amount + soaked);
    if (t.charge > 0) {
      t.charge = Math.max(0, t.charge - amount + soaked);
      if (!t.charge && t.hp > 0) { t.stunned = true; s.stats.broken = (s.stats.broken || 0) + 1; }
    }
    if (amount > s.stats.best) { s.stats.best = amount; s.stats.bestName = name; }
  }
  let fired = []; // relics that did something since the last step, in order, for the page to show
  const fire = (id, text) => fired.push({ id, text });
  function settle(s, alive) { // after anything that can kill
    const kills = alive - living(s).length;
    s.felled = (s.felled || 0) + kills;
    if (kills && s.threats.some(t => t.id === 'runner' && t.hp <= 0 && !t.fled)) s.caught = true;
    s.stats.multi = Math.max(s.stats.multi || 0, s.felled);
    // Every kill gives back 1 oxygen, next turn if this one is over.
    if (s.ending) s.bonus += kills; else s.oxygen += kills;
    if (kills && has(s, 'airline') && !s.ending) { draw(s, kills); fire('airline', `Draw ${kills}`); }
    if (kills && has(s, 'exhale')) {
      fire('exhale', `−${20 * kills} panic`);
      s.panic = Math.max(0, s.panic - 20 * kills); s.health = Math.min(RULES.health, s.health + 3 * kills);
    }
    cleared(s);
  }
  function cleared(s) {
    if (s.threats[s.target].hp <= 0) s.target = Math.max(0, s.threats.findIndex(t => t.hp > 0));
    if (!living(s).length && s.status === 'play') {
      s.status = room(s).type === 'bridge' ? 'won' : 'cleared'; s.last = false;
      s.health = Math.min(RULES.health, s.health + RULES.healAfterFight);
    }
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
    for (const pile of ['hand', 'deck', 'discard', 'played', 'cards', 'devices', 'spent']) s[pile] = s[pile].filter(keep);
    s.panic = RULES.breakReset;
    s.stats.peak = limit(s);
    s.stats.breaks.push(who);
    s.edge = humans(s)[0] || null;
    if (!s.edge) s.status = 'lost';
    else if (has(s, 'tags')) {
      const alive = living(s).length;
      fire('tags', '35 damage each');
      for (const t of living(s)) hit(s, t, 35, 'Dog Tags');
      settle(s, alive);
    }
    log(`The ${who} breaks. Their cards are gone.`, 'break');
    return true;
  }
  function recorder(s) {
    const steps = [];
    fired = [];
    s.played ||= []; // runs saved before this pile existed
    return [steps, (text, kind, by, hit, move) => { steps.push({ text, kind, state: copy(s), by, hit, move, fired }); fired = []; }];
  }

  const canPlay = (s, i) => s.status === 'play' && !!s.hand[i] && CARDS[s.hand[i]].cost <= s.oxygen;

  // What a card is worth right now: panic lands first, then the multiplier applies.
  function worth(s, id) {
    const c = CARDS[id], panic = Math.max(0, c.setPanic ?? s.panic + (c.panic || 0));
    const calm = c.calm && panic < RULES.calm ? 2 : 1;
    return {
      panic, breaks: !CREW[c.crew].immune && panic >= limit(s),
      damage: (c.damage || 0) * calm * (c.ignore || c.flat || c.calm ? 1 : mult(s, panic)),
      block: (c.block || 0) * calm + (c.block && has(s, 'skin') && panic >= 65 ? 3 : 0),
    };
  }
  // What one device does if it acts now.
  function deviceWorth(s, id) {
    const d = CARDS[id].device, calm = d.calm && s.panic < RULES.calm ? 2 : 1;
    return { damage: (d.damage || 0) * calm * (d.hot ? mult(s) : 1), block: d.block || 0, panic: d.panic || 0, all: d.all };
  }
  function runDevices(s) {
    const alive = living(s).length;
    let panic = 0;
    for (const id of s.devices) {
      const w = deviceWorth(s, id);
      s.block += w.block; panic += w.panic;
      if (!w.damage) continue;
      const aim = s.threats[s.target].hp > 0 ? s.threats[s.target] : living(s)[0];
      for (const t of w.all ? living(s) : aim ? [aim] : []) hit(s, t, w.damage, CARDS[id].name);
    }
    s.panic = Math.max(0, s.panic + panic);
    settle(s, alive);
  }

  // Once a turn, if nobody has been lost and all three crew have acted.
  const teamReady = s => s.status === 'play' && !s.teamed && s.crew.length === RULES.crewSize && s.crew.every(c => s.acted.includes(c));
  function finisher(s, log, part = 1) {
    const damage = Math.ceil(RULES.team * s.chain * part), alive = living(s).length;
    s.teamed = true; s.stats.team = (s.stats.team || 0) + 1;
    for (const t of living(s)) hit(s, t, damage, 'All together');
    settle(s, alive);
    log(`All together hits for ${damage} each.`, 'team', undefined, part < 1 ? { base: damage, times: 1, damage } : { base: RULES.team, times: s.chain, damage });
  }

  function play(prev, i) {
    const s = copy(prev), [steps, log] = recorder(s);
    if (!canPlay(s, i)) return steps;
    const id = s.hand.splice(i, 1)[0], c = CARDS[id], w = worth(s, id), before = s.panic;
    s.oxygen -= c.cost;
    if (!CREW[c.crew].immune) s.edge = c.crew; // the Android never takes the strain
    if (setPanic(s, w.panic, log)) return steps; // the card is lost with its owner
    if (has(s, 'wind') && !s.winded && before < 90 && s.panic >= 90) { s.winded = true; s.oxygen++; fire('wind', '+1 oxygen'); }
    if (has(s, 'redline') && s.panic >= RULES.limit) fire('redline', 'Holding');
    if (has(s, 'skin') && c.block && s.panic >= 65) fire('skin', '+3 block');
    if (c.debt) s.debt += c.debt;
    if (c.device) { s.devices.push(id); s.spent.push(id); } else (c.once ? s.spent : s.played).push(id); // played cards can't come back this turn
    let said = c.device ? `${c.name} is running.` : `${c.name}.`;
    if (c.damage) {
      const alive = living(s).length;
      const targets = c.all ? living(s) : [s.threats[s.target]];
      if (has(s, 'ice') && s.panic < RULES.calm && w.damage > c.damage) fire('ice', '×4');
      let over = c.all ? 0 : w.damage - targets[0].hp - (targets[0].shell || 0);
      for (const t of targets) hit(s, t, w.damage, c.name);
      while (has(s, 'spill') && over > 0 && living(s).length) {
        const next = living(s)[0], had = next.hp + (next.shell || 0);
        fire('spill', `${over} more`);
        hit(s, next, over, 'Spillover'); over -= had;
      }
      settle(s, alive);
      said = `${c.name} hits for ${w.damage}${c.all ? ' each' : ''}.`;
    }
    s.block += w.block;
    if (c.heal) s.health = Math.min(RULES.health, s.health + c.heal);
    if (c.fire && s.status === 'play') runDevices(s);
    if (c.draw) draw(s, c.draw);
    s.chain = (s.chain || 0) + 1; s.acted ||= [];
    s.stats.chain = Math.max(s.stats.chain || 0, s.chain);
    if (!s.acted.includes(c.crew)) s.acted.push(c.crew);
    // The parts of the hit, so the page can count it up.
    log(said, c.damage ? 'hit' : 'card', undefined, c.damage ? { base: c.damage, times: w.damage / c.damage, damage: w.damage, at: c.all ? undefined : prev.target } : undefined);
    if (has(s, 'fuse') && s.status === 'play' && s.chain % 3 === 0) {
      const alive = living(s).length;
      for (const t of living(s)) hit(s, t, 4, 'Short Fuse');
      settle(s, alive); fire('fuse', '4 damage each');
      log('Short Fuse hits for 4 each.', 'relic', undefined, { base: 4, times: 1, damage: 4 });
    }
    if (teamReady(s)) {
      finisher(s, log);
      if (has(s, 'chorus') && s.status === 'play') { fire('chorus', 'Once more'); finisher(s, log, .4); }
    }
    return steps;
  }

  // Once a fight, ending a turn at 90 or more and getting through it unbroken gives one extra oxygen.
  const closeCall = s => s.panic >= 90 && !s.called;

  function endTurn(prev) {
    const s = copy(prev), [steps, log] = recorder(s);
    if (s.status !== 'play') return steps;
    s.ending = true;
    if (s.panic >= 90) s.stats.turnsHigh++;
    const last = s.last;
    const close = closeCall(s), broken = s.stats.breaks.length;
    if (s.panic < RULES.calm) { s.stats.turnsLow++; if (has(s, 'quiet')) { s.bonus++; fire('quiet', '+1 oxygen next turn'); } }
    s.discard.push(...s.hand, ...s.played); s.hand = []; s.played = [];
    if (s.devices.length) {
      runDevices(s);
      log('Your devices act.', 'device');
      if (s.status !== 'play') return steps;
    }
    // The last breath was the last turn.
    if (last) { s.health = 0; s.status = 'lost'; s.last = false; log('Your last breath runs out.', 'end'); return steps; }
    for (const t of living(s)) {
      if (t.hp <= 0) continue; // Dog Tags can kill between moves
      const m = move(t), by = s.threats.indexOf(t);
      t.step++; t.charge = 0;
      if (t.stunned) { t.stunned = false; t.shell = 0; log(`${THREATS[t.id].name}: stunned.`, 'stunned', by); continue; }
      t.shell = m.shell || 0;
      if (m.flee) { t.hp = 0; t.fled = true; cleared(s); log('The Runner escapes.', 'fled', by); if (s.status !== 'play') return steps; continue; }
      if (m.heal) t.hp = Math.min(t.max, t.hp + m.heal);
      if (m.choke) s.debt += m.choke;
      // Damage lands before the same move's panic, so the shown number holds.
      if (m.damage) {
        const raw = m.damage * m.hits * (m.fear ? mult(s) : 1);
        const soaked = Math.min(s.block, raw);
        s.block -= soaked;
        s.health = Math.max(0, s.health - (raw - soaked));
        // Once a run, a killing hit leaves you on 1 health with one turn to win the fight.
        const saved = s.health <= 0 && !s.saved;
        if (saved) { s.health = 1; s.saved = s.last = true; s.stats.last = 1; } else if (s.health <= 0) s.status = 'lost';
        log(`${THREATS[t.id].name}: ${m.name}, ${raw - soaked} damage${soaked ? ` (${soaked} blocked)` : ''}.`, 'hurt', by, undefined, m);
        if (s.status !== 'play') return steps;
        if (saved) {
          s.bonus += RULES.lastOxygen;
          startTurn(s);
          log('Last breath. Win this turn or it is over.', 'last');
          return steps;
        }
      }
      if (m.panic) {
        if (!setPanic(s, s.panic + m.panic, log)) log(`${THREATS[t.id].name}: ${m.name}, +${m.panic} panic.`, 'fear', by, undefined, m);
        if (s.status !== 'play') return steps;
      }
    }
    if (close && s.stats.breaks.length === broken) { s.called = true; s.bonus++; s.stats.close = (s.stats.close || 0) + 1; log('Close call. One extra oxygen.', 'close'); }
    startTurn(s);
    log('Your turn.', 'turn');
    return steps;
  }

  // What ending the turn now would do, with nothing hidden revealed.
  function forecast(s) {
    const steps = endTurn(s);
    if (!steps.length) return null;
    const end = steps[steps.length - 1].state, over = end.status === 'cleared' || end.status === 'won';
    return {
      damage: over ? 0 : s.health - end.health, panic: end.panic, dead: end.health <= 0, last: !!end.last && !s.last, clears: over,
      breaks: end.stats.breaks.slice(s.stats.breaks.length), close: steps.some(x => x.kind === 'close'),
    };
  }

  return { RULES, LEVELS, CREW, CARDS, RELICS, UNLOCKS, THREATS, ROOMS, RESTS, SIGNALS, mult, limit, worth, deviceWorth, move, living, humans, newRun, room, exits, enter, offers, take, beyond, canPush, push, canPlay, play, endTurn, forecast, copy };
})();
if (typeof module !== 'undefined') module.exports = Engine;
