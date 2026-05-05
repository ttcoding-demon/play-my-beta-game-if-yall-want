// ── Audio Engine (Web Audio API) ──
const AudioEngine = (() => {
  let ctx;
  const sounds = {};

  function init() {
    ctx = new (window.AudioContext || window.webkitAudioContext)();
  }

  function ensure() {
    if (!ctx) init();
    if (ctx.state === 'suspended') ctx.resume();
  }

  function play(name, vol = 0.3) {
    ensure();
    if (!sounds[name]) return;
    sounds[name](vol);
  }

  function synth(freq, type, duration, vol = 0.3, ramp = true) {
    ensure();
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(freq, ctx.currentTime);
    gain.gain.setValueAtTime(vol, ctx.currentTime);
    if (ramp) gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + duration);
    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.start();
    osc.stop(ctx.currentTime + duration);
  }

  function noise(duration, vol = 0.15) {
    ensure();
    const bufferSize = ctx.sampleRate * duration;
    const buffer = ctx.createBuffer(1, bufferSize, ctx.sampleRate);
    const data = buffer.getChannelData(0);
    for (let i = 0; i < bufferSize; i++) data[i] = Math.random() * 2 - 1;
    const src = ctx.createBufferSource();
    const gain = ctx.createGain();
    src.buffer = buffer;
    gain.gain.setValueAtTime(vol, ctx.currentTime);
    gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + duration);
    src.connect(gain);
    gain.connect(ctx.destination);
    src.start();
  }

  // Register sounds
  sounds.hit = (v) => {
    synth(200, 'square', 0.15, v);
    noise(0.1, v * 0.5);
  };

  sounds.steal = (v) => {
    synth(400, 'sine', 0.1, v);
    setTimeout(() => synth(600, 'sine', 0.1, v), 80);
    setTimeout(() => synth(800, 'sine', 0.15, v), 160);
  };

  sounds.powerUse = (v) => {
    synth(300, 'triangle', 0.2, v);
    synth(450, 'sine', 0.15, v * 0.5);
  };

  sounds.explosion = (v) => {
    noise(0.4, v);
    synth(80, 'sawtooth', 0.3, v);
  };

  sounds.freeze = (v) => {
    synth(1200, 'sine', 0.3, v * 0.4);
    synth(800, 'sine', 0.4, v * 0.3);
  };

  sounds.teleport = (v) => {
    for (let i = 0; i < 5; i++) {
      setTimeout(() => synth(200 + i * 200, 'sine', 0.08, v * 0.3), i * 30);
    }
  };

  sounds.death = (v) => {
    synth(400, 'sawtooth', 0.1, v);
    setTimeout(() => synth(300, 'sawtooth', 0.1, v), 100);
    setTimeout(() => synth(200, 'sawtooth', 0.2, v), 200);
    setTimeout(() => noise(0.3, v * 0.4), 250);
  };

  sounds.spawn = (v) => {
    synth(200, 'sine', 0.1, v * 0.5);
    setTimeout(() => synth(400, 'sine', 0.1, v * 0.5), 100);
    setTimeout(() => synth(600, 'sine', 0.2, v * 0.5), 200);
  };

  sounds.pull = (v) => {
    synth(500, 'triangle', 0.2, v);
    synth(300, 'triangle', 0.3, v * 0.5);
  };

  sounds.event = (v) => {
    synth(600, 'square', 0.1, v);
    setTimeout(() => synth(800, 'square', 0.1, v), 120);
    setTimeout(() => synth(1000, 'square', 0.2, v), 240);
  };

  sounds.countdown = (v) => {
    synth(440, 'sine', 0.15, v * 0.5);
  };

  return { init, play, ensure };
})();
