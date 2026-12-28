// Every sound is made here in code; there are no audio files.
const Sound = (() => {
  let ctx = null, out = null, master = null, breath = null, ring = null, noise = null, on = true;

  function start() {
    if (!ctx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      ctx = new AC();
      out = ctx.createDynamicsCompressor(); out.connect(ctx.destination);
      master = ctx.createGain(); master.gain.value = on ? 1 : 0; master.connect(out);
      noise = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate);
      const d = noise.getChannelData(0);
      for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
      // The ship: two low notes that beat against each other, and air in the vents.
      for (const f of [41, 43.3, 82.7]) tone('sawtooth', f, 0.05, 130);
      const air = hiss(260, 0.6); air.gain.value = 0.05;
      breath = hiss(900, 1.4); breath.gain.value = 0;
      ring = tone('sine', 6100, 0, 9000);
    }
    if (ctx.state !== 'running') ctx.resume().catch(() => {});
  }
  function tone(type, freq, level, cut) {
    const o = ctx.createOscillator(), f = ctx.createBiquadFilter(), g = ctx.createGain();
    o.type = type; o.frequency.value = freq; f.frequency.value = cut; g.gain.value = level;
    o.connect(f).connect(g).connect(master); o.start();
    return g;
  }
  function hiss(freq, q) {
    const n = ctx.createBufferSource(), f = ctx.createBiquadFilter(), g = ctx.createGain();
    n.buffer = noise; n.loop = true; f.type = 'bandpass'; f.frequency.value = freq; f.Q.value = q;
    n.connect(f).connect(g).connect(master); n.start();
    return g;
  }
  // One short sound: an oscillator, or noise when type is 'noise'.
  function hit({ type = 'noise', from, to = from, time, level, delay = 0, q = 0.8, filter = 'lowpass', attack = 0.004 }) {
    if (!ctx || !on) return;
    const t = ctx.currentTime + delay, g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(level, t + attack);
    g.gain.exponentialRampToValueAtTime(0.0001, t + time);
    let src;
    if (type === 'noise') {
      src = ctx.createBufferSource(); src.buffer = noise;
      const f = ctx.createBiquadFilter(); f.type = filter; f.Q.value = q;
      f.frequency.setValueAtTime(from, t); f.frequency.exponentialRampToValueAtTime(to, t + time);
      src.connect(f).connect(g);
    } else {
      src = ctx.createOscillator(); src.type = type;
      src.frequency.setValueAtTime(from, t); src.frequency.exponentialRampToValueAtTime(to, t + time);
      src.connect(g);
    }
    g.connect(master);
    src.start(t, type === 'noise' ? Math.random() : 0); src.stop(t + time + 0.05);
  }

  let bar = 0;
  // Called on every heartbeat, so breathing and the ringing in the ears follow it.
  function beat(panic) {
    if (!ctx) return;
    // A bass line that gains a layer at each step of the multiplier.
    const step = panic >= 90 ? 3 : panic >= 65 ? 2 : panic >= 40 ? 1 : 0, gap = 60 / Math.min(155, 50 + panic);
    const root = [55, 55, 65.4, 49][bar++ >> 2 & 3];
    if (step) hit({ type: 'triangle', from: root, time: gap * .8, level: 0.2 });
    if (step > 1) for (const d of [.5, .75]) hit({ type: 'square', from: root * 2, time: 0.09, level: 0.05, delay: gap * d });
    if (step > 2) for (const [d, n] of [[0, 4], [.25, 4.76], [.5, 6], [.75, 4.76]]) hit({ type: 'square', from: root * n, time: 0.08, level: 0.035, delay: gap * d });
    const v = 0.12 + 0.8 * Math.min(1, panic / 100) ** 2, now = ctx.currentTime;
    hit({ type: 'sine', from: 78, to: 38, time: 0.16, level: v });
    hit({ type: 'sine', from: 62, to: 34, time: 0.18, level: v * 0.7, delay: 0.17 });
    ring.gain.setTargetAtTime(panic >= 90 ? 0.012 : 0, now, 0.4);
    const deep = panic >= 65 ? Math.min(1, (panic - 55) / 45) * 0.16 : 0;
    breath.gain.cancelScheduledValues(now);
    breath.gain.setTargetAtTime(deep, now, 0.09);
    breath.gain.setTargetAtTime(deep * 0.1, now + 0.25, 0.1);
  }
  const sounds = {
    shot(power) { // power is 0 to 1
      hit({ from: 5000, to: 180, time: 0.18 + power * 0.5, level: 0.35 + power * 0.6 });
      hit({ type: 'sine', from: 150, to: 32, time: 0.2 + power * 0.5, level: 0.4 + power * 0.5 });
    },
    calm() { hit({ from: 1400, to: 300, time: 0.9, level: 0.22, filter: 'bandpass', attack: 0.25 }); },
    fear() { hit({ from: 400, to: 2200, time: 0.35, level: 0.22, filter: 'bandpass', attack: 0.2 }); },
    guard() { hit({ type: 'triangle', from: 210, to: 120, time: 0.25, level: 0.35 }); hit({ from: 2500, to: 900, time: 0.08, level: 0.2 }); },
    crawler() { for (let i = 0; i < 6; i++) hit({ from: 3200, to: 1500, time: 0.05, level: 0.3, delay: i * 0.055, filter: 'bandpass', q: 5 }); hit({ from: 900, to: 90, time: 0.3, level: 0.6, delay: 0.32 }); },
    screamer() { for (const f of [710, 757, 1130]) hit({ type: 'sawtooth', from: f, to: f * 1.7, time: 0.75, level: 0.07, attack: 0.12 }); hit({ from: 1500, to: 3400, time: 0.75, level: 0.3, filter: 'bandpass', q: 3, attack: 0.1 }); },
    stalker() { hit({ type: 'sawtooth', from: 74, to: 36, time: 0.8, level: 0.3, attack: 0.15 }); hit({ from: 240, to: 70, time: 0.7, level: 0.8, attack: 0.1 }); },
    die() { hit({ type: 'sawtooth', from: 190, to: 28, time: 1, level: 0.25 }); hit({ from: 1800, to: 60, time: 0.9, level: 0.4 }); },
    device() { for (let i = 0; i < 3; i++) hit({ type: 'square', from: 320, to: 90, time: 0.07, level: 0.16, delay: i * 0.09 }); },
    door() { hit({ from: 300, to: 900, time: 0.5, level: 0.35, filter: 'bandpass', attack: 0.2 }); hit({ type: 'sine', from: 70, to: 36, time: 0.5, level: 0.6, delay: 0.42 }); },
    signal() { for (let i = 0; i < 4; i++) hit({ from: 1800 + i * 500, to: 700, time: 0.14, level: 0.22, delay: i * 0.13, filter: 'bandpass', q: 6 }); hit({ type: 'sine', from: 440, to: 431, time: 1.4, level: 0.06, delay: 0.3 }); },
    bloom() { hit({ type: 'sine', from: 60, to: 130, time: 0.6, level: 0.5, attack: 0.3 }); hit({ from: 700, to: 200, time: 0.6, level: 0.4, attack: 0.25, filter: 'bandpass' }); },
    captain() { for (const f of [58, 87, 116.500]) hit({ type: 'sawtooth', from: f, to: f * 0.94, time: 1, level: 0.16, attack: 0.08 }); hit({ from: 500, to: 60, time: 0.8, level: 0.7 }); },
    relic(n = 0) { const k = 2 ** (Math.min(12, n * 3) / 12); for (const [f, d] of [[294, 0], [440, .06]]) hit({ type: 'triangle', from: f * k, time: 0.7, level: 0.2, delay: d, attack: 0.01 }); hit({ type: 'square', from: 588 * k, time: 0.06, level: 0.06 }); },
    flip(n) { hit({ from: 3000, to: 900, time: 0.07, level: 0.3 }); hit({ type: 'triangle', from: 330 + n * 70, time: 0.12, level: 0.12 }); },
    hush() { hit({ from: 200, to: 3000, time: 0.5, level: 0.22, filter: 'bandpass', attack: 0.45 }); },
    rare() { [523, 659, 784, 1047, 1319].forEach((f, i) => hit({ type: 'triangle', from: f, time: 0.8, level: 0.16, delay: i * 0.06 })); hit({ type: 'sine', from: 110, to: 55, time: 0.5, level: 0.5 }); },
    unlock() { [392, 494, 587, 784].forEach((f, i) => hit({ type: 'square', from: f, time: i === 3 ? 0.6 : 0.12, level: 0.07, delay: i * 0.11 })); },
    weld() { for (let i = 0; i < 9; i++) hit({ from: 7000, to: 3000, time: 0.05 + (i % 3) * 0.03, level: 0.3, delay: i * 0.07, filter: 'highpass' }); hit({ type: 'sawtooth', from: 100, to: 97, time: 0.75, level: 0.12 }); },
    tick(k) { hit({ type: 'square', from: 262 * 2 ** (Math.round(k * 10) * 2.4 / 12), time: 0.05, level: 0.09 }); }, // k runs from 0 to 1 as a hit counts up
    slam(n) { hit({ type: 'sine', from: 190, to: 45, time: 0.22, level: 0.7 }); hit({ from: 3500, to: 500, time: 0.1, level: 0.3 }); hit({ type: 'square', from: 110 * n, time: 0.12, level: 0.08 }); },
    surge(n) { // crossing up into x2, x3 or x5
      const notes = [220, 262, 330, 440, 523, 659].slice(0, n === 5 ? 6 : n + 1);
      notes.forEach((f, i) => hit({ type: 'square', from: f, time: 0.16, level: 0.1, delay: i * 0.05 }));
      hit({ from: 200, to: 5000, time: 0.35, level: 0.3, filter: 'bandpass', attack: 0.2 }); hit({ type: 'sine', from: 120, to: 36, time: 0.6, level: 0.7, delay: 0.05 });
    },
    shatter() { hit({ type: 'sine', from: 130, to: 28, time: 0.7, level: 0.9 }); for (let i = 0; i < 12; i++) hit({ type: 'square', from: 2400 - i * 150, to: 900 - i * 50, time: 0.06, level: 0.07, delay: 0.03 + i * 0.035 }); hit({ from: 6000, to: 700, time: 0.5, level: 0.35, filter: 'highpass' }); },
    choke() { hit({ from: 3000, to: 200, time: 0.45, level: 0.3, filter: 'bandpass' }); hit({ type: 'sine', from: 240, to: 90, time: 0.4, level: 0.25 }); },
    charge() { hit({ type: 'sawtooth', from: 55, to: 190, time: 0.8, level: 0.16 }); hit({ type: 'sine', from: 90, to: 330, time: 0.8, level: 0.2 }); },
    last() { hit({ type: 'sine', from: 48, to: 30, time: 1.6, level: 0.9 }); hit({ from: 400, to: 3000, time: 1.2, level: 0.3, filter: 'bandpass', attack: 0.9 }); for (const [f, d] of [[220, .9], [330, 1.05]]) hit({ type: 'triangle', from: f, time: 0.9, level: 0.2, delay: d }); },
    caught() { [523, 659, 784, 1047, 1319].forEach((f, i) => hit({ type: 'triangle', from: f, time: 0.5, level: 0.2, delay: i * 0.06 })); },
    fled() { for (let i = 0; i < 9; i++) hit({ from: 2600 - i * 190, to: 1200 - i * 80, time: 0.05, level: 0.25 - i * 0.024, delay: i * 0.06, filter: 'bandpass', q: 5 }); },
    runner() {},
    broke() { hit({ from: 6000, to: 900, time: 0.5, level: 0.4, filter: 'highpass' }); hit({ type: 'square', from: 700, to: 90, time: 0.35, level: 0.2 }); hit({ type: 'sine', from: 150, to: 40, time: 0.5, level: 0.5 }); },
    link(n) { hit({ type: 'triangle', from: 294 * 2 ** (Math.min(12, (n - 1) * 2) / 12), time: 0.22, level: 0.2 }); }, // each card in a chain sounds a step higher
    air() { hit({ from: 900, to: 5000, time: 0.3, level: 0.25, filter: 'bandpass', attack: 0.08 }); hit({ type: 'triangle', from: 587, to: 880, time: 0.2, level: 0.14, delay: 0.05 }); },
    team() { for (const [f, d] of [[147, 0], [220, .1], [294, .2], [440, .3]]) { hit({ type: 'sawtooth', from: f, time: 0.5 - d, level: 0.12, delay: d }); hit({ type: 'sine', from: 90, to: 50, time: 0.12, level: 0.5, delay: d }); } },
    close() { for (const [f, d] of [[330, 0], [392, .09], [494, .18], [659, .3]]) hit({ type: 'triangle', from: f, time: 0.9, level: 0.22, delay: d }); hit({ from: 2400, to: 300, time: 1.1, level: 0.25, filter: 'bandpass', attack: 0.3 }); },
    pick() { hit({ from: 2600, to: 1800, time: 0.03, level: 0.08 }); },
  };
  // A break: everything stops at once, then the ship fades back in.
  function deadAir(seconds) {
    if (!ctx || !on) return;
    const t = ctx.currentTime;
    master.gain.cancelScheduledValues(t);
    master.gain.setValueAtTime(0, t);
    master.gain.setValueAtTime(0, t + seconds);
    master.gain.linearRampToValueAtTime(1, t + seconds + 1.2);
  }
  function toggle(value) {
    on = value;
    if (!ctx) return;
    master.gain.cancelScheduledValues(ctx.currentTime);
    master.gain.setValueAtTime(on ? 1 : 0, ctx.currentTime);
  }
  document.addEventListener('visibilitychange', () => { if (ctx) (document.hidden ? ctx.suspend() : ctx.resume()).catch(() => {}); });
  return { start, beat, deadAir, toggle, play: (name, arg) => sounds[name] && sounds[name](arg) };
})();
