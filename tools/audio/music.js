// Composes the soundtrack: fast electronic rock, written out as numbers and played by instruments that are calculated here.
//
// Every theme of a level has three layers of the same length that run in step: `calm` while he looks around, `drive` when a
// fight breaks out, `peak` for the last wave. All of them are 32 bars in four parts: the riff, an answer, a break that
// builds up, and everything at once. One motif, BLOOD, comes back in each theme; NIA is the lullaby of the quiet pieces.
'use strict';
const path = require('path');
const { Dsp, Rng, hash, writeWav } = require('./dsp.js');
const RATE = 32000, sin = Math.sin, PI = Math.PI;
/** [semitones above the root, sixteenth on which it falls, sixteenths it lasts], over two bars. */
const BLOOD = [[0, 0, 3], [0, 3, 3], [3, 6, 2], [0, 8, 2], [6, 10, 2], [5, 12, 2], [3, 14, 2], [0, 16, 3], [0, 19, 3], [3, 22, 2], [7, 24, 3], [6, 27, 1], [5, 28, 2], [3, 30, 2]];
const NIA = [[0, 1], [7, 1], [10, 1.5], [8, 0.5], [7, 2], [3, 1], [5, 1], [7, 3], [2, 1], [3, 2], [0, 2]];
const hz = midi => 440 * Math.pow(2, (midi - 69) / 12);

// --- Instruments. Each returns one note.

/** A plucked string: a burst that circles in a delay as long as one wave and gets duller with every round. */
function string(d, f, seconds, bright, keep, pick = 0.22) {
	const n = d.n(seconds), y = new Float32Array(n), period = d.rate / f - 0.5, size = Math.floor(period) + 2, b = new Float32Array(size);
	let soft = 0; for (let i = 0; i < size; i++) { soft += (d.r.next() * 2 - 1 - soft) * bright; b[i] = soft; }
	const p = Math.max(Math.floor(size * pick), 1), k = Math.pow(keep, 220 / f); let last = 0;
	for (let i = 0; i < n; i++) {
		let v = i < size ? b[i] - (i >= p ? b[i - p] : 0) : 0; const at = i - period;
		if (at >= 1) { const w = Math.floor(at), u = at - w, e = y[w] * (1 - u) + y[Math.min(w + 1, i - 1)] * u; v += k * (0.5 * e + 0.5 * last); last = e; }
		y[i] = v;
	}
	return y;
}
/** Strings into an overloaded amplifier and a closed cabinet. Worked out at twice the rate, so that the overtones stay clean. */
function amp(f, ratios, hold, { mute = false, gain = 9, bend = 0, take = 0, dark = 4700 }) {
	const d = new Dsp(RATE * 2, 77 + take * 131 + Math.round(f * 10)), s = hold + 0.05; let x = new Float32Array(d.n(s));
	for (const r of ratios) x = d.add(x, string(d, f * r * (1 + take * 0.0018), s, mute ? 0.42 : 0.8, mute ? 0.972 : 0.9985, 0.2 + take * 0.05), 0, 0.8, true);
	if (bend) { const y = new Float32Array(x.length); let p = 0; for (let i = 0; i < y.length; i++) { const t = i / d.rate; p += 1 + bend * sin(t * 34) * Math.min(t * 2.4, 1) * 0.35; const w = Math.floor(p), u = p - w; y[i] = w + 1 < x.length ? x[w] * (1 - u) + x[w + 1] * u : 0; } x = y; }
	d.high(x, 130); d.gain(x, 0.7 / d.peak(x)); d.biquad(x, 'peak', 850, 0.7, 5);
	if (mute) d.decay(x, 0.26); d.drive(x, gain, 0.12);
	d.high(x, 85); d.biquad(x, 'peak', 420, 1, -4); d.biquad(x, 'peak', 2500, 0.9, 5); d.low(x, dark); d.low(x, dark * 1.15); d.biquad(x, 'peak', 110, 0.9, mute ? 5 : 2);
	const out = new Float32Array(x.length >> 1), end = hold * RATE; for (let i = 0; i < out.length; i++) out[i] = x[i * 2] * (i > end ? Math.max(1 - (i - end) / (0.05 * RATE), 0) : 1);
	return out;
}
const saw = (p, dp) => { let v = 2 * p - 1; if (p < dp) { const t = p / dp; v -= t + t - t * t - 1; } else if (p > 1 - dp) { const t = (p - 1) / dp; v -= t * t + t + t + 1; } return v; };
const square = (p, dp, w = 0.5) => saw(p, dp) - saw((p + w) % 1, dp);
/** A small synthesiser: `count` detuned waves through a filter that opens and closes. */
function synth(d, f, hold, { wave = 'saw', count = 1, spread = 0.006, cut = [4000, 900], cutTime = 0.12, q = 0.9, attack = 0.004, release = 0.06, drive = 0, sub = 0, vibrato = 0, decay = 0, glide = 0 }) {
	const s = hold + release, x = d.make(s), ph = Array.from({ length: count }, () => d.r.next()); let ps = 0;
	for (let i = 0; i < x.length; i++) {
		const t = i / RATE, g = f * (1 + vibrato * sin(t * 36) * Math.min(t * 3, 1)) * (glide ? Math.pow(2, -glide / 12 * Math.exp(-t * 55)) : 1); let v = 0;
		for (let k = 0; k < count; k++) { const dp = g * (1 + (k - (count - 1) / 2) * spread) / RATE; ph[k] = (ph[k] + dp) % 1; v += wave === 'saw' ? saw(ph[k], dp) : square(ph[k], dp, wave === 'pulse' ? 0.28 : 0.5) * 0.7; }
		ps += g / 2 / RATE; x[i] = v / Math.sqrt(count);
	}
	const y = d.svf(x, t => { const u = t * s; return cut[1] + (cut[0] - cut[1]) * Math.exp(-u / cutTime); }, q, 'low'); ps = 0;
	for (let i = 0; i < y.length; i++) { const t = i / RATE; ps += f * (sub === 1 ? 1 : 0.5) / RATE; if (sub) y[i] = y[i] * 0.75 + 0.8 * sin(2 * PI * ps); if (drive) y[i] = Math.tanh(y[i] * drive) / Math.tanh(drive); y[i] *= Math.min(t / attack, 1) * (decay ? Math.exp(-t / decay) : 1) * (t > hold ? Math.max(1 - (t - hold) / release, 0) ** 1.5 : 1); }
	return y;
}
const VOICES = {
	chug: (d, f, h, k) => amp(f, [1, 1.4983], Math.min(h, 0.13), { mute: true, gain: 11, take: k, dark: 4300 }), power: (d, f, h, k) => amp(f, [1, 1.4983, 2], h, { gain: 8, take: k }), lead: (d, f, h, k) => amp(f, [1], h, { gain: 16, bend: 0.014, take: k, dark: 5600 }),
	bass: (d, f, h) => synth(d, f, h, { count: 2, spread: 0.007, cut: [2600, 420], cutTime: 0.09, q: 1.3, sub: 1, drive: 2.2, release: 0.03 }), reese: (d, f, h) => synth(d, f, h, { count: 4, spread: 0.013, cut: [1500, 700], cutTime: 0.3, sub: 1, drive: 2.6, release: 0.05 }),
	pick: (d, f, h) => { const x = string(d, f, h + 0.05, 0.75, 0.9965, 0.12); for (let i = 0; i < x.length; i++) x[i] = x[i] * 0.7 + 0.75 * sin(2 * PI * f * i / RATE) * Math.exp(-i * 2.2 / RATE) * Math.min(i / 80, 1); d.drive(x, 2.6); d.low(x, 3200); const e = h * RATE; for (let i = Math.floor(e); i < x.length; i++) x[i] *= Math.max(1 - (i - e) / (0.05 * RATE), 0); return x; },
	acid: (d, f, h) => synth(d, f, h, { count: 1, cut: [3400, 260], cutTime: 0.07, q: 6, sub: 0, drive: 3, release: 0.02 }), pluck: (d, f, h) => synth(d, f, Math.min(h, 0.2), { count: 2, spread: 0.008, cut: [5200, 500], cutTime: 0.05, q: 1.6, decay: 0.12, release: 0.12 }),
	glass: (d, f, h) => { const x = d.make(h + 0.5); for (let i = 0; i < x.length; i++) { const t = i / RATE, p = 2 * PI * f * t; x[i] = (sin(p + 1.6 * Math.exp(-t * 9) * sin(p * 3.5)) + 0.3 * sin(p * 2)) * Math.exp(-t * 4.5) * Math.min(t / 0.002, 1); } return x; },
	pad: (d, f, h) => synth(d, f, h, { count: 5, spread: 0.006, cut: [900, 1500], cutTime: 0.8, attack: 0.25, release: 0.5 }), brass: (d, f, h) => synth(d, f, h, { count: 3, spread: 0.006, cut: [700, 3000], cutTime: 0.045, attack: 0.012, release: 0.08, drive: 1.4 }),
	stab: (d, f, h) => synth(d, f, h, { count: 5, spread: 0.009, cut: [6500, 1500], cutTime: 0.1, attack: 0.002, release: 0.09, drive: 1.3 }), hook: (d, f, h) => synth(d, f, h, { wave: 'square', count: 2, spread: 0.007, cut: [4200, 2400], cutTime: 0.2, attack: 0.006, release: 0.05, vibrato: 0.006, glide: 2, drive: 1.5 }),
	organ: (d, f, h) => { const x = d.make(h + 0.06); for (let i = 0; i < x.length; i++) { const t = i / RATE; let v = 0; for (const [m, a] of [[1, 1], [2, 0.7], [3, 0.5], [4, 0.35], [6, 0.2], [8, 0.16]]) v += a * sin(2 * PI * f * m * t * (1 + 0.0009 * sin(t * 42))); x[i] = Math.tanh(v * 0.7) * Math.min(t / 0.006, 1) * (t > h ? Math.max(1 - (t - h) / 0.06, 0) : 1); } return x; },
	nylon: (d, f, h) => { const x = string(d, f, h + 0.5, 0.36, 0.9978, 0.42), e = h * RATE; for (let i = Math.floor(e); i < x.length; i++) x[i] *= Math.max(1 - (i - e) / (0.5 * RATE), 0); return d.gain(x, 0.9 / d.peak(x)); }, strings: (d, f, h) => synth(d, f, h, { count: 5, spread: 0.0045, cut: [500, 1900], cutTime: 0.5, attack: 0.3, release: 0.6, vibrato: 0.003 }),
	whistle: (d, f, h) => { const x = d.make(h + 0.15); let p = 0, b = 0; for (let i = 0; i < x.length; i++) { const t = i / RATE; p += 2 * PI * f * (1 - 0.05 * Math.exp(-t * 26) + 0.008 * sin(t * 34) * Math.min(Math.max(t - 0.18, 0) * 4, 1)) / RATE; b += (d.r.next() * 2 - 1 - b) * 0.4; x[i] = (sin(p) + 0.08 * sin(2 * p) + b * 0.05) * Math.min(t / 0.05, 1) * (t > h ? Math.max(1 - (t - h) / 0.15, 0) : 1) * 0.7; } return x; },
	choir: (d, f, h) => { const x = synth(d, f, h, { count: 5, spread: 0.007, cut: [2600, 2600], attack: 0.16, release: 0.4, vibrato: 0.004 }), a = d.band(Float32Array.from(x), 640, 4), b = d.band(Float32Array.from(x), 1080, 6), c = d.band(x, 2500, 7); return d.mix([a, 2.2], [b, 1.6], [c, 0.8]); },
};
const DRUMS = {
	kick: d => { const x = d.sweep(0.34, 210, 49, 0.022); d.decay(x, 0.32, 0.0008); d.drive(x, 2.8); return d.mix([x, 1], [d.decay(d.band(d.noise(0.02), 3600, 0.7), 0.012), 1.5]); },
	kick_deep: d => { const x = d.sweep(0.6, 170, 41, 0.03); d.decay(x, 0.62, 0.001); d.drive(x, 2.4); return d.mix([x, 1], [d.decay(d.band(d.noise(0.02), 2600, 0.7), 0.012), 1]); },
	snare: d => d.mix([d.decay(d.drive(d.sweep(0.2, 330, 186, 0.018), 2), 0.17), 0.85], [d.decay(d.biquad(d.high(d.noise(0.3), 1100), 'peak', 4200, 0.8, 5), 0.24), 0.62], [d.decay(d.band(d.noise(0.1), 1900, 0.6), 0.05), 1.2]),
	snare_big: d => d.wet(d.mix([DRUMS.snare(d), 1], [d.decay(d.drive(d.sweep(0.3, 240, 150, 0.03), 2), 0.26), 0.6]), 1.1, 0.5, { dark: 5200 }),
	clap: d => { const x = d.make(0.26); for (const at of [0, 0.011, 0.021, 0.03]) d.add(x, d.decay(d.band(d.noise(0.2), 1500, 0.8), at === 0.03 ? 0.2 : 0.02), at, 2, true); return x; },
	hat: d => d.decay(d.high(d.mix([d.noise(0.06), 1], [d.modal(0.06, [[6200, 1, 0.05], [8100, 1, 0.05], [10400, 1, 0.05], [12300, 1, 0.04]]), 0.3]), 7200), 0.045), open: d => d.decay(d.high(d.noise(0.34), 6600), 0.28),
	ride: d => d.mix([d.modal(0.5, [[3300, 0.7, 0.4], [4720, 0.8, 0.36], [6150, 0.8, 0.3], [7900, 0.7, 0.26], [9900, 0.6, 0.22]]), 0.3], [d.decay(d.high(d.noise(0.3), 7000), 0.2), 0.4]), crash: d => d.mix([d.decay(d.high(d.noise(1.9), 3800), 1.6), 0.8], [d.modal(1.4, Array.from({ length: 9 }, () => [d.r.in(2600, 9800), 0.5, d.r.in(0.5, 1.2)])), 0.16]),
	shaker: d => d.shape(d.high(d.noise(0.09), 6000), t => sin(PI * t) ** 2), tom: d => d.mix([d.decay(d.drive(d.sweep(0.36, 190, 92, 0.05), 2), 0.36), 1], [d.decay(d.band(d.noise(0.04), 1700, 0.6), 0.03), 0.8]), tom_high: d => d.mix([d.decay(d.drive(d.sweep(0.3, 290, 158, 0.04), 2), 0.28), 1], [d.decay(d.band(d.noise(0.04), 2100, 0.6), 0.03), 0.8]),
	anvil: d => d.modal(0.5, [[880, 1, 0.3], [1430, 0.9, 0.34], [2310, 0.8, 0.26], [3720, 0.6, 0.2], [5200, 0.4, 0.12]], 0.02), rim: d => d.mix([d.modal(0.06, [[1750, 1, 0.03], [2600, 0.6, 0.02]]), 0.7], [d.decay(d.band(d.noise(0.02), 3000, 1), 0.01), 1]), conga: d => d.decay(d.sweep(0.2, 330, 232, 0.02), 0.18), conga_low: d => d.decay(d.sweep(0.26, 228, 160, 0.03), 0.24),
	riser: d => d.shape(d.svf(d.noise(3), t => 400 * Math.pow(18, t), 2.4), t => t ** 2.2), boom: d => d.decay(d.drive(d.sweep(1.6, 82, 27, 0.2), 2), 1.5),
};

// --- The desk

/** One layer of a theme. Everything placed on it goes round: what rings past the end is heard at the start. */
class Desk {
	constructor(bpm, bars, seed, swing = 0) {
		this.step = 60 / bpm / 4; this.steps = bars * 16; this.n = Math.round(this.steps * this.step * RATE); this.swing = swing;
		this.d = new Dsp(RATE, seed); this.bus = {}; this.kicks = []; this.store = new Map();
	}
	get(name) { return this.bus[name] || (this.bus[name] = [new Float32Array(this.n), new Float32Array(this.n)]); }
	place(name, x, at, g, pan = 0) {
		const [l, r] = this.get(name), gl = g * Math.cos((pan + 1) * PI / 4) * 1.414, gr = g * sin((pan + 1) * PI / 4) * 1.414;
		let i = Math.round((at + (Math.floor(at) % 2 ? this.swing : 0)) * this.step * RATE) % this.n; if (i < 0) i += this.n;
		for (let k = 0; k < x.length; k++) { l[i] += x[k] * gl; r[i] += x[k] * gr; if (++i === this.n) i = 0; }
	}
	note(bus, voice, midi, at, steps, g, pan = 0, take = 0) {
		const hold = steps * this.step * 0.94, key = `${voice} ${midi} ${steps} ${take}`; let x = this.store.get(key);
		if (!x) { x = VOICES[voice](this.d, hz(midi), hold, take); this.store.set(key, x); }
		this.place(bus, x, at, g, pan);
	}
	/** Two takes, one in each ear. */
	wide(bus, voice, midi, at, steps, g) { this.note(bus, voice, midi, at, steps, g, -0.8, 0); this.note(bus, voice, midi, at + 0.03, steps, g, 0.8, 1); }
	hit(drum, at, g, pan = 0) {
		const key = `${drum} ${this.d.r.next() < 0.5 ? 0 : 1}`; let x = this.store.get(key); if (!x) { x = DRUMS[drum](this.d); this.store.set(key, x); }
		this.place(drum.startsWith('kick') || drum === 'boom' ? 'kick' : 'drums', x, at + this.d.r.in(0, 0.03), g * this.d.r.in(0.9, 1.05), pan);
		if (drum.startsWith('kick')) this.kicks.push(at);
	}
	/** Makes room for the kick: the bus dips with each of them and comes back within an eighth. */
	duck(name, depth, kicks = this.kicks) {
		if (!this.bus[name]) return; const e = new Float32Array(this.n).fill(1), len = Math.round(this.step * 2.4 * RATE);
		for (const at of kicks) { let i = Math.round(at * this.step * RATE) % this.n; for (let k = 0; k < len; k++) { e[i] = Math.min(e[i], 1 - depth * (1 - k / len) ** 1.6 * Math.min(k / 60, 1)); if (++i === this.n) i = 0; } }
		for (const x of this.bus[name]) for (let i = 0; i < this.n; i++) x[i] *= e[i];
	}
	/** Runs a filter round the loop once before it counts, so that there is no jump at the seam. */
	round(x, f) { const pre = Math.min(RATE, this.n), y = new Float32Array(this.n + pre); y.set(x.subarray(this.n - pre)); y.set(x, pre); f(y); x.set(y.subarray(pre)); }
	filter(name, type, f, q, db) { if (this.bus[name]) for (const x of this.bus[name]) this.round(x, y => this.d.biquad(y, type, f, q, db)); }
	echo(name, steps, g, times = 4) {
		if (!this.bus[name]) return; const [l, r] = this.bus[name], a = Float32Array.from(l), b = Float32Array.from(r), lag = Math.round(steps * this.step * RATE);
		for (let t = 1; t <= times; t++) { const k = g ** t, from = t % 2 ? [b, a] : [a, b]; for (let i = 0; i < this.n; i++) { const j = (i - lag * t % this.n + this.n) % this.n; l[i] += from[0][j] * k; r[i] += from[1][j] * k; } }
	}
	/** Sends `rows` of [bus, amount] through a room. */
	space(seconds, dark, rows) {
		const send = new Float32Array(this.n); for (const [name, g] of rows) if (this.bus[name]) for (let i = 0; i < this.n; i++) send[i] += (this.bus[name][0][i] + this.bus[name][1][i]) * 0.5 * g;
		this.round(send, y => this.d.high(y, 260)); const out = this.get('space');
		for (let k = 0; k < 2; k++) { const w = this.d.convolve(send, this.d.room(seconds, { dark, pre: 0.02, early: [0.019, 0.031, 0.043] })); for (let i = 0; i < w.length; i++) out[k][i % this.n] += w[i]; }
	}
	/** Adds everything up at `db` average, with a soft ceiling. */
	mix(levels, db, ceiling = 0.82) {
		const out = [0, 1].map(k => { const x = new Float32Array(this.n); for (const name in this.bus) { const g = levels[name] ?? 1, b = this.bus[name][k]; for (let i = 0; i < this.n; i++) x[i] += b[i] * g; } this.round(x, y => { this.d.high(y, 32); this.d.biquad(y, 'highshelf', 6500, 0.7, 2.5); this.d.biquad(y, 'peak', 300, 0.8, -2.5); }); return x; });
		const target = Math.pow(10, db / 20);
		for (let round = 0; round < 4; round++) {
			let e = 0; for (const x of out) for (let i = 0; i < this.n; i++) e += x[i] * x[i]; const g = target / Math.sqrt(e / 2 / this.n);
			for (const x of out) for (let i = 0; i < this.n; i++) { const v = x[i] * g, a = Math.abs(v), k = ceiling * 0.62; x[i] = a > k ? Math.sign(v) * (k + (ceiling - k) * Math.tanh((a - k) / (ceiling - k))) : v; }
		}
		return out;
	}
}

// --- Themes. Patterns are written as sixteen signs for a bar: X loud, x soft, . nothing.
// roots: the bass note of eight bars, in semitones from `root`. riff: what the guitars play, [step in two bars, semitones,
// length]. hook: the tune of this place, over four bars. arp: what glitters behind it.
const THEMES = {
	// Neon rain. The riff everything else grows from.
	street: { bpm: 148, root: 38, roots: [0, 0, 3, 5, 0, 0, -4, -2], kick: 'X..x..X.X..x..X.', snare: '....X.......X..x', hats: 'x.x.x.x.x.x.x.xx', bass: 'bass', line: [[0, 0, 2], [3, 0, 2], [6, 0, 1], [8, 0, 2], [10, 6, 1], [12, 5, 2], [14, 3, 2]],
		riff: [[0, 0, 2], [3, 0, 2], [6, 3, 2], [8, 0, 1], [10, 6, 2], [12, 5, 2], [14, 3, 1]], hook: [[0, 12, 6], [6, 15, 2], [8, 17, 4], [12, 18, 2], [14, 17, 2], [16, 15, 6], [22, 12, 2], [24, 10, 8], [32, 12, 6], [38, 15, 2], [40, 19, 6], [46, 17, 2], [48, 18, 4], [52, 17, 4], [56, 15, 8]], voice: 'hook', arp: ['pluck', [0, 7, 12, 15, 12, 7, 3, 7]], perc: ['conga', 'rim'], stab: 'stab' },
	// Wheels on rails: a train beat that never lets go.
	rails: { bpm: 156, root: 40, roots: [0, 0, -2, -4, 0, 0, 3, 2], kick: 'X.x.X.x.X.x.X.x.', snare: '..x.X.x...x.X.xx', hats: 'xxxxxxxxxxxxxxxx', bass: 'pick', line: [[0, 0, 2], [2, 0, 2], [4, 7, 2], [6, 0, 2], [8, 0, 2], [10, 3, 2], [12, 5, 2], [14, 7, 2]],
		riff: [[0, 0, 1], [1, 0, 1], [2, 0, 2], [4, 3, 2], [6, 0, 1], [7, 0, 1], [8, 5, 2], [10, 3, 2], [12, 0, 4]], hook: [[0, 7, 4], [4, 12, 4], [8, 15, 6], [14, 14, 2], [16, 12, 8], [24, 10, 4], [28, 7, 4], [32, 8, 4], [36, 12, 4], [40, 17, 6], [46, 15, 2], [48, 14, 8], [56, 12, 8]], voice: 'lead', arp: ['nylon', [0, 7, 12, 7, 15, 12, 7, 12]], perc: ['anvil', 'shaker'], stab: 'brass' },
	// Something large breathing in the dark.
	warehouse: { bpm: 142, root: 36, roots: [0, 0, 1, 0, 0, 0, -4, -5], kick: 'X.....X...X.....', snare: '........X.......', hats: '..x...x...x...x.', bass: 'reese', line: [[0, 0, 6], [6, 0, 2], [10, 1, 4], [14, 0, 2]], half: true,
		riff: [[0, 0, 4], [6, 0, 2], [8, 1, 4], [14, 0, 2], [16, 0, 4], [22, 6, 2], [24, 5, 4], [28, 1, 4]], hook: [[0, 12, 8], [8, 13, 8], [16, 12, 4], [20, 7, 12], [32, 12, 8], [40, 18, 8], [48, 17, 4], [52, 13, 12]], voice: 'choir', arp: ['glass', [0, 12, 13, 12, 7, 12, 1, 12]], perc: ['anvil', 'conga_low'], stab: 'brass' },
	// The crowd stamps along.
	club: { bpm: 140, root: 41, roots: [0, 0, 0, 3, 0, 0, -2, -5], kick: 'X...X...X...X...', snare: '....X.......X...', hats: '..X...X...X...X.', bass: 'acid', line: [[0, 0, 1], [2, 0, 1], [3, 12, 1], [5, 0, 1], [6, 3, 1], [8, 0, 1], [10, 0, 1], [11, 10, 1], [13, 0, 1], [14, 6, 1]],
		riff: [[0, 0, 2], [3, 0, 1], [4, 3, 2], [8, 5, 2], [11, 6, 1], [12, 5, 3]], hook: [[0, 12, 2], [3, 12, 1], [4, 15, 2], [8, 17, 2], [11, 18, 1], [12, 17, 3], [16, 12, 2], [19, 12, 1], [20, 10, 2], [24, 12, 6], [32, 12, 2], [35, 12, 1], [36, 15, 2], [40, 19, 4], [44, 18, 4], [48, 17, 2], [51, 15, 1], [52, 12, 2], [56, 10, 2], [58, 12, 6]], voice: 'hook', arp: ['stab', [0, 0, 12, 0, 0, 10, 0, 6]], perc: ['clap', 'tom'], stab: 'stab' },
	// Pistons.
	industry: { bpm: 150, root: 38, roots: [0, 0, 0, -2, 0, 0, 3, -5], kick: 'X.X.X.X.X.X.X.X.', snare: '....X..x....X..x', hats: 'x.xxx.xxx.xxx.xx', bass: 'reese', line: [[0, 0, 1], [1, 0, 1], [2, 0, 1], [4, 0, 1], [5, 0, 1], [6, 1, 2], [8, 0, 1], [9, 0, 1], [10, 0, 1], [12, 0, 1], [13, 0, 1], [14, -2, 2]],
		riff: [[0, 0, 1], [1, 0, 1], [2, 0, 1], [4, 1, 2], [6, 0, 1], [8, 0, 1], [9, 0, 1], [10, 0, 1], [12, 6, 2], [14, 5, 2]], hook: [[0, 12, 3], [4, 13, 3], [8, 12, 2], [10, 8, 2], [12, 12, 4], [16, 12, 3], [20, 15, 3], [24, 13, 8], [32, 12, 3], [36, 13, 3], [40, 18, 4], [44, 17, 4], [48, 13, 4], [52, 12, 12]], voice: 'brass', arp: ['acid', [0, 0, 13, 0, 0, 12, 0, 8]], perc: ['anvil', 'tom'], stab: 'brass' },
	// Quick feet on polished floors.
	hideout: { bpm: 160, root: 43, roots: [0, 0, -4, -4, -7, -7, -5, -5], kick: 'X.....x...X.....', snare: '....X..x.x..X..x', hats: 'x.x.x.x.x.x.x.x.', bass: 'pick', line: [[0, 0, 3], [3, 7, 1], [4, 0, 2], [7, 3, 1], [8, 0, 3], [11, 10, 1], [12, 7, 2], [14, 3, 2]],
		riff: [[0, 0, 2], [3, 3, 1], [4, 7, 2], [6, 6, 2], [8, 3, 4], [14, 2, 2]], hook: [[0, 12, 2], [2, 15, 2], [4, 19, 2], [6, 18, 2], [8, 15, 6], [14, 14, 2], [16, 12, 8], [32, 12, 2], [34, 15, 2], [36, 19, 2], [38, 20, 2], [40, 19, 6], [46, 15, 2], [48, 14, 8], [56, 11, 8]], voice: 'glass', arp: ['glass', [0, 7, 3, 12, 7, 15, 12, 7]], perc: ['rim', 'shaker'], stab: 'organ' },
	// High up, exposed and in a hurry.
	rooftops: { bpm: 172, root: 45, roots: [0, 0, -4, -2, 0, 0, 3, -5], kick: 'X.........X.....', snare: '....X.......X...', hats: 'x.x.x.xxx.x.x.x.', bass: 'reese', line: [[0, 0, 4], [6, 0, 2], [10, 0, 2], [12, 3, 4]], breaks: true,
		riff: [[0, 0, 1], [1, 3, 1], [2, 7, 2], [4, 0, 1], [5, 3, 1], [6, 8, 2], [8, 7, 4], [14, 5, 2]], hook: [[0, 12, 8], [8, 19, 8], [16, 20, 6], [22, 19, 2], [24, 15, 8], [32, 17, 8], [40, 15, 4], [44, 14, 4], [48, 12, 16]], voice: 'lead', arp: ['pluck', [0, 12, 7, 12, 3, 12, 8, 12]], perc: ['conga', 'rim'], stab: 'stab' },
	// A heavy swell with chains in it.
	docks: { bpm: 140, root: 35, roots: [0, 0, 0, 3, -2, -2, 0, -5], kick: 'X..x..x.X..x....', snare: '....X.......X...', hats: 'x..xx..xx..xx..x', bass: 'bass', line: [[0, 0, 3], [4, 0, 3], [8, 0, 3], [11, 3, 1], [12, 5, 4]], swing: 0.3,
		riff: [[0, 0, 4], [6, 0, 2], [8, 3, 4], [12, 2, 4]], hook: [[0, 12, 4], [6, 12, 2], [8, 15, 4], [12, 14, 4], [16, 12, 6], [22, 7, 2], [24, 12, 8], [32, 12, 4], [38, 12, 2], [40, 17, 4], [44, 15, 4], [48, 14, 6], [54, 10, 2], [56, 12, 8]], voice: 'brass', arp: ['organ', [0, 0, 7, 0, 12, 0, 7, 3]], perc: ['anvil', 'tom'], stab: 'brass' },
	// A smile with a knife behind it.
	casino: { bpm: 152, root: 36, roots: [0, 5, 0, 7, 8, 5, 2, 7], kick: 'X...X...X...X.x.', snare: '....X.......X...', hats: 'x..xx..xx..xx..x', bass: 'pick', line: [[0, 0, 3], [4, 4, 3], [8, 7, 3], [12, 9, 3]], swing: 0.34,
		riff: [[2, 0, 1], [3, 3, 1], [4, 4, 2], [8, 7, 2], [11, 9, 1], [12, 7, 3]], hook: [[2, 12, 1], [3, 15, 1], [4, 16, 3], [8, 19, 2], [11, 21, 1], [12, 19, 4], [18, 18, 1], [19, 17, 1], [20, 15, 3], [24, 12, 6], [34, 12, 1], [35, 15, 1], [36, 16, 3], [40, 22, 3], [44, 21, 3], [48, 19, 4], [52, 16, 4], [56, 12, 8]], voice: 'brass', arp: ['organ', [0, 4, 7, 9, 10, 9, 7, 4]], perc: ['clap', 'shaker'], stab: 'brass' },
	// Boots in step.
	fortress: { bpm: 144, root: 34, roots: [0, 0, 0, 0, 3, 3, -1, -1], kick: 'X.x.X...X.x.X...', snare: 'x..xX.xxx..xX.xx', hats: '..x...x...x...x.', bass: 'reese', line: [[0, 0, 2], [2, 0, 1], [3, 0, 1], [6, 0, 2], [8, 0, 2], [10, 0, 1], [11, 0, 1], [14, 1, 2]],
		riff: [[0, 0, 1], [1, 0, 1], [2, 0, 1], [3, 0, 1], [6, 1, 2], [8, 0, 1], [9, 0, 1], [10, 0, 1], [11, 0, 1], [14, 3, 2]], hook: [[0, 12, 6], [6, 13, 2], [8, 12, 8], [16, 15, 6], [22, 13, 2], [24, 12, 8], [32, 12, 6], [38, 13, 2], [40, 18, 8], [48, 17, 4], [52, 15, 4], [56, 13, 8]], voice: 'choir', arp: ['acid', [0, 0, 1, 0, 0, 0, 3, 0]], perc: ['tom', 'tom_high'], stab: 'brass' },
	// An old friendship, much too fast.
	betrayal: { bpm: 154, root: 38, roots: [0, -2, -4, -5, 0, -2, -7, -5], kick: 'X..X..X...X..X..', snare: '....X.......X...', hats: 'x.x.x.x.x.x.x.x.', bass: 'bass', line: [[0, 0, 3], [3, 0, 3], [6, 0, 2], [10, 0, 3], [13, 7, 3]],
		riff: [[0, 0, 3], [3, 0, 3], [6, 7, 2], [8, 5, 2], [10, 3, 3], [13, 2, 3]], hook: [[0, 12, 4], [4, 19, 4], [8, 24, 4], [12, 22, 4], [16, 19, 8], [24, 15, 8], [32, 14, 4], [36, 15, 4], [40, 19, 8], [48, 14, 8], [56, 12, 8]], voice: 'lead', arp: ['nylon', [0, 7, 12, 15, 19, 15, 12, 7]], perc: ['conga_low', 'shaker'], stab: 'strings' },
	// Everything he has.
	finale: { bpm: 162, root: 38, roots: [0, -4, 3, -2, 0, -4, -7, -5], kick: 'X.x...X.X.x...X.', snare: '....X.......X..x', hats: 'x.x.x.x.x.x.x.xx', bass: 'bass', line: [[0, 0, 2], [2, 0, 1], [4, 0, 2], [6, 0, 2], [8, 0, 2], [10, 0, 1], [12, 7, 2], [14, 5, 2]],
		riff: [[0, 0, 1], [2, 0, 1], [3, 0, 1], [4, 7, 2], [6, 5, 2], [8, 3, 2], [10, 5, 1], [12, 3, 2], [14, 2, 2]], hook: [[0, 12, 6], [6, 19, 6], [12, 22, 4], [16, 20, 2], [18, 19, 10], [28, 17, 4], [32, 15, 6], [38, 17, 6], [44, 19, 4], [48, 14, 16]], voice: 'lead', arp: ['pluck', [0, 7, 12, 19, 15, 12, 7, 3]], perc: ['tom', 'clap'], stab: 'choir' },
	// On foot behind a van.
	chase: { bpm: 176, root: 38, roots: [0, 0, 3, -2, 0, 0, -4, -5], kick: 'X.x...X.X.....x.', snare: '....X.......X...', hats: 'xxxxxxxxxxxxxxxx', bass: 'bass', full: true, line: [[0, 0, 1], [2, 0, 1], [4, 0, 1], [6, 0, 1], [8, 0, 1], [10, 0, 1], [12, 0, 1], [14, 3, 1]],
		riff: [[0, 0, 1], [1, 0, 1], [2, 3, 2], [4, 0, 1], [5, 0, 1], [6, 5, 2], [8, 6, 2], [10, 5, 2], [12, 3, 4]], hook: [[0, 12, 2], [4, 12, 2], [6, 15, 2], [8, 17, 4], [12, 18, 4], [16, 17, 8], [24, 15, 8], [32, 12, 2], [36, 12, 2], [38, 15, 2], [40, 19, 8], [48, 18, 4], [52, 17, 4], [56, 15, 8]], voice: 'hook', arp: ['pluck', [0, 12, 0, 15, 0, 17, 0, 12]], perc: ['conga', 'tom'], stab: 'stab' },
	// Every ordinary boss: a riff that leans on the wrong note.
	boss: { bpm: 158, root: 38, roots: [0, 0, 1, 1, 0, 0, -1, -1], kick: 'X.xX..X.X.xX..X.', snare: '....X.......X..x', hats: 'x.x.x.x.x.x.x.x.', bass: 'reese', band: true, line: [[0, 0, 2], [3, 0, 1], [4, 0, 2], [6, 1, 2], [8, 0, 2], [11, 0, 1], [12, 6, 2], [14, 5, 2]],
		riff: [[0, 0, 1], [1, 0, 1], [3, 1, 2], [6, 0, 1], [7, 0, 1], [8, 6, 3], [12, 5, 2], [14, 1, 2]], hook: [[0, 12, 6], [6, 13, 6], [12, 12, 4], [16, 18, 8], [24, 17, 8], [32, 12, 6], [38, 13, 6], [44, 15, 4], [48, 13, 16]], voice: 'brass', arp: ['acid', [0, 0, 13, 0, 0, 12, 0, 18]], perc: ['tom', 'anvil'], stab: 'choir' },
	// Don Alessandro.
	final_boss: { bpm: 168, root: 38, roots: [0, 0, 1, 1, -4, -4, -5, -1], kick: 'X.xXX.x.X.xXX.x.', snare: '....X.......X.xx', hats: 'xxxxxxxxxxxxxxxx', bass: 'reese', band: true, line: [[0, 0, 1], [1, 0, 1], [2, 0, 1], [4, 0, 1], [6, 0, 1], [7, 0, 1], [8, 0, 1], [10, 3, 2], [12, 6, 2], [14, 5, 2]],
		riff: [[0, 0, 1], [1, 0, 1], [2, 0, 1], [3, 3, 1], [4, 6, 3], [8, 5, 2], [10, 3, 2], [12, 1, 4]], hook: [[0, 12, 4], [4, 15, 4], [8, 18, 8], [16, 17, 4], [20, 15, 4], [24, 13, 8], [32, 12, 4], [36, 15, 4], [40, 19, 8], [48, 18, 16]], voice: 'choir', arp: ['organ', [0, 3, 6, 9, 12, 9, 6, 3]], perc: ['tom', 'tom_high'], stab: 'choir' },
};

const loud = c => c === 'X' ? 1 : c === 'x' ? 0.55 : 0;
const fit = (midi, low) => { while (midi < low) midi += 12; while (midi >= low + 12) midi -= 12; return midi; };

/** Which eight bars this is: 0 the riff, 1 the answer, 2 the break, 3 everything. */
const partOf = bar => Math.floor(bar / 8) % 4;
function drums(k, t, bar, { light = false, strong = 1 } = {}) {
	const p = partOf(bar), at = bar * 16, fill = bar % 8 === 7, broken = p === 2 && bar % 8 < 4;
	for (let s = 0; s < 16; s++) {
		const cutOff = fill && s >= 8;
		if (light) { if (t.kick[s] === 'X' && (p !== 2 || s === 0)) k.hit('kick', at + s, 0.8 * strong); if (t.hats[s] !== '.' && s % 2 === 0) k.hit('shaker', at + s, s % 4 === 2 ? 0.42 : 0.24, 0.35); continue; }
		if (loud(t.kick[s]) && !(broken && s > 0) && !cutOff) k.hit('kick', at + s, loud(t.kick[s]) * strong);
		if (loud(t.snare[s]) && !broken && !cutOff) { const x = loud(t.snare[s]); k.hit('snare', at + s, (x === 1 ? 0.86 : 0.3) * strong, 0.04); if (x === 1 && p === 3) k.hit('clap', at + s, 0.36, -0.1); }
		if (t.hats[s] !== '.' && !cutOff) k.hit(p === 3 && s % 4 === 0 ? 'ride' : 'hat', at + s, 0.26 * (0.6 + 0.4 * loud(t.hats[s])) * (s % 4 === 0 ? 1.2 : 1), 0.3);
	}
	if (!light && !broken) k.hit('open', at + 14, 0.2, 0.3);
	if (light) { [3, 6, 11, 14].forEach(s => k.hit(t.perc[0], at + s, 0.32, -0.45)); k.hit(t.perc[1], at + 4, 0.34, 0.4); k.hit(t.perc[1], at + 12, 0.38, 0.4); return; }
	if (bar % 8 === 0) { k.hit('crash', at, 0.5, -0.3); if (p !== 2) k.hit('boom', at, 0.42); } else if (bar % 4 === 0) k.hit('crash', at, 0.28, 0.4);
	if (fill) ['snare', 'snare', 'tom_high', 'tom_high', 'tom', 'snare', 'tom', 'tom'].forEach((x, i) => k.hit(x, at + 8 + i, 0.55 + i * 0.05, 0.4 - i * 0.11));
	if (p === 2 && bar % 8 >= 4) for (let s = 0; s < 16; s += bar % 8 < 6 ? 4 : bar % 8 < 7 ? 2 : 1) if (!fill) k.hit('snare', at + s, 0.24 + (bar % 8 - 4) * 0.1);
	if (bar % 32 === 21) k.place('fx', DRUMS.riser(k.d), at + 16 * 3 - 3 / k.step, 0.3);
}
function bassline(k, t, bar, g = 1) {
	const p = partOf(bar), at = bar * 16, root = fit(t.root + t.roots[bar % 8], 33);
	if (p === 2 && bar % 8 < 4) { k.note('bass', t.bass, root, at, 14, 0.62 * g); return; }
	for (const [s, up, len] of t.line) k.note('bass', t.bass, root + (up >= 12 ? 12 : up), at + s, len, 0.6 * g);
	if (p === 1 && bar % 4 === 3) k.note('bass', t.bass, root + 12, at + 15, 1, 0.5 * g);
}
function guitars(k, t, bar, g = 1) {
	const p = partOf(bar), at = bar * 16, root = fit(t.root + t.roots[bar % 8], 35), long = t.riff.some(n => n[0] >= 16);
	if (p === 2 && bar % 8 < 4) { if (bar % 2 === 0) k.wide('guitar', 'power', root, at, 28, 0.2 * g); return; }
	for (const [s, up, len] of t.riff) { if (long && Math.floor(s / 16) !== bar % 2) continue; const hold = len >= 2 && (up !== 0 || len >= 3); k.wide('guitar', hold ? 'power' : 'chug', root + up, at + s % 16, len, (hold ? 0.23 : 0.3) * g); }
	if (p === 3) for (let s = 0; s < 16; s++) if (!t.riff.some(n => s >= n[0] % 16 && s < n[0] % 16 + n[2])) k.wide('guitar', 'chug', root, at + s, 1, 0.2 * g);
}
const tune = (k, bus, voice, notes, root, bar, g, pan = 0) => { for (const [s, up, len] of notes) k.note(bus, voice, root + up, bar * 16 + s, len, g, pan); };
/** BLOOD as [step, semitones, length], like every other tune. */
const blood = up => BLOOD.map(([n, s, l]) => [s, n + up, l]);
const LEVELS = { hook: 0.27, lead: 0.36, brass: 0.32, choir: 0.44, glass: 0.5, strings: 0.3 };
function arpeggio(k, t, bar, g) { const at = bar * 16, root = fit(t.root + t.roots[bar % 8], 57), [voice, notes] = t.arp, v = { pluck: 0.46, glass: 0.36, nylon: 0.5, stab: 0.2, acid: 0.18, organ: 0.17 }[voice]; for (let i = 0; i < 16; i += voice === 'nylon' || voice === 'glass' ? 2 : 1) k.note('arp', voice, root + notes[(voice === 'nylon' || voice === 'glass' ? i / 2 : i) % 8] - (voice === 'acid' ? 12 : 0), at + i, 1, v * g * (i % 4 === 0 ? 1 : 0.72), 0.5 * sin(i * 1.3 + bar)); }
function chords(k, t, bar, g) { const at = bar * 16, r = fit(t.root + t.roots[bar % 8], 50); for (const [i, up] of [0, 7, 12, 15].entries()) k.note('pad', 'pad', r + (up === 15 && [3, 8, 5].includes(((t.roots[bar % 8] % 12) + 12) % 12) ? 16 : up), at, 16, 0.19 * g, [-0.6, 0.6, -0.2, 0.3][i]); }
function stabs(k, t, bar, g) { const at = bar * 16, r = fit(t.root + t.roots[bar % 8], 53); for (const s of [0, 3, 6]) for (const [i, up] of [0, 7, 12].entries()) k.note('stab', t.stab, r + up, at + s, s === 6 ? 6 : 2, 0.11 * g, [-0.5, 0.5, 0][i]); }

function finish(k, folder, name, db, mono = false) {
	k.duck('bass', 0.62); k.duck('pad', 0.6); k.duck('arp', 0.42); k.duck('guitar', 0.28); k.duck('stab', 0.4);
	k.filter('guitar', 'high', 95); k.filter('pad', 'high', 190); k.filter('arp', 'high', 260); k.filter('bass', 'lowshelf', 75, 0.8, -3); k.filter('bass', 'peak', 800, 0.8, 3); k.filter('kick', 'lowshelf', 60, 0.8, -2);
	k.echo('arp', 3, 0.36, 3); k.echo('lead', 3, 0.3, 4);
	k.space(1.5, 5200, [['drums', 0.16], ['lead', 0.42], ['arp', 0.36], ['stab', 0.4], ['pad', 0.35], ['guitar', 0.07], ['fx', 0.5]]);
	// The layer on top lies in the middle, between the wide guitars of the one below it. That saves half its size as well.
	const [l, r] = k.mix({}, db); writeWav(path.join(folder, `music.${name}.wav`), mono ? [l.map((v, i) => (v + r[i]) / 2)] : [l, r], RATE);
}
function theme(folder, id, t) {
	const BARS = 32, seed = hash(id), desk = () => new Desk(t.bpm, BARS, seed, t.swing || 0), up = fit(t.root, 50);
	// While nobody fights: the groove, the glitter, and the tune of the place now and then.
	let k = desk();
	for (let bar = 0; bar < BARS; bar++) {
		const p = partOf(bar);
		if (t.band || t.full) { drums(k, t, bar); guitars(k, t, bar); } else drums(k, t, bar, { light: true });
		bassline(k, t, bar, t.band || t.full ? 1 : 0.85); chords(k, t, bar, t.band ? 0.6 : 1); if (p > 0 || bar % 8 >= 4 || t.full) arpeggio(k, t, bar, t.band ? 0.6 : 1);
	}
	if (t.full) for (const bar of [8, 12, 24, 28]) tune(k, 'lead', t.voice, t.hook, up, bar, LEVELS[t.voice]);
	else for (const bar of t.band ? [24, 28] : [8, 24]) tune(k, 'lead', t.band ? t.voice : t.voice === 'lead' ? 'glass' : t.voice, t.hook, up, bar, LEVELS[t.voice] * 0.8);
	finish(k, folder, id + '_calm', t.band || t.full ? -15 : -17); if (t.full) return;
	// The fight. Its kicks fall with those of the calm layer, which goes on underneath.
	k = desk();
	for (let bar = 0; bar < BARS; bar++) { const p = partOf(bar); if (!t.band) { drums(k, t, bar); guitars(k, t, bar); } else { for (let s = 0; s < 16; s++) k.hit('ride', bar * 16 + s, s % 4 === 0 ? 0.3 : 0.16, 0.35); [4, 12].forEach(s => k.hit('snare_big', bar * 16 + s, 0.42)); } if (p === 1 || p === 3 || t.band) stabs(k, t, bar, t.band ? 1.4 : 1); }
	if (!t.band) for (const bar of [8, 10, 24, 26, 28, 30]) tune(k, 'lead', bar < 16 ? t.stab === 'choir' ? 'brass' : 'hook' : 'lead', blood(0), up, bar, 0.17, 0.15); else tune(k, 'lead', 'lead', blood(0), up, 16, 0.26);
	finish(k, folder, id + '_drive', -15.5);
	// The last wave: the tune in full, double time on top, and BLOOD against it.
	k = desk();
	for (let bar = 0; bar < BARS; bar++) { const at = bar * 16; for (let s = 0; s < 16; s++) k.hit(s % 2 ? 'hat' : 'shaker', at + s, s % 4 === 2 ? 0.4 : 0.24, s % 2 ? -0.4 : 0.4); if (bar % 2 === 1) [10, 11, 13, 14, 15].forEach((s, i) => k.hit(i % 2 ? 'tom_high' : 'tom', at + s, 0.36, -0.3 + i * 0.15)); stabs(k, t, bar, 0.9); if (bar % 8 === 0) k.hit('boom', at, 0.4); }
	for (const bar of [0, 4, 12, 16, 24, 28]) { tune(k, 'lead', 'lead', t.hook, up, bar, 0.27, -0.15); if (bar >= 16) tune(k, 'lead', t.voice === 'lead' ? 'brass' : t.voice, t.hook, up + 12 > 74 ? up : up + 12, bar, LEVELS[t.voice] * 0.6, 0.3); }
	for (const bar of [8, 10, 20, 22]) tune(k, 'lead', 'lead', blood(12), up, bar, 0.24, 0.1);
	finish(k, folder, id + '_peak', -18.5, true);
}

// --- Pieces of their own

/** The main theme: three seconds of threat, and then it runs. */
function menu(folder) {
	const t = { ...THEMES.street, bpm: 156, roots: [0, 0, -4, -2, 0, 0, 3, 5] }, k = new Desk(t.bpm, 48, hash('menu')), up = 50;
	k.hit('boom', 0, 0.8); k.hit('crash', 0, 0.6); k.wide('guitar', 'power', 38, 0, 24, 0.34); tune(k, 'lead', 'lead', blood(0), up, 2, 0.3); k.wide('guitar', 'power', 38, 32, 12, 0.3); k.wide('guitar', 'power', 41, 48, 6, 0.3); k.wide('guitar', 'power', 43, 54, 10, 0.3);
	for (let s = 0; s < 32; s++) k.hit('hat', 32 + s, 0.16 + s * 0.005, 0.3); for (let s = 0; s < 16; s++) k.hit(s < 8 ? 'tom' : 'snare', 48 + s, 0.3 + s * 0.035);
	for (let bar = 4; bar < 48; bar++) {
		const b = bar - 4, part = b < 8 ? 0 : b < 16 ? 1 : b < 24 ? 3 : b < 32 ? 2 : 3, fake = part * 8 + b % 8;
		// partOf() reads the part from the number of the bar, so notes are placed as if they lay there and then moved.
		const shift = (bar - fake) * 16, place = k.place.bind(k), kicks = k.kicks.length; k.place = (n, x, at, g, pan) => place(n, x, at + shift, g, pan);
		drums(k, t, fake); bassline(k, t, fake); guitars(k, t, fake, part === 0 ? 0.9 : 1); chords(k, t, fake, 0.7); if (part) arpeggio(k, t, fake, 0.9); if (part === 3) stabs(k, t, fake, 0.8);
		k.place = place; for (let i = kicks; i < k.kicks.length; i++) k.kicks[i] += shift;
	}
	for (const bar of [12, 16, 20, 24, 36, 40, 44]) tune(k, 'lead', bar < 20 ? 'hook' : 'lead', t.hook, up, bar, bar < 20 ? 0.2 : 0.3, bar < 20 ? 0.2 : -0.1);
	for (const bar of [6, 8, 10, 36, 38, 40, 42]) tune(k, 'lead', bar < 20 ? 'lead' : 'brass', blood(0), up, bar, bar < 20 ? 0.28 : 0.15, 0.25);
	// In the break, the lullaby under the noise: what all of it is for.
	let at = 28 * 16; for (const [up_, beats] of NIA) { k.note('lead', 'glass', 62 + up_, at, beats * 4, 0.36); at += beats * 4; }
	finish(k, folder, 'menu_calm', -15);
}
const nia = (k, voice, root, bar, g, pan = 0, stretch = 1) => { let at = bar * 16; for (const [up, beats] of NIA) { k.note('lead', voice, root + up, at, beats * 4 * stretch, g, pan); at += beats * 4 * stretch; } };
function quiet(folder, name, bpm, bars, rows, db, extra) {
	const k = new Desk(bpm, bars, hash(name));
	for (let bar = 0; bar < bars; bar++) { const [low, tones] = rows[bar % rows.length]; k.note('bass', 'nylon', low, bar * 16, 14, 0.4); for (const [i, n] of tones.entries()) k.note('pad', 'strings', n, bar * 16, 16, 0.1, [-0.5, 0.5, 0][i % 3]); for (let i = 0; i < 8; i++) k.note('arp', 'nylon', tones[[0, 1, 2, 1, 0, 2, 1, 2][i]] + (i % 4 === 3 ? 12 : 0), bar * 16 + i * 2, 4, i % 4 === 0 ? 0.36 : 0.26, 0.5 * sin(i * 1.3)); }
	extra(k); k.space(2.2, 4600, [['lead', 0.6], ['arp', 0.4], ['pad', 0.5], ['drums', 0.2]]); writeWav(path.join(folder, `music.${name}_calm.wav`), k.mix({}, db), RATE);
}
const SPECIAL = {
	menu,
	home: f => quiet(f, 'home', 84, 16, [[41, [57, 60, 64]], [38, [57, 60, 65]], [46, [58, 62, 65]], [36, [55, 60, 64]]], -21, k => { nia(k, 'whistle', 77, 4, 0.2); nia(k, 'nylon', 65, 12, 0.4); }),
	sorrow: f => quiet(f, 'sorrow', 70, 16, [[38, [57, 62, 65]], [34, [58, 62, 65]], [41, [57, 60, 65]], [33, [57, 61, 64]]], -20.5, k => { nia(k, 'glass', 62, 0, 0.3); nia(k, 'strings', 74, 8, 0.2); for (let b = 8; b < 16; b++) k.hit('kick_deep', b * 16, 0.4); }),
	ending: f => quiet(f, 'ending', 92, 32, [[41, [57, 60, 65]], [36, [55, 60, 64]], [38, [57, 62, 65]], [34, [58, 62, 65]]], -18, k => { nia(k, 'whistle', 77, 0, 0.22); nia(k, 'nylon', 65, 8, 0.4); nia(k, 'lead', 65, 16, 0.2); nia(k, 'whistle', 77, 24, 0.24); for (let b = 8; b < 32; b++) { k.hit('kick', b * 16, 0.5); k.hit('kick', b * 16 + 10, 0.4); [4, 12].forEach(s => k.hit('snare', b * 16 + s, 0.3)); for (let i = 0; i < 8; i++) k.hit('shaker', b * 16 + i * 2, 0.24, 0.4); if (b >= 16) { const low = [41, 36, 38, 34][b % 4]; k.wide('guitar', 'power', low + 12 > 47 ? low : low + 12, b * 16, 15, 0.13); } } }),
	/** He has won. A hammer blow, and a groove to catch one's breath to. */
	victory: f => { const k = new Desk(152, 5, hash('victory')); [[0, 38], [3, 38], [6, 41], [8, 43], [11, 41], [14, 45]].forEach(([s, n]) => { k.wide('guitar', 'power', n, s, 2, 0.36); k.hit('kick', s, 1); k.hit('snare', s, 0.6); for (const up of [12, 19, 24]) k.note('stab', 'brass', n + up, s, 2, 0.16); }); k.wide('guitar', 'power', 38, 16, 40, 0.36); k.hit('crash', 16, 0.8); k.hit('boom', 16, 0.8); for (const n of [50, 57, 62, 66, 69]) k.note('stab', 'brass', n, 16, 36, 0.13); tune(k, 'lead', 'lead', [[0, 12, 6], [6, 16, 2], [8, 19, 4], [12, 24, 14]], 62 - 12, 1, 0.3); k.space(1.8, 5200, [['stab', 0.5], ['lead', 0.5], ['drums', 0.3], ['guitar', 0.1]]); const x = k.mix({}, -15); for (const s of x) { const n = Math.floor(s.length * 0.35); for (let i = 0; i < n; i++) s[s.length - 1 - i] *= i / n; } writeWav(path.join(f, 'music.victory_calm.wav'), x, RATE); },
	/** Under the stars and the list of goals. */
	results: f => { const t = { ...THEMES.street, bpm: 148, root: 38, roots: [0, 5, 3, 7, 0, 5, 8, 10], snare: '....X.......X...' }, k = new Desk(t.bpm, 16, hash('results')); for (let bar = 0; bar < 16; bar++) { drums(k, t, bar); bassline(k, t, bar); chords(k, t, bar, 1); arpeggio(k, t, bar, 1); if (bar >= 8) stabs(k, t, bar, 0.8); } tune(k, 'lead', 'hook', t.hook, 50, 4, 0.2); tune(k, 'lead', 'lead', t.hook, 50, 12, 0.26); finish(k, f, 'results_calm', -17.5); },
};

function build(folder, wanted) {
	for (const id in SPECIAL) if (wanted(id)) SPECIAL[id](folder);
	for (const id in THEMES) if (wanted(id)) theme(folder, id, THEMES[id]);
}
module.exports = { build, THEMES, SPECIAL };
