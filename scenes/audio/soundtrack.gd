extends Node
## Plays the battle music and the background sound of the hall. The music fades
## out when either character is defeated.

## The fight ends when any of these is defeated.
@export var characters: Array[Node3D] = []
## Seconds for the music to fade out.
@export var fade_time: float = 0.8

@onready var _music: AudioStreamPlayer = $Music


func _ready() -> void:
	for character in characters:
		if is_instance_valid(character):
			Health.of(character).died.connect(_fade_out)


func _fade_out() -> void:
	var tween := create_tween()
	tween.tween_property(_music, ^"volume_linear", 0.0, fade_time)
	tween.tween_callback(_music.stop)
