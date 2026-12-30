class_name Duel
extends Node3D
## An online duel between two players. Creates both characters, and lets the host's
## or the guest's half of the network code move them.

enum Phase { WAITING, COUNTDOWN, FIGHT, ROUND_END, MATCH_END }

## Rounds needed to win the duel.
@export var wins_needed: int = 3
## Seconds before each round. Placeholder value.
@export var countdown_time: float = 3.0
## Seconds between a round and the next countdown. Placeholder value.
@export var round_end_time: float = 2.5
## Color of the opponent's attack areas and effects.
@export var opponent_color: Color = Color(0.94, 0.38, 0.33)
@export var opponent_hurt_sound: AudioStream
@export var opponent_health_bar: PackedScene
@export var hud_scene: PackedScene
@export var victory_music: AudioStream
@export var defeat_music: AudioStream

## The host's and the guest's character. Both computers have both.
var host: Player
var guest: Player
var wants_rematch := false

var _host_side: DuelHost
var _guest_side: DuelGuest
var _host_start: PackedFloat32Array
var _guest_start: PackedFloat32Array
var _shown_phase := Phase.WAITING

@onready var _session := NetworkSession.instance


func _ready() -> void:
	var own := _add_character(_session.own_character, _session.is_host)
	var opponent := _add_character(_session.opponent_character, not _session.is_host)
	own.opponent = opponent
	opponent.opponent = own
	host = own if _session.is_host else opponent
	guest = opponent if _session.is_host else own
	_host_start = host.get_state()
	_guest_start = guest.get_state()
	_mark_as_opponent(opponent)

	$CameraRig.target = own
	$CameraRig.global_position = own.global_position
	var hud := hud_scene.instantiate()
	hud.player = own
	hud.portrait = CharacterData.get_all()[_session.own_character].icon
	add_child(hud)

	_session.connection_lost.connect(_on_connection_lost)
	if _session.is_host:
		_host_side = DuelHost.new(self)
		_session.inputs_received.connect(_host_side.receive_inputs)
	else:
		_guest_side = DuelGuest.new(self)
		_session.snapshot_received.connect(_guest_side.receive_snapshot)
	_session.send_loaded()


func _physics_process(delta: float) -> void:
	if not _session.is_active:
		return
	if _host_side:
		_host_side.step(delta)
	else:
		_guest_side.step(delta)
	_react_to_phase()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart") and get_phase() == Phase.MATCH_END and not wants_rematch:
		get_viewport().set_input_as_handled()
		wants_rematch = true
		_session.send_rematch()


## Puts both characters back where they start, doing nothing.
func place_players() -> void:
	host.set_state(_host_start)
	guest.set_state(_guest_start)
	for player: Player in [host, guest]:
		player.refresh_displays()
		player.reset_physics_interpolation()


## The latest known moment of the duel, or null while still connecting.
func get_snapshot() -> DuelSnapshot:
	return _host_side.snapshot if _host_side else _guest_side.shown


func get_phase() -> Phase:
	var snapshot := get_snapshot()
	return snapshot.phase as Phase if snapshot else Phase.WAITING


## Seconds until this player can start fighting.
func get_countdown() -> float:
	return _host_side.snapshot.phase_left if _host_side else _guest_side.get_countdown()


func get_own_wins() -> int:
	var snapshot := get_snapshot()
	if snapshot == null:
		return 0
	return snapshot.host_wins if _host_side else snapshot.guest_wins


func get_opponent_wins() -> int:
	var snapshot := get_snapshot()
	if snapshot == null:
		return 0
	return snapshot.guest_wins if _host_side else snapshot.host_wins


## Who won the last round: 1 is this player, -1 is the opponent and 0 is a draw.
func get_last_result() -> int:
	var winner := get_snapshot().last_winner
	if winner == 0:
		return 0
	return 1 if (winner == 1) == (_host_side != null) else -1


func _add_character(choice: int, is_host_character: bool) -> Player:
	var player: Player = CharacterData.get_all()[choice].scene.instantiate()
	player.is_driven = true
	player.transform = ($HostStart if is_host_character else $GuestStart).transform
	add_child(player)
	# The players keep each other apart themselves. See Player.opponent.
	player.collision_mask = AttackQuery.WORLD_LAYER
	(player.abilities[&"movement_ability"] as Leap).ground_mask = AttackQuery.WORLD_LAYER
	return player


## Gives the opponent red attacks and a health bar above the head.
func _mark_as_opponent(player: Player) -> void:
	for display: AttackAreaDisplay in player.find_children("*", "AttackAreaDisplay", true, false):
		display.color = opponent_color
	(player.abilities[&"strong_attack"] as OverheadStrike).area_color = opponent_color
	(player.abilities[&"movement_ability"] as Leap).shows_aiming = false
	player.get_node("HurtSound").sound = opponent_hurt_sound
	player.add_child(opponent_health_bar.instantiate())


func _react_to_phase() -> void:
	var phase := get_phase()
	if phase == _shown_phase:
		return
	if phase == Phase.MATCH_END:
		$Soundtrack.stop_music()
		var won := get_own_wins() > get_opponent_wins()
		GameSound.play_flat(self, victory_music if won else defeat_music, &"Music")
	elif _shown_phase == Phase.MATCH_END:
		wants_rematch = false
		_session.opponent_wants_rematch = false
		$Soundtrack.start_music()
	_shown_phase = phase


func _on_connection_lost(reason: String) -> void:
	MainMenu.notice = reason
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
