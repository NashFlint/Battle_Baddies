class_name AttackQuery
## Shared helper for finding what an attack hits. Every character counts as an
## upright cylinder. This is calculated directly instead of asking the physics
## engine, so it can also be used for where a character was a moment ago.

## Physics layers, matching the names in Project Settings.
const WORLD_LAYER := 1
const CHARACTER_LAYER := 2
## Every character that can be hit is in this group.
const GROUP := &"characters"
const CHARACTER_RADIUS := 0.5


## Returns every character touching a circle on the ground, except the attacker.
static func find_in_circle(
	attacker: Node3D, center: Vector3, radius: float
) -> Array[CharacterBody3D]:
	return _find(attacker, func(spot: Vector3) -> bool:
		return flat_distance(spot, center) < radius + CHARACTER_RADIUS)


## Returns every character touching a rectangle, except the attacker. It starts at
## a transform and goes forward.
static func find_in_rectangle(
	attacker: Node3D, at: Transform3D, length: float, width: float
) -> Array[CharacterBody3D]:
	var to_local := at.affine_inverse()
	return _find(attacker, func(spot: Vector3) -> bool:
		var local := to_local * spot
		var x := maxf(absf(local.x) - width / 2.0, 0.0)
		var z := maxf(absf(local.z + length / 2.0) - length / 2.0, 0.0)
		return Vector2(x, z).length() < CHARACTER_RADIUS)


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Returns the first character touching something round that moves in a straight line.
static func find_first_on_path(
	attacker: Node3D, from: Vector3, to: Vector3, radius: float
) -> CharacterBody3D:
	var hits := _find(attacker, func(spot: Vector3) -> bool:
		return is_near_path(spot, from, to, radius + CHARACTER_RADIUS))
	var first: CharacterBody3D = null
	for body in hits:
		if first == null or flat_distance(from, body.global_position) < flat_distance(from, first.global_position):
			first = body
	return first


## True if a spot on the ground is closer to a line than a distance.
static func is_near_path(spot: Vector3, from: Vector3, to: Vector3, distance: float) -> bool:
	var flat := Vector2(spot.x, spot.z)
	var start := Vector2(from.x, from.z)
	var closest := Geometry2D.get_closest_point_to_segment(flat, start, Vector2(to.x, to.z))
	return flat.distance_to(closest) < distance


## How far something round can fly before it touches a wall.
static func get_clear_distance(
	from: Node3D, start: Vector3, direction: Vector3, longest: float, radius: float
) -> float:
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, start)
	query.motion = direction * longest
	query.collision_mask = WORLD_LAYER
	return longest * from.get_world_3d().direct_space_state.cast_motion(query)[0]


static func _find(attacker: Node3D, is_hit: Callable) -> Array[CharacterBody3D]:
	var found: Array[CharacterBody3D] = []
	for node in attacker.get_tree().get_nodes_in_group(GROUP):
		var body := node as CharacterBody3D
		# Characters in the air are on no layer and can't be hit.
		if body and body != attacker and body.collision_layer & CHARACTER_LAYER:
			if is_hit.call(body.global_position):
				found.append(body)
	return found


## True if a shape overlaps a wall or other part of the arena.
static func touches_wall(from: Node3D, shape: Shape3D, at: Transform3D) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = at
	query.collision_mask = WORLD_LAYER
	return not from.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Tests moving a body along the ground, ignoring characters. Returns the wall it
## would run into, or null if the way is clear.
static func test_walls(
	body: CharacterBody3D, from: Vector3, motion: Vector3
) -> PhysicsTestMotionResult3D:
	const LIFT := Vector3(0, 0.05, 0)  # Keeps the floor from counting as a wall.
	var mask := body.collision_mask
	body.collision_mask = WORLD_LAYER
	var test := PhysicsTestMotionParameters3D.new()
	test.from = Transform3D(body.global_basis, from + LIFT)
	test.motion = motion
	var result := PhysicsTestMotionResult3D.new()
	var blocked := PhysicsServer3D.body_test_motion(body.get_rid(), test, result)
	body.collision_mask = mask
	return result if blocked else null


## Moves a body along the ground until a wall, then slides along it. Returns where it
## ends up, and ignores characters.
static func slide_along_walls(body: CharacterBody3D, from: Vector3, motion: Vector3) -> Vector3:
	var spot := from
	for i in 4:
		if motion.length() < 0.001:
			break
		var wall := test_walls(body, spot, motion)
		if wall == null:
			return spot + motion
		spot += wall.get_travel()
		spot.y = from.y
		motion = wall.get_remainder().slide(wall.get_collision_normal())
		motion.y = 0.0
	return spot


## Damages a character if it has health.
static func damage(target: Node, amount: float) -> void:
	var health := Health.of(target)
	if health:
		health.take_damage(amount)
