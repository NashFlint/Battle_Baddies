class_name AbilitySlot
extends Control
## One HUD box showing an attack's button, whether it is in use, and its cooldown.

const READY_COLOR := Color(0.55, 0.55, 0.55)
const COOLDOWN_COLOR := Color(0.32, 0.32, 0.32)

## The attack or ability shown. Needs is_active(), get_cooldown_left() and
## get_cooldown_total().
var _source: Node = null
var _button_name := ""

@onready var _fill: ColorRect = $Fill
@onready var _active_border: Panel = $ActiveBorder
@onready var _label: Label = $Label


func setup(action: StringName, source: Node) -> void:
	_source = source
	_button_name = _get_button_name(action)


func _process(_delta: float) -> void:
	if _source == null:
		return
	_active_border.visible = _source.is_active()
	var left: float = _source.get_cooldown_left()
	if left > 0.0:
		# Fills from the bottom up as the cooldown runs out.
		_fill.anchor_top = clampf(left / _source.get_cooldown_total(), 0.0, 1.0)
		_fill.color = COOLDOWN_COLOR
		_label.text = "%.1f" % left if left < 1.0 else str(ceili(left))
	else:
		_fill.anchor_top = 0.0
		_fill.color = READY_COLOR
		_label.text = _button_name


## Reads the button from the input settings, so it stays right if keys change.
func _get_button_name(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventMouseButton:
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					return "LMB"
				MOUSE_BUTTON_RIGHT:
					return "RMB"
		elif event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode).to_upper()
	return "?"
