class_name Cast
extends RefCounted
## Every character's look and name in one place. Descriptions are in documentation/story_bible.md.

const NAMES: Dictionary = {
	&"mabullet": "Mabullet", &"nia": "Nia", &"amara": "Amara", &"thug": "Covenant thug", &"street_fighter": "Street Fighter",
	&"dez": "Dez Moreau", &"victor_cross": "Victor Cross", &"witness": "Shopkeeper", &"neighbour": "Old neighbour", &"radio": "Radio",
	&"announcer": "Ring announcer", &"officer": "Officer", &"dealer": "Dealer", &"guard": "Compound guard",
	&"street_enforcer": "The Street Enforcer", &"gang_lieutenant": "The Gang Lieutenant", &"warehouse_boss": "The Warehouse Boss",
	&"butcher": "The Butcher", &"rico": "Rico", &"commander_hayes": "Commander Hayes", &"razor": "Razor",
	&"dockmaster": "The Dockmaster", &"collector": "The Collector", &"blackout": "Blackout", &"don_alessandro": "Don Alessandro",
	&"captain_iron": "Big Iron Bram", &"captain_harpoon": "Old Harpoon", &"captain_foreman": "Foreman Kessler", &"captain_stitch": "Doctor Stitch", &"captain_crucible": "Crucible", &"captain_pike": "Sergeant Pike",
	&"captain_crow": "Crow", &"captain_stoker": "The Stoker", &"captain_croupier": "The Croupier", &"captain_handler": "Handler Brandt", &"captain_silas": "Silas", &"captain_harrow": "Mr. Harrow",
}
## Clothes that replace an enemy type's own, so each part of the city has its own crew.
const OUTFITS: Dictionary = {
	&"warehouse": {"top": Color(0.78, 0.42, 0.13), "trousers": Color(0.2, 0.23, 0.3), "accent": Color(0.95, 0.85, 0.4), "rolled": true, "tails": 0.0},
	&"club": {"bare_arms": true, "straps": true, "vest": false, "tattoos": true, "coat": false, "tails": 0.0, "trousers": Color(0.5, 0.11, 0.14), "accent": Color(0.95, 0.75, 0.25), "wraps": Color(0.85, 0.78, 0.66)},
	&"factory": {"top": Color(0.36, 0.36, 0.27), "trousers": Color(0.24, 0.2, 0.18), "accent": Color(1.0, 0.5, 0.15), "vest": true, "goggles": true, "tails": 0.0, "gloves": Color(0.5, 0.3, 0.16)},
	&"police": {"top": Color(0.13, 0.19, 0.38), "trousers": Color(0.1, 0.12, 0.22), "hair": FigureLook.Hair.CAP, "hair_color": Color(0.1, 0.13, 0.26), "vest": true, "coat": false, "tails": 0.0, "knee_pads": true, "gloves": Color(0.12, 0.12, 0.15), "accent": Color(0.85, 0.75, 0.35)},
	&"razors": {"top": Color(0.62, 0.62, 0.66), "trousers": Color(0.13, 0.13, 0.15), "accent": Color(0.9, 0.12, 0.2), "scarf": Color(0.75, 0.1, 0.16)},
	&"docks": {"top": Color(0.14, 0.4, 0.44), "trousers": Color(0.72, 0.54, 0.15), "accent": Color(0.95, 0.95, 0.9), "rolled": true},
	&"casino": {"top": Color(0.17, 0.09, 0.14), "trousers": Color(0.11, 0.08, 0.11), "suit": true, "vest": false, "coat": false, "tails": 0.0, "straps": false, "mask": false, "bare_arms": false, "gloves": Color(0.93, 0.9, 0.85), "accent": Color(0.85, 0.15, 0.25)},
	&"fortress": {"top": Color(0.2, 0.23, 0.2), "trousers": Color(0.14, 0.16, 0.14), "mask": true, "vest": true, "coat": false, "tails": 0.0, "knee_pads": true, "gloves": Color(0.1, 0.11, 0.1), "accent": Color(0.4, 0.9, 0.5)},
	&"cross": {"top": Color(0.34, 0.11, 0.2), "trousers": Color(0.12, 0.1, 0.14), "suit": true, "vest": false, "coat": false, "tails": 0.0, "straps": false, "bare_arms": false, "gloves": Color(0.12, 0.1, 0.13), "accent": Color(0.8, 0.8, 0.88)},
	&"palace": {"top": Color(0.88, 0.84, 0.76), "trousers": Color(0.8, 0.76, 0.68), "suit": true, "vest": false, "coat": false, "tails": 0.0, "straps": false, "mask": false, "bare_arms": false, "gloves": Color(0.16, 0.12, 0.13), "accent": Color(0.7, 0.1, 0.15)},
}

static var _looks: Dictionary = {}
static var _data: Dictionary = {}


static func get_look(id: StringName, outfit: StringName = &"") -> FigureLook:
	if _looks.is_empty():
		_build()
	var key: StringName = id if outfit == &"" else StringName("%s_%s" % [id, outfit])
	if not _looks.has(key) and _data.has(id) and OUTFITS.has(outfit):
		_looks[key] = FigureLook.create(_data[id].merged(OUTFITS[outfit], true))
	return _looks.get(key, _looks[&"thug"])


## Everyone with a look of their own.
static func get_ids() -> Array:
	if _looks.is_empty():
		_build()
	return _data.keys()


static func _build() -> void:
	_data = {
		# A torn sleeveless coat, bound forearms, brass in his locs. Red belongs to Nia's bracelet alone.
		&"mabullet": {
			"skin": Color(0.45, 0.27, 0.18), "hair": FigureLook.Hair.LOCS, "hair_color": Color(0.12, 0.085, 0.09), "top": Color(0.15, 0.25, 0.29),
			"trousers": Color(0.35, 0.32, 0.31), "boots": Color(0.4, 0.23, 0.13), "bare_arms": true, "tattoos": true, "vest": true, "bracelet": true,
			"beard": true, "brow_scar": true, "tails": 0.85, "lining": Color(0.72, 0.5, 0.2), "collar": true, "knee_pads": true, "accent": Color(0.88, 0.14, 0.16), "bulk": 1.12,
		},
		&"nia": {
			"skin": Color(0.5, 0.32, 0.22), "hair": FigureLook.Hair.PUFFS, "top": Color(0.99, 0.77, 0.16), "trousers": Color(0.28, 0.4, 0.62),
			"boots": Color(0.85, 0.3, 0.28), "coat": true, "soft": true, "bulk": 0.86, "head_size": 1.45,
		},
		&"amara": {"skin": Color(0.47, 0.3, 0.2), "hair": FigureLook.Hair.PUFFS, "top": Color(0.55, 0.3, 0.45), "soft": true, "bulk": 0.9},
		&"thug": {"skin": Color(0.55, 0.4, 0.3), "hair": FigureLook.Hair.HOOD, "top": Color(0.36, 0.17, 0.2), "mask": true, "gloves": Color(0.15, 0.12, 0.14)},
		# Quick fists: open jacket sleeves pushed up and taped hands.
		&"street_fighter": {
			"skin": Color(0.74, 0.54, 0.41), "hair": FigureLook.Hair.BEANIE, "hair_color": Color(0.74, 0.32, 0.14), "top": Color(0.64, 0.41, 0.22),
			"trousers": Color(0.27, 0.32, 0.43), "accent": Color(0.93, 0.72, 0.3), "rolled": true, "wraps": Color(0.88, 0.82, 0.7),
		},
		# A long coat with the collar up.
		&"gunman": {
			"skin": Color(0.58, 0.42, 0.32), "hair": FigureLook.Hair.HAT, "hair_color": Color(0.14, 0.3, 0.27), "top": Color(0.19, 0.44, 0.38),
			"trousers": Color(0.22, 0.22, 0.25), "coat": true, "tails": 0.9, "collar": true, "accent": Color(0.9, 0.7, 0.3), "gloves": Color(0.15, 0.13, 0.14),
		},
		# A wall of muscle in crossed leather.
		&"bruiser": {
			"skin": Color(0.72, 0.47, 0.35), "hair": FigureLook.Hair.NONE, "top": Color(0.6, 0.24, 0.19), "trousers": Color(0.25, 0.23, 0.27), "bare_arms": true,
			"straps": true, "beard": true, "hair_color": Color(0.5, 0.2, 0.09), "accent": Color(0.85, 0.7, 0.35), "wraps": Color(0.38, 0.25, 0.17), "bulk": 1.42, "head_size": 0.88,
		},
		# Thin, hooded, with a scarf that trails behind.
		&"assassin": {
			"skin": Color(0.68, 0.52, 0.42), "hair": FigureLook.Hair.HOOD, "hair_color": Color(0.34, 0.18, 0.46), "top": Color(0.36, 0.18, 0.5),
			"trousers": Color(0.16, 0.13, 0.21), "mask": true, "scarf": Color(0.62, 0.3, 0.75), "wraps": Color(0.2, 0.16, 0.25), "gloves": Color(0.14, 0.11, 0.17), "bulk": 0.86,
		},
		&"elite_fighter": {
			"skin": Color(0.38, 0.25, 0.18), "hair": FigureLook.Hair.MOHAWK, "hair_color": Color(0.88, 0.88, 0.92), "top": Color(0.15, 0.31, 0.6), "trousers": Color(0.13, 0.15, 0.24),
			"vest": true, "pauldron": Color(0.5, 0.55, 0.64), "gloves": Color(0.13, 0.14, 0.2), "knee_pads": true, "bulk": 1.1,
		},
		&"shield_bearer": {
			"skin": Color(0.62, 0.45, 0.34), "hair": FigureLook.Hair.HARD_HAT, "hair_color": Color(0.32, 0.37, 0.32), "top": Color(0.37, 0.44, 0.34),
			"trousers": Color(0.23, 0.26, 0.24), "vest": true, "mask": true, "knee_pads": true, "gloves": Color(0.17, 0.18, 0.16), "bulk": 1.18,
		},
		&"mini_boss": {
			"skin": Color(0.6, 0.42, 0.3), "hair": FigureLook.Hair.SLICK, "top": Color(0.7, 0.53, 0.16), "trousers": Color(0.18, 0.16, 0.19), "coat": true, "tails": 0.8,
			"beard": true, "chains": true, "cigar": true, "accent": Color(0.96, 0.82, 0.38), "bulk": 1.2,
		},
		# Spiked shoulder, chains and a red crest.
		&"street_enforcer": {
			"skin": Color(0.74, 0.52, 0.4), "hair": FigureLook.Hair.MOHAWK, "hair_color": Color(0.76, 0.13, 0.1), "top": Color(0.32, 0.35, 0.44), "trousers": Color(0.18, 0.18, 0.23),
			"boots": Color(0.12, 0.1, 0.1), "bare_arms": true, "tattoos": true, "straps": true, "chains": true, "beard": true, "pauldron": Color(0.38, 0.4, 0.48),
			"knee_pads": true, "accent": Color(0.8, 0.82, 0.88), "gloves": Color(0.2, 0.15, 0.14), "bulk": 1.48, "head_size": 0.92,
		},
		&"rifleman": {
			"skin": Color(0.5, 0.35, 0.26), "hair": FigureLook.Hair.BEANIE, "hair_color": Color(0.24, 0.24, 0.2), "top": Color(0.42, 0.39, 0.25), "trousers": Color(0.25, 0.24, 0.18),
			"vest": true, "scarf": Color(0.62, 0.5, 0.3), "gloves": Color(0.16, 0.15, 0.13), "knee_pads": true, "bulk": 1.05,
		},
		&"grenadier": {
			"skin": Color(0.66, 0.48, 0.37), "hair": FigureLook.Hair.SPIKES, "hair_color": Color(0.96, 0.48, 0.12), "top": Color(0.43, 0.27, 0.18), "trousers": Color(0.22, 0.2, 0.19),
			"coat": true, "straps": true, "goggles": true, "accent": Color(0.95, 0.75, 0.25), "gloves": Color(0.2, 0.15, 0.12), "bulk": 1.1,
		},
		# Bandana, bare chest under an open shirt, a knife in a reverse grip.
		&"knifer": {
			"skin": Color(0.66, 0.46, 0.34), "hair": FigureLook.Hair.SHORT, "hair_color": Color(0.1, 0.08, 0.09), "top": Color(0.5, 0.52, 0.2), "trousers": Color(0.2, 0.22, 0.28), "bare_arms": true,
			"tattoos": true, "scarf": Color(0.82, 0.62, 0.22), "wraps": Color(0.72, 0.66, 0.54), "accent": Color(0.9, 0.75, 0.3), "bulk": 0.92,
		},
		# Nothing loose, nothing heavy: made to move.
		&"acrobat": {
			"skin": Color(0.48, 0.32, 0.24), "hair": FigureLook.Hair.SPIKES, "hair_color": Color(0.2, 0.75, 0.72), "top": Color(0.1, 0.42, 0.46), "trousers": Color(0.86, 0.5, 0.18), "bare_arms": true,
			"stripe": Color(0.95, 0.9, 0.7), "wraps": Color(0.92, 0.88, 0.8), "knee_pads": true, "accent": Color(0.25, 0.85, 0.8), "bulk": 0.88,
		},
		# Padded from neck to knee, face behind a visor.
		&"warden": {
			"skin": Color(0.6, 0.45, 0.36), "hair": FigureLook.Hair.HARD_HAT, "hair_color": Color(0.24, 0.27, 0.36), "top": Color(0.3, 0.34, 0.46), "trousers": Color(0.18, 0.2, 0.28), "vest": true, "goggles": true,
			"pauldron": Color(0.42, 0.47, 0.6), "knee_pads": true, "gloves": Color(0.14, 0.15, 0.2), "accent": Color(0.6, 0.85, 1.0), "bulk": 1.22,
		},
		# Swings what others cannot lift.
		&"breaker": {
			"skin": Color(0.56, 0.38, 0.28), "hair": FigureLook.Hair.BEANIE, "hair_color": Color(0.32, 0.2, 0.34), "top": Color(0.42, 0.28, 0.46), "trousers": Color(0.24, 0.22, 0.26), "rolled": true, "apron": true, "beard": true,
			"beard_color": Color(0.16, 0.12, 0.12), "gloves": Color(0.46, 0.32, 0.2), "knee_pads": true, "accent": Color(0.86, 0.7, 0.4), "bulk": 1.5, "head_size": 0.87,
		},
		# Voice, chains and a long pale coat.
		&"ringleader": {
			"skin": Color(0.42, 0.28, 0.21), "hair": FigureLook.Hair.CAP, "hair_color": Color(0.85, 0.82, 0.76), "top": Color(0.72, 0.7, 0.62), "trousers": Color(0.16, 0.17, 0.22), "coat": true, "tails": 0.95, "lining": Color(0.24, 0.5, 0.46),
			"collar": true, "chains": true, "beard": true, "glasses": true, "gloves": Color(0.12, 0.12, 0.14), "accent": Color(0.3, 0.75, 0.66), "bulk": 1.2,
		},
		&"heavy_gunner": {
			"skin": Color(0.45, 0.3, 0.22), "hair": FigureLook.Hair.NONE, "top": Color(0.27, 0.34, 0.29), "trousers": Color(0.18, 0.2, 0.18), "vest": true, "beard": true, "cigar": true,
			"pauldron": Color(0.34, 0.4, 0.34), "straps": true, "accent": Color(0.9, 0.7, 0.25), "gloves": Color(0.13, 0.14, 0.13), "knee_pads": true, "bulk": 1.45, "head_size": 0.9,
		},
		&"duelist": {
			"skin": Color(0.62, 0.45, 0.34), "hair": FigureLook.Hair.SLICK, "hair_color": Color(0.58, 0.09, 0.13), "top": Color(0.52, 0.1, 0.17), "trousers": Color(0.12, 0.1, 0.13),
			"coat": true, "tails": 1.0, "lining": Color(0.85, 0.65, 0.3), "collar": true, "gloves": Color(0.9, 0.87, 0.8), "bulk": 0.95,
		},
		# Gold, fur and dark glasses.
		&"gang_lieutenant": {
			"skin": Color(0.58, 0.41, 0.31), "hair": FigureLook.Hair.CAP, "hair_color": Color(0.16, 0.14, 0.18), "beard_color": Color(0.14, 0.09, 0.08), "top": Color(0.72, 0.48, 0.1), "trousers": Color(0.14, 0.14, 0.18),
			"coat": true, "tails": 0.95, "fur": Color(0.88, 0.8, 0.66), "chains": true, "glasses": true, "beard": true, "accent": Color(0.98, 0.82, 0.3), "bulk": 1.15,
		},
		# A foreman as wide as his loads.
		&"warehouse_boss": {
			"skin": Color(0.74, 0.52, 0.38), "hair": FigureLook.Hair.HARD_HAT, "hair_color": Color(0.98, 0.7, 0.1), "beard_color": Color(0.36, 0.2, 0.11), "top": Color(0.88, 0.47, 0.09), "trousers": Color(0.18, 0.23, 0.35),
			"bare_arms": true, "beard": true, "vest": true, "straps": true, "accent": Color(0.98, 0.9, 0.5), "gloves": Color(0.5, 0.33, 0.18), "bulk": 1.58, "head_size": 0.88,
		},
		# A steel grille over his face and a stained apron.
		&"butcher": {
			"skin": Color(0.72, 0.48, 0.4), "hair": FigureLook.Hair.NONE, "top": Color(0.84, 0.79, 0.7), "trousers": Color(0.27, 0.1, 0.12), "bare_arms": true, "tattoos": true,
			"apron": true, "mask": true, "grille": true, "wraps": Color(0.8, 0.72, 0.6), "accent": Color(0.62, 0.08, 0.1), "bulk": 1.58, "head_size": 0.92,
		},
		# A racing jacket striped from shoulder to wrist.
		&"rico": {
			"skin": Color(0.62, 0.42, 0.29), "hair": FigureLook.Hair.SLICK, "hair_color": Color(0.12, 0.09, 0.08), "top": Color(0.93, 0.33, 0.08), "trousers": Color(0.18, 0.18, 0.23),
			"coat": true, "collar": true, "goggles": true, "stripe": Color(0.97, 0.93, 0.85), "gloves": Color(0.12, 0.11, 0.13), "knee_pads": true, "accent": Color(0.35, 0.75, 0.9), "bulk": 1.1,
		},
		# Full dress uniform with a long coat.
		&"commander_hayes": {
			"skin": Color(0.7, 0.51, 0.42), "hair": FigureLook.Hair.PEAKED_CAP, "hair_color": Color(0.1, 0.13, 0.3), "top": Color(0.14, 0.2, 0.44), "trousers": Color(0.11, 0.13, 0.28),
			"suit": true, "tails": 0.95, "lining": Color(0.6, 0.12, 0.14), "medals": true, "stripe": Color(0.88, 0.74, 0.3), "gloves": Color(0.93, 0.91, 0.87), "accent": Color(0.92, 0.78, 0.32), "bulk": 1.18,
		},
		# All edges: white spikes and a red scarf.
		&"razor": {
			"skin": Color(0.52, 0.35, 0.27), "hair": FigureLook.Hair.SPIKES, "hair_color": Color(0.96, 0.96, 0.99), "top": Color(0.2, 0.2, 0.24), "trousers": Color(0.11, 0.11, 0.14),
			"bare_arms": true, "tattoos": true, "vest": true, "scarf": Color(0.86, 0.08, 0.14), "wraps": Color(0.75, 0.76, 0.8), "knee_pads": true, "accent": Color(0.9, 0.12, 0.2), "bulk": 0.96,
		},
		# Oilskins, one eye and a pipe-smoker's beard.
		&"dockmaster": {
			"skin": Color(0.58, 0.39, 0.3), "hair": FigureLook.Hair.HAT, "hair_color": Color(0.82, 0.62, 0.14), "top": Color(0.84, 0.63, 0.13), "trousers": Color(0.14, 0.28, 0.34), "beard": true, "beard_color": Color(0.7, 0.7, 0.72),
			"coat": true, "tails": 0.7, "collar": true, "eyepatch": true, "chains": true, "cigar": true, "accent": Color(0.55, 0.62, 0.66), "gloves": Color(0.13, 0.22, 0.26), "bulk": 1.48, "head_size": 0.94,
		},
		# A showman under a tall hat.
		&"collector": {
			"skin": Color(0.8, 0.62, 0.52), "hair": FigureLook.Hair.TOP_HAT, "hair_color": Color(0.33, 0.08, 0.32), "top": Color(0.45, 0.1, 0.4), "trousers": Color(0.16, 0.08, 0.17), "suit": true,
			"tails": 1.0, "lining": Color(0.92, 0.74, 0.25), "fur": Color(0.93, 0.9, 0.86), "glasses": true, "chains": true, "gloves": Color(0.95, 0.93, 0.9), "accent": Color(0.97, 0.8, 0.25), "bulk": 1.06,
		},
		# Only the eyes can be seen.
		&"blackout": {
			"skin": Color(0.3, 0.3, 0.34), "hair": FigureLook.Hair.HOOD, "hair_color": Color(0.1, 0.1, 0.12), "top": Color(0.13, 0.15, 0.2), "trousers": Color(0.09, 0.1, 0.14), "mask": true, "vest": true,
			"visor": Color(0.25, 1.0, 0.7), "tails": 0.75, "pauldron": Color(0.2, 0.23, 0.3), "gloves": Color(0.07, 0.08, 0.1), "knee_pads": true, "accent": Color(0.3, 1.0, 0.7), "bulk": 1.24,
		},
		# An expensive mirror of Mabullet.
		&"victor_cross": {
			"skin": Color(0.5, 0.32, 0.23), "hair": FigureLook.Hair.SLICK, "hair_color": Color(0.55, 0.55, 0.6), "top": Color(0.45, 0.12, 0.23), "trousers": Color(0.14, 0.11, 0.15), "suit": true, "beard": true,
			"tails": 0.95, "lining": Color(0.78, 0.8, 0.88), "collar": true, "gloves": Color(0.1, 0.08, 0.1), "accent": Color(0.82, 0.84, 0.92), "bulk": 1.14,
		},
		# White cloth that has never been dirty, and fur on his shoulders.
		&"don_alessandro": {
			"skin": Color(0.8, 0.61, 0.5), "hair": FigureLook.Hair.SLICK, "hair_color": Color(0.92, 0.92, 0.94), "top": Color(0.95, 0.92, 0.84), "trousers": Color(0.86, 0.83, 0.76), "boots": Color(0.26, 0.15, 0.12),
			"suit": true, "beard": true, "tails": 1.0, "lining": Color(0.6, 0.06, 0.1), "fur": Color(0.42, 0.34, 0.33), "flower": true, "gloves": Color(0.18, 0.12, 0.13), "accent": Color(0.76, 0.08, 0.13), "bulk": 1.16,
		},
		# Captains, who hold the places beside the main road.
		&"captain_iron": {
			"skin": Color(0.78, 0.55, 0.46), "hair": FigureLook.Hair.NONE, "top": Color(0.86, 0.87, 0.84), "trousers": Color(0.3, 0.38, 0.46), "bare_arms": true, "apron": true, "beard": true, "beard_color": Color(0.55, 0.28, 0.14),
			"gloves": Color(0.5, 0.2, 0.16), "accent": Color(0.4, 0.7, 0.8), "bulk": 1.45, "head_size": 0.86,
		},
		&"captain_harpoon": {
			"skin": Color(0.66, 0.46, 0.34), "hair": FigureLook.Hair.BEANIE, "hair_color": Color(0.2, 0.3, 0.42), "top": Color(0.9, 0.74, 0.22), "trousers": Color(0.18, 0.24, 0.3), "coat": true, "tails": 0.7, "beard": true, "beard_color": Color(0.86, 0.86, 0.84),
			"eyepatch": true, "gloves": Color(0.2, 0.22, 0.24), "accent": Color(0.3, 0.6, 0.65), "bulk": 1.22,
		},
		&"captain_foreman": {
			"skin": Color(0.6, 0.42, 0.32), "hair": FigureLook.Hair.HARD_HAT, "hair_color": Color(0.95, 0.94, 0.9), "top": Color(0.24, 0.3, 0.42), "trousers": Color(0.2, 0.22, 0.28), "vest": true, "rolled": true, "cigar": true, "stripe": Color(1.0, 0.6, 0.15),
			"gloves": Color(0.55, 0.38, 0.2), "accent": Color(1.0, 0.6, 0.15), "bulk": 1.26,
		},
		&"captain_stitch": {
			"skin": Color(0.84, 0.72, 0.62), "hair": FigureLook.Hair.SLICK, "hair_color": Color(0.16, 0.14, 0.16), "top": Color(0.88, 0.92, 0.9), "trousers": Color(0.32, 0.36, 0.38), "coat": true, "tails": 0.9, "mask": true, "glasses": true,
			"gloves": Color(0.62, 0.12, 0.16), "accent": Color(0.7, 0.12, 0.16), "bulk": 0.96,
		},
		&"captain_crucible": {
			"skin": Color(0.5, 0.33, 0.24), "hair": FigureLook.Hair.NONE, "top": Color(0.4, 0.28, 0.22), "trousers": Color(0.2, 0.17, 0.17), "apron": true, "goggles": true, "grille": true, "pauldron": Color(0.7, 0.4, 0.2), "gloves": Color(0.62, 0.34, 0.16),
			"accent": Color(1.0, 0.55, 0.12), "bulk": 1.44, "head_size": 0.88,
		},
		&"captain_pike": {
			"skin": Color(0.72, 0.52, 0.42), "hair": FigureLook.Hair.PEAKED_CAP, "hair_color": Color(0.1, 0.14, 0.28), "top": Color(0.16, 0.22, 0.42), "trousers": Color(0.1, 0.12, 0.2), "vest": true, "medals": true, "knee_pads": true, "beard": true, "beard_color": Color(0.6, 0.58, 0.56),
			"gloves": Color(0.1, 0.1, 0.12), "accent": Color(0.9, 0.78, 0.34), "bulk": 1.22,
		},
		&"captain_crow": {
			"skin": Color(0.42, 0.28, 0.21), "hair": FigureLook.Hair.SPIKES, "hair_color": Color(0.12, 0.12, 0.2), "top": Color(0.14, 0.14, 0.2), "trousers": Color(0.18, 0.18, 0.24), "tails": 1.0, "lining": Color(0.35, 0.2, 0.5), "goggles": true, "wraps": Color(0.5, 0.5, 0.6),
			"accent": Color(0.62, 0.4, 0.9), "bulk": 0.94,
		},
		&"captain_stoker": {
			"skin": Color(0.36, 0.25, 0.2), "hair": FigureLook.Hair.NONE, "top": Color(0.3, 0.3, 0.33), "trousers": Color(0.42, 0.24, 0.16), "bare_arms": true, "straps": true, "goggles": true, "tattoos": true, "wraps": Color(0.6, 0.56, 0.5), "accent": Color(1.0, 0.45, 0.15), "bulk": 1.48, "head_size": 0.85,
		},
		&"captain_croupier": {
			"skin": Color(0.88, 0.78, 0.7), "hair": FigureLook.Hair.TOP_HAT, "hair_color": Color(0.12, 0.08, 0.14), "top": Color(0.5, 0.08, 0.16), "trousers": Color(0.1, 0.08, 0.12), "suit": true, "tails": 1.0, "lining": Color(0.9, 0.75, 0.3), "mask": true,
			"gloves": Color(0.95, 0.94, 0.9), "accent": Color(0.95, 0.78, 0.3), "bulk": 0.98,
		},
		&"captain_handler": {
			"skin": Color(0.74, 0.58, 0.48), "hair": FigureLook.Hair.SHORT, "hair_color": Color(0.7, 0.62, 0.4), "top": Color(0.3, 0.34, 0.28), "trousers": Color(0.18, 0.2, 0.18), "vest": true, "collar": true, "knee_pads": true, "brow_scar": true, "chains": true,
			"gloves": Color(0.12, 0.13, 0.12), "accent": Color(0.5, 0.95, 0.5), "bulk": 1.2,
		},
		&"captain_silas": {
			"skin": Color(0.55, 0.38, 0.28), "hair": FigureLook.Hair.LOCS, "hair_color": Color(0.85, 0.85, 0.88), "top": Color(0.3, 0.1, 0.18), "trousers": Color(0.12, 0.1, 0.13), "suit": true, "tails": 0.7, "lining": Color(0.75, 0.75, 0.82), "gloves": Color(0.12, 0.1, 0.12),
			"accent": Color(0.8, 0.8, 0.9), "bulk": 1.06,
		},
		&"captain_harrow": {
			"skin": Color(0.8, 0.66, 0.56), "hair": FigureLook.Hair.SLICK, "hair_color": Color(0.75, 0.75, 0.78), "top": Color(0.13, 0.13, 0.16), "trousers": Color(0.16, 0.16, 0.19), "suit": true, "tails": 1.0, "lining": Color(0.6, 0.6, 0.66), "glasses": true,
			"gloves": Color(0.96, 0.96, 0.94), "accent": Color(0.9, 0.9, 0.92), "bulk": 1.06,
		},
		&"dez": {
			"skin": Color(0.44, 0.3, 0.22), "hair": FigureLook.Hair.SHORT, "hair_color": Color(0.62, 0.62, 0.66), "top": Color(0.5, 0.52, 0.56), "trousers": Color(0.3, 0.27, 0.25), "coat": true, "tails": 0.8,
			"glasses": true, "scarf": Color(0.45, 0.6, 0.65), "accent": Color(0.45, 0.6, 0.65), "bulk": 0.95,
		},
		&"witness": {"skin": Color(0.7, 0.52, 0.4), "hair": FigureLook.Hair.SHORT, "hair_color": Color(0.25, 0.15, 0.1), "top": Color(0.32, 0.55, 0.42), "apron": true, "rolled": true, "soft": true, "bulk": 0.94},
		&"neighbour": {"skin": Color(0.4, 0.27, 0.2), "hair": FigureLook.Hair.PUFFS, "hair_color": Color(0.75, 0.75, 0.78), "top": Color(0.6, 0.35, 0.5), "coat": true, "glasses": true, "soft": true, "bulk": 0.9},
		&"radio": {"skin": Color(0.2, 0.22, 0.26), "hair": FigureLook.Hair.HOOD, "top": Color(0.25, 0.3, 0.36), "mask": true, "visor": Color(0.5, 0.75, 1.0)},
		&"announcer": {"skin": Color(0.68, 0.48, 0.37), "hair": FigureLook.Hair.HAT, "hair_color": Color(0.7, 0.13, 0.18), "top": Color(0.78, 0.17, 0.22), "suit": true, "flower": true, "accent": Color(0.95, 0.8, 0.3)},
		&"officer": {"skin": Color(0.6, 0.44, 0.35), "hair": FigureLook.Hair.PEAKED_CAP, "hair_color": Color(0.1, 0.13, 0.28), "top": Color(0.13, 0.19, 0.38), "vest": true, "accent": Color(0.85, 0.75, 0.35)},
		&"dealer": {"skin": Color(0.7, 0.52, 0.41), "hair": FigureLook.Hair.SLICK, "top": Color(0.17, 0.09, 0.14), "suit": true, "gloves": Color(0.93, 0.9, 0.85)},
		&"guard": {"skin": Color(0.55, 0.4, 0.32), "hair": FigureLook.Hair.HOOD, "top": Color(0.2, 0.23, 0.2), "mask": true, "vest": true, "gloves": Color(0.1, 0.11, 0.1)},
	}
	for id: StringName in _data:
		_looks[id] = FigureLook.create(_data[id])
