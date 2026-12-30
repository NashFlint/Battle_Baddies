class_name NetworkSession
extends Node
## The connection between the two players of an online duel. One player hosts and
## the other joins. Stays loaded while the game moves between screens.

## The other player is connected and runs the same version.
signal opponent_joined
## Joining didn't work.
signal join_failed(reason: String)
## The connection ended after it had been working.
signal connection_lost(reason: String)
## Either player picked a character or changed whether they are ready.
signal choices_changed
## Both players are ready. The duel can be loaded.
signal duel_starting
signal inputs_received(packet: PackedFloat32Array)
signal snapshot_received(packet: PackedFloat32Array)

## The port the host has to open (UDP).
const DEFAULT_PORT := 7777
## Both players need the same number. Raise it when online play changes.
const VERSION := 1
const JOIN_TIMEOUT := 10.0

static var instance: NetworkSession

## Can be changed with: -- --port=1234
var port := DEFAULT_PORT
var is_active := false
var is_host := false
var has_opponent := false
var own_character := 0
var opponent_character := 0
var own_ready := false
var opponent_ready := false
## True once the opponent has loaded the duel.
var opponent_loaded := false
var opponent_wants_rematch := false

var _opponent_id := 0
var _join_time_left := 0.0
## For testing on one computer. Delays everything sent, in seconds, and loses a
## share of the fast messages. Example: -- --net-lag=80 --net-jitter=20 --net-loss=5
var _test_lag := 0.0
var _test_jitter := 0.0
var _test_loss := 0.0
var _outbox: Array[Dictionary] = []
var _last_reliable_time := 0.0


func _init() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	# Messages are handled at the start of every physics step instead.
	get_tree().multiplayer_poll = false
	process_physics_priority = -100
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_fail_join.bind("Could not reach the host"))
	multiplayer.server_disconnected.connect(_on_connection_lost)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	for argument in OS.get_cmdline_user_args():
		var value := argument.get_slice("=", 1).to_float()
		if argument.begins_with("--port="):
			port = int(value)
		elif argument.begins_with("--net-lag="):
			_test_lag = value / 1000.0
		elif argument.begins_with("--net-jitter="):
			_test_jitter = value / 1000.0
		elif argument.begins_with("--net-loss="):
			_test_loss = value / 100.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		leave()


func _physics_process(delta: float) -> void:
	if not is_active:
		return
	multiplayer.poll()
	_send_due_messages()
	if _join_time_left > 0.0:
		_join_time_left -= delta
		if _join_time_left <= 0.0:
			_fail_join("The host did not answer")


## Starts waiting for an opponent. Returns an empty text, or what went wrong.
func host() -> String:
	leave()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, 1) != OK:
		return "Port %d is already in use on this computer" % port
	multiplayer.multiplayer_peer = peer
	is_active = true
	is_host = true
	return ""


## Starts connecting to a host. Returns an empty text, or what went wrong.
func join(address: String) -> String:
	leave()
	if address.is_empty():
		return "Enter the host's IP address"
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		return "That address does not work"
	multiplayer.multiplayer_peer = peer
	is_active = true
	_join_time_left = JOIN_TIMEOUT
	return ""


## Ends the connection and forgets everything about it.
func leave() -> void:
	if is_active:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	is_active = false
	is_host = false
	has_opponent = false
	own_character = 0
	opponent_character = 0
	own_ready = false
	opponent_ready = false
	_opponent_id = 0
	_join_time_left = 0.0
	_outbox.clear()
	_last_reliable_time = 0.0
	reset_duel()


func reset_duel() -> void:
	opponent_loaded = false
	opponent_wants_rematch = false


## The time a message takes to get there and back, in milliseconds.
func get_ping() -> int:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer == null or not has_opponent:
		return 0
	var connection := peer.get_peer(_opponent_id)
	if connection == null:
		return 0
	var ping := connection.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
	return int(ping + _test_lag * 2000.0)


func choose(character: int, is_ready: bool) -> void:
	own_character = character
	own_ready = is_ready
	_send(_receive_choice.bind(character, is_ready), true)
	choices_changed.emit()
	_start_if_ready()


func send_loaded() -> void:
	_send(_receive_loaded, true)


func send_rematch() -> void:
	_send(_receive_rematch, true)


func send_inputs(packet: PackedFloat32Array) -> void:
	_send(_receive_inputs.bind(packet), false)


func send_snapshot(packet: PackedFloat32Array) -> void:
	_send(_receive_snapshot.bind(packet), false)


func _on_connected() -> void:
	_opponent_id = 1
	_limit_timeout()
	_send(_receive_hello.bind(VERSION), true)


@rpc("any_peer", "call_remote", "reliable")
func _receive_hello(version: int) -> void:
	if not is_host or has_opponent:
		return
	_opponent_id = multiplayer.get_remote_sender_id()
	_limit_timeout()
	_send(_receive_welcome.bind(VERSION), true)
	if version == VERSION:
		_accept_opponent()


@rpc("authority", "call_remote", "reliable")
func _receive_welcome(version: int) -> void:
	if version == VERSION:
		_accept_opponent()
	else:
		_fail_join("The host has a different version of the game")


func _accept_opponent() -> void:
	_join_time_left = 0.0
	has_opponent = true
	opponent_joined.emit()


@rpc("any_peer", "call_remote", "reliable")
func _receive_choice(character: int, is_ready: bool) -> void:
	opponent_character = clampi(character, 0, CharacterData.get_all().size() - 1)
	opponent_ready = is_ready
	choices_changed.emit()
	_start_if_ready()


func _start_if_ready() -> void:
	# Only the host decides, so both always start together.
	if is_host and own_ready and opponent_ready:
		_send(_receive_start, true)
		_receive_start()


@rpc("authority", "call_remote", "reliable")
func _receive_start() -> void:
	own_ready = false
	opponent_ready = false
	reset_duel()
	duel_starting.emit()


@rpc("any_peer", "call_remote", "reliable")
func _receive_loaded() -> void:
	opponent_loaded = true


@rpc("any_peer", "call_remote", "reliable")
func _receive_rematch() -> void:
	opponent_wants_rematch = true


@rpc("any_peer", "call_remote", "unreliable")
func _receive_inputs(packet: PackedFloat32Array) -> void:
	if is_host:
		inputs_received.emit(packet)


@rpc("authority", "call_remote", "unreliable")
func _receive_snapshot(packet: PackedFloat32Array) -> void:
	snapshot_received.emit(packet)


## Notices within about 15 seconds when the other player is gone without a goodbye.
func _limit_timeout() -> void:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	peer.get_peer(_opponent_id).set_timeout(32, 4000, 8000)


func _fail_join(reason: String) -> void:
	leave()
	join_failed.emit(reason)


func _on_peer_disconnected(id: int) -> void:
	if not is_host or id != _opponent_id:
		return
	if has_opponent:
		_on_connection_lost()
	else:
		_opponent_id = 0  # Never got in, so keep waiting for someone else.


func _on_connection_lost() -> void:
	var was_playing := has_opponent
	leave()
	if was_playing:
		connection_lost.emit("Your opponent left")
	else:
		join_failed.emit("The host closed the connection")


## Sends a message to the opponent, through the pretend lag if that is turned on.
func _send(message: Callable, reliable: bool) -> void:
	if _opponent_id == 0:
		return
	if _test_lag <= 0.0 and _test_loss <= 0.0:
		_deliver(message)
		return
	if not reliable and randf() < _test_loss:
		return
	var time := Time.get_ticks_msec() / 1000.0 + _test_lag + randf() * _test_jitter
	if reliable:
		# These always arrive in order.
		time = maxf(time, _last_reliable_time)
		_last_reliable_time = time
	_outbox.append({ message = message, time = time })


func _send_due_messages() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var due := _outbox.filter(func(entry: Dictionary) -> bool: return entry.time <= now)
	_outbox = _outbox.filter(func(entry: Dictionary) -> bool: return entry.time > now)
	for entry in due:
		_deliver(entry.message)


func _deliver(message: Callable) -> void:
	if multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		var arguments := message.get_bound_arguments()
		callv(&"rpc_id", [_opponent_id, message.get_method()] + arguments)
