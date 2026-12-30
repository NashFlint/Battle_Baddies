class_name HurtSound
extends Node
## Plays a sound when a character takes damage. Needs a Health component next to it.

@export var sound: AudioStream


func _ready() -> void:
	Health.of(get_parent()).damaged.connect(_play)


func _play(_amount: float) -> void:
	var character: Node3D = get_parent()
	GameSound.play_at(character, character.global_position + Vector3.UP, sound)
