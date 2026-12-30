extends CanvasLayer
## Shows the player's icon, attacks and health at the bottom middle of the screen.

@export var player: Player
## Decides the portrait and the ability icons.
@export var character: CharacterData

## Cuts off the health bar's filled image from the right as health drops.
@onready var _health_fill: Control = %HealthFill
@onready var _health_label: Label = %HealthLabel


func _ready() -> void:
	if character:
		$Layout/PlayerIcon/Portrait.texture = character.icon
		%BasicSlot.set_icon(character.basic_icon)
		%StrongSlot.set_icon(character.strong_icon)
		%MovementSlot.set_icon(character.movement_icon)
	# A character that was swapped in for training gets ready after the HUD.
	if not player.is_node_ready():
		await player.ready
	%BasicSlot.setup(&"basic_attack", player.basic_attack)
	%StrongSlot.setup(&"strong_attack", player.abilities[&"strong_attack"])
	%MovementSlot.setup(&"movement_ability", player.abilities[&"movement_ability"])

	var health := Health.of(player)
	health.changed.connect(_update_health)
	_update_health(health.current, health.max_health)


func _update_health(current: float, maximum: float) -> void:
	_health_fill.anchor_right = clampf(current / maximum, 0.0, 1.0)
	_health_label.text = "%d / %d" % [ceili(current), maximum]
