class_name BossPhase
extends Resource
## How a boss fights until its health falls to the next phase.

## Share of full health at which this phase begins. The first phase uses 1.
@export_range(0, 1) var starts_at: float = 1.0
@export var moves: Array[EnemyMove] = []
@export var speed_scale: float = 1.0
@export var cooldown_scale: float = 1.0
## Lowest difficulty on which the phase exists: 0 Easy, 1 Medium, 2 Hard.
@export_range(0, 2) var lowest_level: int = 0
@export var line: String
@export var color: Color = Color(0.3, 0.32, 0.4)

@export_group("Helpers")
## Enemies called in at the start of the phase and again after every interval.
@export var summon: EncounterWave
@export var summon_interval: float = 18.0
## No more are called while this many are still standing.
@export var most_helpers: int = 2

@export_group("Protection")
## Stays behind cover and can only be hurt while attacking.
@export var holds_cover: bool = false
@export var armour: float = 0.0
## Heavy stagger the raised shield absorbs. It returns with every group of helpers.
@export var shield: float = 0.0

@export_group("Counterattack")
## Answers a player who keeps swinging at him. Leave empty for none.
@export var counter: EnemyMove
@export var counter_after: int = 4

@export_group("Look")
## Ghosts of himself, like Mabullet's own.
@export var has_ghosts: bool = false
