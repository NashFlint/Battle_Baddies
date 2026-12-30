extends CharacterBody3D
## Temporary practice target. Shows its health and refills after reaching zero.

## Seconds at zero health before refilling.
@export var refill_delay: float = 2.0

@onready var _health: Health = $Health
@onready var _label: Label3D = $HealthLabel


func _ready() -> void:
	_health.changed.connect(_update_label)
	_health.died.connect(_on_died)
	_update_label(_health.current, _health.max_health)


func _update_label(current: float, maximum: float) -> void:
	_label.text = "%d / %d" % [current, maximum]


func _on_died() -> void:
	await get_tree().create_timer(refill_delay).timeout
	_health.reset()
