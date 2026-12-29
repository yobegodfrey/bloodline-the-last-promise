class_name FigureLook
extends RefCounted
## What a character looks like. The same look is used in fights, portraits and comic panels, so
## clothing, hair and tattoos always match.

enum Hair { NONE, LOCS, SHORT, PUFFS, CAP, HOOD, BEANIE, MOHAWK, SLICK, HAT, HARD_HAT, PEAKED_CAP, SPIKES, TOP_HAT }

const NO_COLOR: Color = Color(0, 0, 0, 0)

var skin: Color = Color(0.45, 0.29, 0.2)
var hair: Hair = Hair.SHORT
var hair_color: Color = Color(0.1, 0.08, 0.09)
var top: Color = Color(0.3, 0.3, 0.36)
var trousers: Color = Color(0.25, 0.25, 0.3)
var boots: Color = Color(0.2, 0.15, 0.13)
var accent: Color = Color(0.85, 0.2, 0.2)
## Bare arms show the skin colour. With `rolled`, only the forearms do.
var bare_arms: bool = false
var rolled: bool = false
var tattoos: bool = false
var vest: bool = false
var bracelet: bool = false
var coat: bool = false
var beard: bool = false
## Without a colour of its own, the beard matches the hair.
var beard_color: Color = NO_COLOR
var brow_scar: bool = false
var mask: bool = false
## A steel grille instead of a cloth mask.
var grille: bool = false
var glasses: bool = false
var goggles: bool = false
var eyepatch: bool = false
## Eyes that shine in the dark.
var visor: Color = NO_COLOR
## Jacket with lapels, shirt and tie. The tie takes the accent colour.
var suit: bool = false
var apron: bool = false
## Length of the cloth behind the legs, from 0 to 1, and the colour of its lining.
var tails: float = 0.0
var lining: Color = NO_COLOR
var collar: bool = false
var fur: Color = NO_COLOR
var scarf: Color = NO_COLOR
var gloves: Color = NO_COLOR
## Strips of cloth around the forearms.
var wraps: Color = NO_COLOR
## One armoured shoulder.
var pauldron: Color = NO_COLOR
## A stripe down arms and trousers.
var stripe: Color = NO_COLOR
var straps: bool = false
var chains: bool = false
var knee_pads: bool = false
var medals: bool = false
var flower: bool = false
var cigar: bool = false
## Rounder features for children and gentler people.
var soft: bool = false
## Shoulder width and limb thickness.
var bulk: float = 1.0
var head_size: float = 1.0


static func create(values: Dictionary) -> FigureLook:
	var look: FigureLook = FigureLook.new()
	for key: StringName in values:
		look.set(key, values[key])
	return look


static func has_color(color: Color) -> bool:
	return color.a > 0.0
