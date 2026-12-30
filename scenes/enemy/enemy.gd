class_name Enemy
extends CharacterBody3D
## Chases its target and picks an attack by distance: heavy attack up close,
## charge at medium range, projectile from far away.

@export var target: CharacterBody3D
## Chase speed in metres per second. Placeholder value.
@export var move_speed: float = 3.5
## Uses the heavy attack within this distance, in metres.
@export var close_range: float = 3.0
## Uses the charge within this distance, and the projectile beyond it.
@export var medium_range: float = 8.0
## How near it gets before it stops walking, in metres.
@export var stop_distance: float = 1.6
## Seconds of chasing between attacks.
@export var attack_pause: float = 1.0

var _active_ability: Ability = null
var _pause_left := 0.0

@onready var _heavy_attack: Ability = $HeavyAttack
@onready var _charge: Ability = $Charge
@onready var _projectile: Ability = $Projectile


func _ready() -> void:
	_pause_left = attack_pause


func _physics_process(delta: float) -> void:
	if _active_ability and not _active_ability.is_active():
		_active_ability = null
		_pause_left = attack_pause

	if _active_ability and _active_ability.controls_movement():
		velocity = Vector3.ZERO
		return
	if _active_ability == null or not _active_ability.locks_facing():
		_face_target()
	if _active_ability == null:
		_pause_left -= delta
		if _pause_left <= 0.0:
			_try_attack()
	_move(delta)


func _try_attack() -> void:
	var ability := _choose_attack()
	if ability.is_off_cooldown():
		_active_ability = ability
		ability.aim_point = target.global_position
		ability.press()


func _choose_attack() -> Ability:
	var distance := _get_offset_to_target().length()
	if distance <= close_range:
		return _heavy_attack
	if distance <= medium_range:
		return _charge
	return _projectile


func _move(delta: float) -> void:
	var offset := _get_offset_to_target()
	var speed := move_speed if offset.length() > stop_distance else 0.0
	if _active_ability:
		speed *= _active_ability.get_move_multiplier()
	var direction := offset.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func _face_target() -> void:
	var offset := _get_offset_to_target()
	if offset.length() > 0.1:
		look_at(global_position + offset, Vector3.UP)


func _get_offset_to_target() -> Vector3:
	var offset := target.global_position - global_position
	offset.y = 0.0
	return offset
