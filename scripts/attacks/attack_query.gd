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


## Damages a character if it has health.
static func damage(target: Node, amount: float) -> void:
	var health := Health.of(target)
	if health:
		health.take_damage(amount)
