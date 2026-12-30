class_name GameSound
## Plays one-off sounds that clean themselves up when they finish.

## Distance in metres at which sounds play at their normal volume. The camera is
## about 18 metres away, so everything in the arena stays easy to hear.
const NORMAL_DISTANCE := 18.0
## How strongly sounds move between the left and right speaker, from 0 to 1.
const PANNING := 0.6


## Plays a sound at a place in the arena. Does nothing if there is no sound.
static func play_at(source: Node, position: Vector3, stream: AudioStream) -> void:
	if stream == null or Replay.active:
		return
	var player := AudioStreamPlayer3D.new()
	player.unit_size = NORMAL_DISTANCE
	player.panning_strength = PANNING
	# Turns off the muffling that Godot adds with distance.
	player.attenuation_filter_cutoff_hz = 20500.0
	_start(player, stream, &"Effects", source)
	player.global_position = position
	player.play()


## Plays a sound that isn't in the arena, such as an interface sound.
static func play_flat(source: Node, stream: AudioStream, bus: StringName) -> void:
	if stream == null or Replay.active:
		return
	var player := AudioStreamPlayer.new()
	_start(player, stream, bus, source)
	player.play()


static func _start(player: Node, stream: AudioStream, bus: StringName, source: Node) -> void:
	player.stream = stream
	player.bus = bus
	# Keeps playing when the game pauses, so the final hit isn't cut off.
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.finished.connect(player.queue_free)
	source.get_parent().add_child(player)
