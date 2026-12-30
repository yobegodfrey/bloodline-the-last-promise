// Builds sound effects and music as WAV files. Run from the project folder, all or some by name:
//   node tools/audio/build.js <folder> effects [name ...]
//   node tools/audio/build.js <folder> music [theme ...]
// Then pack them for the game: Godot --headless --path . --script res://tools/pack_audio.gd -- <folder>
'use strict';
const path = require('path'), fs = require('fs');
const { Dsp, hash, writeWav } = require('./dsp.js');
const [folder, what, ...names] = process.argv.slice(2);
fs.mkdirSync(folder, { recursive: true });
const wanted = id => !names.length || names.includes(id);
if (what === 'effects') {
	const { LIST, BEDS } = require('./effects.js');
	for (const id in LIST) {
		if (!wanted(id)) continue;
		const [db, takes, make] = LIST[id];
		for (let k = 0; k < takes; k++) {
			const d = new Dsp(44100, hash(id) + k * 977);
			// Small speakers play nothing below 200 Hz, so whatever lives down there gets some edge as well.
			const raw = d.high(make(d, k), 28), edge = d.high(d.drive(d.gain(d.low(Float32Array.from(raw), 260), 1 / (d.peak(raw) + 1e-9)), 4), 330), top = d.peak(raw);
			const x = d.finish(d.mix([raw, 1], [edge, 0.28 * top]), db);
			writeWav(path.join(folder, `effect.${id}${k ? '_' + (k + 1) : ''}.wav`), [x], 44100);
		}
	}
	for (const id in BEDS) {
		if (!wanted(id)) continue;
		const [seconds, db, make] = BEDS[id];
		const sides = [0, 1].map(k => { const d = new Dsp(32000, hash(id) + k * 31); return d.loop(d.high(make(d, k, seconds * 1.12), 30), seconds); });
		const d = new Dsp(32000, 1), level = Math.pow(10, db / 20) / Math.sqrt(sides.reduce((e, x) => e + x.reduce((a, v) => a + v * v, 0) / x.length, 0) / 2);
		writeWav(path.join(folder, `bed.${id}.wav`), sides.map(x => d.gain(x, level)), 32000);
	}
} else {
	require('./music.js').build(folder, wanted);
}
