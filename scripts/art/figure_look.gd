class_name FigureLook
extends RefCounted
## What a character looks like. The same look is used in fights, portraits and comic panels, so
## clothing, hair and tattoos always match.

enum Hair { NONE, LOCS, SHORT, PUFFS, CAP, HOOD, BEANIE, MOHAWK, SLICK, HAT }

var skin: Color = Color(0.45, 0.29, 0.2)
var hair: Hair = Hair.SHORT
var hair_color: Color = Color(0.1, 0.08, 0.09)
var top: Color = Color(0.3, 0.3, 0.36)
var trousers: Color = Color(0.25, 0.25, 0.3)
var boots: Color = Color(0.2, 0.15, 0.13)
var accent: Color = Color(0.85, 0.2, 0.2)
## Bare arms show the skin colour.
var bare_arms: bool = false
var tattoos: bool = false
var vest: bool = false
var bracelet: bool = false
var coat: bool = false
var beard: bool = false
var brow_scar: bool = false
var mask: bool = false
var glasses: bool = false
## Jacket with lapels, shirt and tie. The tie takes the accent colour.
var suit: bool = false
var apron: bool = false
## Shoulder width and limb thickness.
var bulk: float = 1.0
var head_size: float = 1.0


static func create(values: Dictionary) -> FigureLook:
	var look: FigureLook = FigureLook.new()
	for key: StringName in values:
		look.set(key, values[key])
	return look
