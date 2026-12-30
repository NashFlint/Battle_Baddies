extends CanvasLayer
## Freezes the game with a message when the player's health runs out, and
## restarts the fight on request. Keeps running while the game is paused.

@export var player: Player


func _ready() -> void:
	hide()
	Health.of(player).died.connect(_on_player_died)


func _on_player_died() -> void:
	show()
	get_tree().paused = true


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		get_tree().reload_current_scene()
