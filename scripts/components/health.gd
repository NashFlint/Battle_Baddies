class_name Health
extends Node
## A single pool of health. Add as a child named "Health" to anything that can be hurt.

signal changed(current: float, maximum: float)
signal damaged(amount: float)
signal died

@export var max_health: float = 100.0

var current: float


func _ready() -> void:
	current = max_health


## Returns the Health component of a node, or null if it has none.
static func of(node: Node) -> Health:
	return node.get_node_or_null("Health") as Health


func is_dead() -> bool:
	return current <= 0.0


func take_damage(amount: float) -> void:
	if is_dead() or amount <= 0.0:
		return
	current = maxf(current - amount, 0.0)
	changed.emit(current, max_health)
	damaged.emit(amount)
	if is_dead():
		died.emit()


## Restores health up to the maximum. Does not revive the dead.
func heal(amount: float) -> void:
	if is_dead() or amount <= 0.0:
		return
	current = minf(current + amount, max_health)
	changed.emit(current, max_health)


## Returns to full health, even from zero.
func reset() -> void:
	current = max_health
	changed.emit(current, max_health)
