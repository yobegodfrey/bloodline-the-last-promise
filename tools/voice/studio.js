// The recording studio: two open voice models that run on this computer, and nothing else.
//   Kokoro-82M (Apache 2.0) speaks a sample in a blend of its base voices. The blend, the pitch and the size of the throat
//   make a voice that belongs to one character only.
//   Chatterbox (MIT) then performs every line in that voice, with as much emotion as the line asks for.
// Needs a folder with node_modules (kokoro-js, @huggingface/transformers, onnxruntime-node), k/ (Kokoro) and c/ (Chatterbox).
'use strict';
// The library cannot read the 16-bit numbers that newer versions of Node bring along. Without them it uses its own.
delete globalThis.Float16Array;
const path = require('path'), fs = require('fs'), { createRequire } = require('module');
const RATE = 24000, START = 6561, STOP = 6562, LAYERS = 30;

class Random {
	constructor(seed) { this.s = seed >>> 0 || 1; }
	next() { this.s = (this.s + 0x6D2B79F5) >>> 0; let t = this.s; t = Math.imul(t ^ t >>> 15, t | 1); t ^= t + Math.imul(t ^ t >>> 7, t | 61); return ((t ^ t >>> 14) >>> 0) / 4294967296; }
}

function hash(text) { let h = 2166136261; for (const c of text) h = Math.imul(h ^ c.charCodeAt(0), 16777619); return h >>> 0; }

/// Plays samples `ratio` times as fast: higher and from a smaller body above 1, deeper and bigger below.
function resample(x, ratio) {
	const n = Math.floor(x.length / ratio), y = new Float32Array(n), W = 12, cut = Math.min(1, 1 / ratio);
	for (let i = 0; i < n; i++) {
		const at = i * ratio, m = Math.floor(at); let sum = 0, norm = 0;
		for (let k = m - W; k <= m + W; k++) {
			if (k < 0 || k >= x.length) continue;
			const d = at - k, a = Math.PI * d * cut, w = 0.5 + 0.5 * Math.cos(Math.PI * d / (W + 1)), g = (Math.abs(d) < 1e-9 ? 1 : Math.sin(a) / a) * w;
			sum += x[k] * g; norm += g;
		}
		y[i] = norm ? sum / norm : 0;
	}
	return y;
}

function writeWav(file, x, rate = RATE) {
	const b = Buffer.alloc(44 + x.length * 2);
	b.write('RIFF', 0); b.writeUInt32LE(36 + x.length * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
	b.writeUInt32LE(rate, 24); b.writeUInt32LE(rate * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(x.length * 2, 40);
	for (let i = 0; i < x.length; i++) b.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(x[i] * 32767))), 44 + i * 2);
	fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, b);
}

function readWav(file) {
	const b = fs.readFileSync(file), n = (b.length - 44) >> 1, x = new Float32Array(n);
	for (let i = 0; i < n; i++) x[i] = b.readInt16LE(44 + i * 2) / 32768;
	return x;
}

class Studio {
	constructor(folder) { this.folder = path.resolve(folder); this.need = createRequire(path.join(this.folder, 'package.json')); }

	async openKokoro() {
		const { KokoroTTS } = this.need('kokoro-js');
		// It brings its own copy of the library.
		const { env } = createRequire(this.need.resolve('kokoro-js'))('@huggingface/transformers');
		env.allowRemoteModels = false; env.localModelPath = this.folder + '/';
		this.kokoro = await KokoroTTS.from_pretrained('k', { dtype: 'fp32', device: 'cpu' });
		this.blends = {};
		const real = this.kokoro.model, me = this;
		this.kokoro.model = input => {
			const row = 256 * Math.min(Math.max(input.input_ids.dims.at(-1) - 2, 0), 509), style = new Float32Array(256);
			for (const [voice, share] of Object.entries(me.blend)) {
				if (!me.blends[voice]) { const b = fs.readFileSync(path.join(me.folder, 'k/voices', voice + '.bin')); me.blends[voice] = new Float32Array(b.buffer, b.byteOffset, b.length / 4); }
				for (let i = 0; i < 256; i++) style[i] += me.blends[voice][row + i] * share;
			}
			input.style.data.set(style);
			return real(input);
		};
	}

	/// Speaks in a blend of base voices, as somebody `shift` times smaller than they are.
	async speak(text, blend, speed = 1, shift = 1) {
		const total = Object.values(blend).reduce((a, b) => a + b, 0);
		this.blend = Object.fromEntries(Object.entries(blend).map(([k, v]) => [k, v / total]));
		const main = Object.entries(blend).sort((a, b) => b[1] - a[1])[0][0];
		const audio = await this.kokoro.generate(text, { voice: main, speed: speed / shift });
		return shift === 1 ? audio.audio : resample(audio.audio, shift);
	}

	/// `where` is webgpu for a graphics card (about 2 s for a line on an RTX 3080), or cpu (about 12 s).
	async openChatterbox(where = 'webgpu', threads = 0) {
		const ort = this.ort = this.need('onnxruntime-node'), { AutoTokenizer, env } = this.need('@huggingface/transformers');
		env.allowRemoteModels = false; env.localModelPath = this.folder + '/';
		this.tokenizer = await AutoTokenizer.from_pretrained('c');
		const open = (name, providers, more = {}) => ort.InferenceSession.create(path.join(this.folder, 'c/onnx', name + '.onnx'), { executionProviders: providers, intraOpNumThreads: threads, logSeverityLevel: 3, ...more });
		const fast = where === 'cpu' ? ['cpu'] : [where, 'cpu'];
		this.embed = await open('embed_tokens', ['cpu']);
		this.encoder = await open('speech_encoder', ['cpu']);
		this.decoder = await open('conditional_decoder', fast, { graphOptimizationLevel: 'basic' });
		// The processor always takes the first step, because a graphics card cannot begin with an empty memory. After that the
		// memory of what was said stays on the card.
		this.first = await open('language_model_fp16', ['cpu']);
		this.language = where === 'cpu' ? this.first : await open('language_model_fp16', fast, { preferredOutputLocation: Object.fromEntries(this.first.outputNames.filter(n => n !== 'logits').map(n => [n, 'gpu-buffer'])) });
	}

	/// Listens to a sample of a voice, once.
	async listen(sample) {
		const r = await this.encoder.run({ [this.encoder.inputNames[0]]: new this.ort.Tensor('float32', sample, [1, sample.length]) });
		const [condition, prompt, speaker, features] = this.encoder.outputNames.map(n => r[n]);
		return { condition, prompt, speaker, features };
	}

	/// Performs a line. `feeling` is 0.25 for calm to about 1.3 for wild, `heat` how freely it is read.
	async perform(text, voice, { feeling = 0.6, heat = 0.75, seed = 1, most = 600, topP = 0.95 } = {}) {
		const { Tensor } = this.ort, int = (list, dims) => new Tensor('int64', BigInt64Array.from(list, BigInt), dims), random = new Random(seed);
		const enc = await this.tokenizer(text), ids = Array.from(enc.input_ids.data, Number);
		const tune = new Tensor('float32', new Float32Array([feeling]), [1]);
		let e = (await this.embed.run({ input_ids: int(ids, [1, ids.length]), position_ids: int(ids.map((t, i) => t >= START ? 0 : i - 1), [1, ids.length]), exaggeration: tune }))[this.embed.outputNames[0]];
		const width = e.dims[2], c = voice.condition, all = new Float32Array(c.data.length + e.data.length);
		all.set(c.data); all.set(e.data, c.data.length);
		let input = new Tensor('float32', all, [1, c.dims[1] + e.dims[1], width]), length = input.dims[1];
		const names = this.language.inputNames.filter(n => n.startsWith('past')), outs = this.language.outputNames.filter(n => n !== 'logits');
		const type = this.pastType || (this.pastType = this.language.inputMetadata ? (this.language.inputMetadata.find(m => m.name === names[0]) || {}).type || 'float32' : 'float32');
		const past = {}; for (const n of names) past[n] = new Tensor(type, type === 'float16' ? new Uint16Array(0) : new Float32Array(0), [1, 16, 0, 64]);
		const said = [], seen = new Set([START]);
		for (let i = 0; i < most; i++) {
			const r = await (i === 0 ? this.first : this.language).run({ inputs_embeds: input, attention_mask: int(new Array(length).fill(1), [1, length]), ...past });
			const l = r.logits, size = l.dims[2], from = (l.dims[1] - 1) * size, logits = l.type === 'float16' ? Float32Array.from(l.data.subarray(from, from + size), h => half(h)) : l.data.slice(from, from + size);
			for (const t of seen) logits[t] = logits[t] < 0 ? logits[t] * 1.2 : logits[t] / 1.2;
			const next = pick(logits, heat, topP, random);
			names.forEach((n, k) => { if (past[n].location === 'gpu-buffer') past[n].dispose(); past[n] = r[outs[k]]; });
			if (next === STOP) break;
			said.push(next); seen.add(next); length++;
			if (i === most - 1) { for (const n of names) if (past[n].location === 'gpu-buffer') past[n].dispose(); return null; }
			input = (await this.embed.run({ input_ids: int([next], [1, 1]), position_ids: int([i + 1], [1, 1]), exaggeration: tune }))[this.embed.outputNames[0]];
		}
		for (const n of names) if (past[n].location === 'gpu-buffer') past[n].dispose();
		const prompt = Array.from(voice.prompt.data, Number), speech = prompt.concat(said.filter(t => t < START));
		const wave = (await this.decoder.run({ speech_tokens: int(speech, [1, speech.length]), speaker_embeddings: voice.speaker, speaker_features: voice.features }))[this.decoder.outputNames[0]];
		return { wave: Float32Array.from(wave.data), tokens: said.length };
	}
}

function half(h) { const s = h >> 15 ? -1 : 1, e = h >> 10 & 31, m = h & 1023; return e === 31 ? (m ? NaN : s * Infinity) : e ? s * 2 ** (e - 15) * (1 + m / 1024) : s * 2 ** -14 * (m / 1024); }

function pick(logits, heat, topP, random) {
	let top = -Infinity; for (const v of logits) if (v > top) top = v;
	const kept = []; let sum = 0;
	// Anything twenty times less likely than the best choice is a slip of the tongue.
	for (let i = 0; i < logits.length; i++) { const p = Math.exp((logits[i] - top) / heat); if (p > 0.05) { kept.push([i, p]); sum += p; } }
	kept.sort((a, b) => b[1] - a[1]);
	let run = 0, end = 0; while (end < kept.length && run < topP * sum) run += kept[end++][1];
	let r = random.next() * run; for (let i = 0; i < end; i++) if ((r -= kept[i][1]) <= 0) return kept[i][0];
	return kept[0][0];
}

module.exports = { Studio, resample, writeWav, readWav, hash, Random, RATE };
