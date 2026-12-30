class_name MainMenu
extends Node
## The first screen of the game, for choosing what to play.

## A message to show the next time the menu opens, such as why a duel ended.
static var notice := ""

@export_file("*.tscn") var duel_scene: String = "res://scenes/ui/duel_lobby.tscn"
@export_file("*.tscn") var training_scene: String = "res://scenes/ui/character_select.tscn"

@onready var _duel_button: Button = %DuelButton


func _ready() -> void:
	_duel_button.pressed.connect(_open.bind(duel_scene))
	%TrainingButton.pressed.connect(_open.bind(training_scene))
	%Notice.text = notice
	notice = ""
	# Lets the menu be used with the keyboard as well.
	_duel_button.grab_focus()


func _open(scene: String) -> void:
	get_tree().change_scene_to_file(scene)
