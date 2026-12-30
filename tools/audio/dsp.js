// Signal processing for the sound tools. Everything is calculated; no recording is used anywhere.
'use strict';
const fs = require('fs');

/** A repeatable source of chance, so that a sound comes out the same every time it is built. */
class Rng {
	constructor(seed) { this.s = seed >>> 0 || 1; }
	next() { let t = (this.s += 0x6d2b79f5) >>> 0; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }
	in(a, b) { return a + (b - a) * this.next(); }
	/** Around `v`, off by at most `share` of it. */
	near(v, share) { return v * (1 + (this.next() * 2 - 1) * share); }
	pick(list) { return list[Math.floor(this.next() * list.length)]; }
}
const hash = text => { let h = 2166136261; for (const c of text) h = Math.imul(h ^ c.charCodeAt(0), 16777619); return h >>> 0; };

/** Everything below works at one sample rate, set once per file. */
class Dsp {
	constructor(rate, seed) { this.rate = rate; this.r = new Rng(seed); }
	n(seconds) { return Math.max(1, Math.round(seconds * this.rate)); }
	make(seconds) { return new Float32Array(this.n(seconds)); }

	// --- Sources
	noise(seconds) { const x = this.make(seconds); for (let i = 0; i < x.length; i++) x[i] = this.r.next() * 2 - 1; return x; }
	/** A tone that glides from `a` to `b`; most of the way is done after `tau` seconds. */
	sweep(seconds, a, b, tau, shape = 'sin') {
		const x = this.make(seconds); let p = 0;
		for (let i = 0; i < x.length; i++) {
			p += (b + (a - b) * Math.exp(-i / this.rate / tau)) / this.rate;
			x[i] = shape === 'sin' ? Math.sin(2 * Math.PI * p) : shape === 'tri' ? 1 - 4 * Math.abs((p % 1) - 0.5) : 2 * (p % 1) - 1;
		}
		return x;
	}
	/** Something solid that rings: partials given as [frequency, loudness, seconds until it is 60 dB down]. */
	modal(seconds, partials, detune = 0.01) {
		const x = this.make(seconds);
		for (const [f0, amp, t60] of partials) {
			const f = this.r.near(f0, detune); if (f > this.rate * 0.46) continue;
			const w = 2 * Math.PI * f / this.rate, k = Math.exp(-6.9 / (t60 * this.rate)), c = 2 * k * Math.cos(w);
			let y1 = 0, y2 = -amp * Math.sin(w) / k;
			for (let i = 0; i < x.length; i++) { const y = c * y1 - k * k * y2; y2 = y1; y1 = y; x[i] += y; }
		}
		return x;
	}
	/** Many small grains: gravel, splinters, sparks. `each(d, i)` makes one. Their density falls off with `fall`. */
	grains(seconds, count, each, fall = 1.6) {
		const x = this.make(seconds);
		for (let i = 0; i < count; i++) {
			const at = Math.pow(this.r.next(), fall) * seconds;
			this.add(x, each(this, i), at, this.r.in(0.25, 1) * (1 - at / seconds * 0.7), true);
		}
		return x;
	}
	/** Pulses from the vocal cords, shaped by the mouth: `vowels` are sets of resonances to move through. */
	voice(seconds, pitch, vowels, { breath = 0.2, rough = 0.05, attack = 0.03, release = 0.4, tract = 1 } = {}) {
		const x = this.make(seconds); let p = 0, wander = 0, shake = 0;
		for (let i = 0; i < x.length; i++) {
			const t = i / x.length;
			wander += (this.r.next() - 0.5 - wander) * 0.004; shake += (this.r.next() * 2 - 1 - shake) * 0.05;
			const f = (typeof pitch === 'function' ? pitch(t) : pitch) * (1 + wander * 2 + shake * rough * 4);
			p = (p + f / this.rate) % 1;
			const open = 0.62, g = p < open ? Math.sin(Math.PI * p / open) ** 2 * (1 - p / open * 0.35) : 0;
			x[i] = g * 1.5 - 0.42 + (this.r.next() * 2 - 1) * breath * (0.35 + g);
		}
		const out = new Float32Array(x.length), bands = 4;
		for (let k = 0; k < bands; k++) {
			const y = this.svf(x, t => { const s = Math.min(t * (vowels.length - 1), vowels.length - 1.001), i = Math.floor(s), u = s - i; const a = vowels[i][k], b = vowels[Math.min(i + 1, vowels.length - 1)][k]; return (a + (b - a) * u) * tract; }, [7, 9, 11, 12][k], 'band');
			const amp = [1, 0.72, 0.42, 0.22][k]; for (let i = 0; i < out.length; i++) out[i] += y[i] * amp;
		}
		return this.shape(out, t => Math.min(t * seconds / attack, 1) * (t > 1 - release ? ((1 - t) / release) ** 1.3 : 1));
	}

	// --- Shaping. All of these change the sound they are given and return it.
	gain(x, g) { for (let i = 0; i < x.length; i++) x[i] *= g; return x; }
	/** `f(t)` with t from 0 to 1. */
	shape(x, f) { for (let i = 0; i < x.length; i++) x[i] *= f(i / x.length); return x; }
	decay(x, t60, attack = 0.0005) { const k = 6.9 / t60 / this.rate, a = attack * this.rate; for (let i = 0; i < x.length; i++) x[i] *= Math.exp(-i * k) * Math.min(i / a, 1); return x; }
	drive(x, g, bias = 0) { const c = Math.tanh(g * 0.9), o = Math.tanh(bias); for (let i = 0; i < x.length; i++) x[i] = (Math.tanh(x[i] * g + bias) - o) / c; return x; }
	biquad(x, type, f, q = 0.707, db = 0) {
		const w = 2 * Math.PI * Math.min(f, this.rate * 0.47) / this.rate, c = Math.cos(w), al = Math.sin(w) / (2 * q), A = Math.pow(10, db / 40);
		let b0, b1, b2, a0 = 1 + al, a1 = -2 * c, a2 = 1 - al;
		if (type === 'low') { b1 = 1 - c; b0 = b2 = b1 / 2; } else if (type === 'high') { b1 = -(1 + c); b0 = b2 = -b1 / 2; } else if (type === 'band') { b0 = al; b1 = 0; b2 = -al; }
		else if (type === 'peak') { b0 = 1 + al * A; b1 = a1; b2 = 1 - al * A; a0 = 1 + al / A; a2 = 1 - al / A; }
		else { const s = 2 * Math.sqrt(A) * al, up = type === 'highshelf' ? 1 : -1; b0 = A * (A + 1 + up * (A - 1) * c + s); b1 = -2 * up * A * (A - 1 + up * (A + 1) * c); b2 = A * (A + 1 + up * (A - 1) * c - s); a0 = A + 1 - up * (A - 1) * c + s; a1 = 2 * up * (A - 1 - up * (A + 1) * c); a2 = A + 1 - up * (A - 1) * c - s; }
		let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
		for (let i = 0; i < x.length; i++) { const v = x[i], y = (b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0; x2 = x1; x1 = v; y2 = y1; y1 = y; x[i] = y; }
		return x;
	}
	low(x, f, q) { return this.biquad(x, 'low', f, q); }
	high(x, f, q) { return this.biquad(x, 'high', f, q); }
	band(x, f, q) { return this.biquad(x, 'band', f, q); }
	/** A filter whose frequency moves: `f(t)` in hertz, t from 0 to 1. Returns a new sound. */
	svf(x, f, q, out = 'band') {
		const y = new Float32Array(x.length); let a = 0, b = 0; const k = 1 / q;
		for (let i = 0; i < x.length; i++) {
			const g = Math.tan(Math.PI * Math.min(f(i / x.length), this.rate * 0.45) / this.rate), d = 1 / (1 + g * (g + k));
			const v3 = x[i] - b, v1 = d * (a + g * v3), v2 = b + g * v1; a = 2 * v1 - a; b = 2 * v2 - b;
			y[i] = out === 'band' ? v1 * k : out === 'low' ? v2 : x[i] - k * v1 - v2;
		}
		return y;
	}
	/** Adds `b` into `a` at a time. Grows `a` when needed, unless `fixed`. */
	add(a, b, at = 0, g = 1, fixed = false) {
		const s = Math.round(at * this.rate);
		if (!fixed && s + b.length > a.length) { const c = new Float32Array(s + b.length); c.set(a); a = c; }
		for (let i = 0, m = Math.min(b.length, a.length - s); i < m; i++) a[s + i] += b[i] * g;
		return a;
	}
	mix(...rows) { let a = new Float32Array(1); for (const [x, g = 1, at = 0] of rows) a = this.add(a, x, at, g); return a; }

	// --- Space
	/** The answer of a room to one click: a few early walls, then a tail whose highs die first. */
	room(seconds, { early = [0.011, 0.017, 0.023, 0.031], dark = 5000, pre = 0.006, tail = 1 } = {}) {
		const x = this.make(seconds + pre), t60 = seconds * 0.9;
		for (const at of early) x[this.n(at * this.r.in(0.92, 1.08))] += this.r.in(0.3, 0.6) * (this.r.next() < 0.5 ? -1 : 1);
		const hiss = this.noise(seconds), soft = this.low(Float32Array.from(hiss), dark * 0.28);
		this.low(hiss, dark);
		for (let i = 0; i < hiss.length; i++) { const t = i / this.rate; x[i + this.n(pre)] += tail * 0.055 * (hiss[i] * Math.exp(-6.9 * t / (t60 * 0.55)) + soft[i] * 1.8 * Math.exp(-6.9 * t / t60)) * Math.min(t / 0.012, 1); }
		return x;
	}
	convolve(a, b) {
		let n = 1; while (n < a.length + b.length) n <<= 1;
		const ar = new Float64Array(n), ai = new Float64Array(n); ar.set(a); ai.set(b); fft(ar, ai, false);
		const cr = new Float64Array(n), ci = new Float64Array(n);
		for (let i = 0; i < n; i++) { const j = (n - i) & (n - 1); const xr = (ar[i] + ar[j]) / 2, xi = (ai[i] - ai[j]) / 2, yr = (ai[i] + ai[j]) / 2, yi = (ar[j] - ar[i]) / 2; cr[i] = xr * yr - xi * yi; ci[i] = xr * yi + xi * yr; }
		fft(cr, ci, true); return Float32Array.from(cr.subarray(0, a.length + b.length - 1));
	}
	wet(x, amount, seconds, options) { const w = this.convolve(this.high(Float32Array.from(x), 160), this.room(seconds, options)); return this.mix([x, 1], [w, amount]); }

	// --- Finishing
	peak(x) { let p = 0; for (const v of x) p = Math.max(p, Math.abs(v)); return p; }
	/** Average level of the loudest stretch, as an ear would take it: highs and lows count less than the middle. */
	loudness(x, window = 0.05) {
		const y = this.biquad(this.high(Float32Array.from(x), 110), 'peak', 2800, 0.8, 4), w = Math.min(this.n(window), y.length); let e = 0, best = 0;
		for (let i = 0; i < y.length; i++) { e += y[i] * y[i]; if (i >= w) e -= y[i - w] * y[i - w]; best = Math.max(best, e); }
		return Math.sqrt(best / w);
	}
	/** Sets the loudness in decibels and rounds off what would be too high. */
	finish(x, db, ceiling = 0.93) {
		let last = x.length; const quiet = this.peak(x) * 0.0012; while (last > 64 && Math.abs(x[last - 1]) < quiet) last--;
		x = x.slice(0, last);
		for (let round = 0; round < 3; round++) {
			this.gain(x, Math.pow(10, db / 20) / (this.loudness(x) + 1e-9));
			for (let i = 0; i < x.length; i++) { const a = Math.abs(x[i]), k = ceiling * 0.7; if (a > k) x[i] = Math.sign(x[i]) * (k + (ceiling - k) * Math.tanh((a - k) / (ceiling - k))); }
		}
		const f = Math.min(this.n(0.006), x.length); for (let i = 0; i < f; i++) x[x.length - 1 - i] *= i / f;
		return x;
	}
	/** Blends the end of a longer take into its start, so that it can go round for ever. */
	loop(x, seconds) { const n = this.n(seconds), s = x.length - n, y = x.slice(0, n); for (let i = 0; i < s; i++) { const b = i / s; y[i] = x[i] * Math.sqrt(b) + x[n + i] * Math.sqrt(1 - b); } return y; }
}

function fft(re, im, inverse) {
	const n = re.length;
	for (let i = 1, j = 0; i < n; i++) { let b = n >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b; if (i < j) { [re[i], re[j]] = [re[j], re[i]]; [im[i], im[j]] = [im[j], im[i]]; } }
	for (let len = 2; len <= n; len <<= 1) {
		const a = 2 * Math.PI / len * (inverse ? 1 : -1), h = len >> 1, cs = new Float64Array(h), sn = new Float64Array(h);
		for (let k = 0; k < h; k++) { cs[k] = Math.cos(a * k); sn[k] = Math.sin(a * k); }
		for (let i = 0; i < n; i += len) for (let k = 0; k < h; k++) { const p = i + k, q = p + h, xr = re[q] * cs[k] - im[q] * sn[k], xi = re[q] * sn[k] + im[q] * cs[k]; re[q] = re[p] - xr; im[q] = im[p] - xi; re[p] += xr; im[p] += xi; }
	}
	if (inverse) for (let i = 0; i < n; i++) { re[i] /= n; im[i] /= n; }
}

function writeWav(path, channels, rate) {
	const n = channels[0].length, c = channels.length, b = Buffer.alloc(44 + n * c * 2);
	b.write('RIFF', 0); b.writeUInt32LE(36 + n * c * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(c, 22); b.writeUInt32LE(rate, 24); b.writeUInt32LE(rate * c * 2, 28); b.writeUInt16LE(c * 2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * c * 2, 40);
	for (let i = 0; i < n; i++) for (let k = 0; k < c; k++) b.writeInt16LE(Math.max(-32767, Math.min(32767, Math.round(channels[k][i] * 32767))), 44 + (i * c + k) * 2);
	fs.writeFileSync(path, b);
}

module.exports = { Dsp, Rng, hash, fft, writeWav };
