class_name Health
extends Node
## A single pool of health. Add as a child named "Health" to anything that can be hurt.

signal changed(current: float, maximum: float)
signal damaged(amount: float)
signal died

@export var max_health: float = 100.0

var current: float
## When true, attacks do nothing. Used when someone else decides the damage.
var locked := false


func _ready() -> void:
	current = max_health


## Returns the Health component of a node, or null if it has none.
static func of(node: Node) -> Health:
	return node.get_node_or_null("Health") as Health


func is_dead() -> bool:
	return current <= 0.0


func take_damage(amount: float) -> void:
	if locked or is_dead() or amount <= 0.0:
		return
	_lose(amount)


func _lose(amount: float) -> void:
	current = maxf(current - amount, 0.0)
	changed.emit(current, max_health)
	damaged.emit(amount)
	if is_dead():
		died.emit()


## Shows the health decided by the host of an online duel.
func show_value(value: float) -> void:
	if value < current:
		_lose(current - value)
	elif value > current:
		current = value
		changed.emit(current, max_health)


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
