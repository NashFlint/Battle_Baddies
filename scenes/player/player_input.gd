class_name PlayerInput
## What a player wants to do during one physics step. The same inputs always give
## the same result, which online duels rely on.

const BASIC_ATTACK := 1
const STRONG_ATTACK := 2
const MOVEMENT_ABILITY := 4

## Direction to move along the ground (x and z), with a length of at most 1.
var move := Vector2.ZERO
## The point on the ground being aimed at.
var aim := Vector3.ZERO
## The buttons being held, added together.
var buttons := 0
## True outside of a round: the player stands still and starts nothing new.
var is_frozen := false


func frozen() -> PlayerInput:
	var input := PlayerInput.new()
	input.aim = aim
	input.buttons = buttons
	input.is_frozen = true
	return input
