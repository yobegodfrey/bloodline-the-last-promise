extends SceneTree
## Gives every blow of the twelve bosses a movement that suits the weapon in his hand, so that the blows of a chain can be
## told apart, and lets blows go only where they are seen to go: forward, unless he really spins or shakes the ground.
## Run it before tools/make_captains.gd, which borrows moves from here:
## Godot --headless --path . --script res://tools/style_bosses.gd

## Quick blows in turn, then the big ones.
const STYLES: Dictionary = {
	"street_enforcer": [["hook", "headbutt", "elbow"], ["overhead", "uppercut"]],
	"gang_lieutenant": [["elbow", "backhand", "knee"], ["kick", "uppercut"]],
	"warehouse_boss": [["side_swing", "backhand", "slash_up"], ["overhead", "side_swing"]],
	"butcher": [["slash_down", "backhand", "slash_up"], ["overhead", "side_swing"]],
	"rico": [["elbow", "knee", "backhand"], ["kick", "uppercut"]],
	"commander_hayes": [["thrust", "backhand", "side_swing"], ["overhead", "kick"]],
	"razor": [["slash_down", "slash_up", "thrust"], ["spin", "overhead"]],
	"dockmaster": [["side_swing", "slash_up", "backhand"], ["overhead", "side_swing"]],
	"collector": [["thrust", "backhand", "slash_up"], ["overhead", "kick"]],
	"blackout": [["backhand", "knee", "thrust"], ["overhead", "uppercut"]],
	"victor_cross": [["slash_down", "thrust", "slash_up"], ["spin", "overhead"]],
	"don_alessandro": [["thrust", "side_swing", "backhand"], ["overhead", "side_swing"]],
}


func _initialize() -> void:
	await process_frame
	for id: String in STYLES:
		var path: String = "res://resources/enemies/%s.tres" % id
		var boss: BossData = load(path)
		boss.chain = 2
		var seen: Array[EnemyMove] = []
		var next: Array[int] = [0, 0]
		for phase: BossPhase in boss.phases:
			for move: EnemyMove in phase.moves + [phase.counter]:
				_style(move, STYLES[id], seen, next)
		print(id, " ", seen.size(), " moves ", error_string(ResourceSaver.save(boss, path)))
	quit()


func _style(move: EnemyMove, styles: Array, seen: Array[EnemyMove], next: Array[int]) -> void:
	if move == null or move in seen:
		return
	seen.append(move)
	if move.kind == EnemyMove.Kind.MELEE:
		var is_big: int = int(move.attack.knocks_down)
		# Somebody who is caught from both sides must see him turn.
		if move.attack.both_sides and "spin" in styles[1]:
			move.style = &"spin"
		else:
			var choice: Array = styles[is_big].filter(func(style: String) -> bool: return style != "spin")
			move.attack.both_sides = false
			move.style = StringName(choice[next[is_big] % choice.size()])
			next[is_big] += 1
	_style(move.follow_up, styles, seen, next)
	_style(move.alternate, styles, seen, next)
