class_name Stash
extends HighItem
## A strongbox of the Covenant, somewhere away from the way through. It always gives strength back. The parts in it are
## paid only once, however often the level is played.

signal opened(stash: Stash)

const PARTS: int = 20
const HEALTH: float = 0.35
const AMMO: float = 0.5
const FURY: float = 35.0

## Kept in the save under this name.
var id: String = ""


func _init() -> void:
	look = "strongbox"
	verb = "Open the strongbox"


func _ready() -> void:
	super()
	add_to_group(&"stashes")
	used.connect(_give)


func _give() -> void:
	AudioManager.play(&"unlock")
	AudioManager.play(&"stash")
	var combat: PlayerCombat = player.combat
	combat.health.heal(combat.health.maximum * HEALTH)
	combat.loadout.add_ammo(AMMO)
	combat.fury.add(FURY)
	if SaveManager.collect(id):
		SaveManager.data.parts = int(SaveManager.data.parts) + PARTS
	opened.emit(self)


func _draw() -> void:
	ink.begin(self)
	var at: Vector2 = Vector2(0, -elevation)
	InkArt.box(ink, Rect2(at.x - 46, at.y - 56, 92, 58), Color(0.32, 0.2, 0.24), 5.5)
	ink.draw_rect(Rect2(at.x - 40, at.y - 50, 80, 12), Color(0.48, 0.3, 0.34))
	for x: float in [-34.0, 26.0]:
		InkArt.box(ink, Rect2(at.x + x, at.y - 57, 9, 60), Color(0.82, 0.64, 0.28), 3.0)
	if is_done:
		InkArt.shape(ink, PackedVector2Array([at + Vector2(-46, -56), at + Vector2(46, -56), at + Vector2(38, -92), at + Vector2(-38, -92)]), Color(0.24, 0.15, 0.19), 5.0)
		ink.draw_rect(Rect2(at.x - 38, at.y - 57, 76, 9), Color(0.08, 0.05, 0.07))
	else:
		# The Covenant's eye.
		ink.draw_circle(at + Vector2(0, -26), 13.0, InkArt.INK)
		ink.draw_circle(at + Vector2(0, -26), 9.0, Color(0.92, 0.74, 0.32))
		ink.draw_circle(at + Vector2(0, -26), 4.0, InkArt.INK)
		ObjectArt.paint_mark(ink, at + Vector2(0, -98), 0.0)
	ink.flush()
