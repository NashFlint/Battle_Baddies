class_name Enemy
extends CharacterBody3D
## Chases its target and attacks. Distance decides which attack is most likely:
## heavy attack up close, charge at medium range, projectile from far away.
## Between attacks it roams in semi-random directions.

@export var target: CharacterBody3D
## Movement speed in metres per second. Placeholder value.
@export var move_speed: float = 3.5
## Favors the heavy attack within this distance, in metres.
@export var close_range: float = 3.0
## Favors the charge within this distance, and the projectile beyond it.
@export var medium_range: float = 8.0
## Chance of using the attack that suits the distance, from 0 to 1. The rest of
## the time it uses another attack that can reach.
@export_range(0.0, 1.0) var favored_chance: float = 0.6
## How near it gets before it stops walking, in metres.
@export var stop_distance: float = 1.6
## Seconds of roaming between attacks.
@export var attack_pause: float = 0.9
## Shortest and longest time before roaming in a new direction, in seconds.
@export var roam_time_min: float = 0.4
@export var roam_time_max: float = 0.8

var _active_ability: Ability = null
var _pause_left := 0.0
var _roam_direction := Vector3.ZERO
var _roam_time_left := 0.0

@onready var _status: StatusEffects = $StatusEffects
@onready var _heavy_attack: Ability = $HeavyAttack
@onready var _charge: LineCharge = $Charge
@onready var _projectile: Ability = $Projectile


func _ready() -> void:
	_pause_left = attack_pause


func _physics_process(delta: float) -> void:
	_status.tick(delta)
	if _status.blocks_movement():
		_charge.interrupt_movement()
	if _active_ability and not _active_ability.is_active():
		_active_ability = null
		_pause_left = attack_pause
		_roam_time_left = 0.0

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
	if ability:
		_active_ability = ability
		ability.aim_point = target.global_position
		ability.press()


## Usually picks the attack that suits the distance, and otherwise any other that
## is ready and can reach. Returns null if nothing can be used yet.
func _choose_attack() -> Ability:
	var distance := _get_offset_to_target().length()
	var favored: Ability = _projectile
	if distance <= close_range:
		favored = _heavy_attack
	elif distance <= medium_range:
		favored = _charge

	var others: Array[Ability] = []
	if distance <= close_range:
		others.append(_heavy_attack)
	if distance <= _charge.length:
		others.append(_charge)
	others.append(_projectile)
	others.erase(favored)
	others = others.filter(_can_use)

	if _can_use(favored) and (others.is_empty() or randf() < favored_chance):
		return favored
	return others.pick_random() if not others.is_empty() else null


func _can_use(ability: Ability) -> bool:
	return ability.is_off_cooldown() and not (ability.needs_movement() and _status.blocks_movement())


func _move(delta: float) -> void:
	if _status.is_pulled():
		_status.move_user(delta)
		return
	var direction := Vector3.ZERO
	if _active_ability == null and _pause_left > 0.0:
		direction = _get_roam_direction(delta)
	elif _get_offset_to_target().length() > stop_distance:
		direction = _get_offset_to_target().normalized()

	var speed := move_speed
	if _active_ability:
		speed *= _active_ability.get_move_multiplier()
	if _status.is_stuck():
		speed = 0.0
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func _get_roam_direction(delta: float) -> Vector3:
	_roam_time_left -= delta
	if _roam_time_left <= 0.0:
		_roam_time_left = randf_range(roam_time_min, roam_time_max)
		_roam_direction = _pick_roam_direction()
	return _roam_direction


## Picks a random direction that suits the distance: mostly away when close,
## sideways at medium range, and mostly closer when far. Avoids walls.
func _pick_roam_direction() -> Vector3:
	var offset := _get_offset_to_target()
	var distance := offset.length()
	# Degrees away from the direction of the target. 0 is straight toward it.
	var angles := Vector2(50.0, 130.0)
	if distance <= close_range:
		angles = Vector2(110.0, 180.0)
	elif distance > medium_range:
		angles = Vector2(0.0, 70.0)

	var toward := offset.normalized()
	for attempt in 6:
		var side := 1.0 if randf() < 0.5 else -1.0
		var angle := deg_to_rad(randf_range(angles.x, angles.y)) * side
		var direction := toward.rotated(Vector3.UP, angle)
		if _get_clear_distance(direction) >= _get_roam_distance():
			return direction

	# Cornered: slip out past the target on the more open side. Moving partly
	# into a wall is fine here, because the enemy slides along it.
	var slip_angle := deg_to_rad(randf_range(55.0, 80.0))
	var left := toward.rotated(Vector3.UP, slip_angle)
	var right := toward.rotated(Vector3.UP, -slip_angle)
	return left if _get_clear_distance(left) > _get_clear_distance(right) else right


## The furthest it can move before choosing a new direction.
func _get_roam_distance() -> float:
	return move_speed * roam_time_max


## How far it can move in a direction before reaching a wall, up to one roam.
func _get_clear_distance(direction: Vector3) -> float:
	var path := direction * _get_roam_distance()
	var wall := AttackQuery.test_walls(self, global_position, path)
	return wall.get_travel().length() if wall else _get_roam_distance()


func _face_target() -> void:
	var offset := _get_offset_to_target()
	if offset.length() > 0.1:
		look_at(global_position + offset, Vector3.UP)


func _get_offset_to_target() -> Vector3:
	var offset := target.global_position - global_position
	offset.y = 0.0
	return offset
