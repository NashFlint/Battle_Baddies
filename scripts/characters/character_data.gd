class_name CharacterData
extends Resource
## Describes a character that can be picked. To add one, create a resource of this
## type and add its path to the list below.

const PATHS: Array[String] = [
	"res://assets/characters/player/character.tres",
]

## The character picked for training, as a position in the list.
static var training_choice := 0

@export var display_name: String = ""
## Shown large in the character select menu.
@export var full_portrait: Texture2D
## Shown on the select button and in the HUD.
@export var icon: Texture2D
@export var scene: PackedScene


static func get_all() -> Array[CharacterData]:
	var characters: Array[CharacterData] = []
	for path in PATHS:
		characters.append(load(path))
	return characters
