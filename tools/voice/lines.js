// Everything that is spoken, with an id for each line.
//   story   what the game shows as text: data/dialogue, data/stages. Ids are "level_01/opening/3" and "level_01/arcade.in/0".
//   fight   what is only heard, or shown as a word over somebody's head. Ids are "taunt_2", in the folder of the speaker.
'use strict';
const fs = require('fs');

/// Who reads the captions. They have no speaker; the owner chose Mabullet.
const NARRATOR = 'mabullet';
/// Written one way, said another. Only for the ear; the text on the page stays as it is.
const SAID = [
	[/^CROSS & M\. AUTO REPAIR\./, 'Cross and M, auto repair.'], [/\b(THIS|MY|ALL|FALL|DON'T|NOT|THE|HOUSE)\b/g, m => m.toLowerCase()], [/BLOODLINE: the LAST PROMISE\./, 'Bloodline. The last promise.'], [/"\.\.\.V\.C\."/, 'V. C.'], [/'09/, 'oh nine'], [/Zero-seven/, 'Zero seven'],
	[/\b9 March/g, 'ninth of March'], [/\bMrs\b/g, 'Missus'], [/\bMr\./g, 'Mister'], [/THE Mabullet/, 'The Mabullet'], [/\bRED\b/, 'red'], [/Of NINE|of NINE/g, 'of nine'], [/to NINE/, 'to nine'], [/the LEDGER/, 'the ledger'], [/NIA!/, 'Nia!'], [/DAD!/, 'Dad!'], [/VICTOR!/, 'Victor!'],
	[/MY LORRY!/, 'My lorry!'], [/["“”]/g, ''], [/^\.\.\./, ''], [/\.\.\.$/, '.'], [/([.?!]) ?\.\.\. ?/g, '$1 '], [/\.\.\. ?/g, ', '], [/Okoro/g, 'Oh-koro'], [/Mabullet/g, 'Ma-bullet'],
];
/// Lines shown as a headline in the middle of a fight, and who shouts them.
const HEADLINES = {
	'The back room heard that!': 'thug', 'Van 2 is back!': 'mabullet', 'The cook has a cleaver, and friends!': 'mabullet', 'The house sends its collector!': 'announcer', 'Rico sent his own!': 'mabullet', 'All units! All of them!': 'radio',
	'Through the big window!': 'thug', 'Security, to the slot hall!': 'radio', 'He sent his best!': 'mabullet', '"Go! All of you, go!"': 'mabullet', 'Reinforcements!': 'mabullet',
	// Defeat.
	"Get up. She's waiting.": 'mabullet', 'The van is gone. Run faster.': 'mabullet', 'Too slow. Again.': 'mabullet', 'Gone. Run faster.': 'mabullet',
	// Balloons in the menus.
	'One breath.': 'mabullet', 'Hold on, Nia.': 'mabullet', 'I am not done.': 'mabullet', 'Think. Then hit.': 'mabullet', 'Who is first?': 'mabullet', 'One step closer, Nia.': 'mabullet', 'Which one tonight?': 'mabullet', 'Let me look at it.': 'mabullet',
	'I draw everything I see. Did you find them?': 'nia', 'Set it up the way you like it.': 'dez', 'Come on, then! Show me something.': 'bruiser', 'Thank you for playing.': 'nia',
};
/// How much a mood adds to somebody's usual feeling.
const MOODS = { neutral: 0, determined: 0.05, happy: 0.12, laughing: 0.3, tender: -0.15, worried: 0.12, sad: -0.12, angry: 0.3, shocked: 0.4 };

function say(text) { for (const [from, to] of SAID) text = text.replace(from, to); return text.trim(); }

function story(root = '.') {
	const list = [];
	const add = (level, scene, lines) => lines.forEach((line, i) => {
		const speaker = line.speaker || NARRATOR;
		list.push({ id: `${level}/${scene}/${i}`, speaker, text: line.text, said: say(line.text), mood: line.mood || 'neutral', caption: !line.speaker, file: `${speaker}/story_${level.slice(6)}_${scene.replace('.', '_')}_${i}` });
	});
	for (let n = 1; n <= 12; n++) {
		const level = 'level_' + String(n).padStart(2, '0');
		for (const [scene, lines] of Object.entries(JSON.parse(fs.readFileSync(`${root}/data/dialogue/${level}.json`)))) add(level, scene, lines);
		const stage = JSON.parse(fs.readFileSync(`${root}/data/stages/${level}.json`));
		for (const part of stage.districts || stage) for (const [scene, lines] of Object.entries(part.talks || {})) add(level, `${part.id}.${scene}`, lines);
	}
	const headlines = { ...HEADLINES };
	// What bosses say when a phase begins and when they fall. A last line without a pause for breath is a caption.
	for (const folder of ['enemies', 'captains']) for (const file of fs.readdirSync(`${root}/resources/${folder}`).filter(f => f.endsWith('.tres'))) {
		const source = fs.readFileSync(`${root}/resources/${folder}/${file}`, 'utf8');
		for (const [, kind, raw] of source.matchAll(/^(line|defeat_line) = ("(?:[^"\\]|\\.)+")/gm)) { const text = JSON.parse(raw); headlines[text] = kind === 'line' || text.includes('...') ? file.replace('.tres', '') : NARRATOR; }
	}
	Object.entries(headlines).forEach(([text, speaker]) => list.push({ id: `headline/${text}`, speaker, text, said: say(text), mood: text.includes('...') ? 'worried' : HEADLINES[text] ? (/!/.test(text) ? 'angry' : 'neutral') : speaker === NARRATOR ? 'neutral' : 'angry', caption: !text.includes('...') && speaker === NARRATOR && !HEADLINES[text], file: `${speaker}/headline_${text.toLowerCase().replace(/[^a-z0-9 ]/g, '').split(' ').slice(0, 5).join('_')}` }));
	return list;
}

// Sounds without words are asked for several at a time and cut apart: a voice needs a run-up.
const SMALL = { shout: ['Hah! Hyah! Rah!', 'Huh! Yah! Hah!'], hurt: ['Ugh! Argh! Oof!', 'Ow! Agh! Unh!'], fall: ['Aaaargh!', 'Noooo!'] };
const DEEP = { shout: ['Hrah! Rrragh! Huh!', 'Hoh! Hraaa! Rah!'], hurt: ['Urgh! Ungh! Hmph!', 'Oof! Urrgh! Grrh!'], fall: ['Uuuurgh!', 'Ooooh, no!'] };
const LIGHT = { shout: ['Hya! Hi-yah! Ha!', 'Hup! Yah! Hey!'], hurt: ['Ah! Ow! Ouch!', 'Eek! Agh! Oh!'], fall: ['Aaaah!', 'Whoaaa!'] };

/// [sounds, spot, taunt, up, rage, laugh, more]
const FIGHT = {
	street_fighter: [SMALL, ['There he is!', 'Oi! You!'], ['Come on, grandpa!', 'Is that all?', 'You want some?', 'Hit him!'], ['I am not done!', 'Lucky shot!'], ["I'll kill you!"], 'Ha ha ha!'],
	gunman: [SMALL, ['Contact!', 'I see him.'], ['Dance for me.', 'Hold still.', 'Nice and easy.', 'Got you covered.'], ['My good jacket.', 'All right, all right.'], ['Stay away from me!'], 'Heh heh heh.', { warn: ['Say cheese.', 'Eyes on me.'] }],
	rifleman: [SMALL, ['Target spotted!', 'He is here!'], ['In my sights.', 'Do not move.', 'Keep him busy!', 'One round. One man.'], ['Still in it!', 'Position lost!'], ['Falling back!'], 'Hm hm hm.', { warn: ['Taking the shot!', 'Lining up!'] }],
	grenadier: [LIGHT, ['Ooh, company!', 'Look, a target!'], ['Tick tock!', 'Mind your feet!', 'I brought presents!', 'Boom, boom!'], ['Careful, I am fragile!', 'My ears!'], ['Back, back, back!'], 'Hee hee hee hee!', { warn: ['Catch!', 'Fire in the hole!'] }],
	heavy_gunner: [DEEP, ['Heads down!', 'Found him.'], ['Say hello to her!', 'Plenty more in the belt!', 'Big target!', 'Run, little man!'], ['That tickled.', 'Up we get.'], ['Eat this!'], 'Hoh hoh hoh hoh!', { warn: ['Let it rain!', 'Open fire!'] }],
	bruiser: [DEEP, ['You. Come here.', 'Small man!'], ['I squash you.', 'Hold still.', 'My turn.', 'You hit like rain.'], ['Now I am angry.', 'Ow. Rude.'], ['Raaaah! Enough!'], 'Huh huh huh huh.'],
	breaker: [DEEP, ['Hammer time!', 'There you are.'], ['Mind the wall!', 'She wants a dance.', 'I fix you good.', 'Stand right there!'], ['Dropped my hammer.', 'Not broken yet!'], ['I will flatten you!'], 'Hah hah hah hah!'],
	mini_boss: [DEEP, ['Not on my block!', 'Well, well, well.'], ['Kneel!', 'Do you know who I am?', 'Pathetic.', 'I run this block!'], ['Nobody saw that.', 'You will pay for that.'], ['No more games!'], 'Mwah hah hah hah!'],
	assassin: [LIGHT, ['Hello, darling.', 'Shhh.'], ['Behind you.', 'Too slow.', 'Hold your breath.', 'Just a little cut.'], ['Clever.', 'That was not nice.'], ['No more playing.'], 'Heh heh heh heh.'],
	knifer: [LIGHT, ['Ooh, ooh, there!', 'Fresh meat!'], ['Snip, snip!', 'Tickle, tickle!', 'She is thirsty!', 'Where shall I start?'], ['Do that again!', 'Hee! That hurt!'], ['Slice you! Slice you!'], 'Hee hee ha ha ha!'],
	duelist: [SMALL, ['En garde!', 'At last.'], ['Dreadful footwork.', 'Is that a stance?', 'Allow me.', 'How disappointing.'], ['A lucky touch.', 'My coat!'], ['Insolence!'], 'Ah, hah hah hah.'],
	elite_fighter: [SMALL, ['Finally.', 'I will handle him.'], ['Predictable.', 'Is this the legend?', 'Slow.', 'I have seen better.'], ['Hm. Not bad.', 'You got lucky.'], ['Playtime is over!'], 'Hah. Hah hah.'],
	acrobat: [LIGHT, ['Whee, over here!', 'New partner!'], ["Can't catch me!", 'Too slow!', 'Up and over!', 'Ole!'], ['Ta-dah!', 'I meant to do that!'], ['Not fair, not fair!'], 'Woo hoo hoo hoo!', { roll: ['Whoop! Hup! Wheee!'] }],
	warden: [DEEP, ['Halt!', 'Stop right there!'], ['Back in line!', 'Hold the line!', 'Comply!', 'Final warning!'], ['Officer down. Officer up.', 'That is an offence!'], ['You asked for it!'], 'Hm. Hah hah.'],
	shield_bearer: [SMALL, ['Shields up!', 'Over here!'], ['Knock knock!', 'Good steel, that!', 'Try again!', "Can't get through!"], ['Where is my shield?', 'Cheap shot!'], ['Get off me!'], 'Ha ha! Nothing!'],
	ringleader: [SMALL, ['Showtime, gentlemen!', 'There is our man!'], ['Surround him!', 'Do not be shy!', 'Make it loud!', 'Work together!'], ['Who saw that?', 'The show goes on!'], ['Do I have to do everything?'], 'Ah hah hah hah!', { rally: ['Get him!', 'All together, now!', 'Everybody! Go!'] }],
	// Bosses, each at home in his own way of speaking.
	street_enforcer: [DEEP, ['Pay up.'], ['Teeth, please!', 'My gate!', 'Went soft, huh?'], ['That all you got?'], ['Now you pay double!'], 'Huh huh huh huh!'],
	gang_lieutenant: [SMALL, ['Look who it is.'], ['Earn your money, boys!', 'Do you know what this coat costs?', 'Shoot him!'], ['My coat!'], ['Everybody! Now!'], 'Ha ha ha! Beautiful!', { warn: ['Smile!', 'Right between the eyes!'], rally: ['Boys! Get out here!'] }],
	warehouse_boss: [DEEP, ['No docket.'], ['Handle with care!', 'This side up!', 'Returned to sender!'], ['Damaged goods.'], ['I am clearing this floor!'], 'Hoh hoh hoh hoh.'],
	butcher: [DEEP, ['Fresh.'], ['Hold still, meat.', 'Nice and lean.', 'Chop, chop.'], ['Hrrrm. Tough one.'], ['I will carve you!'], 'Huh, huh, huh, huh.'],
	rico: [SMALL, ['You! Again!'], ['Mind the paint!', 'Eat my dust!', 'Nine in the world!'], ['Not the face!'], ['That is it! That is it!'], 'Ha ha! Too fast!', { warn: ['Coming through!'] }],
	commander_hayes: [SMALL, ['Step aside.'], ['Order. Always order.', 'Squad, forward.', 'You are under arrest.'], ['Untidy.'], ['Enough of this.'], 'Hm. Hm. Hm.', { rally: ['Squad! To me.'] }],
	razor: [SMALL, ['The great Mabullet!'], ['Old man!', 'You taught us that!', 'Too slow, legend!'], ['Not yet!'], ['Look at me when I hit you!'], 'Ha! Ha ha ha!'],
	dockmaster: [DEEP, ['My crates!'], ['By the pound!', 'Over the side with you!', 'That is coming off your bill!'], ['Blast your eyes!'], ['Sink him! Sink him!'], 'Har har har har!'],
	collector: [LIGHT, ['Place your bets!'], ['The house always wins!', 'Oh, bad luck!', 'Double or nothing!'], ['How very rude!'], ['No more credit!'], 'Hoo hoo hoo hoo!'],
	blackout: [DEEP, ['Lights out.'], ['Over here.', 'I hear your heart.', 'Do not blink.'], ['Interesting.'], ['Darkness.'], 'Hhh, hah, hah, hah.'],
	victor_cross: [SMALL, ['Hello, brother.'], ['Like old times!', 'You always lead with your left!', 'Come on, brother!'], ['Good one.'], ['I am sorry, brother!'], 'Ha ha. God, I missed this.', { warn: ['Heads up!'] }],
	don_alessandro: [DEEP, ['Come here, my son.'], ['Manners!', 'I made you!', 'Ungrateful boy!'], ['You hit an old man?'], ['I will bury you myself!'], 'Heh, heh, heh, heh.'],
	captain_iron: [DEEP, ['Mind my floor!'], ['Spin cycle!', 'Iron and starch!', 'You need a wash!'], ['Ha! Good one!'], ['No more mister clean!'], 'Hah hah hah hah hah!'],
	captain_harpoon: [DEEP, ['Fish on the line!'], ['Gut and salt!', 'Reel him in!', 'Slippery one!'], ['Rough sea!'], ['All hands!'], 'Arr har har har!'],
	captain_foreman: [SMALL, ['Not on my list.'], ['Behind schedule!', 'Clock out!', 'Sign here!'], ['Noted.'], ['Overtime!'], 'Hm hm. Punctual.'],
	captain_stitch: [SMALL, ['The next patient, please.'], ['This may sting!', 'Say ah!', 'Hold still for the doctor!'], ['Just a scratch.'], ['Time to operate!'], 'Hm hm hm hm hm.'],
	captain_crucible: [DEEP, ['Fuel.'], ['Burn!', 'Feel the heat!', 'Everything melts!'], ['Still burning.'], ['Two thousand degrees!'], 'Hrah hah hah hah!'],
	captain_pike: [SMALL, ['Turn around, son.'], ['Stand down!', 'Do not make me!', 'I trained better men!'], ['Old bones.'], ['That is an order!'], 'Heh. Heh heh.'],
	captain_crow: [LIGHT, ['Caw, caw!'], ['Up here! No, here!', 'Heavy feet!', 'Watch the edge!'], ['Lost a feather!'], ['Now I fly!'], 'Kah hah hah hah!'],
	captain_stoker: [DEEP, ['Get out of my engine room.'], ['Feed the fire!', 'More coal!', 'Leave her be!'], ['Hot. Too hot.'], ['Into the furnace!'], 'Hrm, hrm, hrm, hrm.'],
	captain_croupier: [SMALL, ['Your bet, sir?'], ['Pick a card!', 'Now you see me!', 'Wrong cup!'], ['A misdeal.'], ['All in!'], 'Ah, hah hah. Voila!'],
	captain_handler: [SMALL, ['Stand in line.'], ['Down!', 'Good. Again.', 'You will learn.'], ['Disobedient.'], ['Release them all!'], 'Hm. Hm hm.'],
	captain_silas: [SMALL, ['End of the road.'], ['He warned me.', 'Nothing personal.', 'Stay down.'], ['Fair.'], ['For Mister Cross.'], 'Heh.  Heh.'],
	captain_harrow: [SMALL, ['Your coat, sir?'], ['Do wipe your feet!', 'Dinner is served!', 'Most irregular!'], ['How tiresome.'], ['I must insist!'], 'Heh, heh. Quite.'],
	mabullet: [{
		shout: ['Hah! Huh! Hup!', 'Hyah! Hah! Tss!'], heavy: ['Hraaah! Rrah!', 'Haaah! Hrrah!'], hurt: ['Ugh! Argh! Tch!', 'Oof! Ungh! Agh!'], roll: ['Hup! Hah! Huh!'], fall: ['No, not yet.', 'Nia...'],
	}, [], ['Next.', 'Come on, then.', 'You first.', 'I have all night. Almost.', 'Is that it?', 'Line up.'], ['I have had worse.', 'Now you have my attention.'], [], '', {
		parry: ['Nope.', 'Too slow.', 'Not today.', 'Nice try.'], finish: ['Stay down.', 'We are done.', 'Good night.', 'Sit this one out.'], kill: ['One less.', 'Who is next?', 'That is you done.', 'Sleep it off.'],
		win: ['Anybody else?', 'Tidy.', "That's the lot.", 'I am still in a hurry.'], fury: ['Enough!', 'My turn.'], low: ['Still standing.', 'Not here. Not now.'], dodge: ['Missed.', 'Close.'],
	}],
};
const NAMES = ['spot', 'taunt', 'up', 'rage'];
/// Sounds rather than words. They are cut apart where they are quiet.
const WORDLESS = ['shout', 'heavy', 'hurt', 'roll'];

function fight() {
	const list = [];
	for (const [speaker, [sounds, ...rest]] of Object.entries(FIGHT)) {
		const add = (kind, texts) => texts.forEach((text, i) => list.push({ id: `${kind}_${i + 1}`, kind, speaker, text, said: text, mood: ['hurt', 'fall', 'rage', 'heavy', 'shout'].includes(kind) ? 'angry' : kind === 'laugh' ? 'laughing' : 'determined', cut: WORDLESS.includes(kind), file: `${speaker}/${kind}_${i + 1}` }));
		for (const [kind, texts] of Object.entries(sounds)) add(kind, texts);
		NAMES.forEach((kind, i) => add(kind, rest[i]));
		if (rest[4]) add('laugh', [rest[4]]);
		for (const [kind, texts] of Object.entries(rest[5] || {})) add(kind, texts);
	}
	return list;
}

/// One short word alone is often swallowed. These get a run-up, which is cut off again.
const RUN_UP = { 'Melt!': 'Come on.', 'Dez.': 'Oh no.', 'Fuel.': 'Look at that.', 'Kneel!': 'Come on.', 'V. C.': 'Paid by order of' };

module.exports = { RUN_UP, story, fight, MOODS, NARRATOR, WORDLESS };
if (require.main === module) {
	const s = story(), f = fight(), cast = require('./cast.js'), by = {};
	for (const l of [...s, ...f]) by[l.speaker] = (by[l.speaker] || 0) + 1;
	console.log(s.length, 'story,', f.length, 'fight,', new Set([...s, ...f].map(l => l.file)).size, 'files; without a voice:', Object.keys(by).filter(k => !cast[k]), 'without a line:', Object.keys(cast).filter(k => !by[k]));
	console.log(s.filter(l => l.said !== l.text && !/Mabullet|Okoro/.test(l.text)).map(l => l.said).join('\n'));
}
