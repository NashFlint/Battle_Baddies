class_name BulletGroup
extends Node3D
## The bullets one weapon has in the air. They are plain numbers that belong to the
## shooter's state, so online duels can calculate them again like any other attack.
## Bullets fly straight along the ground plane and stop at the first character.

const VALUES_PER_BULLET := 5
## Height at which bullets fly once they are clear of the weapon, in metres.
const FLIGHT_HEIGHT := 1.2
## Metres over which a bullet moves from the muzzle to the middle of its path.
const ALIGN_DISTANCE := 3.0
## Seconds an opponent's bullet takes to catch up with the lag, when it is shown.
const CATCH_UP_TIME := 0.15

## Most bullets in the air at once.
@export var count: int = 1
## Metres per second.
@export var speed: float = 20.0
## Metres before a bullet disappears.
@export var max_range: float = 12.0
@export var radius: float = 0.15
@export var damage: float = 5.0
## Seconds that a character it hits is stuck. 0 for not at all.
@export var stuck_time: float = 0.0
@export var color: Color = Color(0.435, 0.941, 0.878)
## Length of the glowing tail, in metres.
@export var tail_length: float = 1.2
## Pieces that fly off when a bullet hits something.
@export var spark_count: int = 8
@export var wall_sound: AudioStream
## Where bullets leave the weapon. They take turns if there are several.
@export var muzzles: Array[Node3D] = []

## For each bullet: start x, start z, direction, distance flown and longest distance.
## A bullet that has ended keeps its distance as a negative number, minus 1.
var _values := PackedFloat32Array()
var _models: Array[Node3D] = []
var _materials: Array[ShaderMaterial] = []
var _shown: Array[bool] = []
## Bullets that already reached the player on this screen, but aren't confirmed yet.
var _absorbed: Array[bool] = []
var _muzzle_offsets: Array[Vector3] = []

## The weapon belongs to the shooter.
@onready var _user: CharacterBody3D = get_parent().owner


func _ready() -> void:
	# Shows the bullets after everything has moved forward this step.
	process_physics_priority = 20
	_values.resize(count * VALUES_PER_BULLET)
	for i in count:
		_values[i * VALUES_PER_BULLET + 3] = -1.0
		_models.append(_create_model())
		_shown.append(false)
		_absorbed.append(false)
		_muzzle_offsets.append(Vector3.ZERO)
	set_color(color)


func get_state() -> PackedFloat32Array:
	return _values.duplicate()


func get_state_size() -> int:
	return count * VALUES_PER_BULLET


func set_state(values: PackedFloat32Array) -> void:
	_values = values.duplicate()


func set_color(new_color: Color) -> void:
	color = new_color
	for i in _materials.size():
		# The core is nearly white and the tail has the full color.
		var is_core := i % 2 == 0
		_materials[i].set_shader_parameter(&"color", color.lerp(Color.WHITE, 0.45 if is_core else 0.0))


## Fires a bullet from the middle of the shooter, in the direction they face.
func fire(index: int) -> void:
	var at := index * VALUES_PER_BULLET
	var from := _user.global_position
	_values[at] = from.x
	_values[at + 1] = from.z
	_values[at + 2] = _user.rotation.y
	_values[at + 3] = 0.0
	_values[at + 4] = AttackQuery.get_clear_distance(
		_user, from + Vector3.UP * FLIGHT_HEIGHT, _get_direction(index), max_range, radius
	)


func tick(delta: float) -> void:
	for i in count:
		if not _is_flying(i):
			continue
		var at := i * VALUES_PER_BULLET
		var before := _values[at + 3]
		var after := minf(before + speed * delta, _values[at + 4])
		var target := AttackQuery.find_first_on_path(
			_user, _get_spot(i, before), _get_spot(i, after), radius
		)
		if target:
			_values[at + 3] = -before - 1.0
			AttackQuery.damage(target, damage)
			var status := StatusEffects.of(target)
			if status:
				status.apply_stuck(stuck_time)
		elif after >= _values[at + 4]:
			_values[at + 3] = -after - 1.0
		else:
			_values[at + 3] = after


func get_muzzle_position(index: int) -> Vector3:
	return muzzles[index % muzzles.size()].global_position


func _physics_process(_delta: float) -> void:
	for i in count:
		if _is_flying(i):
			_show_bullet(i)
		elif _shown[i]:
			_shown[i] = false
			_models[i].hide()
			_show_end(i)


func _show_bullet(index: int) -> void:
	var model := _models[index]
	var is_new := not _shown[index]
	if is_new:
		_shown[index] = true
		_absorbed[index] = false
		var offset := get_muzzle_position(index) - _user.global_position
		_muzzle_offsets[index] = offset

	var flown := _values[index * VALUES_PER_BULLET + 3]
	var ahead := _get_lead() * speed * clampf(flown / (speed * CATCH_UP_TIME), 0.0, 1.0)
	var distance := minf(flown + ahead, _values[index * VALUES_PER_BULLET + 4])
	if ahead > 0.0 and _reaches_opponent(index, flown, distance):
		_absorbed[index] = true
	model.visible = not _absorbed[index]

	var spot := _get_spot(index, distance) + Vector3.UP * FLIGHT_HEIGHT
	# Starts at the muzzle, then lines up with the path that is used for hits.
	var direction := _get_direction(index)
	var offset := _muzzle_offsets[index]
	var beside := offset - direction * offset.dot(direction) - Vector3.UP * FLIGHT_HEIGHT
	spot += beside * (1.0 - smoothstep(0.0, ALIGN_DISTANCE, distance))
	spot += direction * maxf(offset.dot(direction) - distance, 0.0)
	model.global_transform = Transform3D(Basis(Vector3.UP, _values[index * VALUES_PER_BULLET + 2]), spot)
	# The tail grows with the distance, so it never reaches back into the shooter.
	var tail: Node3D = model.get_node("Tail")
	var share := clampf(distance / tail_length, 0.05, 1.0)
	tail.scale.y = share
	tail.position.z = tail_length * share / 2.0
	if is_new:
		model.reset_physics_interpolation()


func _show_end(index: int) -> void:
	var at := index * VALUES_PER_BULLET
	var flown := -_values[at + 3] - 1.0
	if flown <= 0.0:
		return  # A new round began.
	var hit_someone := flown < _values[at + 4]
	var spot := _get_spot(index, flown) + Vector3.UP * FLIGHT_HEIGHT
	if _absorbed[index]:
		spot = _models[index].global_position
	if hit_someone:
		AttackEffect.burst(_user, spot + _get_direction(index) * 0.4, color, spark_count)
	elif _values[at + 4] < max_range - 0.01:
		AttackEffect.burst(_user, spot, color, spark_count)
		GameSound.play_at(_user, spot, wall_sound)
	else:
		AttackEffect.burst(_user, spot, color, 3)


func _is_flying(index: int) -> bool:
	return _values[index * VALUES_PER_BULLET + 3] >= 0.0


func _get_direction(index: int) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, _values[index * VALUES_PER_BULLET + 2])


func _get_spot(index: int, distance: float) -> Vector3:
	var at := index * VALUES_PER_BULLET
	return Vector3(_values[at], 0.0, _values[at + 1]) + _get_direction(index) * distance


## An opponent's bullets are shown where they will be when this player's current
## movement reaches the host. That way, a bullet that looks dodged really is.
func _get_lead() -> float:
	return (_user as Player).display_lead if _user is Player else 0.0


func _reaches_opponent(index: int, from: float, to: float) -> bool:
	var opponent := (_user as Player).opponent
	if opponent == null or not opponent.collision_layer & AttackQuery.CHARACTER_LAYER:
		return false
	return AttackQuery.is_near_path(
		opponent.global_position, _get_spot(index, from), _get_spot(index, to),
		radius + AttackQuery.CHARACTER_RADIUS
	)


## A glowing capsule with a tapering tail behind it.
func _create_model() -> Node3D:
	var model := Node3D.new()
	add_child(model)
	model.top_level = true
	model.hide()
	var core := CapsuleMesh.new()
	core.radius = radius
	core.height = radius * 3.5
	core.radial_segments = 12
	core.rings = 4
	var tail := CylinderMesh.new()
	tail.top_radius = radius * 0.75
	tail.bottom_radius = 0.0
	tail.height = tail_length
	tail.radial_segments = 8
	tail.rings = 1
	for mesh: PrimitiveMesh in [core, tail]:
		var material := ShaderMaterial.new()
		material.shader = AttackEffect.GLOW
		material.set_shader_parameter(&"strength", 1.3)
		_materials.append(material)
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.rotation_degrees.x = -90.0
		part.name = "Tail" if mesh == tail else "Core"
		model.add_child(part)
	return model
