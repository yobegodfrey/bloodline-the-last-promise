// Records everything that is spoken, and prepares it for the game. Run from the project folder:
//   node tools/voice/build.js record <studio> <takes> [webgpu|cpu]     performs what is missing or has changed
//   node tools/voice/build.js finish <takes> <out> [--part]            finished WAV files, and data/voice/voices.json
//   Godot --headless --path . --script res://tools/pack_voice.gd -- <out>   packs them into assets/voice
// <studio> holds the models: see studio.js. Everything runs on this computer; no text leaves it.
'use strict';
const fs = require('fs'), path = require('path');
const { story, fight } = require('./lines.js'), cast = require('./cast.js'), S = require('./studio.js'), { finish, split, mouth } = require('./finish.js');
const [what, a, b, c] = process.argv.slice(2);
/// Loudness in decibels. Shouts stand out of a fight, quiet words stay quiet.
const LEVEL = { story: -20, words: -19, sounds: -20 }, MOODS = { tender: -1.5, sad: -1, angry: 1, shocked: 1, laughing: 0.5 };
const FEWEST = 2;

async function record() {
	const { Studio } = S, { record, openEars } = require('./record.js'), studio = new Studio(a);
	await studio.openKokoro(); await studio.openChatterbox(c || 'webgpu'); await openEars(studio);
	const by = (x, y) => (x.speaker < y.speaker ? -1 : x.speaker > y.speaker ? 1 : 0);
	const notes = await record(studio, [...story().sort(by), ...fight().sort(by)], b, { log: console.log });
	console.log('To be listened to:', Object.entries(notes).filter(([, n]) => n.score < 0.85).map(([k, n]) => `${k}: "${n.said}" was heard as "${n.heard}"`));
	process.exit();
}

function prepare(takes, out, isPart) {
	const notes = JSON.parse(fs.readFileSync(path.join(takes, 'book.json'))), list = { story: {}, fight: {} }, missing = [];
	const load = line => { const file = path.join(takes, 'raw', line.file + '.wav'); if (!notes[line.file] || !fs.existsSync(file)) { missing.push(line.file); return null; } return S.readWav(file); };
	const second = x => +(x.length / S.RATE).toFixed(2);
	for (const line of story()) {
		const raw = load(line); if (!raw) continue;
		const y = finish(raw, cast[line.speaker].after, line.file, LEVEL.story + (MOODS[line.mood] || 0), { ...notes[line.file], room: line.mood === 'angry' || line.mood === 'shocked' ? 1.3 : 1.18 });
		S.writeWav(path.join(out, line.file.replace('/', '.') + '.wav'), y);
		list.story[line.id] = { file: line.file, speaker: line.speaker, text: line.text, seconds: second(y), mouth: mouth(y) };
	}
	for (const line of fight()) {
		const raw = load(line); if (!raw) continue;
		const kinds = (list.fight[line.speaker] = list.fight[line.speaker] || {}), takesOf = (kinds[line.kind] = kinds[line.kind] || []), { after } = cast[line.speaker], note = { ...notes[line.file], room: 1.35 };
		// Several cries were asked for in one breath.
		let pieces = [raw]; if (line.cut) { pieces = split(raw).filter(p => p.length < 1.1 * S.RATE).slice(0, 4); if (!pieces.length) pieces = [raw]; }
		pieces.forEach((piece, i) => {
			const file = line.cut ? `${line.file}${'abcd'[i]}` : line.file, y = finish(piece, { ...after, hall: 0 }, file, line.cut || line.kind === 'fall' ? LEVEL.sounds : LEVEL.words, note);
			S.writeWav(path.join(out, file.replace('/', '.') + '.wav'), y);
			takesOf.push([file, ['shout', 'heavy', 'hurt', 'roll', 'fall', 'laugh'].includes(line.kind) ? '' : line.text, second(y)]);
		});
	}
	if (missing.length) console.log(`${missing.length} recordings are missing${isPart ? '' : ', nothing written'}:`, missing.slice(0, 8).join(', '));
	if (missing.length && !isPart) process.exit(1);
	for (const [who, kinds] of Object.entries(list.fight)) for (const kind of ['shout', 'hurt', 'taunt']) if (!isPart && (kinds[kind] || []).length < FEWEST) console.log(`${who} has only ${(kinds[kind] || []).length} of ${kind}`);
	fs.mkdirSync('data/voice', { recursive: true });
	fs.writeFileSync('data/voice/voices.json', '{\n"story": {\n' + Object.entries(list.story).map(([k, v]) => `${JSON.stringify(k)}: ${JSON.stringify(v)}`).join(',\n') + '\n},\n"fight": {\n' + Object.entries(list.fight).map(([k, v]) => `${JSON.stringify(k)}: ${JSON.stringify(v)}`).join(',\n') + '\n}\n}\n');
	const all = [...Object.values(list.story).map(l => l.seconds), ...Object.values(list.fight).flatMap(k => Object.values(k).flat().map(t => t[2]))];
	console.log(`${Object.keys(list.story).length} lines and ${all.length - Object.keys(list.story).length} cries, ${(all.reduce((x, y) => x + y, 0) / 60).toFixed(1)} minutes`);
}

if (what === 'record') record(); else if (what === 'finish') prepare(a, b, process.argv.includes('--part')); else console.log('record or finish?');
