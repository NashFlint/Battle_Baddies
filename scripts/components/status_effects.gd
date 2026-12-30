class_name StatusEffects
extends Node3D
## Temporary effects that attacks put on a character. Add as a child named
## "StatusEffects" to anything that can have them.
## Stuck: can't move or use movement abilities, but can still turn and attack.
## Pull: dragged in a straight line toward a spot, until right in front of it.

const STATE_SIZE := 8
## Longest a pull can last, in seconds, in case something is in the way.
const PULL_LIMIT := 0.5
## How near the middle of the spot a pull brings someone, in metres. Two characters
## touch at this distance.
const PULL_STOP := AttackQuery.CHARACTER_RADIUS * 2.0 + 0.05

## Color of the effects. Matches whoever causes them.
@export var color: Color = Color(0.94, 0.38, 0.33)
## Looks only: radius of the ring around a stuck character, in metres.
@export var ring_radius: float = 0.9
@export var stuck_sound: AudioStream
@export var pull_sound: AudioStream

var _stuck_left := 0.0
var _stuck_total := 0.0
var _pull_left := 0.0
var _pull_speed := 0.0
var _pull_spot := Vector2.ZERO
## How many times each effect has started, and how many of those were shown.
var _stucks := 0
var _pulls := 0
var _stucks_shown := 0
var _pulls_shown := 0

@onready var _user: CharacterBody3D = owner
@onready var _ring: AttackAreaDisplay = $StuckRing


## Returns the StatusEffects of a node, or null if it can't have any.
static func of(node: Node) -> StatusEffects:
	return node.get_node_or_null("StatusEffects") as StatusEffects


func _ready() -> void:
	# Shows the effects after everything has moved forward this step.
	process_physics_priority = 20
	_ring.color = color


func get_state() -> PackedFloat32Array:
	return [
		_stuck_left, _stuck_total, _pull_left, _pull_speed, _pull_spot.x, _pull_spot.y,
		_stucks, _pulls,
	]


func set_state(values: PackedFloat32Array) -> void:
	_stuck_left = values[0]
	_stuck_total = values[1]
	_pull_left = values[2]
	_pull_speed = values[3]
	_pull_spot = Vector2(values[4], values[5])
	_stucks = int(values[6])
	_pulls = int(values[7])


func set_color(new_color: Color) -> void:
	color = new_color
	_ring.color = color


## A longer time replaces a shorter one. They don't add up.
func apply_stuck(seconds: float) -> void:
	if seconds <= _stuck_left or not _can_be_affected():
		return
	_stuck_left = seconds
	_stuck_total = seconds
	_stucks += 1


## Pulls toward a spot at a speed in metres per second.
func apply_pull(spot: Vector3, speed: float) -> void:
	if speed <= 0.0 or not _can_be_affected():
		return
	_pull_spot = Vector2(spot.x, spot.z)
	_pull_speed = speed
	_pull_left = PULL_LIMIT
	_pulls += 1


func is_stuck() -> bool:
	return _stuck_left > 0.0001


func is_pulled() -> bool:
	return _pull_left > 0.0001


## True while the character can't decide where it goes.
func blocks_movement() -> bool:
	return is_stuck() or is_pulled()


func tick(delta: float) -> void:
	_stuck_left = maxf(_stuck_left - delta, 0.0)
	_pull_left = maxf(_pull_left - delta, 0.0)


## Moves a pulled character by one step.
func move_user(delta: float) -> void:
	var offset := Vector3(_pull_spot.x, _user.global_position.y, _pull_spot.y) - _user.global_position
	var left := offset.length() - PULL_STOP
	if left <= 0.001:
		_pull_left = 0.0
		return
	_user.velocity = offset.normalized() * minf(_pull_speed, left / delta)
	_user.move_and_slide()
	_user.velocity = Vector3.ZERO


## Follows the same rules as damage, so online only the host decides.
func _can_be_affected() -> bool:
	var health := Health.of(_user)
	return health == null or not (health.locked or health.is_dead())


func _physics_process(_delta: float) -> void:
	if is_stuck():
		if not _ring.is_marking():
			_ring.show_arc(ring_radius, 360.0)
		_ring.set_fill(_stuck_left / _stuck_total)
	else:
		_ring.stop_marking()

	if _stucks > _stucks_shown:
		GameSound.play_at(_user, global_position, stuck_sound)
	if _pulls > _pulls_shown:
		var from := _user.global_position
		var to := Vector3(_pull_spot.x, from.y, _pull_spot.y)
		AttackEffect.dash_trail(_user, from, to, color, from.distance_to(to) / _pull_speed)
		GameSound.play_at(_user, global_position, pull_sound)
	_stucks_shown = _stucks
	_pulls_shown = _pulls
