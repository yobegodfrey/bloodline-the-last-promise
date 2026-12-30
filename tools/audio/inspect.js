// Shows sounds as numbers and pictures, for checking them without ears:
//   node tools/audio/inspect.js <folder> <picture.png> <name> [name ...]
'use strict';
const fs = require('fs'), zlib = require('zlib'), path = require('path');
const { fft } = require('./dsp.js');
function read(file) {
	const b = fs.readFileSync(file), c = b.readUInt16LE(22), rate = b.readUInt32LE(24), n = (b.length - 44) / 2 / c, x = new Float32Array(n);
	for (let i = 0; i < n; i++) { let v = 0; for (let k = 0; k < c; k++) v += b.readInt16LE(44 + (i * c + k) * 2); x[i] = v / c / 32768; }
	return { x, rate };
}
function spectrum(x, from, size) { const re = new Float64Array(size), im = new Float64Array(size); for (let i = 0; i < size; i++) re[i] = (x[from + i] || 0) * (0.5 - 0.5 * Math.cos(2 * Math.PI * i / size)); fft(re, im, false); const m = new Float64Array(size / 2); for (let i = 0; i < size / 2; i++) m[i] = Math.hypot(re[i], im[i]); return m; }
function measure(file) {
	const { x, rate } = read(file); let peak = 0, e = 0, at = 0, best = 0, dc = 0; const w = Math.round(rate * 0.02);
	for (let i = 0; i < x.length; i++) { peak = Math.max(peak, Math.abs(x[i])); dc += x[i]; e += x[i] * x[i]; if (i >= w) e -= x[i - w] * x[i - w]; if (e > best) { best = e; at = i; } }
	let num = 0, den = 0, low = 0; for (let s = 0; s < x.length; s += 2048) spectrum(x, s, 4096).forEach((v, i) => { const p = v * v; num += p * i; den += p; if (i * rate / 4096 < 200) low += p; });
	return { seconds: x.length / rate, peak, loud: 10 * Math.log10(best / w + 1e-12), loudAt: (at - w / 2) / rate, centre: num / den * rate / 4096, low: low / den, dc: dc / x.length };
}
function png(file, w, h, px) {
	const raw = Buffer.alloc((w * 3 + 1) * h); for (let y = 0; y < h; y++) px.copy(raw, y * (w * 3 + 1) + 1, y * w * 3, (y + 1) * w * 3);
	const crc = b => { let c = ~0; for (const v of b) { c ^= v; for (let k = 0; k < 8; k++) c = c & 1 ? (c >>> 1) ^ 0xedb88320 : c >>> 1; } return ~c >>> 0; };
	const part = (t, d) => { const o = Buffer.alloc(12 + d.length); o.writeUInt32BE(d.length, 0); o.write(t, 4); d.copy(o, 8); o.writeUInt32BE(crc(o.subarray(4, 8 + d.length)), 8 + d.length); return o; };
	const head = Buffer.alloc(13); head.writeUInt32BE(w, 0); head.writeUInt32BE(h, 4); head[8] = 8; head[9] = 2;
	fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), part('IHDR', head), part('IDAT', zlib.deflateSync(raw)), part('IEND', Buffer.alloc(0))]));
}
module.exports = { read, measure, spectrum };
if (require.main === module) {
	const [folder, out, ...names] = process.argv.slice(2), W = 300, H = 190, cols = 5, rows = Math.ceil(names.length / cols), px = Buffer.alloc(W * cols * H * rows * 3);
	names.forEach((name, n) => {
		const file = ['effect.', 'bed.', 'music.', ''].map(p => path.join(folder, p + name + '.wav')).find(f => fs.existsSync(f)), m = measure(file), { x, rate } = read(file);
		console.log(`${name.padEnd(22)} ${m.seconds.toFixed(2)} s  peak ${m.peak.toFixed(2)}  loud ${m.loud.toFixed(1)} dB at ${(m.loudAt * 1000).toFixed(0)} ms  centre ${m.centre.toFixed(0)} Hz  below 200 Hz ${(m.low * 100).toFixed(0)}%`);
		const ox = (n % cols) * W, oy = Math.floor(n / cols) * H, size = 1024;
		for (let c = 0; c < W - 6; c++) {
			const s = spectrum(x, Math.floor(c / (W - 6) * x.length) - size / 4, size); let top = 0, i0 = Math.floor(c / (W - 6) * x.length); for (let i = 0; i < x.length / (W - 6); i++) top = Math.max(top, Math.abs(x[i0 + i] || 0));
			for (let y = 0; y < H - 40; y++) { const f = 40 * Math.pow(400, 1 - y / (H - 40)), v = Math.max(0, Math.min(1, (20 * Math.log10(s[Math.min(Math.round(f / rate * size), size / 2 - 1)] + 1e-6) + 40) / 80)), p = ((oy + y) * W * cols + ox + c) * 3; px[p] = 255 * Math.min(1, v * 1.8); px[p + 1] = 255 * Math.max(0, v * 1.6 - 0.5); px[p + 2] = 255 * (v < 0.4 ? v * 1.6 : Math.max(0, v * 2 - 1)); }
			for (let y = 0; y < 34; y++) if (Math.abs(y - 17) / 17 <= top) { const p = ((oy + H - 38 + y) * W * cols + ox + c) * 3; px[p] = 90; px[p + 1] = 220; px[p + 2] = 160; }
		}
	});
	png(out, W * cols, H * rows, px);
}
