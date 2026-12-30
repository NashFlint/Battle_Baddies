extends CanvasLayer
## Shows the player's icon, attacks and health at the bottom middle of the screen.

@export var player: Player
## The picture shown next to the abilities.
@export var portrait: Texture2D

## Cuts off the health bar's filled image from the right as health drops.
@onready var _health_fill: Control = %HealthFill
@onready var _health_label: Label = %HealthLabel


func _ready() -> void:
	if portrait:
		$Layout/PlayerIcon/Portrait.texture = portrait
	%BasicSlot.setup(&"basic_attack", player.basic_attack)
	%StrongSlot.setup(&"strong_attack", player.abilities[&"strong_attack"])
	%MovementSlot.setup(&"movement_ability", player.abilities[&"movement_ability"])

	var health := Health.of(player)
	health.changed.connect(_update_health)
	_update_health(health.current, health.max_health)


func _update_health(current: float, maximum: float) -> void:
	_health_fill.anchor_right = clampf(current / maximum, 0.0, 1.0)
	_health_label.text = "%d / %d" % [ceili(current), maximum]
