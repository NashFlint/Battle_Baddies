class_name Projectile
extends Node3D
## Flies straight until it hits a character or a wall.

## Seconds before disappearing if nothing is hit.
@export var lifetime: float = 5.0
## Color of the burst on impact.
@export var color: Color = Color(0.94, 0.38, 0.33)
@export var hit_sound: AudioStream

var shooter: CharacterBody3D
var damage := 0.0
var velocity := Vector3.ZERO

@onready var _shape: SphereShape3D = $Shape.shape


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	lifetime -= delta

	var targets := AttackQuery.find_in_circle(shooter, global_position, _shape.radius)
	if not targets.is_empty():
		AttackQuery.damage(targets[0], damage)
		_burst()
	elif AttackQuery.touches_wall(self, _shape, global_transform):
		_burst()
	elif lifetime <= 0.0:
		queue_free()


func _burst() -> void:
	AttackEffect.burst(self, global_position, color, 18)
	GameSound.play_at(self, global_position, hit_sound)
	queue_free()
