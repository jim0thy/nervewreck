// The page: draws the state, plays the steps the engine returns, and takes input.
{
  const { RULES, CARDS, THREATS, FIGHTS, mult, move } = Engine;
  const $ = id => document.getElementById(id);
  const KEY = 'dead-air-panic-1';
  const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
  let state = null, picked = -1, busy = false, hurry = false, said = '', runs = 0, muted = false;
  let drawnFight = null, lastBeat = 0, flat = false, warnTimer = 0;

  const saved = () => ({ state, runs, muted });
  function save() { try { localStorage.setItem(KEY, JSON.stringify(saved())); } catch {} }
  const last = steps => steps[steps.length - 1].state;
  const signed = n => (n > 0 ? '+' + n : '−' + -n);
  const pause = ms => new Promise(r => setTimeout(r, ms));
  const breaksIn = (a, b) => b.stats.breaks.length > a.stats.breaks.length;
  const single = id => CARDS[id].damage && !CARDS[id].all;

  // What a card would do now: big is the figure on the card, long is the sentence.
  function effect(i) {
    const id = state.hand[i], c = CARDS[id];
    if (state.status !== 'play') return { big: '', long: '' }; // the room is over
    if (breaksIn(state, last(Engine.play({ ...state, oxygen: 9 }, i)))) return { big: 'Breaks', long: `breaks the ${c.crew}, no effect`, fatal: true };
    const to = c.setPanic ?? Math.max(0, state.panic + (c.panic || 0));
    const bits = [];
    if (c.damage) bits.push([c.damage * mult(to), `${c.damage * mult(to)} damage${c.all ? ' to every threat' : ''}`]);
    if (c.block) bits.push([`${c.block}`, `block ${c.block}`]);
    if (c.heal) bits.push([`+${c.heal}`, `heal ${c.heal}`]);
    if (c.setPanic) bits.push([`${c.setPanic}`, `set panic to ${c.setPanic}`]);
    if (c.draw) bits.push([`Draw ${c.draw}`, `draw ${c.draw}`]);
    if (c.panic < 0) bits.push([signed(c.panic), `calm by ${-c.panic}`]);
    return { big: bits[0][0], long: bits.map(b => b[1]).join(', ') };
  }
  const kindOf = c => (c.damage ? 'damage' : c.block ? 'block' : c.heal ? 'health' : c.panic ? 'panic' : '');
  function outlook(s) {
    if (s.status === 'cleared' || s.status === 'won') return ['That clears the room', false];
    if (s.status === 'lost') return ['That ends the run', true];
    const f = Engine.forecast(s), hurt = f.damage ? `${f.damage} damage` : 'no damage';
    if (f.dead) return [`Threats next: ${hurt}. That kills you.`, true];
    if (f.breaks.length) return [`Threats next: ${hurt}, and the ${f.breaks.join(' and ')} breaks`, true];
    return [`Threats next: ${hurt}, panic to ${f.panic}`, false];
  }

  // Built once per room, so the creatures keep moving while numbers change.
  function buildThreats() {
    const key = state.threats.map(t => t.id).join();
    if (drawnFight === key) return;
    drawnFight = key;
    $('threats').innerHTML = state.threats.map((t, i) => `<button class="threat" data-t="${i}">
      <span class="next"></span><span class="tag"></span><span class="hp"><i></i><i></i></span>
      <span class="body"><svg viewBox="0 0 120 170" preserveAspectRatio="xMidYMax meet" aria-hidden="true">${Art[t.id]}</svg></span></button>`).join('');
  }
  function drawHand() {
    $('hand').innerHTML = state.hand.map((id, i) => {
      const c = CARDS[id], e = effect(i);
      const up = e.fatal ? 'the ' + c.crew : c.panic > 0 ? `+${c.panic} panic` : kindOf(c);
      return `<button class="card ${c.crew} ${Engine.canPlay(state, i) ? '' : 'no'} ${e.fatal ? 'fatal' : ''}" data-c="${i}" aria-label="${c.name}, ${c.cost} oxygen, ${e.long}">
        <span class="cost">${c.cost}</span><svg viewBox="0 0 24 24"><path d="${Art.icons[id]}"/></svg>
        <span class="name">${c.name}</span><span class="big${isNaN(String(e.big).replace('−', '-')) ? ' word' : ''}">${e.big}</span><span class="up">${up}</span></button>`;
    }).join('');
  }
  // Everything that also changes while a card is only being looked at.
  function drawView() {
    const s = state, view = picked >= 0 ? last(Engine.play(s, picked)) : s;
    const m = mult(s.panic), broke = breaksIn(s, view), shown = broke ? 100 : view.panic;
    document.body.dataset.m = m;
    document.body.classList.toggle('busy', busy);
    $('health').textContent = `Health ${s.health}`;
    $('healthbar').firstElementChild.style.width = 100 * s.health / RULES.health + '%';
    $('block').textContent = s.block ? `Block ${s.block}` : '';
    $('oxygen').innerHTML = Array.from({ length: RULES.oxygen }, (_, i) => `<i class="${i < s.oxygen ? 'full' : ''}"></i>`).join('') + ` ${s.oxygen} oxygen`;
    $('red').style.opacity = [0, 0, .12, .5, 0, .95][m];
    if (!still) {
      $('tunnel').style.transform = `scale(${1.25 - s.panic * 0.0042})`;
      $('corridor').style.transform = `scale(${1 + s.panic * 0.0025})`;
    }
    for (const el of $('threats').children) {
      const i = +el.dataset.t, t = s.threats[i], d = THREATS[t.id], after = view.threats[i].hp, dead = t.hp <= 0;
      el.className = `threat ${dead ? 'dead' : i === s.target ? 'aim' : ''}`;
      el.disabled = dead;
      const mv = move(t);
      el.children[0].innerHTML = (mv.damage ? `<span>${mv.damage * (mv.fear ? mult(view.panic) : 1)} damage</span>` : '') + (mv.panic ? `<span>+${mv.panic} panic</span>` : '');
      el.children[1].textContent = `${d.name} ${after < t.hp ? `${t.hp} → ${after}` : t.hp}`;
      el.children[2].children[0].style.width = 100 * t.hp / d.hp + '%';
      el.children[2].children[1].style.width = 100 * after / d.hp + '%';
      if (!still) el.children[3].style.transform = `scale(${1 + s.panic * 0.0022})`;
    }
    for (const who of ['Marine', 'Medic']) {
      const risk = picked >= 0 ? CARDS[s.hand[picked]].crew : s.edge;
      $(who).className = !s.crew.includes(who) ? 'broken' : risk === who ? 'edge' : '';
    }
    $('mult').textContent = '×' + m;
    $('panic').textContent = `Panic ${s.panic}` + (shown === s.panic ? '' : broke ? ' → 100' : ` → ${shown} (×${mult(shown)})`);
    const lo = Math.min(s.panic, shown), hi = Math.max(s.panic, shown);
    $('bar').innerHTML = `<i class="to" style="width:${hi}%"></i><i style="width:${lo}%"></i>` + ticks.map(([at]) => `<s style="left:${at}%"></s>`).join('');
    const [next, bad] = outlook(view), [top, sub] = $('info').children;
    sub.className = bad && !busy ? 'bad' : '';
    if (busy) { top.textContent = said; sub.textContent = ''; }
    else if (picked >= 0) { top.textContent = `${CARDS[s.hand[picked]].name}: ${effect(picked).long}`; sub.textContent = next; }
    else { top.textContent = next; sub.textContent = bad ? '' : `The ${s.edge} acted last, and breaks at 100.`; }
    for (const el of $('hand').children) el.classList.toggle('sel', +el.dataset.c === picked);
  }
  function render() { buildThreats(); drawHand(); drawView(); }
  const ticks = RULES.curve.filter(([at]) => at > 0);
  $('ticks').innerHTML = ticks.map(([at, m]) => `<span style="left:${at}%">×${m}</span>`).join('');
  $('corridor').innerHTML = Art.corridor;
  $('Marine').innerHTML = Art.Marine; $('Medic').innerHTML = Art.Medic;

  // Effects
  function jolt(power) {
    if (still) return;
    const d = 4 + power * 16;
    $('game').animate([0, -d, d * .8, -d * .5, d * .25, 0].map(x => ({ transform: `translate(${x}px,${x / 3}px)` })), { duration: 160 + power * 320 });
  }
  function flash(colour, level) {
    $('flash').style.background = colour;
    $('flash').animate([{ opacity: still ? level / 3 : level }, { opacity: 0 }], { duration: 260 });
  }
  function pop(el, text, size) {
    const p = document.createElement('span');
    p.className = 'pop'; p.textContent = text; p.style.fontSize = size + 'px';
    el.append(p);
    p.animate([{ transform: 'scale(1.7)', opacity: 1 }, { transform: 'scale(1)', opacity: 1, offset: .2 }, { transform: 'translateY(-46px)', opacity: 0 }], { duration: 950 }).onfinish = () => p.remove();
  }
  function show(step, before) {
    const now = step.state, bodies = [...$('threats').children];
    let hit = 0;
    now.threats.forEach((t, i) => {
      const lost = before.threats[i] ? before.threats[i].hp - t.hp : 0;
      if (lost <= 0 || !bodies[i]) return;
      hit = Math.max(hit, lost);
      pop(bodies[i], lost, 30 + Math.min(44, lost));
      if (!still) bodies[i].children[3].animate([{ translate: '0' }, { translate: '7px -9px' }, { translate: '-5px 0' }, { translate: '0' }], { duration: 260 });
      if (t.hp <= 0) Sound.play('die');
    });
    if (hit) { const p = Math.min(1, hit / 50); Sound.play('shot', p); flash('#fff6dc', .25 + p * .6); jolt(p); }
    else if (step.kind === 'card') Sound.play(now.panic < before.panic ? 'calm' : now.block > before.block ? 'guard' : now.panic > before.panic ? 'fear' : 'calm');
    if (step.by !== undefined) {
      const b = bodies[step.by], hurt = before.health - now.health;
      Sound.play(before.threats[step.by].id);
      if (!still) b.children[3].animate([{ scale: '1' }, { scale: step.kind === 'hurt' ? '1.45' : '1.12', offset: .35 }, { scale: '1' }], { duration: 520, easing: 'ease-out' });
      if (hurt > 0) { flash(getComputedStyle(document.documentElement).getPropertyValue('--red'), .7); jolt(Math.min(1, hurt / 20)); pop($('healthbar'), '−' + hurt, 34); }
    }
  }

  // The heart runs on its own clock; the picture and the sound both follow it.
  function beat() {
    const p = state ? state.panic : 0;
    if (!flat && !document.hidden) {
      lastBeat = performance.now();
      Sound.beat(p);
      if (!still) {
        $('mult').animate([{ transform: 'scale(1)' }, { transform: `scale(${1.02 + p * .0016})` }, { transform: 'scale(1)' }], { duration: 240 });
        if (p >= 65) $('red').animate([{ filter: 'brightness(1.45)' }, { filter: 'brightness(1)' }], { duration: 320 });
      }
    }
    setTimeout(beat, 60000 / (50 + p));
  }
  const pen = $('trace').getContext('2d');
  let points = [], lastDraw = 0;
  function trace(now) {
    requestAnimationFrame(trace);
    if (now - lastDraw < 30) return;
    lastDraw = now;
    const c = $('trace'), w = c.clientWidth, h = c.clientHeight;
    if (c.width !== w || c.height !== h) { c.width = w; c.height = h; }
    const t = (now - lastBeat) / 1000;
    const wave = flat ? 0 : t < .04 ? -.2 : t < .09 ? 1 : t < .14 ? -.45 : t > .24 && t < .34 ? .22 : 0;
    points.push(wave * (.35 + (state ? state.panic : 0) / 150));
    points = points.slice(-Math.ceil(w / 3));
    pen.clearRect(0, 0, w, h);
    pen.strokeStyle = '#fff'; pen.lineWidth = 2; pen.beginPath();
    points.forEach((y, i) => pen.lineTo(w - (points.length - i) * 3, h * .55 - y * h * .5));
    pen.stroke();
  }

  async function run(steps) {
    if (!steps.length) return;
    picked = -1; busy = true; hurry = false;
    for (const [i, step] of steps.entries()) {
      const before = state;
      state = step.state; said = step.text;
      if (step.kind === 'break') {
        // Dead air: no picture, no sound, no heartbeat.
        flat = true;
        Sound.deadAir(2);
        const who = state.stats.breaks[state.stats.breaks.length - 1];
        $('gone').firstElementChild.textContent = `The ${who} is gone.`;
        $('gone').hidden = false;
        save(); render();
        await pause(2300);
        $('gone').hidden = true; flat = false;
        continue;
      }
      render(); show(step, before);
      const wait = i < steps.length - 1 ? 800 : 0;
      for (let t = 0; t < wait && !hurry; t += 50) await pause(50);
      hurry = false;
    }
    busy = false;
    save(); render();
    if (state.status !== 'play') setTimeout(finish, 900);
  }

  function sheet(html, actions) {
    const box = $('sheet').firstElementChild;
    box.innerHTML = html + actions.map(([label], i) => `<button class="${i ? 'alt' : 'go'}" data-a="${i}">${label}</button>`).join('');
    $('sheet').hidden = false;
    box.querySelectorAll('[data-a]').forEach(b => b.addEventListener('click', () => { $('sheet').hidden = true; Sound.start(); actions[b.dataset.a][1](); }));
    box.querySelector('.go').focus({ preventScroll: true });
  }
  const RULE_TEXT = `
    <p><b>Panic multiplies your damage</b>, up to ×5 at 90. A card's panic lands before its hit.</p>
    <p><b>At 100 someone breaks.</b> It is whoever acted last, and all their cards are gone for the rest of the run.</p>
    <p>Hold a card to see what it does. Swipe it up to play it, or tap it twice. Clear two rooms.</p>`;
  function begin() {
    runs++;
    state = Engine.newRun((Math.random() * 2 ** 31) | 0);
    picked = -1; drawnFight = null;
    save(); render();
  }
  function finish() {
    if (state.status === 'cleared') {
      const lost = state.stats.breaks.length ? `The ${state.stats.breaks.join(' and the ')} is still gone.` : 'Both crew are still with you.';
      sheet(`<h1>Room cleared</h1><p>${lost} You recover up to ${RULES.healBetweenFights} health and panic settles at ${RULES.startPanic}. The next room holds a Stalker, and your panic multiplies its damage too.</p>`,
        [['Open the door', () => { state = Engine.nextFight(state); save(); render(); }]]);
      return;
    }
    const won = state.status === 'won', st = state.stats;
    const why = won ? 'Both rooms are clear.' : state.crew.length ? 'The threats got you.' : 'Nobody is left to hold the line.';
    sheet(`<h1>${won ? 'You made it out' : 'Dead air'}</h1><p>${why}</p>
      <dl><dt>Highest panic</dt><dd>${st.peak}</dd><dt>Biggest hit</dt><dd>${st.best ? `${st.best}, ${st.bestName}` : 'none'}</dd>
      <dt>Turns ended at 90 or more</dt><dd>${st.turnsHigh}</dd><dt>Crew broken</dt><dd>${st.breaks.join(', ') || 'none'}</dd>
      <dt>Runs started on this phone</dt><dd>${runs}</dd></dl>`, [['Go again', begin]]);
  }

  // Input. Touching a card previews it; swiping it up, or a second tap, plays it.
  const ready = () => !busy && state.status === 'play' && $('sheet').hidden;
  function pick(i) {
    if (!Engine.canPlay(state, i)) {
      picked = -1; drawView();
      $('info').children[0].textContent = 'Not enough oxygen for that card';
      clearTimeout(warnTimer); warnTimer = setTimeout(() => { if (!busy) drawView(); }, 1200);
      return false;
    }
    picked = i; Sound.play('pick'); drawView();
    return true;
  }
  let drag = null;
  $('hand').addEventListener('pointerdown', e => {
    const el = e.target.closest('[data-c]');
    if (!el || !ready() || drag) return;
    const i = +el.dataset.c, again = picked === i;
    if (!pick(i)) return;
    drag = { el, i, again, x: e.clientX, y: e.clientY, id: e.pointerId, up: 0 };
    el.setPointerCapture(e.pointerId);
  });
  $('hand').addEventListener('pointermove', e => {
    if (!drag || e.pointerId !== drag.id) return;
    drag.up = drag.y - e.clientY;
    if (drag.up < 14) return;
    drag.el.classList.add('drag');
    drag.el.style.transform = `translate(${e.clientX - drag.x}px,${-drag.up - 12}px)`;
    if (drag.up > 60 && single(state.hand[drag.i])) {
      // Aim at the living threat nearest to the thumb, left to right.
      let best = state.target, gap = Infinity;
      for (const t of $('threats').children) {
        const r = t.getBoundingClientRect(), g = Math.abs(r.left + r.width / 2 - e.clientX);
        if (state.threats[t.dataset.t].hp > 0 && g < gap) { gap = g; best = +t.dataset.t; }
      }
      if (best !== state.target) { state.target = best; drawView(); }
    }
  });
  function drop(e, cancelled) {
    if (!drag || e.pointerId !== drag.id) return;
    const { el, i, again, up } = drag;
    drag = null;
    el.classList.remove('drag'); el.style.transform = '';
    if (!cancelled && (up > 60 || (again && Math.abs(up) < 14))) run(Engine.play(state, i));
  }
  $('hand').addEventListener('pointerup', e => drop(e, false));
  $('hand').addEventListener('pointercancel', e => drop(e, true));
  $('hand').addEventListener('click', e => { // keyboard and screen readers only
    const el = e.target.closest('[data-c]');
    if (!el || e.detail !== 0 || !ready()) return;
    const i = +el.dataset.c;
    if (picked === i) run(Engine.play(state, i)); else pick(i);
  });
  $('threats').addEventListener('click', e => {
    const el = e.target.closest('[data-t]');
    if (!el || !ready()) return;
    state.target = +el.dataset.t;
    if (picked >= 0 && single(state.hand[picked])) { run(Engine.play(state, picked)); return; }
    save(); drawView();
  });
  $('end').addEventListener('click', () => { if (ready()) run(Engine.endTurn(state)); });
  document.addEventListener('pointerdown', () => { if (busy) hurry = true; Sound.start(); });
  const menu = () => sheet(`<h1>Paused</h1>${RULE_TEXT}`, [['Keep playing', () => {}],
    [muted ? 'Turn sound on' : 'Turn sound off', () => { muted = !muted; Sound.toggle(!muted); save(); menu(); }], ['Start a new run', begin]]);
  $('menu').addEventListener('click', () => { if (ready()) menu(); });

  function start(data) {
    let d = data && data.state ? data : null;
    if (!d) try { d = JSON.parse(localStorage.getItem(KEY)); } catch {}
    beat(); requestAnimationFrame(trace);
    if (d && d.state) {
      state = d.state; runs = d.runs || 0; muted = !!d.muted; Sound.toggle(!muted);
      render();
      if (state.status !== 'play') finish(); else sheet(`<h1>Room ${state.fight + 1} of ${FIGHTS.length}</h1>${RULE_TEXT}`, [['Carry on', () => {}], ['Start a new run', begin]]);
      return;
    }
    state = Engine.newRun(1); render();
    sheet(`<h1>Fear makes you stronger, until it breaks you</h1><p>Turn your sound on, and your ringer too on an iPhone.</p>${RULE_TEXT}`, [['Start', begin]]);
  }
  const hot = window.claude?.hot;
  hot?.snapshot(saved);
  if (hot?.ready) hot.ready(start); else start(hot?.data);
}
