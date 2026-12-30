class_name CharacterData
extends Resource
## Describes a character that can be picked. To add one, create a resource of this
## type and add its path to the list below.

const PATHS: Array[String] = [
	"res://assets/characters/player/character.tres",
	"res://assets/characters/gunner/character.tres",
]

## The character picked for training, as a position in the list.
static var training_choice := 0

@export var display_name: String = ""
## Shown large in the character select menu.
@export var full_portrait: Texture2D
## Shown on the select button and in the HUD.
@export var icon: Texture2D
@export var scene: PackedScene
## What it sounds like when this character's attacks hit someone.
@export var hit_sound: AudioStream
@export_group("HUD icons")
@export var basic_icon: Texture2D
@export var strong_icon: Texture2D
@export var movement_icon: Texture2D


static func get_all() -> Array[CharacterData]:
	var characters: Array[CharacterData] = []
	for path in PATHS:
		characters.append(load(path))
	return characters
