extends Node
## The first screen of the game, for choosing what to play.

@export_file("*.tscn") var training_scene: String = "res://scenes/training/training.tscn"

@onready var _duel_button: Button = %DuelButton
@onready var _training_button: Button = %TrainingButton
@onready var _notice: Label = %Notice


func _ready() -> void:
	_duel_button.pressed.connect(_on_duel_pressed)
	_training_button.pressed.connect(_on_training_pressed)
	# Lets the menu be used with the keyboard as well.
	_duel_button.grab_focus()


## Online duels don't exist yet, so this only says so for now.
func _on_duel_pressed() -> void:
	_notice.show()


func _on_training_pressed() -> void:
	get_tree().change_scene_to_file(training_scene)
