class_name Reticle
extends Node
## Replaces the mouse cursor with a reticle while playing. The normal cursor comes
## back while the game is paused and when leaving. It is a real system cursor, so
## it never lags behind the mouse.

## Window height the HUD is designed for, in pixels.
const DESIGN_HEIGHT := 648.0
## The largest cursor that Godot supports, in pixels.
const MAX_SIZE := 256

@export var texture: Texture2D
## Width at the design height. Grows and shrinks with the window like the HUD.
@export var size: float = 40.0

## Width of the reticle in use right now, or 0 for the normal cursor.
var _shown_size := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	var goal := 0
	if not get_tree().paused:
		var window_height := float(get_window().size.y)
		goal = clampi(roundi(size * window_height / DESIGN_HEIGHT), 16, MAX_SIZE)
	if goal != _shown_size:
		_show_size(goal)


func _exit_tree() -> void:
	_show_size(0)


func _show_size(new_size: int) -> void:
	_shown_size = new_size
	if new_size == 0:
		Input.set_custom_mouse_cursor(null)
		return
	var image := texture.get_image()
	image.clear_mipmaps()
	image.resize(new_size, new_size, Image.INTERPOLATE_LANCZOS)
	var middle := Vector2.ONE * new_size / 2.0
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(image), Input.CURSOR_ARROW, middle)
