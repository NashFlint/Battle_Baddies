class_name Projectile
extends Node3D
## Flies straight until it hits a character or a wall.

## Seconds before disappearing if nothing is hit.
@export var lifetime: float = 5.0

var shooter: CharacterBody3D
var damage := 0.0
var velocity := Vector3.ZERO

@onready var _shape: Shape3D = $Shape.shape


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	lifetime -= delta

	var targets := AttackQuery.find_characters(shooter, _shape, global_transform)
	if not targets.is_empty():
		AttackQuery.damage(targets[0], damage)
		queue_free()
	elif lifetime <= 0.0 or AttackQuery.touches_wall(self, _shape, global_transform):
		queue_free()
