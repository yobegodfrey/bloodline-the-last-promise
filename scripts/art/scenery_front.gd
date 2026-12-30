class_name SceneryFront
extends Node2D
## What stands in front of the walls of one SceneryBlock. It lies above every neighbouring block, so nothing is cut off at
## the seams. Drawn once.

var block: SceneryBlock
var ink: InkBatch = InkBatch.new()


func _ready() -> void:
	z_index = 1


func _draw() -> void:
	ink.keeps_text_on_top = true
	ink.begin(self)
	block.paint_front(ink)
	# Lights that never change belong to the picture.
	var moving: Array = []
	for entry: Array in block.life:
		if SceneryLife.is_still(entry):
			SceneryLife.paint(ink, entry, 0.0)
		else:
			moving.append(entry)
	ink.flush()
	block.start_life.call_deferred(moving)
