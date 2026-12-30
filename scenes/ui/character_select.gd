extends Node
## Lets each player pick a character, for an online duel or for training.

var _characters := CharacterData.get_all()
var _choice := 0

@onready var _session := NetworkSession.instance
@onready var _is_duel := _session != null and _session.has_opponent
@onready var _start_button: Button = %StartButton
@onready var _status: Label = %Status


func _ready() -> void:
	for i in _characters.size():
		_add_character_button(i)
	_start_button.pressed.connect(_on_start_pressed)
	%BackButton.pressed.connect(_on_back_pressed)
	%OpponentSide.visible = _is_duel
	if _is_duel:
		_session.choices_changed.connect(_update_view)
		_session.duel_starting.connect(_on_duel_starting)
		_session.connection_lost.connect(_on_connection_lost)
		_choice = _session.own_character
	else:
		_choice = CharacterData.training_choice
	_update_view()
	_start_button.grab_focus()


func _add_character_button(index: int) -> void:
	var button := Button.new()
	button.theme_type_variation = &"IconButton"
	button.custom_minimum_size = Vector2(96, 96)
	button.icon = _characters[index].icon
	button.expand_icon = true
	button.tooltip_text = _characters[index].display_name
	button.toggle_mode = true
	button.pressed.connect(_on_character_pressed.bind(index))
	%Characters.add_child(button)


func _on_character_pressed(index: int) -> void:
	_choice = index
	if _is_duel:
		_session.choose(_choice, false)
	_update_view()


func _on_start_pressed() -> void:
	if _is_duel:
		_session.choose(_choice, not _session.own_ready)
	else:
		CharacterData.training_choice = _choice
		get_tree().change_scene_to_file("res://scenes/training/training.tscn")


func _on_back_pressed() -> void:
	if _session:
		_session.leave()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_duel_starting() -> void:
	get_tree().change_scene_to_file("res://scenes/duel/duel.tscn")


func _on_connection_lost(reason: String) -> void:
	MainMenu.notice = reason
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _update_view() -> void:
	for i in %Characters.get_child_count():
		%Characters.get_child(i).set_pressed_no_signal(i == _choice)
	%OwnPortrait.texture = _characters[_choice].full_portrait
	%OwnName.text = _characters[_choice].display_name
	if not _is_duel:
		_start_button.text = "Start"
		return
	_start_button.text = "Not ready" if _session.own_ready else "Ready"
	%OwnReady.text = "Ready" if _session.own_ready else ""
	%OpponentPortrait.texture = _characters[_session.opponent_character].full_portrait
	%OpponentName.text = _characters[_session.opponent_character].display_name
	%OpponentReady.text = "Ready" if _session.opponent_ready else ""
	_status.text = "Waiting for the opponent" if _session.own_ready else ""
