// Recipes for every sound effect. Each one is a function that gets the workbench `d` (see dsp.js) and the number of the
// take, and returns a mono sound. `LIST` names them: [loudness in dB, takes, recipe].
'use strict';
const V = { ah: [730, 1090, 2440, 3400], uh: [600, 1000, 2400, 3300], oh: [480, 840, 2400, 3300], eh: [560, 1760, 2500, 3500], oo: [330, 870, 2240, 3200], ee: [300, 2250, 3000, 3600], mm: [260, 950, 2200, 3000] };
const sin = Math.sin, PI = Math.PI;

// --- Building blocks

/** Air torn by something fast. `peak` is where in its flight it passes the ear. */
function whoosh(d, seconds, from, to, { q = 1.6, peak = 0.42, body = 0.5, flutter = 0, hiss = 0.3 } = {}) {
	const bend = t => { const u = t < peak ? t / peak : 1 - (t - peak) / (1 - peak) * 0.62; return from * Math.pow(to / from, sin(u * PI / 2)); };
	const swell = t => { const u = t < peak ? t / peak : 1 - (t - peak) / (1 - peak); return Math.pow(Math.max(sin(u * PI / 2), 0), t < peak ? 2.4 : 1.7); };
	const air = d.gain(d.svf(d.noise(seconds), bend, q), 2.2 * Math.sqrt(q));
	const low = d.gain(d.svf(d.noise(seconds), t => bend(t) * 0.36, 1.1), 2.0);
	const thin = d.high(d.noise(seconds), 5500);
	const w = 2 * PI * flutter * seconds;
	return d.shape(d.mix([air, 1], [low, body], [thin, hiss * 0.3]), t => swell(t) * (1 - (flutter ? 0.35 * (0.5 + 0.5 * sin(w * t)) : 0)));
}
/** The dull weight of a blow: a pitch that drops at once, pushed hard. */
const thump = (d, seconds, from, to, drive = 2) => d.decay(d.drive(d.sweep(seconds, from, to, seconds * 0.12), drive), seconds * 0.9, 0.0015);
const click = (d, f, ms = 4, q = 0.8) => d.decay(d.gain(d.band(d.noise(ms / 250 + 0.004), f, q), 3), ms / 250, 0.0002);
/** Hand or boot on cloth and muscle. */
function smack(d, tone, ms = 26) { const x = d.mix([d.decay(d.gain(d.band(d.noise(0.09), tone, 0.9), 3), ms / 250, 0.0004), 1]); return d.mix([x, 1], [x, 0.4, d.r.in(0.006, 0.011)], [click(d, tone * 2.6, 5), 0.6]); }
/** Something wet giving way. */
function tear(d, seconds, from, to, rate = 75) {
	let gate = 0, goal = 0; const x = d.noise(seconds);
	for (let i = 0; i < x.length; i++) { if (d.r.next() < rate / d.rate) goal = d.r.in(0.1, 1); gate += (goal - gate) * 0.012; goal *= 1 - 9 / d.rate; x[i] *= gate; }
	return d.gain(d.shape(d.svf(x, t => from * Math.pow(to / from, t), 0.9), t => Math.min(t / 0.03, 1) * Math.pow(1 - t, 1.5)), 3.5);
}
/** Bone and wood: a few dry cracks close together. */
const crack = (d, count, f, spread) => d.grains(spread, count, (e, i) => e.modal(0.05, [[f * e.r.in(0.7, 1.5), 1, 0.03], [f * 2.3, 0.6, 0.02], [f * 3.9, 0.4, 0.012]], 0.1), 1.1);
/** Steel. `f` is its lowest note; blades are thin and ring high, plates are full of low partials. */
function steel(d, f, ring, kind = 'blade') {
	const rows = kind === 'blade' ? [[1, 0.5, 1], [2.76, 1, 0.9], [5.4, 0.9, 0.62], [8.93, 0.6, 0.4], [13.34, 0.4, 0.25], [2.81, 0.6, 0.8], [5.62, 0.5, 0.5]]
		: kind === 'plate' ? [[1, 1, 1], [1.41, 0.8, 0.9], [2.09, 0.8, 0.7], [2.92, 0.6, 0.55], [3.7, 0.6, 0.45], [5.1, 0.5, 0.35], [6.8, 0.4, 0.25], [9.2, 0.3, 0.15]]
			: [[1, 1, 1], [2, 0.6, 0.8], [2.98, 0.55, 0.6], [4.2, 0.4, 0.45], [5.4, 0.3, 0.3]];
	const partials = rows.map(([m, a, t]) => [f * m, a, ring * t]);
	// A struck blade is full of short, crowded partials around the few that go on ringing.
	if (kind === 'blade') for (let i = 0; i < 16; i++) { const m = d.r.in(1.6, 11); partials.push([f * m, d.r.in(0.12, 0.42), ring * d.r.in(0.08, 0.34)]); }
	return d.modal(ring * 1.05, partials, 0.012);
}
/** One blade meeting another: a hard click, both of them ringing, and the edges sliding for a moment. */
function clash(d, f, ring, slide = 0.5) {
	const scrape = d.shape(d.svf(d.noise(0.13), t => 3200 + 4200 * t, 3), t => (1 - t) ** 2);
	return d.mix([click(d, 5200, 3), 1.6], [steel(d, f, ring), 0.5], [steel(d, f * 1.19, ring * 0.8), 0.42, 0.0025], [scrape, slide * 1.4, 0.004], [thump(d, 0.09, 420, 140), 0.55]);
}
const shard = (f, t60) => e => { const g = e.r.near(f, 0.55); return e.modal(t60 * 1.1, [[g, 1, t60], [g * 2.31, 0.6, t60 * 0.6], [g * 3.7, 0.4, t60 * 0.4]]); };
const small = (d, x, amount = 0.35) => d.wet(x, amount, 0.22, { dark: 6500 });
const hall = (d, x, amount = 0.6, seconds = 0.9) => d.wet(x, amount, seconds, { dark: 4200, early: [0.013, 0.021, 0.034, 0.047], pre: 0.012 });
/** Between houses: single echoes come back from walls down the street. */
function street(d, x, amount = 0.5) {
	const far = d.low(Float32Array.from(x), 2100);
	return d.wet(d.mix([x, 1], [far, amount * 0.42, d.r.near(0.092, 0.1)], [far, amount * 0.3, d.r.near(0.171, 0.1)], [far, amount * 0.17, d.r.near(0.29, 0.1)]), amount * 0.8, 1.1, { dark: 2600, pre: 0.03, early: [0.041, 0.066] });
}
/** Far away: no highs left, and more space than sound. */
const distant = (d, x, cut = 1500, seconds = 1.6) => d.wet(d.low(x, cut), 1.6, seconds, { dark: 1700, pre: 0.05, early: [0.06, 0.09, 0.13] });
/** A gun: the shock at the muzzle, its bark, the push behind it, and its action. `spec` tells them apart. */
function shot(d, { snap = 1, bark = 700, barkMs = 60, body = [210, 62], bodyMs = 120, bodyGain = 1, air = 0.35, airCut = 1800, drive = 2.4 }) {
	const front = d.decay(d.high(d.noise(0.03), 1600), 0.014, 0.00005);
	const voice = d.decay(d.gain(d.band(d.noise(barkMs / 1000 * 3), bark, 0.55), 2.6), barkMs / 1000 * 2.4, 0.0003);
	const push = thump(d, bodyMs / 1000 * 1.6, body[0], body[1], 2.6);
	const gas = d.decay(d.svf(d.noise(air * 1.4), t => airCut * Math.pow(0.16, t), 0.6, 'low'), air, 0.004);
	const x = d.mix([front, 1 * snap], [voice, 1.5], [push, 0.8 * bodyGain], [gas, 0.75]);
	const pushed = d.drive(d.gain(x, 1 / d.peak(x)), drive);
	// The crack goes on top once everything else has been squeezed, or the push would swallow it.
	const crackle = d.decay(d.band(d.noise(0.05), 3100, 0.5), 0.032, 0.00005);
	return d.biquad(d.biquad(d.mix([pushed, 1], [front, 1.3 * snap], [crackle, 2.4 * snap]), 'peak', 2300, 0.7, 5), 'lowshelf', 120, 0.7, -3.5);
}
/** Small parts of a gun: [time, note, how hard]. */
const action = (d, rows) => d.mix(...rows.map(([at, f, g, ring = 0.05]) => [d.mix([steel(d, f, ring, 'bar'), 0.5], [click(d, f * 1.5, 5), 1], [thump(d, 0.03, f * 0.22, f * 0.12), 0.45]), g, at]));
const cloth = (d, seconds, g = 1) => d.shape(d.gain(d.svf(d.noise(seconds), t => 900 + 1500 * sin(PI * t), 0.7), g), t => sin(PI * t) ** 1.6 * (0.55 + 0.45 * sin(t * 40 + sin(t * 23) * 3)));
/** A foot: heel, then the ball of the foot, then what the ground does. */
function foot(d, heel, ball, ground, gap = 0.045) { const at = d.r.near(gap, 0.25); return d.mix([thump(d, 0.05, d.r.near(heel, 0.12), heel * 0.55, 1.4), 1], [thump(d, 0.045, d.r.near(ball, 0.12), ball * 0.6, 1.3), 0.6, at], [ground, 1]); }
const chime = (d, notes, step, ring = 0.7) => d.mix(...notes.map((f, i) => [d.mix([steel(d, f, ring, 'bar'), 0.6], [d.decay(d.sweep(ring, f, f, 1), ring, 0.004), 0.7]), 1, i * step]));
const throat = (d, seconds, a, b, vowels, o) => d.voice(seconds, t => a + (b - a) * Math.pow(t, 0.7), vowels.map(v => V[v]), o);
/** Rough low strings, for signals that should feel like the music. */
function growl(d, seconds, f, g = 4) { const x = d.mix([d.sweep(seconds, f * 1.01, f, 0.05, 'saw'), 0.5], [d.sweep(seconds, f * 1.507, f * 1.5, 0.05, 'saw'), 0.4], [d.sweep(seconds, f * 0.5, f * 0.5, 1), 0.5]); return d.decay(d.low(d.drive(d.high(x, 70), g), 2800), seconds, 0.003); }
const sign = (d, seconds, a, b, vowels, rough = 0.12, tract = 0.92) => throat(d, seconds, a, b, vowels, { rough, breath: 0.35, attack: 0.05, release: 0.5, tract });

// --- The list
const L = {};
const def = (id, db, takes, make) => { L[id] = [db, takes, make]; };

// Air. Peaks lie early, so that they fall on the frame of the blow.
def('swing_katana', -21, 4, d => d.mix([whoosh(d, d.r.near(0.17, 0.12), 900, d.r.near(4300, 0.12), { q: 2.6, peak: 0.36, body: 0.25, hiss: 0.9 }), 1], [d.shape(steel(d, d.r.near(3100, 0.05), 0.22), t => sin(PI * Math.min(t * 2, 1))), 0.035]));
def('swing_katana_heavy', -18, 3, d => d.mix([whoosh(d, d.r.near(0.3, 0.1), 420, d.r.near(3300, 0.1), { q: 2.1, peak: 0.4, body: 0.6, hiss: 0.9 }), 1], [whoosh(d, 0.2, 1500, 6400, { q: 3, peak: 0.5, body: 0, hiss: 0.6 }), 0.4, 0.04], [d.shape(steel(d, d.r.near(2500, 0.05), 0.5), t => sin(PI * Math.min(t * 1.6, 1))), 0.06, 0.03]));
def('swing_axe', -18.5, 4, d => whoosh(d, d.r.near(0.27, 0.1), 130, d.r.near(720, 0.14), { q: 1.2, peak: 0.4, body: 1.3, flutter: 22, hiss: 0.15 }));
def('swing_axe_heavy', -15.5, 3, d => d.mix([whoosh(d, d.r.near(0.42, 0.08), 130, d.r.near(760, 0.12), { q: 1.1, peak: 0.4, body: 1.1, flutter: 17, hiss: 0.2 }), 1], [d.shape(d.sweep(0.36, 74, 104, 0.2), t => sin(PI * t) ** 2), 0.22, 0.03]));
def('swing_knives', -23, 4, d => whoosh(d, d.r.near(0.095, 0.14), 2300, d.r.near(7200, 0.1), { q: 2.4, peak: 0.38, body: 0.1, hiss: 1 }));
def('swing_knives_heavy', -20.5, 3, d => d.mix([whoosh(d, 0.1, 1900, d.r.near(6600, 0.1), { q: 2.2, peak: 0.4, body: 0.15, hiss: 1 }), 1], [whoosh(d, 0.11, 2300, d.r.near(7600, 0.1), { q: 2.4, peak: 0.4, body: 0.1, hiss: 1 }), 0.95, d.r.near(0.06, 0.2)]));
def('swing_fist', -23, 4, d => d.mix([whoosh(d, d.r.near(0.15, 0.12), 260, d.r.near(1150, 0.14), { q: 1.1, peak: 0.45, body: 0.6, hiss: 0.1 }), 1], [cloth(d, 0.13), 0.5, 0.01]));
def('swing_blunt', -20, 4, d => whoosh(d, d.r.near(0.24, 0.1), 180, d.r.near(980, 0.14), { q: 1.4, peak: 0.44, body: 0.9, flutter: 26, hiss: 0.15 }));
def('swing_blade', -21, 4, d => whoosh(d, d.r.near(0.2, 0.12), 620, d.r.near(3000, 0.14), { q: 2, peak: 0.42, body: 0.4, hiss: 0.6 }));
def('swing_heavy', -17, 3, d => whoosh(d, d.r.near(0.38, 0.1), 140, d.r.near(800, 0.14), { q: 1.1, peak: 0.42, body: 1, flutter: 15, hiss: 0.1 }));

// Blades and bullets in people.
const cut = (d, { edge = 6500, wet = 0.14, wetTone = [3600, 900], weight = [230, 70], ms = 110, ring = 0, bone = 0, g = 1 }) => small(d, d.mix(
	[d.decay(d.svf(d.noise(0.07), t => edge * Math.pow(0.45, t), 1.1), 0.045, 0.0003), 2.2], [tear(d, wet, wetTone[0], wetTone[1]), 1.1, 0.008], [thump(d, ms / 1000, weight[0], weight[1], 2.4), 1.15 * g],
	...(ring ? [[steel(d, d.r.near(2300, 0.06), ring), 0.11]] : []), ...(bone ? [[crack(d, 4, 1300, 0.05), bone, 0.012]] : [])), 0.22);
def('hit_katana', -15.5, 4, d => cut(d, { edge: d.r.near(7600, 0.1), wet: d.r.near(0.13, 0.2), ms: 95, ring: 0.3 }));
def('hit_katana_heavy', -12.5, 3, d => cut(d, { edge: 6800, wet: 0.3, wetTone: [3000, 600], weight: [200, 48], ms: 190, ring: 0.6, bone: 0.35, g: 1.25 }));
def('hit_axe', -14, 4, d => cut(d, { edge: d.r.near(3000, 0.12), wet: 0.17, wetTone: [1700, 420], weight: [180, 50], ms: 170, bone: 0.9, g: 1.35 }));
def('hit_axe_heavy', -11, 3, d => cut(d, { edge: 2500, wet: 0.36, wetTone: [1500, 300], weight: [150, 34], ms: 330, bone: 1.3, g: 1.7 }));
def('hit_knives', -15.5, 4, d => cut(d, { edge: d.r.near(8600, 0.1), wet: d.r.near(0.075, 0.2), wetTone: [4600, 1600], weight: [300, 105], ms: 55, g: 0.8 }));
def('hit_knives_heavy', -14.5, 3, d => d.mix([cut(d, { edge: 8200, wet: 0.09, wetTone: [4200, 1400], weight: [280, 90], ms: 60 }), 1], [cut(d, { edge: 7600, wet: 0.17, wetTone: [3600, 900], weight: [240, 70], ms: 95 }), 1.1, d.r.near(0.065, 0.12)]));
def('hit_pistol', -16.5, 3, d => small(d, d.mix([smack(d, 1500, 16), 1.2], [tear(d, 0.1, 2600, 900), 0.8, 0.004], [thump(d, 0.09, 260, 80), 1]), 0.2));
def('hit_rifle', -17, 4, d => small(d, d.mix([smack(d, 2100, 12), 1.3], [tear(d, 0.07, 3400, 1300), 0.7, 0.003], [thump(d, 0.06, 320, 110), 0.9]), 0.2));
def('hit_shotgun', -12, 3, d => small(d, d.mix([smack(d, 1100, 34), 1.2], [smack(d, 1500, 20), 0.8, 0.007], [tear(d, 0.28, 2200, 420), 1.1, 0.01], [thump(d, 0.26, 190, 44), 1.5], [crack(d, 5, 1100, 0.06), 0.5, 0.01]), 0.3));
def('hit_armour', -14, 4, d => small(d, d.mix([steel(d, d.r.near(410, 0.09), 0.5, 'plate'), 0.32], [click(d, 3400, 4), 1.4], [thump(d, 0.09, 260, 95), 0.9]), 0.4));
def('hit_fury', -12.5, 2, d => hall(d, d.mix([cut(d, { edge: 7000, wet: 0.2, weight: [210, 44], ms: 220, ring: 0.5, g: 1.4 }), 1], [d.decay(d.svf(d.noise(0.5), t => 700 + 5200 * (1 - t) ** 3, 5), 0.4), 0.5], [d.decay(d.sweep(0.45, 1320, 330, 0.09), 0.4), 0.18]), 0.4, 0.6));
// Fists, boots and whatever else they bring, on Mabullet.
def('hit_fist', -15.5, 4, d => small(d, d.mix([smack(d, d.r.near(1050, 0.16), 22), 1.3], [thump(d, 0.085, d.r.near(210, 0.1), 72, 2), 1.2], [cloth(d, 0.08), 0.4]), 0.2));
def('hit_kick', -13.5, 3, d => small(d, d.mix([smack(d, d.r.near(720, 0.14), 34), 1.2], [thump(d, 0.16, 165, 48, 2.4), 1.5], [cloth(d, 0.12), 0.5, 0.01]), 0.25));
// Mabullet's bare hands: the same leather and bone as anybody's, with more weight behind it.
def('swing_fists', -22.5, 4, d => d.mix([whoosh(d, d.r.near(0.13, 0.12), 300, d.r.near(1500, 0.14), { q: 1.2, peak: 0.42, body: 0.55, hiss: 0.18 }), 1], [cloth(d, 0.12), 0.55, 0.01]));
def('swing_fists_heavy', -19.5, 3, d => d.mix([whoosh(d, d.r.near(0.2, 0.1), 190, d.r.near(980, 0.14), { q: 1.1, peak: 0.42, body: 0.8, hiss: 0.12 }), 1.1], [cloth(d, 0.2), 0.7, 0.01]));
def('hit_fists', -14.5, 5, d => small(d, d.mix([smack(d, d.r.near(1250, 0.2), 20), 1.4], [thump(d, 0.1, d.r.near(225, 0.12), 66, 2.4), 1.4], [crack(d, 2, 1500, 0.03), 0.35, 0.004], [cloth(d, 0.08), 0.3]), 0.2));
def('hit_fists_heavy', -12, 3, d => small(d, d.mix([smack(d, d.r.near(820, 0.14), 34), 1.4], [thump(d, 0.24, 175, 42, 3), 1.8], [crack(d, 4, 1100, 0.06), 0.6, 0.006]), 0.3));
def('draw_fists', -21, 2, d => small(d, d.mix([crack(d, 5, 1700, 0.12), 1], [cloth(d, 0.16), 0.7, 0.06], [smack(d, 900, 16), 0.5, 0.17]), 0.25));
def('finish_fists', -8.5, 1, d => hall(d, d.mix([smack(d, 620, 46), 1.4], [thump(d, 0.55, 150, 30, 3.4), 2], [crack(d, 8, 900, 0.1), 1, 0.01], [d.decay(d.low(d.noise(0.4), 600), 0.34), 0.6]), 0.4, 1.1));
def('hit_blunt', -13.5, 3, d => small(d, d.mix([smack(d, 800, 26), 1], [d.modal(0.12, [[310, 1, 0.09], [690, 0.7, 0.06], [1240, 0.4, 0.04]], 0.1), 0.45], [thump(d, 0.17, 175, 52, 2.4), 1.4], [crack(d, 3, 1200, 0.04), 0.5, 0.008]), 0.25));
def('hit_blade', -14.5, 3, d => cut(d, { edge: 6000, wet: 0.15, weight: [220, 64], ms: 105, ring: 0.18 }));
def('impact', -13, 4, d => small(d, d.mix([thump(d, 0.34, d.r.near(150, 0.08), 36, 3), 1.6], [smack(d, 520, 40), 0.8], [d.decay(d.low(d.noise(0.3), 700), 0.22), 0.6]), 0.35));
def('launch', -15, 2, d => d.mix([thump(d, 0.12, 190, 90, 2.4), 1.2], [smack(d, 900, 24), 0.8], [whoosh(d, 0.36, 240, 1700, { q: 1.3, peak: 0.6, body: 0.7 }), 0.9, 0.02]));
def('body', -16, 4, d => small(d, d.mix([thump(d, 0.17, d.r.near(125, 0.1), 46, 2.2), 1.5], [d.decay(d.low(d.noise(0.16), 900), 0.12), 0.8], [thump(d, 0.1, 170, 80), 0.6, d.r.near(0.085, 0.25)], [cloth(d, 0.2), 0.45, 0.02]), 0.3));
def('slam_body', -11, 2, d => hall(d, d.mix([thump(d, 0.5, 130, 29, 3.4), 1.9], [smack(d, 620, 50), 1], [crack(d, 5, 900, 0.08), 0.8, 0.01], [d.grains(0.6, 34, shard(700, 0.03), 1.5), 0.4, 0.05]), 0.35, 0.7));
def('limb_land', -19, 3, d => d.mix([thump(d, 0.1, 160, 66), 1.2], [tear(d, 0.13, 1500, 500), 0.7, 0.004], [thump(d, 0.06, 200, 90), 0.5, 0.075]));
def('sever_katana', -12.5, 3, d => small(d, d.mix([d.decay(d.svf(d.noise(0.06), t => 9500 - 4000 * t, 1.6), 0.05, 0.0002), 2.4], [steel(d, d.r.near(2450, 0.05), 1), 0.2], [tear(d, 0.32, 3400, 700, 55), 1.2, d.r.near(0.075, 0.15)], [thump(d, 0.12, 210, 70), 0.9]), 0.3));
def('sever_axe', -10.5, 3, d => small(d, d.mix([cut(d, { edge: 2200, wet: 0.45, wetTone: [1500, 260], weight: [150, 34], ms: 300, bone: 1.7, g: 1.6 }), 1], [crack(d, 7, 820, 0.13), 1.1, 0.015]), 0.25));

// Guard and escape.
def('block', -15.5, 4, d => small(d, d.mix([steel(d, d.r.near(560, 0.1), 0.17, 'plate'), 0.36], [click(d, 2100, 7), 1.1], [thump(d, 0.09, 270, 110, 2), 1], [smack(d, 780, 18), 0.5]), 0.3));
def('block_soft', -17.5, 3, d => small(d, d.mix([smack(d, d.r.near(640, 0.12), 26), 1.2], [thump(d, 0.09, 200, 85), 1], [cloth(d, 0.09), 0.5]), 0.2));
def('parry', -11.5, 4, d => hall(d, clash(d, d.r.near(1180, 0.07), 0.85, 0.8), 0.32, 0.6));
def('parry_heavy', -9.5, 2, d => hall(d, d.mix([clash(d, 820, 1.4, 1), 1], [clash(d, 1530, 1, 0.3), 0.6, 0.006], [thump(d, 0.4, 150, 40, 3), 1.2]), 0.42, 1));
def('perfect', -14, 1, d => hall(d, d.mix([chime(d, [1174.7, 1760, 2349], 0.045, 0.8), 0.5], [whoosh(d, 0.45, 5200, 700, { q: 2, peak: 0.12, body: 0.2 }), 0.7]), 0.7, 1.2));
def('evade', -20, 3, d => d.mix([cloth(d, 0.26, 1.4), 1], [whoosh(d, 0.28, 300, d.r.near(1400, 0.1), { q: 1.2, peak: 0.35, body: 0.6 }), 0.7]));
def('roll', -20, 4, d => d.mix([thump(d, 0.06, 150, 75), 0.6, 0.01], [cloth(d, 0.3, 1.5), 1, 0.03], [thump(d, 0.1, d.r.near(115, 0.1), 58), 0.8, d.r.near(0.13, 0.1)], [thump(d, 0.06, 170, 90), 0.6, d.r.near(0.3, 0.06)], [d.decay(d.band(d.noise(0.1), 1700, 0.7), 0.06), 0.4, 0.3]));
def('guard_break', -11, 2, d => hall(d, d.mix([steel(d, 330, 0.9, 'plate'), 0.45], [click(d, 2600, 9), 1.4], [thump(d, 0.32, 190, 46, 3), 1.4], [d.grains(0.5, 24, shard(2600, 0.09), 1.8), 0.6, 0.03]), 0.4, 0.8));

// Mabullet's guns.
const slide = d => action(d, [[0.052, 2300, 0.13], [0.088, 1700, 0.17]]);
def('pistol', -9.5, 4, d => street(d, d.mix([shot(d, { bark: d.r.near(950, 0.08), barkMs: 46, body: [240, 78], bodyMs: 85, air: 0.24 }), 1], [slide(d), 0.8]), 0.5));
def('rifle', -9.5, 4, d => street(d, d.mix([shot(d, { snap: 1.4, bark: d.r.near(1350, 0.08), barkMs: 34, body: [320, 96], bodyMs: 60, air: 0.2, airCut: 2600, drive: 2.8 }), 1], [action(d, [[0.04, 2900, 0.1], [0.066, 2100, 0.11]]), 0.8]), 0.42));
def('shotgun', -6.5, 3, d => street(d, d.mix([shot(d, { snap: 1.1, bark: d.r.near(480, 0.08), barkMs: 110, body: [150, 38], bodyMs: 300, bodyGain: 1.5, air: 0.6, airCut: 1500, drive: 3 }), 1], [action(d, [[0.4, 900, 0.3, 0.09], [0.43, 1500, 0.16], [0.545, 700, 0.36, 0.1], [0.57, 1900, 0.2]]), 0.85]), 0.62));
def('mounted_gun', -9.5, 4, d => street(d, d.mix([shot(d, { snap: 1, bark: d.r.near(620, 0.08), barkMs: 60, body: [190, 54], bodyMs: 100, bodyGain: 1.4, air: 0.2, drive: 3.2 }), 1], [action(d, [[0.035, 1100, 0.2], [0.06, 640, 0.2]]), 0.8]), 0.3));
def('finish_pistol', -6.5, 1, d => street(d, d.mix([shot(d, { bark: 760, barkMs: 70, body: [210, 55], bodyMs: 180, bodyGain: 1.4, air: 0.5 }), 1], [tear(d, 0.3, 2600, 500), 0.7, 0.02], [slide(d), 0.7]), 0.8));
def('finish_rifle', -6.5, 1, d => street(d, d.mix([shot(d, { snap: 1.4, bark: 1100, barkMs: 55, body: [280, 70], bodyMs: 130, bodyGain: 1.3, air: 0.4 }), 1], [tear(d, 0.3, 3000, 600), 0.7, 0.02]), 0.75));
def('finish_shotgun', -4.5, 1, d => street(d, d.mix([shot(d, { bark: 400, barkMs: 150, body: [135, 30], bodyMs: 480, bodyGain: 1.8, air: 1, drive: 3.4 }), 1], [tear(d, 0.6, 1900, 300), 0.8, 0.02]), 0.85));
// Theirs. Each kind can be told apart without looking.
def('enemy_pistol', -13, 3, d => street(d, shot(d, { snap: 0.7, bark: d.r.near(1150, 0.08), barkMs: 38, body: [270, 100], bodyMs: 60, bodyGain: 0.8, air: 0.18 }), 0.45));
def('enemy_rifle', -12, 3, d => street(d, shot(d, { snap: 1.2, bark: d.r.near(820, 0.08), barkMs: 60, body: [230, 66], bodyMs: 110, air: 0.36, airCut: 2200 }), 0.65));
def('enemy_smg', -14, 4, d => street(d, shot(d, { snap: 0.8, bark: d.r.near(1650, 0.09), barkMs: 24, body: [330, 130], bodyMs: 36, bodyGain: 0.7, air: 0.1 }), 0.3));
def('enemy_machine_gun', -12.5, 4, d => street(d, shot(d, { snap: 0.9, bark: d.r.near(560, 0.08), barkMs: 52, body: [180, 60], bodyMs: 80, bodyGain: 1.2, air: 0.16 }), 0.35));
def('enemy_cannon', -10, 2, d => street(d, shot(d, { bark: 420, barkMs: 95, body: [160, 42], bodyMs: 230, bodyGain: 1.5, air: 0.5, drive: 3 }), 0.7));
def('sniper', -9, 2, d => street(d, d.mix([d.decay(d.high(d.noise(0.02), 3000), 0.01, 0.00005), 1.6], [shot(d, { snap: 0.5, bark: 520, barkMs: 100, body: [170, 44], bodyMs: 220, air: 0.8, airCut: 1300 }), 0.9, 0.055]), 1));
def('empty', -23, 2, d => action(d, [[0, 2600, 1], [0.028, 1500, 0.35]]));
// Loading, laid out along the time each gun needs (1.1, 1.6 and 1.9 seconds).
def('reload_pistol', -20, 1, d => small(d, action(d, [[0.06, 1900, 0.6], [0.2, 700, 0.5, 0.08], [0.55, 900, 0.9, 0.06], [0.575, 1500, 0.8], [0.86, 2100, 0.7], [0.95, 1600, 1.1, 0.07]]), 0.3));
def('reload_rifle', -19, 1, d => small(d, d.mix([action(d, [[0.1, 1500, 0.7], [0.3, 520, 0.6, 0.1], [0.82, 700, 1, 0.07], [0.85, 1200, 0.9], [1.22, 1700, 0.8, 0.06], [1.38, 1100, 1.2, 0.09]]), 1], [cloth(d, 0.3), 0.25, 0.4]), 0.3));
def('reload_shotgun', -19, 1, d => small(d, d.mix(...[0.18, 0.52, 0.86, 1.2].map(at => [action(d, [[0, 1100, 0.7], [0.055, 640, 1, 0.07]]), d.r.near(1, 0.12), at]), [action(d, [[0, 850, 1, 0.09], [0.13, 600, 1.2, 0.1], [0.15, 1700, 0.6]]), 1.1, 1.55]), 0.3));
def('shell', -27, 4, d => d.mix(...[0, d.r.near(0.12, 0.2), d.r.near(0.2, 0.2), 0.26].map((at, i) => [steel(d, d.r.near(4300, 0.08), 0.09, 'bar'), [1, 0.6, 0.35, 0.2][i], at])));
def('shell_heavy', -26, 3, d => d.mix(...[0, d.r.near(0.13, 0.2), d.r.near(0.22, 0.2)].map((at, i) => [d.mix([d.modal(0.07, [[1500, 1, 0.05], [2900, 0.6, 0.03]], 0.1), 1], [thump(d, 0.03, 420, 260), 0.6]), [1, 0.55, 0.3][i], at])));
def('ricochet', -21, 4, d => { const f = d.r.near(3400, 0.2); return street(d, d.mix([click(d, 5000, 3), 1.4], [d.decay(d.svf(d.noise(0.34), t => f * Math.pow(0.42, t), 26), 0.3), 5], [d.decay(d.sweep(0.32, f, f * 0.4, 0.16), 0.26), 0.3], [steel(d, 2600, 0.12), 0.2]), 0.4); });
def('bullet_by', -20, 4, d => d.mix([click(d, 6200, 2), 0.9], [whoosh(d, d.r.near(0.17, 0.14), 6000, 1500, { q: 3, peak: 0.18, body: 0.1, hiss: 0.6 }), 1]));
def('aim_raise', -25, 2, d => action(d, [[0, 1900, 0.6], [0.06, 1300, 1]]));
def('aim_lock', -21, 1, d => d.mix([action(d, [[0, 2600, 1]]), 0.6], [d.decay(d.sweep(0.1, 1480, 1480, 1), 0.1, 0.002), 0.4], [d.decay(d.sweep(0.12, 1975, 1975, 1), 0.12, 0.002), 0.5, 0.085]));
// Changing weapons: each has its own way out.
def('draw_katana', -21, 2, d => small(d, d.mix([d.shape(d.svf(d.noise(0.24), t => 2600 + 5200 * t, 7), t => t * (1 - t) * 4), 1.4], [steel(d, 2700, 0.6), 0.2, 0.17]), 0.3));
def('draw_axe', -21, 2, d => small(d, d.mix([thump(d, 0.07, 210, 110), 0.9], [cloth(d, 0.16, 1.3), 0.7], [steel(d, 620, 0.22, 'plate'), 0.2, 0.1], [thump(d, 0.07, 180, 90), 0.8, 0.13]), 0.25));
def('draw_knives', -22.5, 2, d => small(d, d.mix(...[0, 0.075].map(at => [d.mix([d.shape(d.svf(d.noise(0.09), t => 4200 + 4600 * t, 7), t => t * (1 - t) * 4), 1.4], [steel(d, d.r.near(3700, 0.05), 0.26), 0.2, 0.06]), 1, at])), 0.3));
def('draw_pistol', -22, 1, d => small(d, d.mix([cloth(d, 0.12, 1.2), 0.6], [action(d, [[0.09, 1800, 0.8], [0.16, 2300, 0.9]]), 1]), 0.2));
def('draw_rifle', -21, 1, d => small(d, d.mix([cloth(d, 0.16, 1.2), 0.6], [action(d, [[0.1, 900, 0.8], [0.17, 1500, 1, 0.06], [0.23, 1200, 0.9]]), 1]), 0.25));
def('draw_shotgun', -20, 1, d => small(d, d.mix([cloth(d, 0.16, 1.2), 0.6], [action(d, [[0.11, 800, 1, 0.09], [0.23, 580, 1.2, 0.1], [0.245, 1600, 0.6]]), 1]), 0.3));
def('switch_blade', -19, 2, d => d.mix([L.draw_katana[2](d), 1], [whoosh(d, 0.13, 1200, 5200, { q: 2, peak: 0.5 }), 0.6, 0.08]));

// Finishers.
const swish = d => whoosh(d, 0.3, 500, 4800, { q: 2.4, peak: 0.45, body: 0.5, hiss: 0.8 });
def('finish_katana', -13, 1, d => hall(d, d.mix([swish(d), 1], [steel(d, 2050, 1.5), 0.24, 0.1]), 0.5, 1.2));
def('finish_cut', -9.5, 1, d => hall(d, d.mix([cut(d, { edge: 7200, wet: 0.5, wetTone: [2800, 400], weight: [180, 38], ms: 330, ring: 1, bone: 0.7, g: 1.5 }), 1]), 0.4, 1));
def('finish_axe', -8, 1, d => hall(d, d.mix([cut(d, { edge: 2300, wet: 0.55, wetTone: [1500, 240], weight: [140, 28], ms: 560, bone: 1.8, g: 2 }), 1], [crack(d, 8, 800, 0.12), 1.2, 0.02]), 0.4, 1.1));
def('finish_cross', -9, 1, d => hall(d, d.mix([cut(d, { edge: 7800, wet: 0.45, wetTone: [3000, 420], weight: [190, 36], ms: 340, ring: 1.2, bone: 0.6, g: 1.4 }), 1], [d.decay(d.svf(d.noise(0.07), () => 8600, 1.4), 0.05), 1.6, 0.045]), 0.42, 1.1));
def('finish_fell', -7.5, 1, d => hall(d, d.mix([cut(d, { edge: 2000, wet: 0.7, wetTone: [1300, 220], weight: [128, 26], ms: 640, bone: 2, g: 2.1 }), 1], [crack(d, 9, 700, 0.2), 1.2, 0.03]), 0.42, 1.2));
def('finish_knives', -10.5, 1, d => hall(d, d.mix([L.hit_knives_heavy[2](d), 1.1], [tear(d, 0.36, 2600, 500), 1, 0.17], [thump(d, 0.24, 200, 52, 2.6), 1.1, 0.05], [steel(d, 3100, 0.5), 0.12, 0.05]), 0.35, 0.8));
def('finish_wall', -8, 1, d => hall(d, d.mix([thump(d, 0.6, 140, 30, 3.4), 1.8], [smack(d, 640, 50), 1.1], [crack(d, 7, 880, 0.1), 1.2, 0.01], [d.grains(0.8, 50, shard(850, 0.03), 1.6), 0.5, 0.05], [tear(d, 0.4, 1600, 400), 0.8, 0.03]), 0.42, 1));

// Throats. Short, and never the same twice.
const person = d => ({ rough: d.r.in(0.05, 0.16), breath: d.r.in(0.25, 0.45), tract: d.r.in(0.94, 1.08) });
def('grunt', -20.5, 5, (d, k) => throat(d, d.r.near(0.17, 0.25), d.r.near(185, 0.14), d.r.near(118, 0.1), [['uh', 'mm'], ['ah', 'uh'], ['eh', 'uh'], ['oh', 'mm'], ['uh', 'oh']][k], { ...person(d), attack: 0.012, release: 0.55 }));
def('grunt_light', -21.5, 4, (d, k) => throat(d, d.r.near(0.15, 0.2), d.r.near(265, 0.12), d.r.near(185, 0.1), [['ah', 'uh'], ['eh', 'uh'], ['uh', 'mm'], ['ah', 'eh']][k], { ...person(d), tract: 1.14, attack: 0.01, release: 0.55 }));
def('grunt_heavy', -18.5, 4, (d, k) => throat(d, d.r.near(0.27, 0.2), d.r.near(112, 0.12), d.r.near(68, 0.1), [['oh', 'mm'], ['uh', 'oh'], ['ah', 'uh'], ['uh', 'mm']][k], { ...person(d), rough: 0.2, tract: 0.86, attack: 0.018, release: 0.5 }));
def('shout', -21, 5, (d, k) => throat(d, d.r.near(0.22, 0.2), d.r.near(165, 0.12), d.r.near(250, 0.12), [['uh', 'ah'], ['eh', 'ah'], ['ah', 'ah'], ['oh', 'ah'], ['uh', 'eh']][k], { ...person(d), attack: 0.02, release: 0.35 }));
def('effort', -22, 5, (d, k) => throat(d, d.r.near(0.15, 0.25), d.r.near(132, 0.1), d.r.near(100, 0.1), [['uh', 'uh'], ['ah', 'uh'], ['eh', 'uh'], ['uh', 'mm'], ['oh', 'uh']][k], { rough: 0.12, breath: 0.65, tract: 0.93, attack: 0.012, release: 0.5 }));
def('hurt', -17.5, 4, (d, k) => throat(d, d.r.near(0.26, 0.15), d.r.near(168, 0.1), d.r.near(102, 0.1), [['ah', 'uh'], ['oh', 'uh'], ['eh', 'uh'], ['ah', 'mm']][k], { rough: 0.16, breath: 0.4, tract: 0.93, attack: 0.012, release: 0.5 }));
def('fall', -19.5, 5, (d, k) => throat(d, d.r.near(0.5, 0.2), d.r.near(205, 0.14), d.r.near(92, 0.12), [['ah', 'uh', 'mm'], ['oh', 'uh', 'mm'], ['eh', 'ah', 'uh'], ['uh', 'oh', 'mm'], ['ah', 'oh', 'uh']][k], { ...person(d), attack: 0.02, release: 0.65 }));
def('fall_light', -20.5, 3, (d, k) => throat(d, d.r.near(0.42, 0.2), d.r.near(320, 0.1), d.r.near(165, 0.1), [['ah', 'uh', 'mm'], ['eh', 'ah', 'uh'], ['ah', 'eh', 'mm']][k], { ...person(d), tract: 1.14, attack: 0.016, release: 0.65 }));
def('fall_heavy', -18, 3, (d, k) => throat(d, d.r.near(0.72, 0.15), d.r.near(128, 0.1), d.r.near(58, 0.1), [['oh', 'uh', 'mm'], ['ah', 'oh', 'uh'], ['uh', 'oh', 'mm']][k], { ...person(d), rough: 0.24, tract: 0.85, attack: 0.03, release: 0.6 }));
def('roar', -13, 2, d => hall(d, d.mix([sign(d, 1, 98, 62, ['uh', 'ah', 'ah', 'oh'], 0.35, 0.82), 1], [sign(d, 1, 147, 94, ['oh', 'ah', 'oh'], 0.3, 0.88), 0.4]), 0.4, 1));
def('rally', -17, 2, d => hall(d, d.mix([sign(d, 0.24, 180, 230, ['eh', 'eh'], 0.1, 1), 1], [sign(d, 0.6, 250, 165, ['ah', 'ah', 'oh'], 0.14, 1), 1, 0.27]), 0.4, 0.8));
def('boss_fall', -11, 1, d => hall(d, d.mix([sign(d, 0.95, 140, 50, ['ah', 'oh', 'uh', 'mm'], 0.3, 0.84), 1], [thump(d, 0.8, 110, 26, 3.4), 2, 0.72], [d.decay(d.low(d.noise(0.6), 900), 0.5), 0.8, 0.72], [d.grains(0.7, 30, shard(600, 0.04)), 0.4, 0.76]), 0.5, 1.5));

// Things that break.
def('wood_break', -13.5, 4, d => small(d, d.mix([crack(d, 5, d.r.near(620, 0.12), 0.05), 1.5], [d.grains(0.5, 30, shard(780, 0.035), 1.8), 1], [thump(d, 0.16, 220, 70, 2.4), 1.1], [d.decay(d.band(d.noise(0.2), 1800, 0.6), 0.08), 0.8]), 0.4));
def('glass_break', -14, 4, d => small(d, d.mix([click(d, 6500, 5), 2], [d.grains(0.9, 80, shard(4600, 0.12), 2.1), 0.75], [d.grains(0.5, 16, shard(2100, 0.2), 1.4), 0.5], [d.decay(d.high(d.noise(0.2), 4200), 0.09), 0.9]), 0.35));
def('metal_break', -13, 3, d => small(d, d.mix([steel(d, d.r.near(240, 0.1), 0.9, 'plate'), 0.4], [steel(d, d.r.near(530, 0.1), 0.5, 'plate'), 0.35, 0.02], [click(d, 2400, 9), 1.4], [thump(d, 0.24, 170, 50, 2.6), 1.2], [d.grains(0.8, 16, shard(1700, 0.16), 1.5), 0.4, 0.08]), 0.45));
def('stone_break', -13, 3, d => small(d, d.mix([thump(d, 0.4, 135, 38, 3), 1.5], [d.decay(d.band(d.noise(0.2), 900, 0.5), 0.1), 1.6], [d.grains(0.9, 80, shard(1100, 0.02), 1.7), 1.1], [d.low(d.grains(0.8, 12, shard(330, 0.06), 1.4), 1200), 1, 0.1]), 0.4));
def('drum_hit', -13.5, 3, d => small(d, d.mix([d.modal(0.9, [[118, 1, 0.5], [181, 0.9, 0.6], [263, 0.8, 0.5], [402, 0.6, 0.4], [611, 0.5, 0.3], [930, 0.3, 0.2]], 0.04), 0.45], [click(d, 1700, 7), 1.2], [thump(d, 0.16, 165, 70), 1]), 0.4));
def('tyre_bounce', -17, 3, d => d.mix([thump(d, 0.17, d.r.near(150, 0.1), 72, 1.6), 1.4], [d.decay(d.band(d.noise(0.08), 480, 0.8), 0.05), 1]));
def('rope_snap', -18, 1, d => small(d, d.mix([click(d, 3600, 5), 1.6], [d.shape(d.svf(d.noise(0.25), t => 3600 - 2700 * t, 5), t => (1 - t) ** 2), 1.4, 0.01], [d.modal(0.3, [[210, 1, 0.2], [431, 0.6, 0.14]]), 0.3]), 0.3));
def('planks_creak', -20, 3, d => { let p = 0; const x = d.make(0.42), f0 = d.r.near(46, 0.2); for (let i = 0; i < x.length; i++) { const t = i / x.length; p += f0 * (1 + 1.4 * t + 0.3 * sin(t * 17)) / d.rate; if (p >= 1) { p -= 1; x[i] = d.r.in(0.5, 1); } } return small(d, d.mix([d.gain(d.band(Float32Array.from(x), 640, 7), 9), 1], [d.gain(d.band(Float32Array.from(x), 1450, 9), 9), 0.6], [d.gain(d.band(x, 2700, 9), 8), 0.3]), 0.3); });
def('rubble_hit', -13, 3, d => small(d, d.mix([thump(d, 0.34, 120, 38, 2.8), 1.5], [d.decay(d.band(d.noise(0.14), 760, 0.5), 0.09), 1.4], [d.grains(0.7, 55, shard(950, 0.022), 1.9), 1, 0.01]), 0.4));
def('explosion', -5, 3, d => { const x = d.mix([d.decay(d.high(d.noise(0.04), 900), 0.02, 0.0001), 1.6], [thump(d, 1.1, d.r.near(105, 0.08), 24, 4), 2], [d.decay(d.svf(d.noise(1.8), t => 3600 * Math.pow(0.05, t), 0.55, 'low'), 1.25, 0.006), 2.1], [d.decay(d.band(d.noise(0.7), 320, 0.5), 0.45, 0.004), 1.4]); return street(d, d.mix([d.drive(d.gain(x, 1 / d.peak(x)), 3), 1], [d.grains(1.5, 60, shard(900, 0.03), 0.9), 0.12, 0.3]), 0.7); });
def('crash', -9, 2, d => hall(d, d.mix([thump(d, 0.5, 125, 34, 3.2), 1.6], [steel(d, 205, 1, 'plate'), 0.36], [steel(d, 390, 0.7, 'plate'), 0.26, 0.03], [d.decay(d.noise(0.3), 0.14), 0.9], [d.grains(1, 60, shard(4200, 0.1), 1.6), 0.4, 0.06]), 0.4, 0.9));
def('slam', -10.5, 3, d => hall(d, d.mix([thump(d, 0.6, d.r.near(108, 0.08), 28, 3.6), 1.9], [d.decay(d.low(d.noise(0.4), 1100), 0.26), 1.1], [d.grains(0.6, 40, shard(800, 0.022), 1.6), 0.5, 0.04]), 0.35, 0.8));
def('stamp', -14, 1, d => small(d, d.mix([thump(d, 0.2, 170, 52, 2.6), 1.4], [smack(d, 700, 24), 0.9]), 0.4));
def('lift', -22, 2, d => d.mix([cloth(d, 0.2, 1.3), 1], [thump(d, 0.07, 160, 95), 0.5, 0.02]));
def('throw', -19, 3, d => d.mix([whoosh(d, 0.3, 160, d.r.near(900, 0.12), { q: 1.2, peak: 0.4, body: 0.9, flutter: 13 }), 1], [throat(d, 0.14, 140, 112, ['uh', 'uh'], { breath: 0.6, attack: 0.01 }), 0.4]));

// Feet.
const dust = (d, f, t, q = 0.7) => d.decay(d.gain(d.band(d.noise(0.09), f, q), 1.8), t);
const scuff = (d, f, s = 0.07) => d.shape(d.gain(d.band(d.noise(s), f, 0.8), 1.4), t => sin(PI * t) ** 2);
def('step', -24, 6, d => foot(d, 175, 240, d.mix([dust(d, d.r.near(1500, 0.2), 0.018), 0.55], [scuff(d, 2300), 0.24, 0.035])));
def('step_wet', -23, 6, d => foot(d, 160, 220, d.mix([dust(d, 1300, 0.03), 0.5], [d.grains(0.14, 9, e => e.decay(e.sweep(0.03, e.r.in(700, 1500), e.r.in(1500, 2800), 0.01), 0.025), 1.2), 0.22, 0.01], [scuff(d, 3200, 0.1), 0.45, 0.02])));
def('step_gravel', -23, 6, d => foot(d, 150, 200, d.grains(0.15, 34, e => click(e, e.r.in(1500, 5200), 2, 1.6), 1.1)));
def('step_metal', -23, 6, d => foot(d, 190, 250, d.mix([d.modal(0.2, [[d.r.near(290, 0.06), 1, 0.14], [477, 0.8, 0.12], [812, 0.6, 0.1], [1340, 0.4, 0.07]], 0.05), 0.24], [click(d, 2600, 3), 0.5])));
def('step_wood', -23.5, 6, d => foot(d, 195, 270, d.mix([d.modal(0.09, [[d.r.near(225, 0.1), 1, 0.06], [410, 0.6, 0.045], [760, 0.3, 0.03]], 0.08), 0.5], [dust(d, 1300, 0.012), 0.4])));
def('step_tile', -24, 6, d => foot(d, 200, 280, d.mix([click(d, d.r.near(2900, 0.15), 3), 0.65], [d.modal(0.06, [[1240, 1, 0.03], [2350, 0.6, 0.02]], 0.1), 0.2], [scuff(d, 3800, 0.05), 0.16, 0.04])));
def('step_soft', -26, 6, d => foot(d, 130, 165, d.mix([dust(d, 520, 0.03), 0.6], [scuff(d, 1200, 0.08), 0.3, 0.02])));
def('land', -17, 3, d => small(d, d.mix([thump(d, 0.12, d.r.near(150, 0.08), 58, 2), 1.3], [thump(d, 0.09, 190, 80), 0.7, 0.028], [dust(d, 1100, 0.05), 0.7], [cloth(d, 0.14), 0.4]), 0.2));

// Fury, combos and rewards.
def('fury_ready', -16, 1, d => hall(d, d.mix([chime(d, [440, 659.3, 880], 0.085, 1), 0.6], [growl(d, 0.8, 110), 0.5], [whoosh(d, 0.6, 300, 5000, { q: 2, peak: 0.8 }), 0.5]), 0.6, 1.3));
def('fury', -8.5, 1, d => hall(d, d.mix([thump(d, 1, 130, 26, 4), 1.8], [whoosh(d, 0.9, 5600, 240, { q: 1.6, peak: 0.1, body: 1 }), 0.9], [growl(d, 1.1, 73.4, 6), 0.9], [sign(d, 0.7, 118, 160, ['uh', 'ah', 'ah'], 0.25, 0.88), 0.7, 0.05]), 0.5, 1.4));
def('denied', -21, 1, d => d.mix([growl(d, 0.12, 146.8), 1], [growl(d, 0.16, 110), 1, 0.11]));
def('tier', -18, 1, d => hall(d, d.mix([growl(d, 0.45, 146.8), 1], [thump(d, 0.2, 170, 55), 0.9]), 0.3, 0.6));
def('tier_up_2', -18, 1, d => hall(d, d.mix([growl(d, 0.5, 174.6), 1], [growl(d, 0.5, 220), 0.6]), 0.3, 0.6));
def('tier_up_3', -16.5, 1, d => hall(d, d.mix([growl(d, 0.6, 220), 1], [growl(d, 0.6, 293.7), 0.7], [thump(d, 0.3, 150, 42), 1]), 0.35, 0.8));
def('tier_up_4', -15, 1, d => hall(d, d.mix([growl(d, 0.9, 293.7), 1], [growl(d, 0.8, 440), 0.7, 0.09], [thump(d, 0.5, 140, 34), 1.3], [d.decay(d.high(d.noise(0.9), 5000), 0.7), 0.4]), 0.45, 1.1));
def('milestone', -18, 1, d => hall(d, d.mix([chime(d, [1174.7, 1568], 0.08, 0.8), 0.7], [thump(d, 0.2, 170, 55), 0.8]), 0.4, 0.8));
def('combo_end', -19, 1, d => hall(d, d.mix([growl(d, 0.25, 220), 0.8], [growl(d, 0.45, 146.8), 1, 0.12], [thump(d, 0.25, 130, 48), 0.8, 0.12]), 0.3, 0.6));
def('combo_break', -18.5, 1, d => hall(d, d.mix([d.decay(d.drive(d.sweep(0.5, 233, 82, 0.16, 'saw'), 3), 0.45), 0.5], [d.grains(0.4, 26, shard(3600, 0.07), 1.8), 0.5], [thump(d, 0.25, 180, 44), 0.9]), 0.3, 0.6));
def('stinger', -11, 2, d => hall(d, d.mix([thump(d, 0.7, 130, 34, 3.4), 1.6], [growl(d, 1.3, 73.4, 7), 1.1], [growl(d, 1.2, 110, 6), 0.6, 0.006], [d.decay(d.high(d.noise(1.2), 4200), 0.9), 0.5]), 0.4, 1.3));
def('pickup', -20, 1, d => d.mix([chime(d, [659.3, 987.8], 0.07, 0.3), 0.8], [cloth(d, 0.12), 0.4]));
def('stash', -15.5, 1, d => hall(d, d.mix([d.modal(0.5, [[180, 1, 0.12], [340, 0.7, 0.1], [620, 0.5, 0.08]]), 0.6], [chime(d, [587.3, 880, 1174.7, 1760], 0.07, 0.9), 0.55, 0.12], [d.grains(0.6, 26, shard(5200, 0.09), 1), 0.3, 0.2]), 0.4, 1));
def('secret', -18, 1, d => hall(d, chime(d, [440, 554.4, 659.3, 830.6], 0.11, 0.8), 0.7, 1.4));
def('dare_won', -14, 1, d => hall(d, d.mix([growl(d, 0.3, 146.8), 1], [growl(d, 0.3, 174.6), 1, 0.16], [growl(d, 1, 220), 1.1, 0.32], [chime(d, [880, 1174.7, 1760], 0.06, 1.1), 0.5, 0.34], [thump(d, 0.4, 150, 40), 1.2, 0.32]), 0.4, 1.1));
def('checkpoint', -19, 1, d => hall(d, chime(d, [293.7, 440, 587.3], 0.11, 0.9), 0.6, 1.3));

// Signals and the page itself.
def('alert', -20, 2, d => d.mix([throat(d, 0.13, d.r.near(190, 0.1), 260, ['eh', 'eh'], { breath: 0.3, attack: 0.01 }), 1], [d.decay(d.sweep(0.14, 740, 780, 0.05), 0.12), 0.25]));
def('warning', -21.5, 1, d => d.mix([d.decay(d.sweep(0.13, 1080, 1010, 0.05, 'tri'), 0.12, 0.002), 0.6], [steel(d, 1560, 0.16, 'bar'), 0.3], [click(d, 3000, 3), 0.5]));
// A boss who goes on: every further blow of a chain is announced a step higher, so its rhythm can be learnt by ear.
[['chain_low', 1], ['chain_mid', 1.26], ['chain_high', 1.5]].forEach(([id, f]) => def(id, -18.5, 1, d => d.mix([d.decay(d.drive(d.sweep(0.16, 196 * f, 188 * f, 0.05, 'saw'), 2.4), 0.15, 0.002), 0.55], [d.decay(d.sweep(0.12, 784 * f, 776 * f, 0.04, 'tri'), 0.11, 0.002), 0.5], [steel(d, 1180 * f, 0.2, 'bar'), 0.35], [click(d, 2600, 3), 0.6], [d.decay(d.sweep(0.1, 1176 * f, 1170 * f, 0.04, 'tri'), 0.1, 0.002), 0.4, 0.075])));
def('ui_move', -30, 2, d => d.mix([thump(d, 0.03, 560, 380, 1.2), 1], [click(d, 2400, 2), 0.4]));
def('ui_accept', -25, 1, d => d.mix([thump(d, 0.07, 360, 170), 1], [click(d, 2600, 4), 0.7]));
def('blip', -31, 3, d => d.decay(d.low(d.sweep(0.035, d.r.near(330, 0.1), 270, 0.02, 'tri'), 1800), 0.03, 0.002));
def('page', -25, 2, d => d.shape(d.svf(d.noise(0.24), t => 1700 + 3800 * t, 0.8), t => sin(PI * t) ** 1.4 * (0.6 + 0.4 * sin(t * 60))));
def('note_open', -23, 1, d => d.mix([L.page[2](d), 1], [thump(d, 0.07, 170, 90), 0.8, 0.22], [dust(d, 1800, 0.03), 0.6, 0.22]));
def('prompt_in', -29, 1, d => d.mix([thump(d, 0.05, 420, 640, 1.2), 0.8], [L.page[2](d), 0.3]));
def('prompt_press', -25, 1, d => d.mix([thump(d, 0.06, 300, 160), 1], [d.decay(d.sweep(0.12, 780, 1170, 0.04), 0.1), 0.25, 0.02]));
def('menu_select', -22, 2, d => d.mix([thump(d, 0.09, 260, 95, 2.4), 1.1], [smack(d, 1500, 12), 0.7], [L.page[2](d), 0.3]));
def('menu_back', -24, 1, d => d.mix([L.page[2](d), 0.9], [thump(d, 0.06, 210, 120), 0.8, 0.07]));
def('page_turn', -25, 3, d => d.mix([L.page[2](d), 1], [d.grains(0.2, 14, e => click(e, e.r.in(2500, 6000), 1.5), 1), 0.3], [thump(d, 0.05, 170, 100), 0.6, 0.19]));
def('bubble', -28, 1, d => thump(d, 0.06, 380, 620, 1.2));
def('title_slam', -13.5, 1, d => hall(d, d.mix([thump(d, 0.5, 140, 36, 3.4), 1.7], [steel(d, 1180, 1, 'blade'), 0.12], [d.decay(d.noise(0.12), 0.06), 1], [growl(d, 0.9, 73.4, 6), 0.7]), 0.4, 1.2));
def('star_hit', -16, 1, d => hall(d, d.mix([thump(d, 0.2, 210, 66, 2.6), 1.3], [steel(d, 1320, 0.8, 'bar'), 0.3], [steel(d, 1980, 0.7, 'bar'), 0.2, 0.02]), 0.35, 0.8));
def('voice_mabullet', -23, 1, d => d.mix([throat(d, 0.16, 106, 94, ['mm', 'uh'], { breath: 0.3, tract: 0.9 }), 0.9], [throat(d, 0.28, 100, 76, ['uh', 'mm'], { breath: 0.3, tract: 0.9 }), 1, 0.19]));
def('voice_nia', -25, 1, d => d.mix([throat(d, 0.11, 330, 400, ['eh', 'ee'], { breath: 0.25, tract: 1.35 }), 0.8], [throat(d, 0.18, 400, 340, ['ah', 'eh'], { breath: 0.25, tract: 1.35 }), 0.8, 0.13]));
def('voice_low', -23, 1, d => d.mix([throat(d, 0.14, 140, 128, ['ah', 'uh'], { breath: 0.3 }), 1], [throat(d, 0.12, 132, 146, ['uh', 'eh'], { breath: 0.3 }), 0.9, 0.17], [throat(d, 0.22, 128, 102, ['oh', 'mm'], { breath: 0.3 }), 1, 0.31]));

// Doors, engines, power.
def('door', -14.5, 2, d => hall(d, d.mix([action(d, [[0, 900, 0.7, 0.08], [0.04, 1500, 0.4]]), 0.7], [planks(d), 0.35, 0.05], [thump(d, 0.3, 150, 44, 2.8), 1.5, 0.34], [steel(d, 260, 0.35, 'plate'), 0.2, 0.34], [smack(d, 600, 26), 0.6, 0.34]), 0.35, 0.7));
def('door_kick', -11, 1, d => hall(d, d.mix([thump(d, 0.36, 150, 40, 3.2), 1.7], [L.wood_break[2](d), 1, 0.01], [steel(d, 320, 0.4, 'plate'), 0.2, 0.03]), 0.35, 0.7));
const planks = d => L.planks_creak[2](d);
def('knock', -17, 1, d => small(d, d.mix(...[0, 0.24, 0.48].map(at => [d.mix([d.modal(0.14, [[165, 1, 0.09], [312, 0.7, 0.07], [540, 0.4, 0.05]], 0.05), 0.8], [smack(d, 900, 12), 0.5]), d.r.near(1, 0.1), at])), 0.4));
def('unlock', -18, 2, d => small(d, d.mix([action(d, [[0, 1500, 0.6], [0.13, 900, 0.7], [0.17, 1900, 0.5]]), 1], [steel(d, 540, 0.25, 'plate'), 0.3, 0.17], [thump(d, 0.1, 200, 85), 0.8, 0.17]), 0.35));
def('shutter', -16, 1, d => hall(d, d.mix(...Array.from({ length: 11 }, (_, i) => [d.mix([steel(d, 300 + i * 22, 0.12, 'plate'), 0.3], [click(d, 1700 + i * 60, 5), 0.8]), 0.8, i * 0.058]), [d.shape(d.band(d.noise(0.68), 900, 0.6), t => 0.6 + 0.4 * sin(t * 70)), 0.6], [thump(d, 0.22, 160, 54, 2.6), 1.4, 0.66]), 0.35, 0.7));
def('van_door', -14, 1, d => street(d, d.mix([action(d, [[0, 700, 0.8, 0.07]]), 0.6], [d.shape(d.band(d.noise(0.3), 700, 0.7), t => 1 - t), 0.7, 0.03], [thump(d, 0.24, 165, 52, 2.8), 1.5, 0.28], [steel(d, 230, 0.4, 'plate'), 0.26, 0.28]), 0.35));
const motor = (d, seconds, f, g = 1) => { let p = 0; const x = d.make(seconds); for (let i = 0; i < x.length; i++) { const t = i / x.length; p += f(t) / d.rate; const k = p % 1; x[i] = (Math.exp(-k * 7) - 0.14) + 0.4 * (Math.exp(-((p * 2.01) % 1) * 9) - 0.11); } return d.gain(d.drive(d.mix([d.low(Float32Array.from(x), 340), 1.2], [d.band(x, 780, 0.7), 0.9], [d.gain(d.low(d.noise(seconds), 500), 0.3), 0.3]), 2.2), g); };
def('engine_start', -14, 1, d => street(d, d.mix([d.shape(d.band(d.drive(d.sweep(0.42, 210, 250, 0.2, 'saw'), 2), 900, 0.8), t => 0.5 + 0.5 * sin(t * 50)), 0.6], [d.shape(motor(d, 1.1, t => 26 + 58 * Math.min(t * 2, 1)), t => Math.min(t * 8, 1) * (1 - t) ** 0.6), 1.1, 0.34]), 0.3));
def('tyres', -14, 2, d => street(d, d.shape(d.mix([d.gain(d.svf(d.noise(0.95), t => d.r.next() * 60 + 1150 - 260 * t, 14), 7), 1], [d.gain(d.svf(d.noise(0.95), t => 1720 - 420 * t, 18), 7), 0.6], [motor(d, 0.95, t => 60 + 40 * t), 0.5]), t => Math.min(t * 14, 1) * (1 - t) ** 0.8), 0.4));
def('brakes', -14, 1, d => hall(d, d.shape(d.mix([d.gain(d.svf(d.noise(1.7), t => 2650 - 500 * t, 40), 14), 1], [d.gain(d.svf(d.noise(1.7), t => 3900 - 700 * t, 46), 12), 0.5], [d.low(d.noise(1.7), 380), 0.9]), t => Math.min(t * 9, 1) * (1 - t) ** 0.7), 0.4, 1));
def('train', -13, 1, d => { const s = 2.6; return d.shape(d.mix([d.gain(d.low(d.noise(s), 240), 2.4), 1.3], [d.band(d.noise(s), 900, 0.5), 0.5], ...Array.from({ length: 8 }, (_, i) => [d.mix([steel(d, d.r.near(300, 0.06), 0.18, 'plate'), 0.3], [thump(d, 0.1, 170, 72), 1.1]), 1, 0.25 + Math.floor(i / 2) * 0.58 + (i % 2) * 0.13])), t => sin(PI * t) ** 0.8); });
def('train_horn', -13, 1, d => street(d, d.shape(d.low(d.drive(d.mix(...[311, 370, 466, 622].map((f, i) => [d.sweep(1.15, f * 0.985, f, 0.05, 'saw'), 0.24])), 1.6), 2600), t => Math.min(t * 18, 1) * (t > 0.78 ? (1 - t) / 0.22 : 1)), 0.7));
def('power_down', -15.5, 1, d => hall(d, d.mix([d.shape(d.low(d.drive(d.sweep(1.1, 190, 26, 0.36, 'saw'), 2), 900), t => (1 - t) ** 0.8), 0.9], [click(d, 1500, 9), 1], [thump(d, 0.2, 180, 60), 1]), 0.4, 1));
def('power_up', -15.5, 1, d => hall(d, d.mix([click(d, 1500, 9), 1.1], [thump(d, 0.2, 180, 60), 1], [d.shape(d.low(d.drive(d.sweep(1, 34, 196, 0.34, 'saw'), 2), 1400), t => Math.min(t * 2, 1) * (1 - t) ** 0.5), 0.8, 0.04], [steel(d, 420, 0.3, 'plate'), 0.18]), 0.4, 1));
def('lights_on', -19, 1, d => hall(d, d.mix(...[0, 0.16, 0.36].map(at => [d.mix([click(d, 1900, 7), 1], [d.shape(d.drive(d.sweep(0.12, 120, 120, 1, 'saw'), 3), t => 1 - t), 0.2]), 1, at])), 0.5, 1));
def('zap', -14.5, 3, d => small(d, d.mix([d.grains(0.45, 50, e => click(e, e.r.in(2000, 9000), 3), 1.1), 1.2], [d.shape(d.drive(d.sweep(0.4, 118, 104, 0.1, 'saw'), 6), t => (1 - t) * (0.4 + 0.6 * (d.r.next() < 0.97 ? 1 : 0))), 0.5], [thump(d, 0.1, 260, 80), 0.9]), 0.35));
def('steam', -17, 2, d => d.shape(d.mix([d.high(d.noise(1), 2600), 1], [d.gain(d.svf(d.noise(1), t => 5200 - 1400 * t, 3), 2), 0.6], [d.low(d.noise(1), 400), 0.6]), t => Math.min(t * 22, 1) * (1 - t) ** 1.2));
def('splash', -15, 2, d => small(d, d.mix([thump(d, 0.2, 190, 60), 1], [d.shape(d.band(d.noise(0.6), 1200, 0.4), t => Math.min(t * 30, 1) * (1 - t) ** 2.4), 1.8], [d.grains(0.8, 40, e => e.decay(e.sweep(0.05, e.r.in(500, 1400), e.r.in(1400, 3000), 0.015), 0.04), 1.3), 0.35, 0.05]), 0.3));
def('water_burst', -14, 1, d => d.shape(d.mix([d.band(d.noise(1.1), 1500, 0.4), 1.4], [d.high(d.noise(1.1), 3500), 0.5], [thump(d, 0.24, 150, 60), 1.2]), t => Math.min(t * 40, 1) * (1 - t) ** 1.1));
def('whoosh', -21, 1, d => whoosh(d, 0.42, 200, 1900, { q: 1.1, peak: 0.5, body: 0.8 }));
def('alarm', -18, 1, d => hall(d, d.mix(...[0, 0.36, 0.72].map(at => [d.shape(d.low(d.drive(d.sweep(0.33, 690, 960, 0.14, 'saw'), 2), 3200), t => Math.min(t * 20, 1) * Math.min((1 - t) * 12, 1)), 0.7, at])), 0.5, 1));
def('wheel', -19, 1, d => { const at = [0, 0.07, 0.15, 0.24, 0.35, 0.48, 0.64, 0.84, 1.1]; return small(d, d.mix(...at.map((t, i) => [action(d, [[0, 1700, i === 8 ? 1.4 : 0.8, i === 8 ? 0.2 : 0.04]]), 1, t])), 0.3); });
def('ring_bell', -14.5, 1, d => hall(d, d.mix(...[0, 0.3].map(at => [d.mix([d.modal(1.6, [[587, 1, 1.3], [1180, 0.8, 1], [1762, 0.5, 0.7], [2420, 0.5, 0.5], [3190, 0.3, 0.3]], 0.004), 0.4], [click(d, 3000, 4), 1]), at ? 0.8 : 1, at])), 0.4, 1.2));

// Captains and bosses have an entrance each.
const enter = (d, x, seconds = 1.3) => hall(d, x, 0.45, seconds);
def('sign_street_enforcer', -12, 1, d => enter(d, d.mix(...[0, 0.13, 0.26].map(at => [steel(d, d.r.near(760, 0.1), 0.35, 'plate'), 0.3, at]), [sign(d, 0.9, 118, 72, ['uh', 'ah', 'oh'], 0.28, 0.84), 1, 0.3], [thump(d, 0.7, 120, 32, 3.4), 1.4, 0.3])));
def('sign_gang_lieutenant', -13, 1, d => enter(d, d.mix([d.shape(d.sweep(0.7, 2050, 2500, 0.2), t => sin(PI * t)), 0.35], [sign(d, 0.8, 165, 112, ['eh', 'ah', 'uh'], 0.14), 1, 0.55], [action(d, [[0.5, 1100, 1, 0.1], [0.62, 1700, 1]]), 0.8])));
def('sign_warehouse_boss', -11.5, 1, d => enter(d, d.mix([steel(d, 150, 1.4, 'plate'), 0.4], [thump(d, 0.9, 95, 28, 3.6), 1.8], [sign(d, 0.95, 98, 60, ['oh', 'oh', 'mm'], 0.32, 0.8), 1, 0.36])));
def('sign_butcher', -12, 1, d => enter(d, d.mix([d.shape(d.svf(d.noise(0.6), t => 2600 + 3600 * t, 9), t => sin(PI * t)), 1.8], [steel(d, 2450, 1.1), 0.3, 0.42], [sign(d, 0.9, 94, 56, ['uh', 'oh', 'mm'], 0.34, 0.78), 1, 0.55], [thump(d, 0.6, 110, 30, 3.4), 1.3, 0.55])));
def('sign_rico', -12, 1, d => enter(d, d.mix([motor(d, 1.4, t => 30 + 90 * (t < 0.35 ? t * 2.4 : 0.35 + t)), 1], [d.shape(d.gain(d.svf(d.noise(0.8), () => 1250, 14), 7), t => 1 - t), 0.5, 0.5], [sign(d, 0.5, 190, 125, ['ah', 'eh'], 0.12), 0.7, 0.95])));
def('sign_commander_hayes', -12.5, 1, d => enter(d, d.mix([d.shape(d.low(d.drive(d.sweep(1.3, 520, 760, 0.5, 'saw'), 2), 2600), t => sin(PI * t)), 0.55], [d.decay(d.band(d.noise(0.2), 2300, 1.4), 0.12), 1], [thump(d, 0.7, 120, 32, 3.4), 1.5, 0.62])));
def('sign_razor', -13, 1, d => enter(d, d.mix([whoosh(d, 0.18, 2000, 7800, { q: 3 }), 1], [whoosh(d, 0.18, 2300, 8400, { q: 3 }), 1, 0.17], [steel(d, 3150, 1.2), 0.32, 0.36], [thump(d, 0.4, 150, 46), 1.1, 0.36])));
def('sign_dockmaster', -11.5, 1, d => enter(d, d.mix([d.shape(d.low(d.drive(d.mix([d.sweep(1.5, 80, 78, 1, 'saw'), 0.5], [d.sweep(1.5, 120, 117, 1, 'saw'), 0.4]), 2.4), 900), t => Math.min(t * 8, 1) * (1 - t) ** 0.4), 1], [sign(d, 0.9, 96, 62, ['oh', 'ah', 'oh'], 0.32, 0.78), 0.9, 0.7], [thump(d, 0.7, 100, 30, 3.4), 1.3, 0.7])));
def('sign_collector', -14, 1, d => enter(d, d.mix([d.grains(0.7, 26, shard(4400, 0.18), 0.9), 0.7], ...[0.3, 0.52, 0.74].map((at, i) => [throat(d, i === 2 ? 0.4 : 0.2, 215 - i * 8, [250, 225, 140][i], ['ah', 'ah'], { breath: 0.4 }), 0.8, at]))));
def('sign_blackout', -11.5, 1, d => enter(d, d.mix([L.power_down[2](d), 1.1], [thump(d, 0.8, 92, 24, 4), 1.9, 0.9], [d.decay(d.band(d.noise(0.2), 2600, 0.8), 0.08), 1, 0.9])));
def('sign_victor_cross', -12.5, 1, d => enter(d, d.mix([L.draw_katana[2](d), 1.1], [steel(d, 1560, 1.6), 0.24, 0.17], [sign(d, 0.8, 128, 86, ['ah', 'oh', 'mm'], 0.12, 0.94), 0.8, 0.24], [thump(d, 0.7, 120, 32, 3.4), 1.3, 0.24])));
def('sign_don_alessandro', -11.5, 1, d => enter(d, d.mix(...[0, 0.42].map(at => [thump(d, 0.12, 230, 130, 2), 0.8, at]), [thump(d, 1.1, 92, 24, 4), 2, 0.84], [sign(d, 0.95, 112, 76, ['oh', 'ah', 'mm'], 0.14, 0.86), 0.7, 0.84], [d.modal(1.8, [[196, 1, 1.6], [393, 0.6, 1.2], [588, 0.4, 0.8]]), 0.25, 0.84]), 1.8));
const blade = d => L.draw_katana[2](d), low = (d, a, b, at) => [sign(d, 0.8, a, b, ['uh', 'ah', 'oh'], 0.28, 0.82), 0.9, at];
def('sign_captain_iron', -12.5, 1, d => enter(d, d.mix([L.steam[2](d), 0.6], [steel(d, 280, 0.6, 'plate'), 0.36, 0.3], [thump(d, 0.6, 115, 32, 3.2), 1.4, 0.3], low(d, 108, 68, 0.36))));
def('sign_captain_harpoon', -13, 1, d => enter(d, d.mix(...Array.from({ length: 7 }, (_, i) => [steel(d, d.r.near(980, 0.14), 0.09, 'bar'), 0.5, i * 0.055]), [steel(d, 640, 0.7, 'bar'), 0.4, 0.44], low(d, 122, 78, 0.44))));
def('sign_captain_foreman', -13.5, 1, d => enter(d, d.mix([d.shape(d.mix([d.sweep(0.75, 1870, 1900, 0.02), 0.5], [d.sweep(0.75, 2240, 2270, 0.02), 0.4], [d.band(d.noise(0.75), 2100, 3), 0.4]), t => Math.min(t * 20, 1) * Math.min((1 - t) * 14, 1) * (0.75 + 0.25 * sin(t * 170))), 0.6], low(d, 130, 90, 0.8))));
def('sign_captain_stitch', -14.5, 1, d => enter(d, d.mix([steel(d, 3300, 0.6), 0.35], [steel(d, 3900, 0.6), 0.3, 0.12], [throat(d, 0.9, 150, 118, ['mm', 'oo', 'mm'], { breath: 0.7 }), 0.8, 0.2])));
def('sign_captain_crucible', -12, 1, d => enter(d, d.mix([d.shape(d.svf(d.noise(1.1), t => 300 + 1500 * sin(PI * t), 0.6, 'low'), t => sin(PI * t)), 2], [steel(d, 175, 0.9, 'plate'), 0.36, 0.45], low(d, 96, 60, 0.5))));
def('sign_captain_pike', -13, 1, d => enter(d, d.mix(...[0, 0.17, 0.34].map(at => [L.hit_blunt[2](d), 0.8, at]), low(d, 125, 92, 0.5))));
def('sign_captain_crow', -14.5, 1, d => enter(d, d.mix([throat(d, 0.26, 560, 400, ['ah', 'eh'], { rough: 0.5, breath: 0.6, tract: 1.3 }), 0.9], [throat(d, 0.3, 590, 380, ['ah', 'eh'], { rough: 0.5, breath: 0.6, tract: 1.3 }), 0.9, 0.34], [whoosh(d, 0.4, 400, 2600, { q: 1.4 }), 0.9, 0.55])));
def('sign_captain_stoker', -11.5, 1, d => enter(d, d.mix(...[0, 0.5].map(at => [d.mix([steel(d, 205, 0.7, 'plate'), 0.36], [thump(d, 0.4, 110, 34, 3), 1.4]), 1, at]), low(d, 90, 54, 0.6)), 1.6));
def('sign_captain_croupier', -15, 1, d => enter(d, d.mix(...Array.from({ length: 16 }, (_, i) => [click(d, d.r.near(3400, 0.2), 4), 0.9, i * 0.032]), [throat(d, 0.5, 210, 150, ['ah', 'ah', 'mm'], { breath: 0.5 }), 0.8, 0.62], [L.perfect[2](d), 0.4, 0.55])));
def('sign_captain_handler', -13, 1, d => enter(d, d.mix([d.decay(d.band(d.noise(0.14), 2500, 1.6), 0.1), 1.2], [d.shape(d.drive(d.sweep(0.5, 880, 880, 1, 'saw'), 3), t => Math.min(t * 20, 1) * Math.min((1 - t) * 20, 1)), 0.22, 0.1], low(d, 118, 82, 0.62))));
def('sign_captain_silas', -13.5, 1, d => enter(d, d.mix([blade(d), 1], [steel(d, 1950, 1.2), 0.26, 0.2], [throat(d, 0.6, 128, 100, ['mm', 'uh', 'mm'], { breath: 0.45 }), 0.7, 0.35])));
def('sign_captain_harrow', -14, 1, d => enter(d, d.mix([d.modal(1.4, [[1318, 1, 1.1], [2640, 0.5, 0.7], [3970, 0.3, 0.4]]), 0.35], [thump(d, 0.1, 230, 130, 2), 0.9, 0.5], [thump(d, 0.1, 230, 130, 2), 0.9, 0.72], [throat(d, 0.6, 122, 98, ['mm', 'oh', 'mm'], { breath: 0.4 }), 0.7, 0.8])));

// Far away. Each is heard now and then in its place.
def('siren_far', -24, 1, d => distant(d, d.shape(d.low((() => { const x = d.make(3); let p = 0; for (let i = 0; i < x.length; i++) { p += (690 + 210 * sin(2 * PI * i / d.rate / 1.4)) / d.rate; x[i] = sin(2 * PI * p) + 0.3 * sin(4 * PI * p); } return x; })(), 1500), t => sin(PI * t))));
def('dog_far', -25, 2, d => distant(d, d.mix(...[0, 0.26, d.r.in(0.7, 0.9)].map(at => [throat(d, 0.13, d.r.near(330, 0.1), 210, ['ah', 'oh'], { rough: 0.4, breath: 0.5, attack: 0.008 }), 1, at]))));
def('horn_far', -25, 2, d => distant(d, d.mix(...[0, 0.42].map((at, i) => [d.shape(d.mix([d.sweep(i ? 0.6 : 0.28, 392, 392, 1, 'saw'), 0.5], [d.sweep(i ? 0.6 : 0.28, 494, 494, 1, 'saw'), 0.5]), t => Math.min(t * 20, 1) * Math.min((1 - t) * 14, 1)), 1, at])), 1100));
def('train_far', -23, 1, d => distant(d, L.train[2](d), 650, 1.8));
def('traffic_far', -24, 3, d => distant(d, d.shape(d.mix([motor(d, 2.6, t => 52 - 14 * t), 0.5], [d.band(d.noise(2.6), 700, 0.5), 1]), t => sin(PI * t) ** 2), 1000));
def('talk_far', -26, 3, d => distant(d, d.mix(...Array.from({ length: 7 }, (_, i) => [throat(d, d.r.in(0.1, 0.24), d.r.in(115, 215), d.r.in(100, 200), [d.r.pick(['ah', 'eh', 'oh', 'uh']), d.r.pick(['ee', 'oh', 'mm', 'uh'])], { breath: 0.3 }), d.r.in(0.5, 1), i * 0.23 + d.r.in(0, 0.08)])), 1300, 1));
def('bird_call', -27, 3, d => distant(d, d.mix(...[0, 0.14, 0.3].map(at => [d.shape(d.sweep(0.1, d.r.in(2600, 3300), d.r.in(2500, 3800), 0.05), t => sin(PI * t)), 1, at])), 4500, 1));
def('foghorn', -21, 1, d => distant(d, d.shape(d.low(d.drive(d.mix([d.sweep(2.2, 91, 87, 0.8, 'saw'), 0.6], [d.sweep(2.2, 137, 131, 0.8, 'saw'), 0.3]), 1.6), 420), t => Math.min(t * 6, 1) * Math.min((1 - t) * 5, 1)), 700, 2.4));
def('clank_far', -24, 3, d => distant(d, d.mix([steel(d, d.r.near(300, 0.16), 0.8, 'plate'), 1], [steel(d, d.r.near(250, 0.16), 0.6, 'plate'), 0.7, d.r.near(0.34, 0.2)]), 1900));
def('gull', -26, 3, d => distant(d, d.mix(...[0, 0.25, 0.48].map(at => [throat(d, 0.24, d.r.near(960, 0.08), 620, ['ah', 'eh'], { rough: 0.2, breath: 0.4, tract: 1.5 }), 1, at])), 3200, 1));
def('bell_far', -23, 1, d => distant(d, d.modal(2.6, [[523, 1, 2.4], [1046, 0.6, 1.8], [1244, 0.5, 1.4], [1570, 0.4, 1], [2090, 0.3, 0.7]]), 2200, 2));
def('cheer_far', -22, 2, d => distant(d, d.shape(d.mix([d.band(d.noise(2), 900, 0.5), 1.4], ...Array.from({ length: 14 }, () => [throat(d, d.r.in(0.5, 1.1), d.r.in(150, 330), d.r.in(200, 420), ['ah', 'eh', 'ah'], { breath: 0.5 }), 0.25, d.r.in(0, 0.8)])), t => sin(PI * Math.min(t * 1.2, 1)) ** 0.7), 1800, 1.4));
def('steam_far', -26, 1, d => distant(d, L.steam[2](d), 3200, 1.2));
def('phone_far', -27, 1, d => distant(d, d.mix(...[0, 0.6].map(at => [d.shape(d.modal(0.4, [[1480, 1, 2], [1760, 1, 2]]), t => (0.5 + 0.5 * sin(t * 100)) * (1 - t * 0.5)), 1, at])), 2600, 0.8));
def('radio_far', -26, 2, d => distant(d, d.band(d.mix([d.noise(1.1), 0.12], ...Array.from({ length: 5 }, (_, i) => [throat(d, 0.15, d.r.in(120, 160), d.r.in(110, 160), [d.r.pick(['ah', 'eh', 'uh']), d.r.pick(['oh', 'mm'])], { breath: 0.2 }), 1, 0.1 + i * 0.19])), 1700, 1.6), 3000, 0.7));
def('crow', -25, 2, d => distant(d, d.mix(...[0, 0.38].map(at => [throat(d, 0.27, d.r.near(540, 0.06), 390, ['ah', 'ah'], { rough: 0.6, breath: 0.7, tract: 1.3 }), 1, at])), 2400, 1.1));
def('rubble', -23, 3, d => distant(d, d.mix([d.grains(1, 90, shard(900, 0.02), 1.3), 1], [thump(d, 0.3, 110, 50), 0.9, 0.08]), 2000, 1.1));
def('coins_far', -27, 3, d => distant(d, d.grains(0.6, 16, shard(3900, 0.16), 1), 6000, 0.7));
def('alarm_far', -26, 1, d => distant(d, d.mix(...[0, 0.7, 1.4].map(at => [d.shape(d.low(d.sweep(0.5, 440, 440, 1, 'saw'), 1400), t => Math.min(t * 20, 1) * Math.min((1 - t) * 20, 1)), 1, at])), 1200));
def('thunder_far', -20, 2, d => distant(d, d.mix([d.shape(d.low(d.noise(3), 170), t => (Math.exp(-t * 3.4) + 0.5 * Math.exp(-((t - 0.35) ** 2) * 60)) * Math.min(t * 20, 1)), 3], [thump(d, 1.4, 62, 25, 2), 1, 0.1]), 420, 2.6));
def('elevator_far', -26, 1, d => distant(d, chime(d, [1046, 784], 0.32, 1), 2600, 0.9));
def('clock_far', -28, 1, d => distant(d, d.mix(...[0, 1].map(at => [d.mix([click(d, 2300, 4), 1], [click(d, 1500, 5), 0.8, 0.5]), 1, at])), 3600, 0.5));
def('drip_far', -27, 3, d => distant(d, d.mix(...[0, d.r.in(0.4, 0.7)].map(at => [d.decay(d.sweep(0.07, d.r.in(700, 1100), d.r.in(1500, 2300), 0.02), 0.06), 1, at])), 4500, 1.5));
def('neon_far', -28, 2, d => distant(d, d.shape(d.band(d.drive(d.sweep(0.8, 120, 120, 1, 'saw'), 5), 1900, 0.8), t => (sin(t * 47) * sin(t * 23 + 1) > 0.1 ? 1 : 0.08) * (1 - t * 0.4)), 5000, 0.4));

// --- Places: ten seconds or so that go round for ever, in stereo. `bed(d, side)` is called once for each ear.
const wave = (d, x, seconds, depth, phase) => { const w = 2 * PI / (seconds * d.rate); for (let i = 0; i < x.length; i++) x[i] *= 1 - depth + depth * sin(i * w + phase); return x; };
const hiss = (d, s, low, high, g, swell = 0, depth = 0, side = 0) => { const x = d.gain(d.low(d.high(d.noise(s), low), high), g); return swell ? wave(d, x, swell, depth, side * 1.7) : x; };
const events = (d, s, count, make, g) => { const x = d.make(s); for (let i = 0; i < count; i++) d.add(x, make(d), d.r.in(0, s * 0.96), d.r.in(0.2, 1) * g, true); return x; };
const hums = (d, s, rows) => d.mix(...rows.map(([f, g]) => [d.sweep(s, f, f, 1), g]));
const murmur = (d, s, count, g) => d.low(events(d, s, count, e => throat(e, e.r.in(0.12, 0.5), e.r.in(105, 235), e.r.in(95, 220), [e.r.pick(['ah', 'eh', 'oh', 'uh']), e.r.pick(['oh', 'mm', 'ee', 'uh'])], { breath: 0.35 }), g), 1500);
const BEDS = {};
const bed = (id, seconds, db, make) => { BEDS[id] = [seconds, db, make]; };
bed('rain', 10, -20, (d, k, s) => d.mix([hiss(d, s, 900, 9000, 0.5), 1], [hiss(d, s, 200, 900, 0.3), 1], [events(d, s, 700, e => click(e, e.r.in(1500, 6500), 2, 2), 0.4), 1]));
bed('crowd', 12, -20, (d, k, s) => d.mix([hiss(d, s, 250, 1300, 0.5, s / 3, 0.25, k), 1], [murmur(d, s, 150, 0.32), 1]));
bed('fire', 9, -20, (d, k, s) => d.mix([hiss(d, s, 40, 420, 1, s / 4, 0.3, k), 1.4], [events(d, s, 150, e => click(e, e.r.in(900, 5200), e.r.in(1, 5), 1.5), 0.9), 1], [hiss(d, s, 1200, 5000, 0.1, s / 5, 0.5, k), 1]));
bed('water', 12, -20, (d, k, s) => d.mix([hiss(d, s, 150, 1400, 0.8, s / 3, 0.5, k), 1], [hiss(d, s, 1400, 6000, 0.24, s / 3, 0.7, k + 0.6), 1], [events(d, s, 60, e => e.decay(e.sweep(0.06, e.r.in(400, 900), e.r.in(900, 1700), 0.02), 0.05), 0.2), 1]));
bed('hum', 8, -21, (d, k, s) => d.mix([hums(d, s, [[60, 0.4], [120, 0.3], [180.25, 0.08], [240.5, 0.06]]), 1], [hiss(d, s, 80, 500, 0.2), 1]));
bed('engine', 8, -20, (d, k, s) => d.mix([d.low(motor(d, s, () => 46), 700), 1], [hiss(d, s, 80, 900, 0.4), 1]));
bed('steam_bed', 10, -21, (d, k, s) => d.mix([hiss(d, s, 1800, 7000, 0.24, s / 4, 0.6, k), 1], [hiss(d, s, 60, 400, 0.6), 1], [events(d, s, 14, e => steel(e, e.r.near(420, 0.3), 0.3, 'plate'), 0.1), 1]));
bed('train_ride', 9.28, -19, (d, k, s) => d.mix([hiss(d, s, 40, 330, 1.4), 1], [hiss(d, s, 500, 1900, 0.16, s / 2, 0.4, k), 1], ...Array.from({ length: Math.floor(s / 0.58) }, (_, i) => [d.mix([thump(d, 0.09, 170, 76), 0.8], [thump(d, 0.09, 160, 72), 0.6, 0.13], [steel(d, 330, 0.12, 'plate'), 0.12]), 0.8, i * 0.58])));
bed('city_night', 12, -29, (d, k, s) => d.mix([hiss(d, s, 45, 340, 1.2, s, 0.3, k), 1], [hiss(d, s, 500, 1800, 0.1, s / 2, 0.4, k), 1], [events(d, s, 5, e => e.shape(e.band(e.noise(2), 620, 0.6), t => sin(PI * t) ** 2), 0.5), 1]));
bed('city_day', 12, -28, (d, k, s) => d.mix([hiss(d, s, 60, 520, 1, s, 0.25, k), 1], [murmur(d, s, 40, 0.12), 1], [events(d, s, 8, e => e.shape(e.band(e.noise(1.7), 760, 0.6), t => sin(PI * t) ** 2), 0.5), 1], [events(d, s, 9, e => e.shape(e.sweep(0.09, e.r.in(2800, 3400), e.r.in(2600, 3800), 0.04), t => sin(PI * t)), 0.05), 1]));
bed('harbour', 12, -27, (d, k, s) => d.mix([hiss(d, s, 100, 900, 0.8, s / 3, 0.45, k), 1], [hiss(d, s, 1300, 5000, 0.14, s / 3, 0.6, k + 0.5), 1], [events(d, s, 7, e => steel(e, e.r.near(430, 0.2), 0.7, 'plate'), 0.06), 1]));
bed('machinery', 8, -25, (d, k, s) => d.mix([hums(d, s, [[49, 0.6], [98, 0.35], [147, 0.12]]), 1], [hiss(d, s, 90, 900, 0.3), 1], ...Array.from({ length: 8 }, (_, i) => [d.mix([thump(d, 0.16, 120, 52), 0.8], [steel(d, 240, 0.2, 'plate'), 0.12]), i % 4 === 0 ? 0.7 : 0.4, i])));
bed('wind', 12, -26, (d, k, s) => { const x = d.svf(d.noise(s), t => 420 + 260 * sin(2 * PI * t * 2 + k) + 120 * sin(2 * PI * t * 5 + k * 2), 1.6); return d.mix([d.gain(wave(d, x, s / 3, 0.4, k), 1.6), 1], [hiss(d, s, 60, 300, 0.6), 1]); });
bed('office_hum', 8, -32, (d, k, s) => d.mix([hums(d, s, [[100, 0.2], [200, 0.1], [300, 0.04]]), 1], [hiss(d, s, 90, 600, 0.4), 1], [events(d, s, 9, e => click(e, 2400, 3), 0.08), 1]));
bed('casino_floor', 12, -26, (d, k, s) => d.mix([hiss(d, s, 250, 1400, 0.34), 1], [murmur(d, s, 110, 0.26), 1], [events(d, s, 26, e => shard(3600, 0.18)(e), 0.05), 1], [events(d, s, 9, e => chime(e, [880, 1108, 1318], 0.07, 0.2), 0.05), 1]));
bed('bunker_hum', 8, -28, (d, k, s) => d.mix([hums(d, s, [[50, 0.5], [75, 0.2], [150, 0.09]]), 1], [hiss(d, s, 40, 260, 0.7), 1], [events(d, s, 4, e => e.shape(e.band(e.noise(0.7), 1900, 0.8), t => sin(PI * t)), 0.06), 1]));
bed('tower_air', 12, -30, (d, k, s) => d.mix([hiss(d, s, 180, 950, 0.5, s / 2, 0.3, k), 1], [hums(d, s, [[60, 0.12]]), 1]));
bed('crowd_low', 12, -26, (d, k, s) => d.mix([hiss(d, s, 170, 700, 0.6, s / 3, 0.2, k), 1], [murmur(d, s, 130, 0.3), 1], [events(d, s, 5, e => thump(e, 0.2, 120, 60), 0.2), 1]));
bed('rain_roof', 10, -26, (d, k, s) => d.mix([hiss(d, s, 400, 3600, 0.4), 1], [hiss(d, s, 80, 380, 0.5), 1], [events(d, s, 380, e => e.modal(0.03, [[e.r.in(500, 1500), 1, 0.02]]), 0.4), 1]));
bed('tunnel_air', 12, -28, (d, k, s) => d.mix([hiss(d, s, 45, 260, 1.4, s / 2, 0.35, k), 1], [d.wet(events(d, s, 9, e => e.decay(e.sweep(0.06, e.r.in(700, 1200), e.r.in(1500, 2200), 0.02), 0.05), 0.3), 1, 1.4).slice(0, d.n(s)), 1]));
bed('kitchen_busy', 10, -28, (d, k, s) => d.mix([hiss(d, s, 300, 1600, 0.4), 1], [events(d, s, 90, e => click(e, e.r.in(3000, 7000), 2, 2), 0.2), 1], [events(d, s, 10, e => steel(e, e.r.near(1500, 0.4), 0.2, 'plate'), 0.06), 1], [hums(d, s, [[100, 0.1]]), 1]));
bed('arcade_floor', 12, -27, (d, k, s) => d.mix([hiss(d, s, 80, 500, 0.4), 1], [events(d, s, 30, e => e.decay(e.sweep(e.r.in(0.08, 0.25), e.r.pick([440, 523, 659, 880, 1046]), e.r.pick([330, 659, 988, 1318]), 0.06, 'tri'), 0.2, 0.004), 0.14), 1], [hums(d, s, [[120, 0.08]]), 1]));
bed('clinic_hum', 10, -31, (d, k, s) => d.mix([hums(d, s, [[100, 0.18], [200, 0.12], [400.5, 0.03]]), 1], [hiss(d, s, 100, 700, 0.3), 1], ...Array.from({ length: 9 }, (_, i) => [d.shape(d.sweep(0.09, 990, 990, 1), t => sin(PI * t)), 0.04, i * 1.11])));
bed('chapel_air', 12, -30, (d, k, s) => d.mix([hiss(d, s, 70, 480, 0.8, s / 2, 0.3, k), 1], [wave(d, hums(d, s, [[146.8, 0.06], [220, 0.05], [293.7, 0.03]]), s / 2, 0.4, k), 1]));
bed('laundry_steam', 10, -27, (d, k, s) => d.mix([hiss(d, s, 1500, 6000, 0.14, s / 4, 0.6, k), 1], [hiss(d, s, 60, 380, 0.8), 1], ...Array.from({ length: 20 }, (_, i) => [thump(d, 0.1, 105, 62), 0.36, i * 0.5])));
bed('greenhouse_air', 12, -31, (d, k, s) => d.mix([hiss(d, s, 200, 1400, 0.3, s / 2, 0.3, k), 1], [events(d, s, 20, e => e.decay(e.sweep(0.05, e.r.in(900, 1500), e.r.in(1700, 2600), 0.015), 0.04), 0.1), 1], [events(d, s, 7, e => e.shape(e.sweep(0.08, e.r.in(3000, 3600), e.r.in(3000, 4000), 0.04), t => sin(PI * t)), 0.04), 1]));
bed('theatre_low', 12, -30, (d, k, s) => d.mix([hiss(d, s, 80, 500, 0.7, s, 0.2, k), 1], [murmur(d, s, 40, 0.16), 1], [events(d, s, 4, e => planks(e), 0.12), 1]));

module.exports = { LIST: L, BEDS };
