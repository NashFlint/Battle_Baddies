extends Node
## Goes back to the main menu when its button is pressed, even while paused.

@export_file("*.tscn") var menu_scene: String = "res://scenes/ui/main_menu.tscn"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		if NetworkSession.instance:
			NetworkSession.instance.leave()
		get_tree().change_scene_to_file(menu_scene)
