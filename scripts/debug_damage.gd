extends Node
## Temporary test aid: press K to hurt the player. Remove once an enemy can.

@export var player: Player
@export var damage: float = 15.0


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.physical_keycode == KEY_K:
		Health.of(player).take_damage(damage)
