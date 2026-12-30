extends Node
## Plays the battle music and the background sound of the hall. The music fades
## out when either character is defeated.

## The fight ends when any of these is defeated.
@export var characters: Array[Node3D] = []
## Seconds for the music to fade out.
@export var fade_time: float = 0.8

var _fade: Tween

@onready var _music: AudioStreamPlayer = $Music


func _ready() -> void:
	for character in characters:
		if is_instance_valid(character):
			Health.of(character).died.connect(stop_music)


## Fades the music out.
func stop_music() -> void:
	_fade = create_tween()
	_fade.tween_property(_music, ^"volume_linear", 0.0, fade_time)
	_fade.tween_callback(_music.stop)


## Starts the music again from the beginning.
func start_music() -> void:
	if _fade:
		_fade.kill()
	_music.volume_linear = 1.0
	_music.play()
