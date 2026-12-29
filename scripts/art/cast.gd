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
}
## Clothes that replace an enemy type's own, so each part of the city has its own crew.
const OUTFITS: Dictionary = {
	&"warehouse": {"top": Color(0.72, 0.42, 0.16), "trousers": Color(0.22, 0.25, 0.32), "accent": Color(0.95, 0.85, 0.4)},
	&"club": {"bare_arms": true, "tattoos": true, "coat": false, "trousers": Color(0.55, 0.14, 0.16), "accent": Color(0.95, 0.8, 0.3)},
	&"factory": {"top": Color(0.35, 0.37, 0.3), "trousers": Color(0.25, 0.22, 0.2), "accent": Color(1.0, 0.5, 0.15), "vest": true},
	&"police": {"top": Color(0.14, 0.2, 0.38), "trousers": Color(0.12, 0.14, 0.24), "hair": FigureLook.Hair.CAP, "hair_color": Color(0.1, 0.13, 0.26), "vest": true, "coat": false, "accent": Color(0.85, 0.75, 0.35)},
	&"razors": {"top": Color(0.62, 0.62, 0.66), "trousers": Color(0.16, 0.16, 0.18), "accent": Color(0.9, 0.12, 0.2)},
	&"docks": {"top": Color(0.18, 0.42, 0.46), "trousers": Color(0.72, 0.56, 0.18), "accent": Color(0.95, 0.95, 0.9)},
	&"casino": {"top": Color(0.16, 0.1, 0.14), "trousers": Color(0.12, 0.09, 0.12), "suit": true, "vest": false, "coat": false, "mask": false, "bare_arms": false, "accent": Color(0.85, 0.15, 0.25)},
	&"fortress": {"top": Color(0.2, 0.22, 0.2), "trousers": Color(0.16, 0.18, 0.16), "mask": true, "vest": true, "coat": false, "accent": Color(0.4, 0.9, 0.5)},
	&"cross": {"top": Color(0.3, 0.12, 0.2), "trousers": Color(0.14, 0.12, 0.16), "suit": true, "vest": false, "coat": false, "accent": Color(0.8, 0.8, 0.88)},
	&"palace": {"top": Color(0.86, 0.84, 0.8), "trousers": Color(0.8, 0.78, 0.74), "suit": true, "vest": false, "coat": false, "mask": false, "bare_arms": false, "accent": Color(0.7, 0.1, 0.15)},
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


static func _build() -> void:
	_data = {
		&"mabullet": {
			"skin": Color(0.42, 0.26, 0.18), "hair": FigureLook.Hair.LOCS, "top": Color(0.17, 0.19, 0.24),
			"trousers": Color(0.3, 0.3, 0.35), "boots": Color(0.4, 0.25, 0.16), "bare_arms": true, "tattoos": true,
			"vest": true, "bracelet": true, "beard": true, "brow_scar": true, "bulk": 1.12,
		},
		&"nia": {
			"skin": Color(0.5, 0.32, 0.22), "hair": FigureLook.Hair.PUFFS, "top": Color(0.98, 0.78, 0.2),
			"trousers": Color(0.3, 0.42, 0.65), "boots": Color(0.85, 0.3, 0.3), "coat": true, "bulk": 0.86,
			"head_size": 1.4,
		},
		&"amara": {
			"skin": Color(0.47, 0.3, 0.2), "hair": FigureLook.Hair.PUFFS, "top": Color(0.55, 0.3, 0.45), "bulk": 0.9,
		},
		&"thug": {"skin": Color(0.55, 0.4, 0.3), "hair": FigureLook.Hair.HOOD, "top": Color(0.32, 0.2, 0.24), "mask": true},
		&"street_fighter": {
			"skin": Color(0.72, 0.54, 0.42), "hair": FigureLook.Hair.BEANIE, "hair_color": Color(0.72, 0.36, 0.18),
			"top": Color(0.62, 0.42, 0.25), "trousers": Color(0.28, 0.32, 0.42), "accent": Color(0.9, 0.7, 0.3),
		},
		&"gunman": {
			"skin": Color(0.58, 0.42, 0.32), "hair": FigureLook.Hair.CAP, "hair_color": Color(0.16, 0.36, 0.32),
			"top": Color(0.22, 0.48, 0.42), "trousers": Color(0.24, 0.24, 0.27), "coat": true,
		},
		&"bruiser": {
			"skin": Color(0.66, 0.47, 0.37), "hair": FigureLook.Hair.NONE, "top": Color(0.6, 0.24, 0.19),
			"trousers": Color(0.27, 0.25, 0.28), "bare_arms": true, "beard": true, "hair_color": Color(0.4, 0.2, 0.12),
			"bulk": 1.4, "head_size": 0.9,
		},
		&"assassin": {
			"skin": Color(0.68, 0.52, 0.42), "hair": FigureLook.Hair.HOOD, "hair_color": Color(0.34, 0.18, 0.46),
			"top": Color(0.4, 0.22, 0.52), "trousers": Color(0.18, 0.15, 0.23), "mask": true, "bulk": 0.85,
		},
		&"elite_fighter": {
			"skin": Color(0.38, 0.25, 0.18), "hair": FigureLook.Hair.MOHAWK, "hair_color": Color(0.85, 0.85, 0.9),
			"top": Color(0.18, 0.33, 0.6), "trousers": Color(0.15, 0.17, 0.25), "vest": true, "bulk": 1.08,
		},
		&"shield_bearer": {
			"skin": Color(0.62, 0.45, 0.34), "hair": FigureLook.Hair.CAP, "hair_color": Color(0.3, 0.34, 0.3),
			"top": Color(0.38, 0.44, 0.36), "trousers": Color(0.24, 0.27, 0.25), "vest": true, "bulk": 1.15,
		},
		&"mini_boss": {
			"skin": Color(0.6, 0.42, 0.3), "hair": FigureLook.Hair.SLICK, "top": Color(0.68, 0.54, 0.2),
			"trousers": Color(0.2, 0.18, 0.2), "coat": true, "beard": true, "bulk": 1.18,
		},
		&"street_enforcer": {
			"skin": Color(0.7, 0.52, 0.42), "hair": FigureLook.Hair.MOHAWK, "hair_color": Color(0.7, 0.16, 0.14),
			"top": Color(0.32, 0.35, 0.44), "trousers": Color(0.2, 0.2, 0.24), "boots": Color(0.12, 0.1, 0.1),
			"bare_arms": true, "tattoos": true, "vest": true, "beard": true, "bulk": 1.45, "head_size": 0.95,
		},
		&"rifleman": {
			"skin": Color(0.5, 0.35, 0.26), "hair": FigureLook.Hair.BEANIE, "hair_color": Color(0.24, 0.24, 0.22),
			"top": Color(0.4, 0.38, 0.28), "trousers": Color(0.26, 0.25, 0.2), "vest": true, "bulk": 1.05,
		},
		&"grenadier": {
			"skin": Color(0.64, 0.48, 0.38), "hair": FigureLook.Hair.MOHAWK, "hair_color": Color(0.95, 0.5, 0.15),
			"top": Color(0.42, 0.28, 0.2), "trousers": Color(0.24, 0.22, 0.2), "coat": true, "glasses": true, "bulk": 1.1,
		},
		&"heavy_gunner": {
			"skin": Color(0.45, 0.3, 0.22), "hair": FigureLook.Hair.NONE, "top": Color(0.28, 0.33, 0.3), "trousers": Color(0.2, 0.22, 0.2),
			"vest": true, "beard": true, "bulk": 1.42, "head_size": 0.92,
		},
		&"duelist": {
			"skin": Color(0.6, 0.44, 0.34), "hair": FigureLook.Hair.SLICK, "hair_color": Color(0.55, 0.1, 0.14), "top": Color(0.5, 0.12, 0.18),
			"trousers": Color(0.14, 0.12, 0.15), "coat": true, "bulk": 0.95,
		},
		&"gang_lieutenant": {
			"skin": Color(0.58, 0.42, 0.32), "hair": FigureLook.Hair.CAP, "hair_color": Color(0.75, 0.55, 0.15), "top": Color(0.7, 0.5, 0.14),
			"trousers": Color(0.16, 0.16, 0.2), "coat": true, "beard": true, "accent": Color(0.85, 0.65, 0.2), "bulk": 1.12,
		},
		&"warehouse_boss": {
			"skin": Color(0.72, 0.52, 0.4), "hair": FigureLook.Hair.NONE, "hair_color": Color(0.35, 0.2, 0.12), "top": Color(0.85, 0.5, 0.14),
			"trousers": Color(0.2, 0.24, 0.34), "bare_arms": true, "beard": true, "apron": true, "accent": Color(0.9, 0.55, 0.15), "bulk": 1.55, "head_size": 0.9,
		},
		&"butcher": {
			"skin": Color(0.68, 0.48, 0.4), "hair": FigureLook.Hair.NONE, "top": Color(0.86, 0.82, 0.76), "trousers": Color(0.3, 0.12, 0.14),
			"bare_arms": true, "tattoos": true, "apron": true, "mask": true, "accent": Color(0.7, 0.12, 0.14), "bulk": 1.55, "head_size": 0.92,
		},
		&"rico": {
			"skin": Color(0.6, 0.42, 0.3), "hair": FigureLook.Hair.SLICK, "hair_color": Color(0.12, 0.09, 0.08), "top": Color(0.9, 0.36, 0.14),
			"trousers": Color(0.2, 0.2, 0.24), "coat": true, "glasses": true, "accent": Color(0.95, 0.5, 0.2), "bulk": 1.08,
		},
		&"commander_hayes": {
			"skin": Color(0.66, 0.5, 0.42), "hair": FigureLook.Hair.CAP, "hair_color": Color(0.1, 0.13, 0.28), "top": Color(0.15, 0.2, 0.42),
			"trousers": Color(0.12, 0.14, 0.28), "suit": true, "accent": Color(0.9, 0.78, 0.35), "bulk": 1.15,
		},
		&"razor": {
			"skin": Color(0.5, 0.35, 0.28), "hair": FigureLook.Hair.MOHAWK, "hair_color": Color(0.95, 0.95, 0.98), "top": Color(0.75, 0.75, 0.8),
			"trousers": Color(0.13, 0.13, 0.16), "bare_arms": true, "tattoos": true, "accent": Color(0.9, 0.12, 0.2), "bulk": 0.95,
		},
		&"dockmaster": {
			"skin": Color(0.55, 0.38, 0.3), "hair": FigureLook.Hair.BEANIE, "hair_color": Color(0.14, 0.34, 0.4), "top": Color(0.2, 0.36, 0.44),
			"trousers": Color(0.7, 0.55, 0.2), "beard": true, "coat": true, "accent": Color(0.3, 0.65, 0.7), "bulk": 1.45, "head_size": 0.95,
		},
		&"collector": {
			"skin": Color(0.76, 0.6, 0.5), "hair": FigureLook.Hair.HAT, "hair_color": Color(0.36, 0.1, 0.32), "top": Color(0.42, 0.12, 0.38),
			"trousers": Color(0.18, 0.1, 0.18), "suit": true, "glasses": true, "accent": Color(0.95, 0.8, 0.3), "bulk": 1.05,
		},
		&"blackout": {
			"skin": Color(0.3, 0.3, 0.34), "hair": FigureLook.Hair.HOOD, "hair_color": Color(0.1, 0.1, 0.12), "top": Color(0.12, 0.13, 0.17),
			"trousers": Color(0.09, 0.1, 0.13), "mask": true, "vest": true, "accent": Color(0.3, 1.0, 0.7), "bulk": 1.2,
		},
		&"victor_cross": {
			"skin": Color(0.48, 0.32, 0.24), "hair": FigureLook.Hair.SLICK, "hair_color": Color(0.16, 0.14, 0.15), "top": Color(0.42, 0.16, 0.26),
			"trousers": Color(0.16, 0.13, 0.17), "suit": true, "beard": true, "accent": Color(0.82, 0.84, 0.92), "bulk": 1.12,
		},
		&"don_alessandro": {
			"skin": Color(0.78, 0.62, 0.52), "hair": FigureLook.Hair.SLICK, "hair_color": Color(0.9, 0.9, 0.92), "top": Color(0.93, 0.91, 0.86),
			"trousers": Color(0.86, 0.84, 0.8), "boots": Color(0.3, 0.2, 0.16), "suit": true, "beard": true, "accent": Color(0.72, 0.1, 0.15), "bulk": 1.1,
		},
		&"dez": {
			"skin": Color(0.44, 0.3, 0.22), "hair": FigureLook.Hair.SHORT, "hair_color": Color(0.62, 0.62, 0.66), "top": Color(0.5, 0.52, 0.56),
			"trousers": Color(0.3, 0.27, 0.25), "coat": true, "glasses": true, "accent": Color(0.45, 0.6, 0.65), "bulk": 0.95,
		},
		&"witness": {"skin": Color(0.7, 0.52, 0.4), "hair": FigureLook.Hair.SHORT, "hair_color": Color(0.25, 0.15, 0.1), "top": Color(0.32, 0.55, 0.42), "apron": true, "bulk": 0.92},
		&"neighbour": {"skin": Color(0.4, 0.27, 0.2), "hair": FigureLook.Hair.PUFFS, "hair_color": Color(0.75, 0.75, 0.78), "top": Color(0.6, 0.35, 0.5), "coat": true, "glasses": true, "bulk": 0.9},
		&"radio": {"skin": Color(0.2, 0.22, 0.26), "hair": FigureLook.Hair.HOOD, "top": Color(0.25, 0.3, 0.36), "mask": true},
		&"announcer": {"skin": Color(0.66, 0.48, 0.38), "hair": FigureLook.Hair.HAT, "hair_color": Color(0.7, 0.15, 0.2), "top": Color(0.75, 0.2, 0.25), "suit": true},
		&"officer": {"skin": Color(0.6, 0.44, 0.35), "hair": FigureLook.Hair.CAP, "hair_color": Color(0.1, 0.13, 0.26), "top": Color(0.14, 0.2, 0.38), "vest": true},
		&"dealer": {"skin": Color(0.68, 0.52, 0.42), "hair": FigureLook.Hair.SLICK, "top": Color(0.16, 0.1, 0.14), "suit": true},
		&"guard": {"skin": Color(0.55, 0.4, 0.32), "hair": FigureLook.Hair.HOOD, "top": Color(0.2, 0.22, 0.2), "mask": true, "vest": true},
	}
	for id: StringName in _data:
		_looks[id] = FigureLook.create(_data[id])
