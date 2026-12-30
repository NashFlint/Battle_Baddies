class_name BasicAttack
extends Node3D
## Common base for basic attacks, so melee and ranged versions can be swapped.
## Attacks aim along the direction this node faces.


## Asks for an attack. If one can't start yet, the request is remembered for
## the given number of seconds.
func request(_remember_for: float = 0.0) -> void:
	pass


## Stops the current attack so an ability can start.
func cancel() -> void:
	pass


## How much of the owner's normal move speed is available right now, from 0 to 1.
func get_move_multiplier() -> float:
	return 1.0
