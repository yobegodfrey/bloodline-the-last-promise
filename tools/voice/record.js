// The recording session. Every line is performed, listened to by a speech recogniser (Whisper, only for checking) and, if a
// word is missing or invented, performed again. The best take is kept.
'use strict';
const path = require('path'), fs = require('fs');
const S = require('./studio.js'), cast = require('./cast.js'), { MOODS, RUN_UP } = require('./lines.js'), { finish, split, trim, mouth } = require('./finish.js'), { describe } = require('./measure.js');

const clean = t => t.toLowerCase().replace(/ma-?bullet|my bullet|ma'?am bullet|mabulet/g, 'mabullet').replace(/oh-?koro|okoro/g, 'okoro').replace(/missus|mrs\.?/g, 'mrs').replace(/mister|mr\.?/g, 'mr').replace(/\bok(ay)?\b/g, 'ok').replace(/['’]/g, '').replace(/[^a-z0-9 ]/g, ' ')
	.replace(/\b(\d+)\b/g, (m, n) => words(+n)).replace(/ /g, '');
const ONES = 'zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen'.split(' '), TENS = '- - twenty thirty forty fifty sixty seventy eighty ninety'.split(' ');
function words(n) { return n < 20 ? ONES[n] : n < 100 ? TENS[n / 10 | 0] + (n % 10 ? ONES[n % 10] : '') : n < 1000 ? ONES[n / 100 | 0] + 'hundred' + (n % 100 ? words(n % 100) : '') : words(n / 1000 | 0) + 'thousand' + (n % 1000 ? words(n % 1000) : ''); }
/// 1 when every letter fits, 0 when nothing does.
function likeness(a, b) {
	a = clean(a); b = clean(b); if (!a.length) return b.length ? 0 : 1; let row = Array.from({ length: b.length + 1 }, (_, i) => i);
	for (let i = 1; i <= a.length; i++) { const next = [i]; for (let k = 1; k <= b.length; k++) next[k] = Math.min(row[k] + 1, next[k - 1] + 1, row[k - 1] + (a[i - 1] !== b[k - 1])); row = next; }
	return Math.max(0, 1 - row[b.length] / a.length);
}

function quieten(x) { let p = 0.9; for (const v of x) p = Math.max(p, Math.abs(v)); return x.map(v => v * 0.9 / p); }

async function openEars(studio) {
	const { pipeline, env } = studio.need('@huggingface/transformers'); env.allowRemoteModels = false; env.localModelPath = studio.folder + '/';
	studio.ears = await pipeline('automatic-speech-recognition', 'w', { dtype: 'fp32', device: 'cpu' });
}
async function hear(studio, wave) {
	const x = S.resample(wave, 1.5), padded = new Float32Array(Math.max(x.length + 8000, 24000)); padded.set(x, 4000);
	return (await studio.ears(padded)).text.trim();
}

/// Records `lines` into `folder`. `tries` is the most takes for one line.
async function record(studio, lines, folder, { tries = 4, log = () => {}, redo = false, stop = () => false } = {}) {
	const voices = {}, book = path.join(folder, 'book.json'), notes = fs.existsSync(book) ? JSON.parse(fs.readFileSync(book)) : {};
	for (const line of lines) {
		if (stop()) break;
		const c = cast[line.speaker], key = JSON.stringify([line.said, line.mood, c.blend, c.speed, c.shift, c.feeling, c.sample]);
		if (!redo && notes[line.file] && notes[line.file].key === key && fs.existsSync(path.join(folder, 'raw', line.file + '.wav'))) continue;
		if (!voices[line.speaker]) {
			for (const k in voices) delete voices[k];
			const sample = await studio.speak(c.sample, c.blend, c.speed, c.shift); let p = 0; for (const v of sample) p = Math.max(p, Math.abs(v)); for (let i = 0; i < sample.length; i++) sample[i] *= 0.8 / p;
			voices[line.speaker] = { heard: await studio.listen(sample), pitch: describe(sample).pitch };
		}
		const { heard, pitch } = voices[line.speaker], feeling = Math.max(0.25, Math.min(1.05, c.feeling * 0.85 + MOODS[line.mood] * 0.8 + (line.kind ? 0.1 : 0)));
		const expected = clean(line.said).length / 11 + 0.5; let best = null;
		for (let n = 0; n < tries; n++) {
			const take = await studio.perform(RUN_UP[line.said] ? `${RUN_UP[line.said]} ${line.said}` : line.said, heard, { feeling: Math.max(0.25, feeling * (1 - 0.18 * (n % 5))), heat: c.heat * (n > 1 ? 0.85 : 1), seed: S.hash(line.file) + n * 7919, most: Math.ceil(Math.max(4, expected * 3.2) * 25) });
			if (!take) continue;
			let wave = trim(take.wave);
			if (RUN_UP[line.said]) { const parts = split(wave, 0.18); if (parts.length < 2) continue; wave = trim(parts.pop()); }
			const d = describe(wave), wordless = line.cut || line.kind === 'laugh' || line.kind === 'fall';
			const text = wordless ? '' : await hear(studio, wave); let score = wordless ? 1 : likeness(line.said, text);
			if (line.cut) score = Math.min(1, split(wave).length / 2);
			// Dragging, gabbling, silence or somebody else's voice all count against a take.
			if (d.seconds > expected * 2.1 || d.seconds < expected * 0.38) score -= 0.25;
			if (d.voiced < 0.1 || d.level < -45) score -= 0.5;
			// Finishing can bring the pitch back a little, but not all the way.
			if (d.pitch) score -= 0.5 * Math.max(0, Math.abs(Math.log2(d.pitch / pitch)) - (line.kind ? 0.75 : 0.45));
			if (!best || score > best.score) best = { score, text, wave, seed: n, seconds: d.seconds, pitch: d.pitch };
			if (score >= (n ? 0.93 : 0.97)) break;
		}
		if (!best) { log('nothing for', line.file); continue; }
		S.writeWav(path.join(folder, 'raw', line.file + '.wav'), quieten(best.wave));
		notes[line.file] = { key, said: line.said, heard: best.text, score: +best.score.toFixed(3), take: best.seed, seconds: +best.seconds.toFixed(2), pitch: Math.round(best.pitch), own: Math.round(pitch) };
		fs.writeFileSync(book, JSON.stringify(notes));
		log(line.file, best.score.toFixed(2), 'take', best.seed, best.seconds.toFixed(1) + 's', best.pitch.toFixed(0) + 'Hz', best.score < 0.97 && best.text ? '<' + best.text + '>' : '');
	}
	return notes;
}

module.exports = { record, openEars, hear, likeness };
