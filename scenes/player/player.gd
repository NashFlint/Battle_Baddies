class_name Player
extends CharacterBody3D
## Player movement, mouse aiming, and input for attacks and abilities.

## Movement speed in metres per second. Placeholder value.
@export var move_speed: float = 6.0
## Seconds an early attack click is remembered, so it isn't lost mid-swing.
@export var attack_click_memory: float = 0.2

## The button each input action stands for.
const BUTTONS: Dictionary[StringName, int] = {
	&"basic_attack": PlayerInput.BASIC_ATTACK,
	&"strong_attack": PlayerInput.STRONG_ATTACK,
	&"movement_ability": PlayerInput.MOVEMENT_ABILITY,
}
## How many numbers get_state() uses before those of the attacks.
const BODY_STATE_SIZE := 9

## The ability being aimed or used right now, if any. Only one runs at a time.
var _active_ability: Ability = null
var _active_action: StringName

@onready var basic_attack: BasicAttack = $BasicAttack
## Which input action uses which ability.
@onready var abilities: Dictionary[StringName, Ability] = {
	&"strong_attack": $StrongAttack,
	&"movement_ability": $MovementAbility,
}

## The other player in an online duel. Players keep each other apart themselves
## then, because the physics engine only knows where everyone is right now.
var opponent: Player = null
## Set when an online duel moves this player forward instead of the player itself.
var is_driven := false
## Seconds by which an opponent's bullets are shown ahead, to make up for lag.
var display_lead := 0.0

var _previous_buttons := 0
## Hides small corrections by moving only the visible model, then easing it back.
var _correction := Vector3.ZERO

@onready var health: Health = $Health
@onready var status: StatusEffects = $StatusEffects
@onready var _visual: Node3D = $Visual


func _ready() -> void:
	# The player moves its attacks forward itself, in a fixed order.
	basic_attack.set_physics_process(false)
	for ability: Ability in abilities.values():
		ability.set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not is_driven:
		simulate(read_input(), delta)


## Reads the keyboard and mouse.
func read_input() -> PlayerInput:
	var input := PlayerInput.new()
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction := _screen_to_world_direction(keys)
	input.move = Vector2(direction.x, direction.z)
	input.aim = get_aim_point(get_viewport().get_mouse_position())
	for action: StringName in BUTTONS:
		# A press shorter than one step still counts.
		if Input.is_action_pressed(action) or Input.is_action_just_pressed(action):
			input.buttons |= BUTTONS[action]
	return input


## Moves the player and its attacks forward by one step.
func simulate(input: PlayerInput, delta: float) -> void:
	if status.blocks_movement():
		for ability: Ability in abilities.values():
			ability.interrupt_movement()
	_handle_ability_input(input)
	if _active_ability and _active_ability.controls_movement():
		velocity = Vector3.ZERO
	else:
		if status.is_pulled():
			_be_pulled(delta)
		else:
			_move(Vector2.ZERO if status.is_stuck() else input.move, delta)
		if _active_ability == null:
			_handle_attack_input(input)
		if _active_ability == null or not _active_ability.locks_facing():
			face_point(input.aim)
	_previous_buttons = input.buttons

	basic_attack.tick(delta)
	for ability: Ability in abilities.values():
		ability.tick(delta)
	status.tick(delta)


## Tells abilities when their button is pressed and let go.
func _handle_ability_input(input: PlayerInput) -> void:
	if _active_ability and not _active_ability.is_active():
		_active_ability = null

	if _active_ability:
		_active_ability.aim_point = input.aim
		if not input.is_frozen and not input.buttons & BUTTONS[_active_action]:
			_active_ability.release()
		return

	for action in abilities:
		var ability := abilities[action]
		if ability.needs_movement() and status.blocks_movement():
			continue
		if _is_new_press(input, action) and ability.is_off_cooldown():
			basic_attack.cancel()
			_active_ability = ability
			_active_action = action
			ability.aim_point = input.aim
			ability.press()
			return


## Clicking attacks once. Holding the button keeps attacking.
func _handle_attack_input(input: PlayerInput) -> void:
	if input.is_frozen:
		return
	if _is_new_press(input, &"basic_attack"):
		basic_attack.request(attack_click_memory)
	elif input.buttons & PlayerInput.BASIC_ATTACK:
		basic_attack.request()


func _is_new_press(input: PlayerInput, action: StringName) -> bool:
	return not input.is_frozen and input.buttons & ~_previous_buttons & BUTTONS[action] != 0


## Full speed or full stop, with no acceleration. Attacks can lower the speed.
func _move(direction: Vector2, delta: float) -> void:
	var speed := move_speed * basic_attack.get_move_multiplier()
	if _active_ability:
		speed *= _active_ability.get_move_multiplier()
	velocity.x = direction.x * speed
	velocity.z = direction.y * speed
	if not is_on_floor():
		velocity += get_gravity() * delta
	var before := global_position
	move_and_slide()
	if opponent:
		_keep_apart(before)


func _be_pulled(delta: float) -> void:
	velocity = Vector3.ZERO
	var before := global_position
	status.move_user(delta)
	if opponent:
		_keep_apart(before)


## Stops the player from walking into its opponent. If they already overlap, it
## only stops them from getting closer.
func _keep_apart(before: Vector3) -> void:
	if not opponent.collision_layer & AttackQuery.CHARACTER_LAYER:
		return
	var other := opponent.global_position
	var allowed := minf(
		AttackQuery.CHARACTER_RADIUS * 2.0, AttackQuery.flat_distance(before, other)
	)
	var away := global_position - other
	away.y = 0.0
	var distance := away.length()
	if distance < allowed and distance > 0.001:
		move_and_collide(away / distance * (allowed - distance))


## Everything needed to continue from this exact moment, as plain numbers.
func get_state() -> PackedFloat32Array:
	var values := PackedFloat32Array([
		global_position.x, global_position.y, global_position.z, rotation.y,
		velocity.x, velocity.y, velocity.z,
		abilities.values().find(_active_ability), _previous_buttons,
	])
	values.append_array(basic_attack.get_state())
	for ability: Ability in abilities.values():
		values.append_array(ability.get_state())
	values.append_array(status.get_state())
	return values


func get_state_size() -> int:
	var size := BODY_STATE_SIZE + basic_attack.state_size + StatusEffects.STATE_SIZE
	for ability: Ability in abilities.values():
		size += ability.state_size
	return size


## Jumps to an earlier or corrected moment. With show_changes, attacks that started
## or hit since the last state are also shown and heard.
func set_state(values: PackedFloat32Array, show_changes: bool = false) -> void:
	global_position = Vector3(values[0], values[1], values[2])
	rotation = Vector3(0.0, values[3], 0.0)
	velocity = Vector3(values[4], values[5], values[6])
	var index := int(values[7])
	_active_ability = null
	if index >= 0 and index < abilities.size():
		_active_ability = abilities.values()[index]
		_active_action = abilities.keys()[index]
	_previous_buttons = int(values[8])

	var from := BODY_STATE_SIZE
	var parts: Array = [basic_attack]
	parts.append_array(abilities.values())
	for part in parts:
		var part_values := values.slice(from, from + part.state_size)
		from += part.state_size
		if show_changes:
			part.show_state(part_values)
		else:
			part.set_state(part_values)
	status.set_state(values.slice(from))


## Makes the attack areas on the ground match the current state.
func refresh_displays() -> void:
	basic_attack.refresh_display()
	for ability: Ability in abilities.values():
		ability.refresh_display()


## Changes the look of all attacks to that of an opponent. What happens to them is
## shown in this player's color instead.
func set_as_opponent(color: Color, own_color: Color) -> void:
	status.set_color(own_color)
	basic_attack.set_color(color)
	for ability: Ability in abilities.values():
		ability.set_as_opponent(color)


## Decides when landing from a leap pushes others aside, if this character can leap.
func set_push_mode(mode: Leap.Push) -> void:
	for ability in abilities.values():
		if ability is Leap:
			ability.push_mode = mode


func finish_push() -> void:
	for ability in abilities.values():
		if ability is Leap:
			ability.finish_push()


## Stops the physics engine from keeping characters apart. See opponent.
func ignore_characters() -> void:
	collision_mask = AttackQuery.WORLD_LAYER
	for ability in abilities.values():
		if ability is Leap:
			ability.ground_mask = AttackQuery.WORLD_LAYER


## Moves the displayed bullets toward a new lead without a visible jump.
func ease_display_lead(goal: float) -> void:
	display_lead = move_toward(display_lead, goal, 0.004)


## Shifts only the visible model. It eases back over the next moments.
func set_correction(offset: Vector3) -> void:
	_correction = offset
	_show_correction()


func get_correction() -> Vector3:
	return _correction


func ease_correction(delta: float) -> void:
	_correction *= exp(-delta * 12.0)
	_show_correction()


func _show_correction() -> void:
	var local := global_basis.inverse() * _correction
	_visual.position.x = local.x
	_visual.position.z = local.z


## Converts key input into a ground direction, so "up" always means up the screen.
func _screen_to_world_direction(input: Vector2) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var yaw := camera.global_rotation.y if camera else 0.0
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)


## Returns the point at the player's ground level under a screen position.
func get_aim_point(screen_position: Vector2) -> Vector3:
	var fallback := global_position - global_basis.z
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return fallback
	var ground := Plane(Vector3.UP, global_position.y)
	var hit: Variant = ground.intersects_ray(
		camera.project_ray_origin(screen_position),
		camera.project_ray_normal(screen_position)
	)
	return hit if hit != null else fallback


## Turns instantly to face a point, staying upright.
func face_point(point: Vector3) -> void:
	var direction := point - global_position
	direction.y = 0.0
	# Ignore points directly on the player, where there is no direction to face.
	if direction.length() > 0.1:
		look_at(global_position + direction, Vector3.UP)
