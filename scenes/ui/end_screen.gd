extends CanvasLayer
## Freezes the game with a message when a character's health runs out, and
## restarts the fight on request. Keeps running while the game is paused.

@export var character: Node3D
@export_multiline var message: String = ""
@export var music: AudioStream


func _ready() -> void:
	hide()
	$Message.text = message
	Health.of(character).died.connect(_on_character_died)


func _on_character_died() -> void:
	# If both characters fall at once, only the first result is shown.
	if get_tree().paused:
		return
	show()
	GameSound.play_flat(self, music, &"Music")
	get_tree().paused = true


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		get_tree().reload_current_scene()
