class_name CombatVoices
extends Node
## Who cries out in a fight, and when. Sounds without words answer what happens: a blow, a wound, a fall. Words are rarer:
## one person speaks at a time, with a pause after it, and nobody says the same thing again before everything else he has to
## say has been said. What is heard is always in the voice of the one it happens to.

## A word was spoken. Shown over the head of whoever said it.
signal spoke(words: String, at: Vector2, is_player: bool)

## Occasions with words in them. Everything else is only a sound.
const WORDS: Array[StringName] = [&"spot", &"warn", &"taunt", &"up", &"rage", &"rally", &"parry", &"finish", &"kill", &"win", &"fury", &"low", &"dodge"]
## How often an occasion is worth a sound.
const CHANCES: Dictionary = {
	&"spot": 0.7, &"warn": 0.45, &"taunt": 1.0, &"up": 0.4, &"rage": 1.0, &"rally": 1.0, &"laugh": 1.0, &"shout": 0.5, &"hurt": 0.55, &"fall": 1.0, &"roll": 0.8,
	&"heavy": 0.7, &"parry": 0.4, &"finish": 0.55, &"kill": 0.16, &"win": 0.7, &"fury": 1.0, &"low": 1.0, &"dodge": 0.3,
}
## Who may interrupt whom, in the same mouth and when all voices are taken.
const RANKS: Dictionary = {&"shout": 1, &"roll": 1, &"hurt": 2, &"laugh": 2, &"taunt": 3, &"up": 3, &"spot": 3, &"warn": 4, &"kill": 3, &"dodge": 3, &"parry": 4, &"heavy": 2, &"finish": 4, &"win": 4, &"rally": 5, &"low": 5, &"rage": 5, &"fury": 5, &"fall": 6}
## Seconds before the same mouth makes the same kind of sound again.
const AGAIN: Dictionary = {&"hurt": 0.45, &"shout": 0.8, &"roll": 0.9, &"heavy": 0.9, &"parry": 4.0, &"kill": 7.0, &"finish": 3.0, &"dodge": 6.0, &"low": 25.0, &"up": 5.0, &"warn": 6.0, &"laugh": 8.0}
## Seconds without a word after somebody has spoken: enemies among themselves, and Mabullet.
const PAUSE: Vector2 = Vector2(1.6, 3.4)
const OWN_PAUSE: float = 2.6
## Seconds between two taunts in a fight where nothing else is said.
const TAUNT_PAUSE: Vector2 = Vector2(4.5, 9.0)
const LAUGH_SHARE: float = 0.3
const LOW_HEALTH: float = 0.25
## Sounds that enemies have here in a voice of their own, instead of those everybody shares.
const REPLACED: Array[StringName] = [&"grunt", &"grunt_light", &"grunt_heavy", &"shout", &"fall", &"fall_light", &"fall_heavy", &"boss_fall", &"rally"]
const MABULLET: StringName = &"mabullet"

var player: Player
var director: EncounterDirector

var _clock: float = 0.0
var _quiet_until: float = 0.0
var _own_quiet_until: float = 0.0
var _taunt_wait: float = 4.0
## "speaker occasion" -> takes that have not been used yet, and the last one.
var _bags: Dictionary = {}
var _last: Dictionary = {}
## [instance id, occasion] -> when it may be heard again.
var _next: Dictionary = {}
var _was_low: bool = false


func watch(new_player: Player, new_director: EncounterDirector) -> void:
	player = new_player
	director = new_director
	AudioManager.prepare_cries(MABULLET)
	director.enemy_spawned.connect(_on_enemy_spawned)
	director.finished.connect(func() -> void: get_tree().create_timer(0.7, false).timeout.connect(_speak_own.bind(&"win")))
	var combat: PlayerCombat = player.combat
	combat.swing_started.connect(func(attack: AttackData) -> void:
		if attack.kind != HitData.Kind.LIGHT:
			_speak_own(&"heavy")
		elif randf() < CombatSounds.EFFORT_CHANCE * 1.4:
			_speak_own(&"shout"))
	combat.evaded.connect(func(result: Hurtbox.Result, _hit: HitData) -> void:
		if result == Hurtbox.Result.PARRIED:
			_speak_own(&"parry"))
	combat.bullet_dodged.connect(func(_at: Vector2, is_perfect: bool) -> void:
		if is_perfect:
			_speak_own(&"dodge"))
	combat.finisher_struck.connect(func(_weapon: StringName, _target: Enemy, _beat: Array, is_last: bool) -> void:
		if is_last:
			_speak_own(&"finish"))
	combat.fury.activated.connect(_speak_own.bind(&"fury"))
	combat.health.damaged.connect(_on_player_hurt)
	combat.health.died.connect(func(_hit: HitData) -> void: _speak_own(&"fall"))
	player.state_machine.state_changed.connect(func(_before: StringName, now: StringName) -> void:
		if now == &"Dodge":
			_speak_own(&"roll"))


func _exit_tree() -> void:
	AudioManager.clear_cries()


func _process(delta: float) -> void:
	_clock += delta
	if director == null or director.enemies.is_empty():
		return
	_taunt_wait -= delta
	if _taunt_wait > 0.0:
		return
	_taunt_wait = randf_range(TAUNT_PAUSE.x, TAUNT_PAUSE.y)
	if randf() < 0.22 and player.combat.health.current > player.combat.health.maximum * LOW_HEALTH:
		_speak_own(&"taunt")
		return
	var idle: Array = director.enemies.filter(func(enemy: Enemy) -> bool: return enemy.state == Enemy.State.ENGAGE and VoiceBank.can_fight(enemy.data.id))
	if not idle.is_empty():
		speak(idle.pick_random(), &"laugh" if randf() < LAUGH_SHARE else &"taunt")


# --- Enemies

func _on_enemy_spawned(enemy: Enemy) -> void:
	if not VoiceBank.can_fight(enemy.data.id):
		return
	AudioManager.prepare_cries(enemy.data.id)
	enemy.state_changed.connect(func(state: Enemy.State) -> void: _on_state(enemy, state))
	enemy.health.damaged.connect(func(_hit: HitData, _amount: float) -> void:
		if not enemy.health.is_dead():
			speak(enemy, &"hurt"))
	enemy.called_out.connect(func(word: String, is_threat: bool) -> void:
		if word == "GET HIM!":
			speak(enemy, &"rally")
		elif word == "COUNTER!":
			speak(enemy, &"taunt")
		elif is_threat:
			speak(enemy, &"rage"))


func _on_state(enemy: Enemy, state: Enemy.State) -> void:
	match state:
		Enemy.State.ALERT:
			speak(enemy, &"spot")
		Enemy.State.WINDUP:
			if enemy.attack.strikes == 1:
				speak(enemy, &"warn")
		Enemy.State.STRIKE:
			if enemy.attack.move != null and not enemy.attack.move.kind in [EnemyMove.Kind.SHOT, EnemyMove.Kind.LOB]:
				speak(enemy, &"roll" if enemy.get_roll().x >= 0.0 else &"shout")
		Enemy.State.DODGE:
			speak(enemy, &"roll")
		Enemy.State.LAUNCHED:
			speak(enemy, &"hurt")
		Enemy.State.GETUP:
			speak(enemy, &"up")
		Enemy.State.DEAD:
			# Somebody whose head has gone says nothing more, and neither does somebody who only runs away.
			if enemy.health.is_dead() and enemy.cut != &"head":
				speak(enemy, &"fall")


## An enemy makes himself heard, if the occasion, his breath and the others allow it.
func speak(enemy: Enemy, occasion: StringName) -> bool:
	if not is_instance_valid(enemy) or occasion in WORDS and (_clock < _quiet_until or AudioManager.is_speaking()):
		return false
	var at: Vector2 = enemy.global_position + Vector2(0.0, -200.0 * enemy.data.size - enemy.height)
	if not _utter(enemy.data.id, enemy.get_instance_id(), occasion, at, 5.0 if occasion in WORDS else 1.0):
		return false
	if occasion in WORDS:
		_quiet_until = _clock + randf_range(PAUSE.x, PAUSE.y)
	return true


# --- Mabullet

func _on_player_hurt(hit: HitData, _amount: float) -> void:
	var health: Health = player.combat.health
	if health.is_dead():
		return
	var is_low: bool = health.current <= health.maximum * LOW_HEALTH
	if not (is_low and not _was_low and _speak_own(&"low")):
		_speak_own(&"hurt", 1.0)
	_was_low = is_low
	var enemy: Enemy = hit.source as Enemy
	if enemy != null and randf() < 0.14:
		speak(enemy, &"laugh")


func _speak_own(occasion: StringName, chance: float = -1.0) -> bool:
	if occasion in WORDS and (_clock < _own_quiet_until and int(RANKS[occasion]) < 5 or AudioManager.is_speaking()):
		return false
	if not _utter(MABULLET, player.get_instance_id(), occasion, player.global_position + Vector2(0.0, -210.0 - player.height), 5.0 if occasion in WORDS else 2.0, chance):
		return false
	if occasion in WORDS:
		_own_quiet_until = _clock + OWN_PAUSE
		# The others let him finish.
		_quiet_until = maxf(_quiet_until, _clock + 1.3)
	return true


func _utter(speaker: StringName, mouth: int, occasion: StringName, at: Vector2, volume_db: float, chance: float = -1.0) -> bool:
	var takes: Array = VoiceBank.get_takes(speaker, occasion)
	var key: Array = [mouth, occasion]
	if takes.is_empty() or _clock < float(_next.get(key, 0.0)) or randf() >= (float(CHANCES[occasion]) if chance < 0.0 else chance):
		return false
	var name_: String = "%s %s" % [speaker, occasion]
	var take: Array = takes[_draw(name_, takes.size())]
	if not AudioManager.cry(take[0], at, mouth, RANKS[occasion], volume_db):
		return false
	_next[key] = _clock + float(AGAIN.get(occasion, 0.6)) * randf_range(0.85, 1.3)
	if occasion in WORDS:
		spoke.emit(take[1], at, speaker == MABULLET)
	return true


## Every take is used once before any of them comes back, and never twice in a row.
func _draw(key: String, count: int) -> int:
	var bag: Array = _bags.get(key, [])
	if bag.is_empty():
		bag = range(count)
		bag.shuffle()
		if count > 1 and bag.back() == _last.get(key, -1):
			bag.reverse()
	var take: int = bag.pop_back()
	_bags[key] = bag
	_last[key] = take
	return take
