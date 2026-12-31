// What happens to a recording afterwards: silence cut, the character's own treatment, one loudness for everybody.
'use strict';
const { frames, percentile, db } = require('./measure.js'), { Random, hash, resample, RATE } = require('./studio.js');
const STEP = 240;

/// Cuts silence at both ends and shortens long gaps inside.
function trim(x, longest = 0.5) {
	const e = frames(x, STEP), top = percentile(e, 0.95), on = Array.from(e, v => v > top * 0.035);
	let a = on.indexOf(true), b = on.lastIndexOf(true); if (a < 0) return x.slice(0, 1);
	a = Math.max(0, a - 3); b = Math.min(on.length - 1, b + 9);
	const keep = []; let gap = 0;
	for (let i = a; i <= b; i++) { gap = on[i] ? 0 : gap + 1; if (gap <= longest * RATE / STEP) keep.push(i); }
	const y = new Float32Array(keep.length * STEP); keep.forEach((k, i) => y.set(x.subarray(k * STEP, k * STEP + STEP), i * STEP));
	// Where a piece is missing the two ends are blended.
	for (let i = 1; i < keep.length; i++) if (keep[i] !== keep[i - 1] + 1) for (let k = -60; k < 60; k++) y[i * STEP + k] *= Math.abs(k) / 60;
	return fade(y, 0.004, 0.05);
}
function fade(y, a, b) { const n = Math.min(y.length >> 1, a * RATE | 0), m = Math.min(y.length >> 1, b * RATE | 0); for (let i = 0; i < n; i++) y[i] *= i / n; for (let i = 0; i < m; i++) y[y.length - 1 - i] *= i / m; return y; }

/// Pieces of sound with quiet between them.
function split(x, shortest = 0.12) {
	const e = frames(x, STEP), top = percentile(e, 0.95), parts = []; let from = -1, quiet = 0;
	for (let i = 0; i <= e.length; i++) {
		if (i < e.length && e[i] > top * 0.09) { if (from < 0) from = i; quiet = 0; }
		else if (from >= 0 && (++quiet > 5 || i >= e.length)) { if ((i - quiet - from) * STEP / RATE >= shortest) parts.push(fade(x.slice(Math.max(0, from - 2) * STEP, (i - quiet + 6) * STEP), 0.004, 0.04)); from = -1; quiet = 0; }
	}
	return parts;
}

function filter(x, kind, f, q = 0.707) {
	const w = 2 * Math.PI * f / RATE, c = Math.cos(w), a = Math.sin(w) / (2 * q), n = 1 + a, y = new Float32Array(x.length);
	const [b0, b1, b2] = kind === 'low' ? [(1 - c) / 2, 1 - c, (1 - c) / 2] : kind === 'high' ? [(1 + c) / 2, -1 - c, (1 + c) / 2] : [a, 0, -a];
	let x1 = 0, x2 = 0, y1 = 0, y2 = 0; for (let i = 0; i < x.length; i++) { const v = (b0 * x[i] + b1 * x1 + b2 * x2 + 2 * c * y1 - (1 - a) * y2) / n; x2 = x1; x1 = x[i]; y2 = y1; y1 = v; y[i] = v; } return y;
}

const TREAT = {
	/// A rough throat: the voice flutters irregularly at the pace of vocal folds that do not close, and is driven a little.
	grit(x, amount, r) { let ph = 0, f = 60; const y = new Float32Array(x.length); for (let i = 0; i < x.length; i++) { if (i % 300 === 0) f = 42 + r.next() * 40; ph += f / RATE; const g = 1 - amount * 0.62 * (0.5 + 0.5 * Math.sin(2 * Math.PI * ph)); y[i] = Math.tanh(x[i] * g * (1.4 + amount * 2.2)) / (1.2 + amount); } return y; },
	/// Spoken behind steel or cloth.
	grille(x, amount) { const l = filter(x, 'low', 3600), y = new Float32Array(x.length), d = Math.round(0.0019 * RATE); for (let i = 0; i < x.length; i++) y[i] = x[i] * (1 - amount * 0.6) + l[i] * amount * 0.6 + (i >= d ? y[i - d] * 0.42 * amount : 0); return y; },
	radio(x) { const b = filter(filter(filter(x, 'high', 480), 'high', 480), 'low', 2900), y = new Float32Array(x.length); for (let i = 0; i < x.length; i++) y[i] = Math.tanh(b[i] * 5) * 0.5; return y; },
	hall(x, amount) { const tail = RATE * 0.35 | 0, y = new Float32Array(x.length + tail); y.set(x); for (const [t, g] of [[0.031, 0.5], [0.047, 0.42], [0.073, 0.36], [0.109, 0.3], [0.151, 0.22], [0.211, 0.15]]) { const d = t * RATE | 0; for (let i = 0; i < x.length; i++) y[i + d] += x[i] * g * amount; } return y; },
};

/// Brings speech to one level and holds the loudest moments back, so nobody has to be turned up or down.
function level(x, target = -20) {
	const e = frames(x, STEP), top = percentile(e, 0.95), loud = e.filter(v => v > top * 0.12), rms = Math.sqrt(loud.reduce((a, v) => a + v * v, 0) / (loud.length || 1));
	const g = 10 ** (target / 20) / (rms || 1), y = new Float32Array(x.length); let held = 1; const ceiling = 0.84, look = 96;
	for (let i = 0; i < x.length; i++) { let p = 0; for (let k = i; k < Math.min(x.length, i + look); k += 6) p = Math.max(p, Math.abs(x[k] * g)); const want = p > ceiling ? ceiling / p : 1; held = want < held ? held + (want - held) * 0.12 : held + (want - held) * 0.0008; y[i] = Math.max(-0.9, Math.min(0.9, x[i] * g * held)); }
	return y;
}

/// Brings a voice back toward its own pitch when it ran away. The feeling in it stays: only what is beyond that is taken back.
function settle(x, pitch, own, room = 1.18) {
	if (!pitch || !own) return x;
	const away = pitch / own, wanted = Math.max(1 / 1.08, Math.min(room, away)); const ratio = Math.max(0.72, Math.min(1.3, wanted / away));
	return Math.abs(ratio - 1) < 0.03 ? x : resample(x, ratio);
}

function finish(x, after, seed, target, note = {}) {
	let y = trim(filter(settle(x, note.pitch, note.own, note.room), 'high', 60)); const r = new Random(hash(seed));
	let p = 0; for (const v of y) p = Math.max(p, Math.abs(v)); for (let i = 0; i < y.length; i++) y[i] *= 0.6 / (p || 1);
	for (const kind of ['grit', 'grille', 'radio', 'hall']) if (after[kind]) y = TREAT[kind](y, after[kind], r);
	return fade(level(y, target), 0.004, after.hall ? 0.12 : 0.04);
}

/// How wide the mouth is open, twenty times a second, as digits from 0 to 9.
function mouth(x) {
	const e = frames(x, RATE / 20), top = percentile(e, 0.88) || 1; return Array.from(e, v => Math.min(9, Math.round(9 * Math.max(0, (v / top) ** 0.7 - 0.12) / 0.86))).join('');
}

module.exports = { settle, trim, split, finish, level, mouth, filter, resample };
