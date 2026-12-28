// The page: draws the state, plays the steps the engine returns, and takes input.
{
  const { RULES, LEVELS, CREW, CARDS, RELICS, THREATS, ROOMS, RESTS, SIGNALS, UNLOCKS, mult, move, worth, limit } = Engine;
  const $ = id => document.getElementById(id);
  const KEY = 'dead-air-ship-1'; // from the old title; changing it would lose saved runs
  const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
  let state = null, picked = -1, busy = false, hurry = false, said = '', runs = 0, muted = false;
  let chosen = -1, playtime = 0, level = 1, lastTouch = 0;
  let drawnFight = null, lastBeat = 0, flat = false, warnTimer = 0;

  let real = null; // the true state while a hit is still counting up on screen
  // Kept between runs: the best this phone has done, and the prizes earned so far.
  let best = { hit: 0, name: '', chain: 0 }, open = [], fresh = [], told = false;
  const saved = () => ({ state: real || state, runs, muted, playtime, level, best, open });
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
    const w = worth(state, id);
    if (w.breaks) return { big: 'Breaks', long: `breaks the ${c.crew}, no effect`, fatal: true };
    const bits = [];
    if (c.device) {
      const d = Engine.deviceWorth({ ...state, panic: w.panic }, id);
      if (d.damage) bits.push([d.damage, `${d.damage} damage${d.all ? ' to every threat' : ''} every turn`]);
      if (d.panic) bits.push([signed(d.panic), `${-d.panic} less panic every turn`]);
      if (d.block) bits.push([d.block, `block ${d.block} every turn`]);
    }
    if (c.damage) bits.push([w.damage, `${w.damage} damage${c.all ? ' to every threat' : ''}`]);
    if (c.block) bits.push([`${w.block}`, `block ${w.block}`]);
    if (c.heal) bits.push([`+${c.heal}`, `heal ${c.heal}`]);
    if (c.setPanic) bits.push([`${c.setPanic}`, `set panic to ${c.setPanic}`]);
    if (c.draw) bits.push([`Draw ${c.draw}`, `draw ${c.draw}`]);
    if (c.panic < 0) bits.push([signed(c.panic), `calm by ${-c.panic}`]);
    if (c.fire) bits.push(['', 'devices act now']);
    if (c.debt) bits.push(['', `${c.debt} less oxygen next turn`]);
    return { big: bits[0][0], long: bits.map(b => b[1]).join(', ') };
  }
  const icon = Art.mini;
  const kindOf = c => (c.device ? 'each turn' : c.damage ? 'damage' : c.block ? 'block' : c.heal ? 'health' : c.panic ? 'panic' : '');
  function outlook(s) {
    if (s.status === 'cleared' || s.status === 'won') return ['That clears the room', false];
    if (s.status === 'lost') return ['That ends the run', true];
    if (s.status !== 'play') return ['', false]; // a room with nothing to fight
    const f = Engine.forecast(s);
    if (f.clears) return ['End turn and your devices clear the room', false];
    const hurt = f.damage ? `${f.damage} damage` : 'no damage';
    if (s.last) return ['Last breath. Win this turn or it is over', true];
    if (f.last) return [`Threats next: ${hurt}. That leaves you one last breath.`, true];
    if (f.dead) return [`Threats next: ${hurt}. That kills you.`, true];
    if (f.breaks.length) return [`Threats next: ${hurt}, and the ${f.breaks.join(' and ')} breaks`, true];
    return [`Threats next: ${hurt}, panic to ${f.panic}`, false];
  }

  // An attack in symbols, for over a threat's head, and in words, for its full list.
  function marks(m, times) {
    if (m.name.startsWith('Escapes')) return 'Rare prize';
    const n = m.damage && m.damage * (m.fear ? times : 1);
    return [n && ['hit', m.hits > 1 ? `${n}×${m.hits}` : n], m.grow && ['grow', ''], m.panic && ['panic', '+' + m.panic], m.shell && ['shell', m.shell], m.choke && ['choke', '−' + m.choke], m.heal && ['heal', m.heal]]
      .filter(Boolean).map(([what, text]) => Art.mark(what) + text).join(' ');
  }
  function attack(m, times) {
    if (m.name.startsWith('Escapes')) return m.flee ? 'gone, and the prize with it' : 'kill it before then for rare prizes';
    const n = m.damage && m.damage * (m.fear ? times : 1);
    return [n && (m.hits > 1 ? `${m.hits} hits of ${n}` : `${n} damage`) + (m.fear ? ' (more as panic rises)' : m.grow ? ' (more each time)' : ''), m.panic && `+${m.panic} panic`,
      m.charge && `stopped by ${m.charge} damage`, m.shell && `shell soaks up ${m.shell}`, m.choke && `you lose ${m.choke} oxygen next turn`, m.heal && `heals ${m.heal}`].filter(Boolean).join(', ');
  }
  // Everything one threat can do, starting with what it does next.
  function intel(i) {
    const t = i >= 0 && state.threats[i], box = $('intel');
    box.dataset.t = i; box.hidden = !t;
    if (!t) return;
    box.innerHTML = `<b>${THREATS[t.id].name}</b>` + THREATS[t.id].moves.slice(0, t.id === 'runner' ? THREATS.runner.moves.length - t.step : undefined).map((_, k) => {
      const m = move(t, k);
      return `<p class="${k ? '' : 'now'}"><span>${k ? 'Then' : 'Next'}</span><span><b>${m.name}:</b> ${attack(m, mult(state))}</span></p>`;
    }).join('');
  }

  // Built once per room, so the creatures keep moving while numbers change.
  function buildThreats() {
    const key = state.fights + state.threats.map(t => t.id).join();
    if (drawnFight === key) return;
    drawnFight = key;
    $('threats').innerHTML = state.threats.map((t, i) => `<button class="threat" data-t="${i}">
      <span class="next"></span><span class="tag"></span><span class="hp"><i></i><i></i></span>
      <span class="body">${Art.threat(t.id)}</span><span class="charge"></span></button>`).join('');
  }
  function drawHand() {
    $('hand').innerHTML = state.hand.map((id, i) => {
      const c = CARDS[id], e = effect(i);
      const up = e.fatal ? 'the ' + c.crew : c.panic > 0 || (c.panic && (c.damage || c.block)) ? `${signed(c.panic)} panic` : kindOf(c);
      return `<button class="card ${c.crew} ${c.rare ? 'rare' : ''} ${Engine.canPlay(state, i) ? '' : 'no'} ${e.fatal ? 'fatal' : ''}" data-c="${i}" aria-label="${c.rare ? 'Rare ' : ''}${c.name}, ${c.cost} oxygen, ${e.long}">
        <span class="cost">${c.cost}</span>${Art.object(id)}
        <span class="name">${c.name}</span><span class="big${isNaN(String(e.big).replace('−', '-')) ? ' word' : ''}">${e.big}</span><span class="up">${up}</span></button>`;
    }).join('');
  }
  // Everything that also changes while a card is only being looked at.
  function drawView() {
    const s = state, view = picked >= 0 ? last(Engine.play(s, picked)) : s;
    const m = mult(s), top100 = limit(s), broke = breaksIn(s, view), shown = broke ? top100 : view.panic;
    // The mood of the room follows panic alone, whatever relics do to the multiplier.
    const mood = RULES.curve.find(([at]) => s.panic >= at)[1];
    document.body.dataset.m = mood;
    document.body.classList.toggle('busy', busy);
    document.body.classList.toggle('last', !!s.last && s.status === 'play');
    // Health: what is safe, then what the threats' next moves (or a healing card being looked at) would change.
    const ahead = s.status === 'play' && !busy, cast = ahead && view.status === 'play' ? Engine.forecast(view) : null;
    const loss = cast ? cast.damage : 0, healed = ahead ? Math.max(0, view.health - s.health) : 0, safe = Math.max(0, view.health - loss);
    const [threatened, solid] = $('healthbar').children, wide = n => `calc((100% - 6px) * ${n / RULES.health})`;
    $('health').textContent = s.health;
    threatened.style.width = wide(ahead ? Math.max(view.health, s.health) : s.health);
    solid.style.width = wide(ahead ? Math.min(safe, s.health) : s.health);
    $('healthbar').className = safe >= RULES.health * .35 ? '' : s.health <= RULES.health * .64 ? 'right' : 'none'; // keep the word off the stripes
    $('next').innerHTML = [healed ? `+${healed} now` : '', cast && cast.last ? '<b>Last breath</b>' : cast && cast.dead ? '<b>Kills you</b>' : loss ? `−${loss} next` : '', !healed && s.block ? `Block ${s.block}` : ''].filter(Boolean).map(t => `<span>${t}</span>`).join('');
    $('vitals').className = cast && (cast.dead || cast.last) ? 'dying' : s.health <= RULES.health * .3 ? 'low' : '';
    $('oxygen').innerHTML = Array.from({ length: Math.max(RULES.oxygen, s.oxygen) }, (_, i) => `<i class="${i < s.oxygen ? 'full' : ''}"></i>`).join('') + ` ${s.oxygen}<span> oxygen</span>`;
    $('red').style.opacity = [0, 0, .12, .5, 0, .95][mood];
    if (!still) $('tunnel').style.transform = `scale(${1.25 - s.panic * 0.0042})`;
    for (const el of $('threats').children) {
      const i = +el.dataset.t, t = s.threats[i], d = { name: THREATS[t.id].name, hp: t.max }, after = view.threats[i].hp, dead = t.hp <= 0;
      el.className = `threat ${s.threats.length === 1 ? 'solo ' : ''}${dead ? 'dead' : i === s.target ? 'aim' : ''}`;
      el.disabled = dead;
      const mv = move(t);
      const then = view.threats[i], stopped = then.stunned && after > 0;
      el.children[0].innerHTML = stopped ? '<b>Stunned</b><span>No attack</span>' : `<b>${mv.name}</b><span>${marks(mv, mult(view))}</span>`;
      // A charging attack shows how much damage stops it.
      el.classList.toggle('charging', t.charge > 0); el.classList.toggle('stunned', !!t.stunned);
      el.children[4].innerHTML = t.charge > 0 ? `<i style="width:${100 * (then.charge || 0) / mv.charge}%"></i><b>${stopped ? 'Breaks it' : after <= 0 ? 'Kills it' : then.charge < t.charge ? `${t.charge} → ${then.charge}` : `${t.charge} to break`}</b>` : '';
      el.children[1].innerHTML = `<span>${d.name} ${after < t.hp ? `${t.hp} → ${after}` : t.hp}${t.shell ? ` ${Art.mark('shell')}${t.shell}` : ''}</span>`;
      el.classList.toggle('shelled', t.shell > 0);
      el.children[2].children[0].style.width = 100 * t.hp / d.hp + '%';
      el.children[2].children[1].style.width = 100 * after / d.hp + '%';
    }
    // Who breaks at the limit: the last human to act. The Android never takes the strain.
    const actor = picked >= 0 ? CARDS[s.hand[picked]].crew : s.edge, risk = actor && CREW[actor].immune ? s.edge : actor;
    if ($('crew').dataset.who !== s.started.join()) {
      $('crew').dataset.who = s.started.join();
      $('crew').innerHTML = s.started.map(who => `<div data-w="${who}">${Art.crew(who)}</div>`).join('');
    }
    for (const el of $('crew').children) el.className = `${el.dataset.w} ${!s.crew.includes(el.dataset.w) ? 'broken' : risk === el.dataset.w ? 'edge' : ''}`;
    // Who has acted this turn. All three set off the finisher; a lost crew member leaves a gap for good.
    const acted = s.acted || [];
    for (const el of $('crew').children) el.classList.toggle('acted', acted.includes(el.dataset.w));
    $('team').innerHTML = s.started.map(who => `<i class="${who} ${!s.crew.includes(who) ? 'gone' : acted.includes(who) ? 'on' : (view.acted || []).includes(who) ? 'next' : ''}"></i>`).join('');
    $('team').className = s.teamed ? 'spent' : '';
    $('team').setAttribute('aria-label', `${acted.length} of ${RULES.crewSize} crew have acted this turn`);
    $('devices').innerHTML = s.devices.map(id => {
      const d = Engine.deviceWorth(view, id);
      return `<span aria-label="${CARDS[id].name}">${icon(id)}${d.damage || signed(d.panic || d.block)}</span>`;
    }).join('');
    $('mult').textContent = '×' + m;
    $('panic').textContent = `Panic ${s.panic}` + (shown === s.panic ? '' : broke ? ` → ${top100}` : ` → ${shown} (×${mult(view)})`);
    const lo = Math.min(s.panic, shown), hi = Math.max(s.panic, shown);
    const pct = n => 100 * n / top100, ticks = RULES.curve.filter(([at]) => at > 0);
    $('bar').innerHTML = `<i class="to" style="width:${pct(hi)}%"></i><i style="width:${pct(lo)}%"></i>` + ticks.map(([at]) => `<s style="left:${pct(at)}%"></s>`).join('');
    $('ticks').innerHTML = ticks.map(([at]) => `<span style="left:${pct(at)}%">×${mult(s, at)}</span>`).join('');
    $('relics').innerHTML = s.relics.map(id => icon(id, RELICS[id].name)).join('');
    const [next, bad] = outlook(view), [top, sub] = $('info').children;
    sub.className = bad && !busy ? 'bad' : '';
    if (busy) { top.textContent = said; sub.textContent = ''; }
    else if (picked >= 0) { top.textContent = `${CARDS[s.hand[picked]].name}: ${effect(picked).long}`; sub.textContent = next; }
    else { top.textContent = next; sub.textContent = bad ? '' : next.startsWith('Threats') && Engine.forecast(view).close ? 'End the turn here for a close call: +1 oxygen.' : `If panic reaches ${top100}, the ${s.edge} breaks.`; }
    for (const el of $('hand').children) el.classList.toggle('sel', +el.dataset.c === picked);
  }
  function render() { buildThreats(); drawHand(); drawView(); }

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
  function pop(el, text, size, cls = '') {
    const p = document.createElement('span');
    p.className = 'pop ' + cls; p.textContent = text; p.style.fontSize = size + 'px';
    el.append(p);
    p.animate([{ transform: 'scale(1.7)', opacity: 1 }, { transform: 'scale(1)', opacity: 1, offset: .2 }, { transform: 'translateY(-46px)', opacity: 0 }], { duration: 950 }).onfinish = () => p.remove();
  }
  function banner(title, text) {
    $('banner').innerHTML = `<b>${title}</b><span>${text}</span>`;
    $('banner').animate([{ opacity: 1, transform: 'scaleY(0)' }, { opacity: 1, transform: 'scaleY(1)', offset: .1 }, { opacity: 1, transform: 'scaleY(1)', offset: .85 }, { opacity: 0, transform: 'scaleY(1)' }], { duration: 1500 });
  }
  // The multiplier has stepped up: the meter bursts and the cards jump. Returns whether it did.
  function surge(from) {
    const n = +document.body.dataset.m;
    if (n <= from) return false;
    Sound.play('surge', n);
    if (still) return true;
    $('mult').animate([{ scale: '1' }, { scale: '1.7', rotate: '-7deg', offset: .25 }, { scale: '1' }], { duration: 480, easing: 'steps(12)' });
    $('gauge').animate([{ filter: 'brightness(2.6)' }, { filter: 'brightness(1)' }], { duration: 420, easing: 'steps(6)' });
    const box = $('mult').getBoundingClientRect(), colour = getComputedStyle(document.body).getPropertyValue('--mood');
    for (let i = 0; i < 8 + n * 4; i++) {
      const bit = document.createElement('i'), a = Math.random() * 2 * Math.PI, far = 50 + Math.random() * 40 * n;
      bit.className = 'spark'; bit.style.cssText = `left:${box.left + box.width / 2}px;top:${box.top + box.height / 2}px;background:${i % 3 ? colour : '#fff'}`;
      document.body.append(bit);
      bit.animate([{ transform: 'none' }, { transform: `translate(${Math.cos(a) * far}px,${Math.sin(a) * far}px) scale(.3)` }], { duration: 350 + Math.random() * 350, easing: 'ease-out' }).onfinish = () => bit.remove();
    }
    [...$('hand').children].forEach((el, i) => el.querySelector('.big').animate([{ scale: '1' }, { scale: '1.7', offset: .3 }, { scale: '1' }], { duration: 340, delay: i * 45 }));
    heat = Math.max(heat, 1);
    return true;
  }
  // A dead creature flies apart in blocks of its own pixels.
  function shatter(el, id) {
    Sound.play('die'); Sound.play('shatter');
    const fig = el.querySelector('.fig'), pic = pictures.find(p => p.src.endsWith(`${id}-${document.body.dataset.m === '5' ? 'alarm' : 'cold'}.png`));
    if (still || !pic.naturalWidth) return;
    const w = pic.naturalWidth / 4, h = pic.naturalHeight, size = 6, wide = w * 2, tall = Math.round(h * 1.5);
    const c = document.createElement('canvas'), at = c.getContext('2d'), bits = [];
    c.width = wide; c.height = tall; c.className = 'shatter';
    for (let y = 0; y < h; y += size) for (let x = 0; x < w; x += size) {
      const dx = (x - w / 2) / w, dy = (y - h * .5) / h;
      bits.push([x, y, dx * 170 + (Math.random() - .5) * 90, dy * 90 - 60 - Math.random() * 90]);
    }
    fig.append(c);
    const t0 = performance.now();
    (function draw(now) {
      const t = Math.max(0, now - t0) / 1000;
      if (t > .9) return c.remove();
      at.clearRect(0, 0, wide, tall);
      const keep = Math.max(1, Math.ceil(size * (1 - t / .9)));
      for (const [x, y, vx, vy] of bits) at.drawImage(pic, x, y, keep, keep, Math.round(w / 2 + x + vx * t), Math.round(tall - h + y + vy * t + 260 * t * t), keep, keep);
      requestAnimationFrame(draw);
    })(t0);
  }
  // The charge bursts into shards of its own light and the creature reels.
  function broke(el) {
    Sound.play('broke'); flash('#ffde7a', .6); jolt(.8);
    if (still) return;
    for (let i = 0; i < 18; i++) {
      const bit = document.createElement('i'), turn = Math.PI * 2 * i / 18, far = 60 + Math.random() * 90, size = 6 + 3 * Math.floor(Math.random() * 4);
      bit.className = 'shard'; bit.style.cssText = `width:${size}px;height:${size}px`;
      el.append(bit);
      bit.animate([{ translate: '0', opacity: 1 }, { translate: `${Math.cos(turn) * far}px ${Math.sin(turn) * far}px`, opacity: 1, offset: .7 }, { translate: `${Math.cos(turn) * far}px ${Math.sin(turn) * far + 40}px`, opacity: 0 }], { duration: 620, easing: 'steps(14)' }).onfinish = () => bit.remove();
    }
    el.children[3].animate([{ transform: 'none', filter: 'brightness(4)' }, { transform: 'translateY(-14px) rotate(-9deg)', filter: 'brightness(1.5)', offset: .3 }, { transform: 'none', filter: 'none' }], { duration: 560, easing: 'steps(9)' });
  }
  // Waits, unless the player taps to hurry things along.
  async function hold(ms) { for (const end = performance.now() + ms; performance.now() < end && !hurry;) await pause(16); }
  // The crew lunge as one before the finisher lands.
  async function gather() {
    Sound.play('team');
    pop($('scene'), 'All together', 42, 'together');
    if (!still) [...$('crew').children].forEach((el, i) => el.animate([{ translate: '0' }, { translate: '0 14px', offset: .3 }, { translate: '0 -46px', offset: .65 }, { translate: '0' }], { duration: 480, delay: i * 40, easing: 'steps(12)' }));
    await hold(380);
  }
  // A card's hit before it lands: panic moves, the base number appears, the multiplier slams into it, and it counts up.
  async function strike(step, before) {
    const now = step.state, { base, times, damage } = step.hit, mood = +document.body.dataset.m;
    real = now;
    said = step.text.split(' hits for')[0]; // the number is still a surprise
    if (step.kind === 'team') await gather();
    state = { ...now, threats: before.threats, oxygen: before.oxygen - (step.cost || 0), target: before.target, health: before.health, block: before.block, status: 'play' };
    render();
    if (surge(mood)) await hold(200);
    const struck = [...$('threats').children].filter((_, i) => now.threats[i].hp < before.threats[i].hp || (now.threats[i].shell || 0) < (before.threats[i].shell || 0)), aimed = struck.filter(el => +el.dataset.t === (step.hit.at ?? +el.dataset.t));
    if (times > 1 && aimed.length && !hurry) {
      const counts = aimed.map(el => { const c = document.createElement('span'); c.className = 'count'; c.textContent = base; c.style.fontSize = '56px'; el.append(c); return c; });
      Sound.play('tick', 0);
      await hold(110);
      if (!still && !hurry) {
        const a = $(step.kind === 'team' ? 'team' : 'mult').getBoundingClientRect();
        for (const c of counts) {
          const b = c.getBoundingClientRect(), fly = document.createElement('span');
          fly.className = 'fly'; fly.textContent = '×' + times; fly.style.cssText = `left:${a.left + a.width / 2}px;top:${a.top + a.height / 2}px`;
          document.body.append(fly);
          fly.animate([{ transform: 'translate(-50%,-50%) scale(1)' }, { transform: `translate(calc(-50% + ${b.left + b.width / 2 - a.left - a.width / 2}px),calc(-50% + ${b.top + b.height / 2 - a.top - a.height / 2}px)) scale(1.5)` }], { duration: 140, easing: 'ease-in', fill: 'forwards' });
          setTimeout(() => fly.remove(), 150);
        }
        await hold(140);
      }
      Sound.play('slam', times); jolt(.05 * times);
      const time = 130 + 50 * times, t0 = performance.now(), peak = 56 + Math.min(48, damage * .6);
      for (let k = 0, heard = 0; k < 1 && !hurry;) {
        await new Promise(requestAnimationFrame);
        k = Math.min(1, (performance.now() - t0) / time);
        for (const c of counts) { c.textContent = Math.round(base + (damage - base) * k); c.style.fontSize = 56 + (peak - 56) * k + 'px'; c.dataset.hot = times >= 5 && k > .5 ? 5 : k > .3 ? 3 : 1; }
        if (k * 10 >= heard) { Sound.play('tick', k); heard += 1.6; }
      }
      await hold(80);
      for (const c of counts) c.remove();
    }
    // Everything stops for a moment on a killing blow, and for longer on the last one.
    const dead = struck.filter(el => now.threats[+el.dataset.t].hp <= 0);
    if (dead.length && !still) {
      for (const el of dead) el.classList.add('struck');
      await pause(now.status === 'play' ? 90 : 190);
    }
    real = null; state = before;
  }
  // Relics fire one after another, each a note higher than the last.
  async function chain(fired) {
    for (const [n, { id, text }] of fired.entries()) {
      const el = $('relics').children[state.relics.indexOf(id)];
      if (!el || hurry) continue;
      const box = el.getBoundingClientRect(), label = document.createElement('span');
      label.className = 'fired'; label.innerHTML = `<b>${RELICS[id].name}</b>${text}`;
      label.style.cssText = `left:${Math.max(4, box.left)}px;top:${box.bottom + 2}px`;
      document.body.append(label);
      label.animate([{ opacity: 1, transform: 'scale(1.3)' }, { opacity: 1, transform: 'none', offset: .15 }, { opacity: 1, offset: .8 }, { opacity: 0 }], { duration: 900 }).onfinish = () => label.remove();
      if (!still) el.animate([{ transform: 'none', filter: 'brightness(4)' }, { transform: 'scale(2) rotate(-10deg)', filter: 'brightness(2)', offset: .3 }, { transform: 'none', filter: 'none' }], { duration: 420 });
      Sound.play('relic', n);
      jolt(.05 + n * .06);
      await hold(300);
      if (n < fired.length - 1) label.style.visibility = 'hidden';
    }
  }
  // A strip across the top, over any screen: something earned or a record beaten.
  const toasts = [];
  async function toast(html) {
    toasts.push(html);
    if (toasts.length > 1) return;
    while (toasts.length) {
      $('toast').innerHTML = toasts[0]; $('toast').hidden = false;
      // In a fight it sits over the crew, clear of the relics and the threats' next moves.
      $('toast').style.top = state.status === 'play' ? $('gauge').getBoundingClientRect().top - $('toast').offsetHeight + 'px' : 0;
      Sound.play('unlock');
      if (!still) $('toast').animate([{ transform: 'scaleY(0)' }, { transform: 'none' }], { duration: 220, easing: 'steps(6)' });
      await pause(2600);
      $('toast').hidden = true; toasts.shift();
    }
  }
  const prize = id => CARDS[id] || RELICS[id];
  function progress() {
    const st = state.stats;
    if (st.best > best.hit) {
      if (best.hit && !told) { told = true; toast(`<span><b>New biggest hit</b>${st.best} with ${st.bestName}</span>`); }
      best.hit = st.best; best.name = st.bestName;
    }
    best.chain = Math.max(best.chain, st.chain || 0);
    for (const u of UNLOCKS) if (!open.includes(u.id) && u.done(state)) {
      open.push(u.id); fresh.push(u.id);
      toast(`${Art.mini(u.id)}<span><b>Unlocked: ${prize(u.id).name}</b>It can turn up from your next run.</span>`);
    }
  }
  function show(step, before) {
    const now = step.state, bodies = [...$('threats').children];
    let hit = 0;
    now.threats.forEach((t, i) => {
      const was = before.threats[i] || t, lost = was.hp - t.hp, soaked = step.by === undefined ? Math.max(0, (was.shell || 0) - (t.shell || 0)) : 0;
      if ((lost <= 0 && !soaked) || !bodies[i] || t.fled) return;
      if (soaked) { pop(bodies[i], `Shell −${soaked}`, 27, 'soak'); Sound.play('guard'); }
      const full = step.hit && (step.hit.at ?? i) === i ? Math.max(step.hit.damage, lost) : lost + soaked;
      hit = Math.max(hit, full);
      pop(bodies[i], full, 40 + Math.min(64, full * .8), full >= 60 ? 'huge' : '');
      if (t.hp <= 0) { shatter(bodies[i], t.id); if (full > lost + soaked) pop(bodies[i], `Overkill +${full - lost - soaked}`, 27, 'over'); }
      else if (!still) bodies[i].children[3].animate([{ translate: '0' }, { translate: '7px -9px' }, { translate: '-5px 0' }, { translate: '0' }], { duration: 260 });
    });
    // Damage that stopped a charging attack, and attacks that have just begun to charge.
    now.threats.forEach((t, i) => {
      const was = before.threats[i];
      if (!was || !bodies[i]) return;
      if (t.id === 'runner' && t.hp <= 0 && was.hp > 0 && !t.fled) { Sound.play('caught'); banner('Runner caught', 'Rare prizes when you clear the room'); }
      if (t.stunned && !was.stunned) {
        broke(bodies[i]);
        banner(`${move(was).name} broken`, `The ${THREATS[t.id].name} loses its turn`);
      } else if (t.charge > 0 && !(was.charge > 0) && t.hp > 0) Sound.play('charge');
    });
    if (hit) { const p = Math.min(1, hit / 70); Sound.play('shot', p); flash('#fff6dc', .2 + p * .35); jolt(p); }
    else if (step.kind === 'card') Sound.play(now.panic < before.panic ? 'calm' : now.block > before.block ? 'guard' : now.panic > before.panic ? 'fear' : 'calm');
    if (step.kind === 'device') {
      Sound.play('device');
      if (!still) for (const el of $('devices').children) el.animate([{ transform: 'scale(1.6)', background: '#fff' }, { transform: 'scale(1)' }], { duration: 450 });
    }
    if (step.kind !== 'turn' && now.oxygen > before.oxygen) { pop($('oxygen'), `+${now.oxygen - before.oxygen}`, 34); Sound.play('air'); }
    if (step.kind !== 'turn' && (now.chain || 0) > 1 && now.chain > (before.chain || 0)) { pop($('team'), `Chain ${now.chain}`, 24, 'chain'); Sound.play('link', now.chain); }
    if (step.kind === 'relic') Sound.play('device');
    if (step.kind === 'last') { banner('Last breath', `+${RULES.lastOxygen} oxygen. Win this turn`); Sound.play('last'); flash('#fff', .9); jolt(1); }
    if (step.kind === 'fled') { if (!still) bodies[step.by].children[3].animate([{ translate: '0', opacity: 1 }, { translate: '14px -10px', opacity: 1, offset: .2 }, { translate: '260px 20px', opacity: 1 }], { duration: 420, easing: 'steps(12)' }); banner('It got away', 'The prize is gone'); Sound.play('fled'); return; }
    if (now.status !== 'play' && before.last && now.status !== 'lost') { banner('Back from the edge', 'You live'); Sound.play('close'); }
    if (step.kind === 'close') { banner('Close call', '+1 oxygen'); Sound.play('close'); }
    if (step.by !== undefined) {
      const b = bodies[step.by], hurt = before.health - now.health, m = step.move || {}, foe = now.threats[step.by], first = before.threats[step.by].step !== foe.step;
      if (step.kind === 'stunned') { pop(b, 'Stunned', 34, 'called'); return; }
      if (first) {
        Sound.play(before.threats[step.by].id);
        pop(b, m.name || '', 30, 'called');
        if (m.shell) { Sound.play('guard'); if (!still) b.children[3].animate([{ filter: 'brightness(3) saturate(0)' }, { filter: 'none' }], { duration: 500, easing: 'steps(6)' }); }
        if (m.heal && foe.hp > before.threats[step.by].hp) pop(b, `+${foe.hp - before.threats[step.by].hp}`, 34, 'mend');
        if (m.choke) { Sound.play('choke'); pop($('oxygen'), `−${m.choke} next turn`, 26); }
      }
      if (step.kind !== 'hurt') { if (!still) b.children[3].animate([{ scale: '1' }, { scale: '1.12', offset: .35 }, { scale: '1' }], { duration: 520, easing: 'ease-out' }); return; }
      // Each hit of the attack lands on its own.
      const hits = m.hits || 1, share = Math.ceil(hurt / hits);
      for (let k = 0; k < hits; k++) setTimeout(() => {
        const part = Math.min(share, hurt - share * k);
        if (!still) {
          b.children[3].animate([{ scale: '1' }, { scale: hits > 1 ? '1.25' : '1.45', offset: .35 }, { scale: '1' }], { duration: hits > 1 ? 190 : 520, easing: 'ease-out' });
          $('slash').animate([{ opacity: 1, clipPath: 'inset(0 0 100% 0)' }, { opacity: 1, clipPath: 'inset(0)', offset: .4 }, { opacity: 0, clipPath: 'inset(0)' }], { duration: 260, easing: 'steps(6)' });
          $('slash').style.transform = `scaleX(${k % 2 ? -1 : 1})`;
        }
        if (part <= 0) { if (!k) { pop($('vitals'), 'Blocked', 34, 'lost'); Sound.play('guard'); } return; }
        if (k) Sound.play('shot', .15);
        flash(getComputedStyle(document.documentElement).getPropertyValue('--red'), hits > 1 ? .4 : .7); jolt(Math.min(1, part / 20)); pop($('vitals'), '−' + part, 46, 'lost');
        if (!still) $('vitals').animate([{ background: '#e4f6ee' }, { background: '#142029' }], { duration: 500, easing: 'steps(5)' });
      }, k * 200);
    }
  }

  // The heart runs on its own clock; the picture and the sound both follow it.
  function beat() {
    const p = state ? state.panic : 0;
    if (!flat && !document.hidden) {
      if (performance.now() - lastTouch < 30000) playtime += Math.min(1500, performance.now() - lastBeat); // idle time is not counted
      lastBeat = performance.now();
      Sound.beat(p);
      if (!still) {
        $('mult').animate([{ transform: 'scale(1)' }, { transform: `scale(${1.02 + p * .0016})` }, { transform: 'scale(1)' }], { duration: 240 });
        if (p >= 65) $('red').animate([{ filter: 'brightness(1.45)' }, { filter: 'brightness(1)' }], { duration: 320 });
      }
    }
    setTimeout(beat, 60000 / Math.min(155, 50 + p));
  }
  const pen = $('trace').getContext('2d');
  let points = [], lastDraw = 0;
  function trace(now) {
    requestAnimationFrame(trace);
    if (now - lastSwirl > 80 && !document.hidden) { lastSwirl = now; swirl(still ? 0 : now / 1000); if (!still) burn(now / 1000); }
    if (now - lastDraw < 30) return;
    lastDraw = now;
    const c = $('trace'), w = Math.ceil(c.clientWidth / 2), h = Math.ceil(c.clientHeight / 2); // drawn at pixel-art size
    if (c.width !== w || c.height !== h) { c.width = w; c.height = h; }
    const t = (now - lastBeat) / 1000;
    const wave = flat ? 0 : t < .04 ? -.2 : t < .09 ? 1 : t < .14 ? -.45 : t > .24 && t < .34 ? .22 : 0;
    points.push(wave * (.35 + (state ? state.panic : 0) / 150));
    points = points.slice(-Math.ceil(w / 3));
    pen.clearRect(0, 0, w, h);
    pen.strokeStyle = '#fff'; pen.lineWidth = 1; pen.beginPath();
    points.forEach((y, i) => pen.lineTo(w - (points.length - i) * 3, h * .55 - y * h * .5));
    pen.stroke();
  }

  // The backdrop: slow dark liquid in flat bands of colour. It takes the colour of the panic meter and churns with it.
  const INKS = { 1: ['#080f15', '#0c1a22', '#112a35', '#173c49'], 2: ['#0d0f12', '#1c1910', '#2f2611', '#473711'], 3: ['#110c0c', '#26120b', '#42200c', '#63300f'], 5: ['#14060a', '#33080c', '#580f10', '#841814'] };
  const ink = Object.fromEntries(Object.entries(INKS).map(([m, list]) => [m, list.map(c => 0xff000000 | parseInt(c.slice(5), 16) << 16 | parseInt(c.slice(3, 5), 16) << 8 | parseInt(c.slice(1, 3), 16))]));
  const pool = $('swirl').getContext('2d');
  let lastSwirl = -1e9;
  function swirl(t) {
    const c = $('swirl'), w = Math.ceil(c.clientWidth / 4), h = Math.ceil(c.clientHeight / 4);
    if (!w || !h) return;
    if (c.width !== w || c.height !== h) { c.width = w; c.height = h; }
    const pic = pool.createImageData(w, h), out = new Uint32Array(pic.data.buffer), inks = ink[document.body.dataset.m || 1];
    const speed = t * .22, size = 5.5 / Math.max(w, h);
    for (let y = 0, i = 0; y < h; y++) for (let x = 0; x < w; x++, i++) {
      let u = (x - w / 2) * size, v = (y - h * .62) * size;
      const far = Math.sqrt(u * u + v * v), turn = 2.2 / (far + .7) + speed * .3, cos = Math.cos(turn), sin = Math.sin(turn);
      [u, v] = [u * cos - v * sin, u * sin + v * cos];
      for (let k = 1; k < 4; k++) { u += .62 / k * Math.sin(k * 1.7 * v + speed + k); v += .62 / k * Math.cos(k * 1.5 * u - speed * 1.3); }
      const level = (Math.sin(u * 1.6 + v) + 1) * 2 + ((x + y) % 2) * .22;
      out[i] = inks[Math.min(3, level | 0)];
    }
    pool.putImageData(pic, 0, 0);
  }

  // Fire behind the hand from x3 up: a row of flickering tongues, hottest at the root.
  const FLAME = [0, '#570f10', '#8f1a14', '#cc2f1a', '#f2562b', '#ff8f52', '#ffde7a'].map(c => c && (0xff000000 | parseInt(c.slice(5), 16) << 16 | parseInt(c.slice(3, 5), 16) << 8 | parseInt(c.slice(1, 3), 16)));
  const stove = $('fire').getContext('2d');
  let heat = 0;
  function burn(t) {
    const c = $('fire'), w = Math.ceil(c.clientWidth / 4), h = Math.ceil(c.clientHeight / 4), mood = +document.body.dataset.m, cards = [...$('hand').children];
    heat += ((state && state.status === 'play' && cards.length ? { 3: .55, 5: 1 }[mood] || 0 : 0) - heat) * .15;
    if (c.width !== w || c.height !== h) { c.width = w; c.height = h; }
    if (heat < .05 || !cards.length) { stove.clearRect(0, 0, w, h); return; }
    const pic = stove.createImageData(w, h), out = new Uint32Array(pic.data.buffer);
    for (const el of cards) {
      const from = Math.ceil(el.offsetLeft / 4) + 1, to = Math.floor((el.offsetLeft + el.offsetWidth) / 4) - 1, top = 10;
      for (let x = Math.max(0, from); x < Math.min(w, to); x++) {
        const tall = heat * 10 * Math.max(.12, .5 + .3 * Math.sin(x * 1.1 + t * 6) + .3 * Math.sin(x * .53 - t * 9) + (Math.random() - .5) * .25);
        for (let y = Math.max(0, Math.round(top - tall)); y < h; y++) out[y * w + x] = FLAME[Math.min(6, 2 + Math.floor((y - top + tall) / Math.max(2, tall) * 4))];
      }
    }
    stove.putImageData(pic, 0, 0);
  }

  async function run(steps) {
    if (!steps.length) return;
    intel(-1);
    picked = -1; busy = true; hurry = false;
    for (const [i, step] of steps.entries()) {
      const before = state;
      said = step.text;
      if (step.hit) { await strike(step, before); said = step.text; }
      const mood = +document.body.dataset.m;
      state = step.state;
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
      render(); show(step, before); surge(mood); progress();
      if (step.fired && step.fired.length) await chain(step.fired);
      const wait = i < steps.length - 1 ? ({ close: 1200, last: 1300, fled: 1100, stunned: 500, hit: 420, card: 420, relic: 420, team: 420 }[step.kind] || 800) : 0;
      for (let t = 0; t < wait && !hurry; t += 50) await pause(50);
      hurry = false;
    }
    busy = false;
    save(); render();
    if (state.status !== 'play') setTimeout(go, steps[0] && state.saved && state.health <= 1 + RULES.healAfterFight ? 1700 : 1200);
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
    <p><b>At 100 someone breaks.</b> It is whoever acted last, and all their cards are gone for the rest of the run. The Android can’t break.</p>
    <p><b>Close call:</b> once a fight, end a turn at 90 or more and get through it unbroken for +1 oxygen.</p>
    <p><b>All together:</b> when all three crew act in one turn, every threat takes 3 damage for each card played so far. Lose someone and you lose this too.</p>
    <p><b>Break the attack:</b> a threat's strongest attack charges for a turn. Deal the damage shown before you end the turn and it is stopped.</p>
    <p><b>Last breath:</b> once a run, a hit that would kill you leaves you on 1 health with one turn to win the fight.</p>
    <p><b>The Runner</b> never attacks, but it escapes in three turns with rare prizes.</p>
    <p>A kill gives back 1 oxygen. Tap a threat to see every attack it has.</p>
    <p>Hold a card to see what it does. Swipe it up to play it, or tap it twice. Pick your way up through the ship to the bridge.</p>`;
  // Boarding: pick three of the four crew.
  function board() {
    document.body.classList.remove('intro');
    const names = Object.keys(CREW), on = new Set(state && runs ? state.started : []);
    sheet(`<h1>Who goes in?</h1><p>Take three. Each brings four cards.</p>
      <div class="crewpick">${names.map(n => `<button class="pick ${n}" data-n="${n}">${Art.portrait(n)}<span>${n}</span><small>${CREW[n].role}</small></button>`).join('')}</div>
      <div id="levels">${LEVELS.map((l, i) => `<button data-l="${i + 1}">${l.name}</button>`).join('')}<span></span></div>`,
      [['', () => begin(names.filter(n => on.has(n)))], [`Unlocks: ${open.length} of ${UNLOCKS.length}`, () => locker(board)]]);
    const button = $('sheet').querySelector('.go');
    const show = () => {
      $('sheet').querySelectorAll('.pick').forEach(el => el.setAttribute('aria-pressed', on.has(el.dataset.n)));
      $('levels').querySelectorAll('button').forEach(el => el.setAttribute('aria-pressed', +el.dataset.l === level));
      $('levels').lastElementChild.textContent = LEVELS[level - 1].text;
      button.disabled = on.size !== RULES.crewSize;
      button.textContent = button.disabled ? `Pick ${RULES.crewSize - on.size} more` : 'Board the ship';
    };
    $('sheet').querySelectorAll('.pick').forEach(el => el.addEventListener('click', () => {
      const n = el.dataset.n;
      if (on.has(n)) on.delete(n);
      else { if (on.size === RULES.crewSize) on.delete([...on][0]); on.add(n); } // a fourth pick replaces the first
      Sound.play('pick'); show();
    }));
    $('levels').addEventListener('click', e => {
      const el = e.target.closest('[data-l]');
      if (el) { level = +el.dataset.l; Sound.play('pick'); show(); }
    });
    show();
  }
  function begin(crew) {
    runs++; playtime = 0;
    state = Engine.newRun((Math.random() * 2 ** 31) | 0, crew, level, open);
    picked = -1; drawnFight = null; fresh = []; told = false;
    go();
  }
  // Shows whichever screen the run is waiting on.
  function go() {
    progress(); save();
    $('deck').hidden = state.status !== 'map';
    if (state.status === 'map') { chosen = -1; drawMap(); return; }
    render();
    if (state.status === 'won' || state.status === 'lost') finish();
    else if (state.status !== 'play') choose();
  }

  // The map
  const spot = (row, lane) => [state.map[row].length === 1 ? 50 : [19, 50, 81][lane], 100 * (state.map.length - row - .5) / state.map.length];
  function drawMap() {
    const s = state, open = Engine.exits(s).map(e => e.join()), here = s.at ? s.at[0] : -1;
    const lines = [], rooms = [];
    s.map.forEach((row, r) => row.forEach((room, l) => {
      const [x, y] = spot(r, l), id = [r, l].join(), went = s.path[r] === l;
      const cls = went ? 'went' : open.includes(id) ? 'can' : r <= here + 1 ? 'missed' : '';
      rooms.push(`<button class="room ${room.type} ${cls}" data-r="${id}" style="left:${x}%;top:${y}%" aria-label="${ROOMS[room.type].name}, row ${r + 1}" aria-pressed="false">${Art.room(room.type)}</button>`);
      for (const to of room.to) {
        const [x2, y2] = spot(r + 1, to);
        const k = went && s.path[r + 1] === to ? 'went' : went && here === r ? 'can' : '';
        lines.push(`<path class="way ${k}" d="M${x} ${y}L${x2} ${y2}"/>`);
      }
    }));
    $('plan').innerHTML = `<svg viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">${lines.join('')}</svg>${rooms.join('')}`;
    $('where').textContent = LEVELS[(s.level || 1) - 1].name;
    $('condition').innerHTML = `<span class="well">Health ${s.health}</span>, panic starts at ${s.next ?? s.base}`;
    $('room').innerHTML = `<b>${s.at ? 'Where next?' : 'Pick a way in'}</b>${s.crew.join(', ')}. ${s.cards.length} cards.`;
    $('enter').disabled = true; $('enter').textContent = 'Choose a room';
  }
  $('plan').addEventListener('click', e => {
    const el = e.target.closest('[data-r]');
    if (!el) return;
    const [r, l] = el.dataset.r.split(',').map(Number), room = state.map[r][l], info = ROOMS[room.type];
    const can = Engine.exits(state).some(x => x[0] === r && x[1] === l);
    const who = room.threats ? room.threats.map(id => THREATS[id].name).join(', ') + '. ' : '';
    $('plan').querySelectorAll('.room').forEach(x => x.setAttribute('aria-pressed', x === el));
    $('room').innerHTML = `<b>${info.name}</b>${who}${room.type === 'signal' ? 'Something is transmitting.' : `Leads to ${info.prize}.`}`;
    chosen = can ? l : -1;
    $('enter').disabled = !can;
    $('enter').textContent = can ? `Enter the ${room.type === 'fight' ? 'corridor' : info.name.toLowerCase()}` : state.path[r] === l ? 'Already cleared' : 'No way there from here';
    Sound.play('pick');
  });
  $('enter').addEventListener('click', () => {
    if (chosen < 0) return;
    state = Engine.enter(state, chosen);
    Sound.play(state.status === 'signal' ? 'signal' : 'door');
    go();
  });

  // Prizes, rests and signals: cards on the table, take one.
  function sentence(c) {
    const bits = [], twice = c.calm || (c.device && c.device.calm) ? ', doubled below 40 panic' : '';
    if (c.device) {
      const d = c.device, each = [];
      if (d.damage) each.push(`${d.damage} damage${d.all ? ' to every threat' : ''}${d.hot ? ', times your multiplier' : ''}${twice}`);
      if (d.panic) each.push(`${signed(d.panic)} panic`);
      if (d.block) each.push(`block ${d.block}`);
      bits.push(`every turn this fight: ${each.join(', ')}`);
    }
    if (c.damage) bits.push(`${c.damage} damage${c.all ? ' to every threat' : ''}${c.ignore || c.flat ? ' at any panic' : c.calm ? twice : ', times your multiplier'}`);
    if (c.block) bits.push(`block ${c.block}${twice}`);
    if (c.heal) bits.push(`heal ${c.heal}`);
    if (c.setPanic) bits.push(`set panic to ${c.setPanic}`);
    if (c.panic) bits.push(`${signed(c.panic)} panic`);
    if (c.fire) bits.push('all your devices act at once');
    if (c.draw) bits.push(`draw ${c.draw}`);
    if (c.debt) bits.push(`${c.debt} less oxygen next turn`);
    if (c.once) bits.push('works once a fight');
    const text = bits.join('; ');
    return `${text[0].toUpperCase()}${text.slice(1)}. Costs ${c.cost} oxygen.`;
  }
  // How one offer looks and reads.
  function dress({ kind, id, relic }) {
    if (kind === 'relic') return { icon: id, name: RELICS[id].name, tag: 'Relic', why: RELICS[id].text, verb: 'Take' };
    if (kind === 'rest') return { icon: id, name: RESTS[id].name, tag: '', why: RESTS[id].text, verb: 'Choose' };
    if (kind === 'choice') {
      const c = SIGNALS[Engine.room(state).signal].choices[id];
      return { icon: relic || (c.heal > 0 ? 'sleep' : 'settle'), name: c.name, tag: relic ? RELICS[relic].name : '', why: c.text + (relic ? ` You gain ${RELICS[relic].name}: ${RELICS[relic].text}` : ''), verb: 'Choose' };
    }
    const c = CARDS[id], rare = c.rare ? 'rare' : '';
    if (kind === 'weld') return { icon: id, crew: c.crew, name: c.name, from: c.from, why: `Replaces ${c.from.map(x => CARDS[x].name).join(' and ')}. ${sentence(c)}`, verb: 'Weld' };
    const have = state.cards.filter(x => x.replace('+', '') === id.replace('+', '')).length;
    return { icon: id, crew: c.crew, rare, name: c.name, tag: rare ? `Rare ${c.crew}` : c.crew, why: (rare ? 'Stronger than the usual one. ' : '') + sentence(c) + (have ? ` You have ${have} already.` : ''), verb: 'Take' };
  }
  function choose() {
    const all = Engine.offers(state), patch = all.find(o => o.kind === 'patch'), list = all.filter(o => o !== patch), room = Engine.room(state), type = room.type, looks = list.map(dress);
    const back = state.stats.breaks.length ? ` The ${state.stats.breaks.join(' and the ')} is still gone.` : '';
    const signal = type === 'signal' && SIGNALS[room.signal];
    const [title, text] = signal ? [signal.title, signal.text.replace('{who}', state.edge)]
      : { fight: ['Room cleared', `You catch your breath and recover ${RULES.healAfterFight}. Health is ${state.health} of ${RULES.health}. Add a card, or use the time to patch up.${back}`], nest: ['Nest cleared', `You catch your breath and recover ${RULES.healAfterFight}. Health is ${state.health} of ${RULES.health}. Take a relic.${back}`],
        salvage: ['Salvage', 'There is a workbench here. Weld two cards into one, or take what was left behind.'],
        airlock: ['Airlock', `The doors hold. You have a few quiet minutes. Health is ${state.health} of ${RULES.health}.`] }[type];
    // One more door: what is behind it, and what it is worth, are both on the button.
    const push = Engine.canPush(state), odds = push && Engine.beyond(state);
    const [head, body] = type === 'fight' && state.pushed ? ['You made it back', `Rare cards and a relic, as promised. Health is ${state.health} of ${RULES.health}.${back}`]
      : type === 'fight' && state.caught ? ['Runner caught', `It dropped everything it was carrying. Health is ${state.health} of ${RULES.health}.${back}`] : [title, text];
    let taken = -1;
    const cards = looks.map((o, i) => `<button class="pick ${o.crew || ''} ${o.rare || ''}" data-p="${i}" aria-pressed="false">${Art.object(o.icon)}<span>${o.name}</span><span class="from">${o.from ? o.from.map(c => icon(c)).join('+') : o.tag}</span></button>`).join('');
    const leave = offer => { state = Engine.take(state, offer); go(); };
    sheet(`<h1>${head}</h1><p>${body}</p><div class="choices ${list.length === 2 ? 'two' : ''}">${cards}</div><p id="why" aria-live="polite">Tap one to see what it does.</p>`,
      [['Choose one', () => { Sound.play(list[taken].kind === 'weld' ? 'weld' : 'relic'); leave(list[taken]); }],
        ...(patch && state.health < RULES.health ? [[`Patch up instead: +${Math.min(RULES.patch, RULES.health - state.health)} health`, () => { Sound.play('calm'); leave(patch); }]] : patch ? [['Leave them', () => leave(null)]] : []),
        ...(push ? [[`<b>One more door</b><small>A tough ${THREATS[odds].name}, and panic stays at ${state.panic}. Win it for rare cards and a relic instead.</small>`, () => { Sound.play('door'); state = Engine.push(state); go(); }]] : [])]);
    if (push) $('sheet').querySelector('.alt:last-child').classList.add('door');
    const button = $('sheet').querySelector('.go');
    button.disabled = true;
    if (['fight', 'nest', 'salvage'].includes(type)) deal([...$('sheet').querySelectorAll('.pick')]);
    $('sheet').querySelectorAll('.pick').forEach(el => el.addEventListener('click', () => {
      taken = +el.dataset.p;
      const o = looks[taken];
      $('sheet').querySelectorAll('.pick').forEach(x => x.setAttribute('aria-pressed', x === el));
      $('why').innerHTML = `<b>${o.name}</b>${o.why}`;
      button.disabled = false; button.textContent = o.verb === 'Choose' ? o.name : `${o.verb} ${o.name}`;
      Sound.play('pick');
    }));
  }
  // Prizes start face down and turn over one at a time. A rare one shakes first.
  async function deal(cards) {
    if (still) return;
    cards.forEach(el => el.classList.add('down'));
    await pause(260);
    for (const [i, el] of cards.entries()) {
      const rare = el.classList.contains('rare');
      if (!el.isConnected) return;
      if (rare) { Sound.play('hush'); el.animate([0, -4, 4, -3, 3, -5, 5, 0].map(x => ({ transform: `translateX(${x}px)` })), { duration: 520 }); await pause(540); }
      await el.animate([{ transform: 'none' }, { transform: 'scaleX(0)' }], { duration: 90, easing: 'steps(4)' }).finished;
      el.classList.remove('down');
      Sound.play(rare ? 'rare' : 'flip', i);
      el.animate(rare ? [{ transform: 'scaleX(0)' }, { transform: 'scale(1.18)', filter: 'brightness(3)', offset: .35 }, { transform: 'none', filter: 'none' }] : [{ transform: 'scaleX(0)' }, { transform: 'none' }], { duration: rare ? 480 : 110, easing: 'steps(8)' });
      await pause(rare ? 420 : 130);
    }
  }
  // Everything that can be earned, and how.
  function locker(back) {
    const rows = UNLOCKS.map(({ id, text }) => {
      const got = open.includes(id), p = prize(id);
      return `<li class="${got ? 'got' : ''}">${Art.mini(id)}<span><b>${got ? p.name : 'Locked'}</b>${got ? p.text || sentence(p) : text}</span></li>`;
    }).join('');
    sheet(`<h1>Unlocks</h1><p>${best.hit ? `Biggest hit <b>${best.hit}</b>, ${best.name}. Longest chain <b>${best.chain}</b>.` : 'Finish a goal in a run, and its prize can turn up from the next.'}</p><ul class="locker">${rows}</ul>`, [['Back', back]]);
  }
  // What the run is carrying, for the menu.
  const owned = () => {
    const count = {};
    for (const id of state.cards) count[id] = (count[id] || 0) + 1;
    const relics = state.relics.map(id => `<li><b>${RELICS[id].name}.</b> ${RELICS[id].text}</li>`).join('');
    const cards = Object.entries(count).map(([id, n]) => (CARDS[id].rare ? 'Rare ' : '') + CARDS[id].name + (n > 1 ? ` ×${n}` : '')).join(', ');
    return `<ul>${relics}<li><b>Your cards.</b> ${cards}.</li></ul>`;
  };
  function finish() {
    const won = state.status === 'won', st = state.stats, played = state.level || 1;
    if (won && level === played && level < LEVELS.length) { level++; save(); } // a win offers the next level up
    const why = won ? 'The Captain is down, and the lift to the next deck is open.' : state.health <= 0 ? 'The threats got you.' : state.crew.length ? 'Only the Android is left to file the report.' : 'Nobody is left to hold the line.';
    const next = UNLOCKS.find(u => !open.includes(u.id));
    const earned = fresh.map(id => `<li class="got">${Art.mini(id)}<span><b>Unlocked: ${prize(id).name}</b>${prize(id).text || sentence(prize(id))}</span></li>`).join('') || (next ? `<li>${Art.mini(next.id)}<span><b>Next to unlock</b>${next.text}</span></li>` : '');
    sheet(`<h1>${won ? 'Deck cleared' : 'Nervewrecked'}</h1><p>${why}</p>${earned && `<ul class="locker">${earned}</ul>`}
      <dl><dt>Threat level</dt><dd>${LEVELS[played - 1].name}, ${played} of ${LEVELS.length}</dd><dt>Reached</dt><dd>${ROOMS[Engine.room(state).type].name}, room ${state.at[0] + 1} of ${state.map.length}</dd><dt>Playing time</dt><dd>${Math.max(1, Math.round(playtime / 60000))} min</dd>
      <dt>Biggest hit</dt><dd>${st.best ? `${st.best}, ${st.bestName}` : 'none'}</dd><dt>Your record</dt><dd>${best.hit ? `${best.hit}, ${best.name}` : 'none'}</dd><dt>Longest chain</dt><dd>${st.chain || 0} cards</dd>
      <dt>Turns ended at 90 or more</dt><dd>${st.turnsHigh} of ${state.turns}</dd><dt>Turns ended below 40</dt><dd>${st.turnsLow} of ${state.turns}</dd>
      <dt>Crew broken</dt><dd>${st.breaks.join(', ') || 'none'}</dd></dl>`, [[won && played < LEVELS.length ? `Try ${LEVELS[played].name}` : 'Go again', board]]);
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
  document.addEventListener('pointerdown', e => { if (!e.target.closest('[data-t]')) intel(-1); });
  $('threats').addEventListener('click', e => {
    const el = e.target.closest('[data-t]');
    if (!el || !ready()) return;
    state.target = +el.dataset.t;
    if (picked >= 0 && single(state.hand[picked])) { run(Engine.play(state, picked)); return; }
    save(); drawView();
    intel($('intel').hidden || $('intel').dataset.t !== el.dataset.t ? +el.dataset.t : -1);
  });
  $('end').addEventListener('click', () => { if (ready()) run(Engine.endTurn(state)); });
  document.addEventListener('pointerdown', () => { lastTouch = performance.now(); if (busy) hurry = true; Sound.start(); });
  const menu = () => sheet(`<h1>Paused</h1>${owned()}${RULE_TEXT.replaceAll('100', limit(state))}`, [['Keep playing', () => {}],
    [muted ? 'Turn sound on' : 'Turn sound off', () => { muted = !muted; Sound.toggle(!muted); save(); menu(); }], ['Unlocks', () => locker(menu)], ['Start a new run', board]]);
  document.querySelectorAll('.menu').forEach(el => el.addEventListener('click', () => { if (!busy) menu(); }));

  // Fetch the pictures early, so nothing pops in mid-fight.
  const pictures = Art.preload([...Object.keys(CARDS).filter(id => !CARDS[id].rare), ...Object.keys(RELICS), ...Object.keys(RESTS)].map(id => 'card-' + id)
    .concat(Object.keys(THREATS).flatMap(id => ['cold', 'alarm'].map(k => `${id}-${k}`)), Object.keys(CREW).flatMap(id => ['cold', 'alarm', 'front'].map(k => `${id}-${k}`)), ['hit', 'panic', 'shell', 'choke', 'heal', 'grow'].map(k => 'mark-' + k), 'deck'));

  function start(data) {
    const usable = x => (x && x.state && x.state.v === 3 ? x : null);
    let d = usable(data);
    if (!d) try { d = usable(JSON.parse(localStorage.getItem(KEY))); } catch {}
    beat(); requestAnimationFrame(trace);
    if (d) {
      state = d.state; runs = d.runs || 0; muted = !!d.muted; playtime = d.playtime || 0; level = d.level || 1; best = d.best || best; open = d.open || []; Sound.toggle(!muted);
      go();
      return;
    }
    state = Engine.enter(Engine.newRun(1), 0); render(); // something to look at behind the first screen
    document.body.classList.add('intro');
    sheet(`<h1>Nervewreck</h1><p><b>Fear makes you stronger, until it breaks you.</b></p><p>Turn your sound on, and your ringer too on an iPhone.</p>${RULE_TEXT}`, [['Start', board]]);
  }
  const hot = window.claude?.hot;
  hot?.snapshot(() => (runs ? saved() : {}));
  if (hot?.ready) hot.ready(start); else start(hot?.data);
}
