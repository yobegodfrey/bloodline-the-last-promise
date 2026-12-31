// What a machine can tell about a voice: pitch, its range, brightness, tempo, loudness and where it is silent.
'use strict';
const RATE = 24000;
const db = x => 20 * Math.log10(Math.max(x, 1e-9));

function frames(x, size = 240) { const n = Math.floor(x.length / size), e = new Float32Array(n); for (let i = 0; i < n; i++) { let s = 0; for (let k = 0; k < size; k++) s += x[i * size + k] ** 2; e[i] = Math.sqrt(s / size); } return e; }
function percentile(list, p) { const s = [...list].sort((a, b) => a - b); return s.length ? s[Math.min(s.length - 1, Math.floor(p * s.length))] : 0; }

/// Pitch in hertz every 20 ms, 0 where there is none.
function pitch(x, low = 55, high = 520) {
	const y = new Float32Array(x.length >> 1); for (let i = 0; i < y.length; i++) y[i] = (x[2 * i] + x[2 * i + 1]) / 2;
	const rate = RATE / 2, W = 480, step = 240, out = [];
	for (let at = 0; at + W + rate / low < y.length; at += step) {
		let e0 = 0; for (let i = 0; i < W; i++) e0 += y[at + i] ** 2;
		if (e0 / W < 1e-4) { out.push(0); continue; }
		const from = Math.floor(rate / high), to = Math.ceil(rate / low), r = new Float32Array(to + 1); let best = 0;
		for (let lag = from; lag <= to; lag++) { let s = 0, e1 = 0; for (let i = 0; i < W; i++) { s += y[at + i] * y[at + i + lag]; e1 += y[at + i + lag] ** 2; } r[lag] = s / Math.sqrt(e0 * e1 + 1e-9); if (r[lag] > best) best = r[lag]; }
		if (best < 0.6) { out.push(0); continue; }
		// The first peak that is nearly as good as the best one, or it would read an octave too low.
		let lag = from + 1; while (lag < to && !(r[lag] > best * 0.88 && r[lag] >= r[lag - 1] && r[lag] >= r[lag + 1])) lag++;
		out.push(rate / lag);
	}
	return out;
}

/// Share of energy in bands, as a rough picture of the throat.
function bands(x, edges = [120, 300, 600, 1000, 1600, 2400, 3400, 5000, 8000]) {
	const N = 1024, sums = new Float64Array(edges.length - 1), re = new Float64Array(N), im = new Float64Array(N);
	for (let at = 0; at + N < x.length; at += N) {
		let e = 0; for (let i = 0; i < N; i++) { re[i] = x[at + i] * (0.5 - 0.5 * Math.cos(2 * Math.PI * i / N)); im[i] = 0; e += re[i] ** 2; }
		if (e / N < 1e-5) continue;
		fft(re, im);
		for (let k = 1; k < N / 2; k++) { const f = k * RATE / N; for (let b = 0; b < sums.length; b++) if (f >= edges[b] && f < edges[b + 1]) sums[b] += (re[k] ** 2 + im[k] ** 2) / e; }
	}
	const all = sums.reduce((a, b) => a + b, 0) || 1; return Array.from(sums, s => 10 * Math.log10(s / all + 1e-6));
}

function fft(re, im) {
	const n = re.length; for (let i = 1, j = 0; i < n; i++) { let b = n >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b; if (i < j) { [re[i], re[j]] = [re[j], re[i]]; [im[i], im[j]] = [im[j], im[i]]; } }
	for (let len = 2; len <= n; len <<= 1) { const a = -2 * Math.PI / len; for (let i = 0; i < n; i += len) for (let k = 0; k < len / 2; k++) { const c = Math.cos(a * k), s = Math.sin(a * k), p = i + k, q = p + len / 2, x = re[q] * c - im[q] * s, y = re[q] * s + im[q] * c; re[q] = re[p] - x; im[q] = im[p] - y; re[p] += x; im[p] += y; } }
}

function describe(x) {
	const e = frames(x), top = percentile(e, 0.95), f = pitch(x).filter(v => v > 0), loud = [...e].filter(v => v > top * 0.1);
	return { seconds: x.length / RATE, pitch: percentile(f, 0.5), low: percentile(f, 0.1), high: percentile(f, 0.9), voiced: f.length * 0.02, level: db(Math.sqrt(loud.reduce((a, v) => a + v * v, 0) / (loud.length || 1))), peak: x.reduce((a, v) => Math.max(a, Math.abs(v)), 0), bands: bands(x) };
}

module.exports = { frames, pitch, bands, describe, percentile, fft, db };
