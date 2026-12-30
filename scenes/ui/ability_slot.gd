class_name AbilitySlot
extends Control
## One HUD box showing an attack's button, whether it is in use, and its cooldown.

## How faint the icon gets while the ability is on cooldown.
const COOLDOWN_ICON_ALPHA := 0.45

@export var icon: Texture2D
## Plays when the cooldown ends. Leave empty for no sound.
@export var ready_sound: AudioStream

## The attack or ability shown. Needs is_active(), get_cooldown_left() and
## get_cooldown_total().
var _source: Node = null

@onready var _ready_image: TextureRect = $Ready
@onready var _empty_image: TextureRect = $Empty
## Shows only the lower part of the cooldown image, up to its own top edge.
@onready var _fill: Control = $Fill
@onready var _icon: TextureRect = $Icon
@onready var _active_border: TextureRect = $ActiveBorder
@onready var _cooldown_label: Label = $CooldownLabel
@onready var _button_label: Label = $ButtonLabel


func _ready() -> void:
	_icon.texture = icon


func set_icon(texture: Texture2D) -> void:
	_icon.texture = texture


func setup(action: StringName, source: Node) -> void:
	_source = source
	_empty_image.hide()
	_button_label.text = _get_button_name(action)


func _process(_delta: float) -> void:
	if _source == null:
		return
	_active_border.visible = _source.is_active()
	var left: float = _source.get_cooldown_left()
	var cooling := left > 0.0
	if _empty_image.visible and not cooling:
		GameSound.play_flat(self, ready_sound, &"Interface")
	_ready_image.visible = not cooling
	_empty_image.visible = cooling
	_fill.visible = cooling
	_cooldown_label.visible = cooling
	_icon.modulate.a = COOLDOWN_ICON_ALPHA if cooling else 1.0
	if cooling:
		# Fills from the bottom up as the cooldown runs out.
		_fill.anchor_top = clampf(left / _source.get_cooldown_total(), 0.0, 1.0)
		_cooldown_label.text = "%.1f" % left if left < 1.0 else str(ceili(left))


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
