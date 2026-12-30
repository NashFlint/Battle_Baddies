class_name BasicAttack
extends Node3D
## Common base for basic attacks, so melee and ranged versions can be swapped.
## Attacks aim along the direction this node faces.


## How many numbers get_state() returns.
var state_size := 0


func _physics_process(delta: float) -> void:
	tick(delta)


## Moves the attack forward in time. Players call this themselves, so that every
## part of them moves forward in a fixed order.
func tick(_delta: float) -> void:
	pass


## Everything needed to continue from this exact moment, as plain numbers.
func get_state() -> PackedFloat32Array:
	return PackedFloat32Array()


func set_state(_values: PackedFloat32Array) -> void:
	pass


## Like set_state(), but also shows and plays whatever happened since the last one.
func show_state(values: PackedFloat32Array) -> void:
	set_state(values)


## Makes the area on the ground match the current state.
func refresh_display() -> void:
	pass


## Color of everything the attack shows.
func set_color(_color: Color) -> void:
	pass


## Asks for an attack. If one can't start yet, the request is remembered for
## the given number of seconds.
func request(_remember_for: float = 0.0) -> void:
	pass


## Stops the current attack so an ability can start.
func cancel() -> void:
	pass


## True while an attack is being carried out.
func is_active() -> bool:
	return false


## Seconds of forced waiting left before attacking is possible again.
func get_cooldown_left() -> float:
	return 0.0


func get_cooldown_total() -> float:
	return 0.0


## How much of the owner's normal move speed is available right now, from 0 to 1.
func get_move_multiplier() -> float:
	return 1.0
