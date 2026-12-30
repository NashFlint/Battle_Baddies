class_name AttackQuery
## Shared helper for finding what an attack hits.

## Physics layers, matching the names in Project Settings.
const WORLD_LAYER := 1
const CHARACTER_LAYER := 2


## Returns every character touching a shape, except the attacker.
static func find_characters(
	attacker: CollisionObject3D, shape: Shape3D, at: Transform3D
) -> Array[CharacterBody3D]:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = at
	query.collision_mask = CHARACTER_LAYER
	query.exclude = [attacker.get_rid()]
	var found: Array[CharacterBody3D] = []
	for result in attacker.get_world_3d().direct_space_state.intersect_shape(query):
		var body := result.collider as CharacterBody3D
		if body and body not in found:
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
