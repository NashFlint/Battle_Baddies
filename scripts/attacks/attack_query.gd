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


## Damages a character if it has health.
static func damage(target: Node, amount: float) -> void:
	var health := Health.of(target)
	if health:
		health.take_damage(amount)
