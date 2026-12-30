class_name AttackEffect
extends Node3D
## Short visual effects for attacks. They only decorate: they never deal damage.
## Each one plays once where it was created, then removes itself.

const SLICE := preload("res://assets/shaders/slice.gdshader")
const SLAM := preload("res://assets/shaders/slam.gdshader")
const SHARDS := preload("res://assets/shaders/shards.gdshader")
const DASH := preload("res://assets/shaders/dash.gdshader")
const GLOW := preload("res://assets/shaders/glow.gdshader")

## Keeps effects above the floor and the attack area display.
const GROUND_HEIGHT := 0.08
const SLICE_TIME := 0.24
## Seconds for cracks in the ground to disappear.
const CRACK_TIME := 0.55

var _materials: Array[ShaderMaterial] = []
var _time := 0.0
var _travel := 0.1
var _lifetime := 1.0
var _is_slice := false
var _is_flash := false
var _stopped_at := -1.0
## Seconds to disappear at the end.
var _fade_time := CRACK_TIME


## A crescent in front of an attacker. Direction is 1 for right to left and -1 for
## left to right. Strength makes it thicker.
static func slice(
	attacker: Node3D, at: Transform3D, reach: float, degrees: float,
	direction: float, color: Color, strength: float = 1.0
) -> AttackEffect:
	var effect := _create(attacker, at, SLICE_TIME * sqrt(strength), 0.0)
	effect._is_slice = true
	var material := effect._add_plane(SLICE, Vector2.ONE * reach * 2.0, Vector3.ZERO, color)
	material.set_shader_parameter(&"size", Vector2(reach, deg_to_rad(degrees) / 2.0))
	material.set_shader_parameter(&"direction", direction)
	material.set_shader_parameter(&"thickness", 0.5 * strength)
	effect._update()
	return effect


## A shockwave along a rectangle, starting at a transform and going forward.
static func slam_line(
	attacker: Node3D, at: Transform3D, length: float, width: float, color: Color,
	travel: float = 0.12, with_shards: bool = true
) -> AttackEffect:
	var effect := _create(attacker, at, travel + CRACK_TIME, travel)
	var center := Vector3(0, 0, -length / 2.0)
	effect._add_ground(0, Vector2(width, length), Vector2(width, length), center, color)
	if with_shards:
		var spots: Array[Transform3D] = []
		var delays: Array[float] = []
		var count := int(length * 3.0)
		for i in count:
			var along := (i + randf_range(0.2, 0.8)) / count
			# Alternates sides, leaning away from the middle.
			var side := (1.0 if i % 2 == 0 else -1.0) * randf_range(0.15, 0.8)
			var spot := Vector3(side * (width / 2.0 - 0.1), 0, -along * (length - 0.2))
			spots.append(_shard_at(spot, Vector3(side * 0.5, 0, -0.35)))
			delays.append(along)
		effect._add_shards(spots, delays, color)
		effect._add_debris(Vector3(width / 2.0, 0.05, length / 2.0), center, color, count)
	effect._update()
	return effect


## A shockwave spreading out to a circle.
static func slam_circle(
	attacker: Node3D, at: Vector3, radius: float, color: Color, travel: float = 0.14
) -> AttackEffect:
	var effect := _create(attacker, Transform3D(Basis.IDENTITY, at), travel + CRACK_TIME, travel)
	effect._add_ground(1, Vector2.ONE * radius * 2.0, Vector2.ONE * radius, Vector3.ZERO, color)
	var spots: Array[Transform3D] = []
	var delays: Array[float] = []
	var count := int(radius * 8.0)
	for i in count:
		var along := 0.82 if i % 2 == 0 else 0.5
		along += randf_range(-0.08, 0.08)
		var outward := Vector3.FORWARD.rotated(Vector3.UP, (i + randf_range(-0.3, 0.3)) * TAU / count)
		spots.append(_shard_at(outward * along * radius, outward * 0.6))
		delays.append(along)
	effect._add_shards(spots, delays, color)
	effect._add_debris(Vector3(radius * 0.6, 0.05, radius * 0.6), Vector3.ZERO, color, count)
	effect._update()
	return effect


## A small burst of sparks in the air.
static func burst(attacker: Node3D, at: Vector3, color: Color, amount: int = 14) -> AttackEffect:
	var effect := _create(attacker, Transform3D(Basis.IDENTITY, at), 0.5, 0.0)
	effect._add_debris(Vector3.ONE * 0.1, Vector3.ZERO, color, amount, 180.0)
	return effect


## A short star-shaped flash at the end of a gun, pointing forward.
static func muzzle_flash(attacker: Node3D, at: Transform3D, size: float, color: Color) -> AttackEffect:
	var effect := _create(attacker, at, 0.07, 0.0)
	effect._is_flash = true
	# One long spike forward and four short ones to the sides.
	var spikes: Array[Vector3] = [Vector3(0, 0, -1)]
	for i in 4:
		spikes.append(Vector3(0, 0.5, -0.15).rotated(Vector3.BACK, (i + 0.5) * TAU / 4.0 + randf_range(-0.3, 0.3)))
	for spike in spikes:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = size * 0.14
		cone.height = size * spike.length()
		cone.radial_segments = 6
		cone.rings = 1
		effect._add_mesh(cone, GLOW, color)
		var material: ShaderMaterial = effect._materials.back()
		material.set_shader_parameter(&"color", color.lerp(Color.WHITE, 0.5))
		material.set_shader_parameter(&"strength", 1.8)
		var model: Node3D = effect.get_child(-1)
		model.basis = Basis(Quaternion(Vector3.UP, spike.normalized()))
		model.position = spike * size / 2.0
	return effect


## Streaks along the ground from the start to the end of a dash.
static func dash_trail(
	attacker: Node3D, from: Vector3, to: Vector3, color: Color, travel: float
) -> AttackEffect:
	var length := from.distance_to(to)
	if length < 0.1:
		return null
	var at := Transform3D(Basis.IDENTITY, from).looking_at(to, Vector3.UP)
	var effect := _create(attacker, at, travel + 0.3, travel)
	effect._fade_time = 0.3
	for height: float in [0.15, 0.9, 1.7]:
		effect._add_plane(DASH, Vector2(1.3, length), Vector3(0, 0, -length / 2.0), color)
		effect.get_child(-1).position.y = height
	effect._update()
	return effect


## Ends a travelling shockwave early, for example when a charge hits something.
func stop() -> void:
	if _time < _travel:
		_stopped_at = _time / _travel
		_lifetime = _time + CRACK_TIME


func _ready() -> void:
	# Keeps playing when the game pauses, so the final hit doesn't freeze.
	process_mode = Node.PROCESS_MODE_ALWAYS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	_time += delta
	if _time >= _lifetime:
		queue_free()
	else:
		_update()


func _update() -> void:
	var values := {}
	if _is_flash:
		scale = Vector3.ONE * lerpf(1.0, 0.4, _time / _lifetime)
		return
	if _is_slice:
		# The blade is already in front of the attacker at the moment of the hit.
		var share := _time / _lifetime
		values[&"head"] = minf(0.6 + share * 2.0, 1.0)
		values[&"tail"] = clampf(share * 1.4 - 0.4, 0.0, 1.0)
	else:
		values[&"time"] = _time
		values[&"travel"] = _travel
		values[&"front"] = _stopped_at if _stopped_at >= 0.0 else _time / _travel
		values[&"fade"] = clampf((_time - _lifetime + _fade_time) / _fade_time, 0.0, 1.0)
	for material in _materials:
		for value in values:
			material.set_shader_parameter(value, values[value])


static func _create(
	attacker: Node3D, at: Transform3D, lifetime: float, travel: float
) -> AttackEffect:
	var effect := AttackEffect.new()
	effect._lifetime = lifetime
	effect._travel = maxf(travel, 0.001)
	attacker.get_parent().add_child(effect)
	effect.global_transform = at
	return effect


static func _shard_at(spot: Vector3, lean: Vector3) -> Transform3D:
	var up := (Vector3.UP + lean).normalized()
	var tilt := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, randf() * TAU)
	var thick := randf_range(0.10, 0.17)
	return Transform3D(tilt * Basis.from_scale(Vector3(thick, randf_range(0.5, 1.0), thick)), spot)


func _add_mesh(mesh: Mesh, shader: Shader, color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = 1
	material.set_shader_parameter(&"accent", color)
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.material_override = material
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	_materials.append(material)
	return material


func _add_plane(shader: Shader, size: Vector2, center: Vector3, color: Color) -> ShaderMaterial:
	var plane := PlaneMesh.new()
	plane.size = size
	plane.center_offset = center
	return _add_mesh(plane, shader, color)


func _add_ground(
	shape: int, plane_size: Vector2, size: Vector2, center: Vector3, color: Color
) -> void:
	var material := _add_plane(SLAM, plane_size, center, color)
	material.set_shader_parameter(&"shape", shape)
	material.set_shader_parameter(&"size", size)
	material.set_shader_parameter(&"variation", Vector2(randf(), randf()) * 50.0)
	get_child(-1).position.y = GROUND_HEIGHT


func _add_shards(spots: Array[Transform3D], delays: Array[float], color: Color) -> void:
	var shard := CylinderMesh.new()
	shard.top_radius = 0.0
	shard.bottom_radius = 1.0
	shard.height = 1.0
	shard.radial_segments = 4
	shard.rings = 1
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_custom_data = true
	group.mesh = shard
	group.instance_count = spots.size()
	for i in spots.size():
		group.set_instance_transform(i, spots[i])
		group.set_instance_custom_data(i, Color(delays[i], 0, 0, 0))
	var material := ShaderMaterial.new()
	material.shader = SHARDS
	material.set_shader_parameter(&"accent", color)
	var model := MultiMeshInstance3D.new()
	model.multimesh = group
	model.material_override = material
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	_materials.append(material)


## Small glowing pieces thrown up from a box-shaped area.
func _add_debris(
	extents: Vector3, center: Vector3, color: Color, amount: int, spread: float = 40.0
) -> void:
	var piece := BoxMesh.new()
	piece.size = Vector3.ONE * 0.11
	var material := ShaderMaterial.new()
	material.shader = GLOW
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"strength", 1.3)
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))

	var debris := CPUParticles3D.new()
	debris.mesh = piece
	debris.material_override = material
	debris.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	debris.position = center
	debris.one_shot = true
	debris.explosiveness = 1.0
	debris.amount = amount
	debris.lifetime = 0.5
	debris.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	debris.emission_box_extents = extents
	debris.direction = Vector3.UP
	debris.spread = spread
	debris.initial_velocity_min = 2.5
	debris.initial_velocity_max = 5.5
	debris.gravity = Vector3(0, -14, 0)
	debris.angle_min = -180.0
	debris.angle_max = 180.0
	debris.scale_amount_min = 0.5
	debris.scale_amount_max = 1.3
	debris.scale_amount_curve = shrink
	add_child(debris)
	debris.emitting = true
