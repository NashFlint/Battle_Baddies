class_name ProjectileShot
extends Ability
## Stands still briefly, then fires a projectile in the facing direction.

enum State { IDLE, WINDUP, RECOVERING }

@export var projectile_scene: PackedScene
@export var damage: float = 10.0
## Projectile speed in metres per second.
@export var projectile_speed: float = 12.0
## Seconds standing still before firing. The user can still turn.
@export var windup_time: float = 0.5
## Seconds standing still after firing.
@export var recovery_time: float = 0.3
@export var fire_sound: AudioStream

var state := State.IDLE

var _timer := 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	_timer -= delta
	if _timer >= delta / 2.0:
		return
	match state:
		State.WINDUP:
			_fire()
			state = State.RECOVERING
			_timer = recovery_time
		State.RECOVERING:
			state = State.IDLE


func press() -> void:
	state = State.WINDUP
	_timer = windup_time


func is_active() -> bool:
	return state != State.IDLE


func get_move_multiplier() -> float:
	return 0.0


func _fire() -> void:
	cooldown_left = cooldown
	var projectile: Projectile = projectile_scene.instantiate()
	projectile.shooter = user
	projectile.damage = damage
	projectile.velocity = -global_basis.z * projectile_speed
	user.get_parent().add_child(projectile)
	projectile.global_position = global_position
	projectile.reset_physics_interpolation()
	AttackEffect.burst(user, global_position + projectile.velocity * 0.05, projectile.color, 8)
	GameSound.play_at(user, global_position, fire_sound)
