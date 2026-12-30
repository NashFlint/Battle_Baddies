class_name DamageFlash
extends Node
## Makes a character briefly flash red when it takes damage. Needs a Health
## component next to it.

## The visible part of the character. Every model inside it flashes.
@export var visual: Node3D
## Values above 1 make the flash glow.
@export var color: Color = Color(2.0, 0.05, 0.05)
## Seconds until the flash has faded out.
@export var duration: float = 0.2

var _overlay := StandardMaterial3D.new()
var _models: Array[MeshInstance3D] = []
var _tween: Tween


func _ready() -> void:
	# Keeps fading when the game pauses, so the final hit doesn't stay red.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Hair is made of thin sheets that can be seen from both sides.
	_overlay.cull_mode = BaseMaterial3D.CULL_DISABLED
	if visual is MeshInstance3D:
		_models.append(visual)
	for model in visual.find_children("*", "MeshInstance3D", true, false):
		_models.append(model)
	Health.of(get_parent()).damaged.connect(_flash)


func _flash(_amount: float) -> void:
	if _tween:
		_tween.kill()
	_overlay.albedo_color = Color(color, 1.0)
	_set_overlay(_overlay)
	_tween = create_tween()
	_tween.tween_property(_overlay, ^"albedo_color:a", 0.0, duration)
	_tween.tween_callback(_set_overlay.bind(null))


func _set_overlay(material: Material) -> void:
	for model in _models:
		model.material_overlay = material
