extends CanvasLayer
## Shows the player's icon, attacks and health at the bottom middle of the screen.

@export var player: Player

@onready var _health_bar: ProgressBar = %HealthBar
@onready var _health_label: Label = %HealthLabel


func _ready() -> void:
	%BasicSlot.setup(&"basic_attack", player.basic_attack)
	%StrongSlot.setup(&"strong_attack", player.abilities[&"strong_attack"])
	%MovementSlot.setup(&"movement_ability", player.abilities[&"movement_ability"])

	var health := Health.of(player)
	health.changed.connect(_update_health)
	_update_health(health.current, health.max_health)


func _update_health(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current
	_health_label.text = "%d / %d" % [ceili(current), maximum]
