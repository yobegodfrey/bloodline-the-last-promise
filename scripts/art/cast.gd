class_name Cast
extends RefCounted
## Every character's look and name in one place. Descriptions are in documentation/story_bible.md.

const NAMES: Dictionary = {
	&"mabullet": "Mabullet", &"nia": "Nia", &"street_enforcer": "The Street Enforcer", &"thug": "Covenant thug",
	&"street_fighter": "Street Fighter",
}

static var _looks: Dictionary = {}


static func get_look(id: StringName) -> FigureLook:
	if _looks.is_empty():
		_build()
	return _looks.get(id, _looks[&"thug"])


static func _build() -> void:
	var data: Dictionary = {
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
	}
	for id: StringName in data:
		_looks[id] = FigureLook.create(data[id])
