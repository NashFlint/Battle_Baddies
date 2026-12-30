class_name DuelGuest
## The duel on the joining player's computer. Their own character reacts right away,
## and is corrected if the host calculated something else. The host's character is
## shown a moment in the past, so it moves smoothly even when messages are late.

## Differences smaller than this aren't corrected.
const TOLERANCE := 0.01
## Larger corrections than this, in metres, are shown at once instead of eased.
const MAX_EASED_CORRECTION := 4.0
## How many of the newest inputs each packet repeats, in case some get lost.
const REPEATED_INPUTS := 12
## How often to check whether the shown moment is too far in the past, in steps.
const DELAY_CHECK := 20
const MAX_WAITING_INPUTS := 120
## Longest time to show the host's bullets ahead, in seconds.
const MAX_DISPLAY_LEAD := 0.35

var duel: Duel
## The moment being shown. Null until the first message arrives.
var shown: DuelSnapshot = null
## For testing: how often and how far the prediction was wrong.
var corrections := 0
var largest_correction := 0.0

var _newest: DuelSnapshot = null
var _corrected_tick := 0
var _snapshots: Dictionary[int, DuelSnapshot] = {}
var _view_tick := 0
var _shortest_lead := 1000
var _check_left := DELAY_CHECK
var _skips := 0
var _input_number := 0
## Inputs the host hasn't confirmed yet, oldest first.
var _waiting: Array[Dictionary] = []
var _round_number := 0
var _host_size: int
var _guest_size: int


func _init(the_duel: Duel) -> void:
	duel = the_duel
	_host_size = duel.host.get_state_size()
	_guest_size = duel.guest.get_state_size()
	duel.host.health.locked = true
	duel.guest.health.locked = true
	duel.guest.set_push_mode(Leap.Push.NEVER)


func receive_snapshot(packet: PackedFloat32Array) -> void:
	var snapshot := DuelSnapshot.unpack(packet, _host_size, _guest_size)
	if snapshot == null:
		return
	_snapshots[snapshot.tick] = snapshot
	if _newest == null or snapshot.tick > _newest.tick:
		_newest = snapshot


func step(delta: float) -> void:
	if _newest == null:
		return
	_update_view_tick()
	_show_opponent()
	if _newest.tick > _corrected_tick:
		_corrected_tick = _newest.tick
		_correct()
	_predict(delta)
	var lead := _newest.tick - _view_tick + _waiting.size()
	duel.host.ease_display_lead(minf(lead * delta, MAX_DISPLAY_LEAD))
	duel.guest.ease_correction(delta)
	_send_inputs()


## Moves the shown moment forward by one step. It stays just far enough in the past
## that the next message has nearly always arrived.
func _update_view_tick() -> void:
	if shown == null or _newest.tick - _view_tick > 60:
		_view_tick = _newest.tick - 2
	_view_tick += 1
	_shortest_lead = mini(_shortest_lead, _newest.tick - _view_tick)
	_check_left -= 1
	if _check_left <= 0:
		_skips = clampi(_shortest_lead - 1, 0, 10)
		_shortest_lead = 1000
		_check_left = DELAY_CHECK
	if _skips > 0 and _view_tick < _newest.tick - 1:
		_skips -= 1
		_view_tick += 1
	# Waits when nothing newer has arrived.
	_view_tick = mini(_view_tick, _newest.tick)


func _show_opponent() -> void:
	var before: DuelSnapshot = null
	var after: DuelSnapshot = null
	for tick: int in _snapshots.keys():
		if tick <= _view_tick and (before == null or tick > before.tick):
			before = _snapshots[tick]
		elif tick > _view_tick and (after == null or tick < after.tick):
			after = _snapshots[tick]
	if before == null:
		return
	for tick: int in _snapshots.keys():
		if tick < before.tick:
			_snapshots.erase(tick)

	var new_round := shown == null or before.round_number != shown.round_number
	var state := before.host_state.duplicate()
	if after and before.tick < _view_tick and after.round_number == before.round_number:
		# A message was lost, so fill in the movement between its neighbours.
		var share := float(_view_tick - before.tick) / (after.tick - before.tick)
		for i in 3:
			state[i] = lerpf(state[i], after.host_state[i], share)
		state[3] = lerp_angle(state[3], after.host_state[3], share)
	duel.host.set_state(state, not new_round)
	if new_round:
		duel.host.refresh_displays()
		duel.host.reset_physics_interpolation()
	duel.host.health.show_value(before.host_health)
	duel.guest.health.show_value(before.guest_health)
	shown = before


## Compares what the host calculated with what was predicted for the same input. If
## they differ, continues from the host's result and repeats the inputs since then.
func _correct() -> void:
	var predicted := PackedFloat32Array()
	while not _waiting.is_empty() and _waiting[0].number <= _newest.guest_input:
		var entry: Dictionary = _waiting.pop_front()
		if entry.number == _newest.guest_input:
			predicted = entry.state
	var new_round := _newest.round_number != _round_number
	_round_number = _newest.round_number
	if not new_round and (predicted.is_empty() or _is_same(predicted, _newest.guest_state)):
		return

	var guest := duel.guest
	var shown_at := guest.global_position + guest.get_correction()
	var delta := 1.0 / Engine.physics_ticks_per_second
	guest.set_state(_newest.guest_state)
	Replay.active = true
	var host := duel.host
	var now := { position = host.global_position, layer = host.collision_layer }
	for entry in _waiting:
		# The opponent goes back to where it was when this input was first used.
		host.global_position = entry.opponent.position
		host.collision_layer = entry.opponent.layer
		guest.simulate(_limit(entry), delta)
		entry.state = guest.get_state()
	host.global_position = now.position
	host.collision_layer = now.layer
	Replay.active = false
	guest.refresh_displays()

	var offset := shown_at - guest.global_position
	if new_round or offset.length() > MAX_EASED_CORRECTION:
		guest.set_correction(Vector3.ZERO)
		guest.reset_physics_interpolation()
	else:
		guest.set_correction(offset)
		corrections += 1
		largest_correction = maxf(largest_correction, offset.length())


func _is_same(a: PackedFloat32Array, b: PackedFloat32Array) -> bool:
	for i in a.size():
		var difference := angle_difference(a[i], b[i]) if i == 3 else a[i] - b[i]
		if absf(difference) > TOLERANCE:
			return false
	return true


## The host ignores inputs outside of a round, so predictions do the same. An input
## sent during the countdown counts if the round has begun when the host uses it.
func _limit(entry: Dictionary) -> PlayerInput:
	var fighting := _newest.phase == Duel.Phase.FIGHT
	if _newest.phase == Duel.Phase.COUNTDOWN:
		fighting = _get_countdown_at(entry.number) <= 0.0
	if fighting and entry.round_number == _newest.round_number:
		return entry.input
	return entry.input.frozen()


## Seconds until this player can start fighting.
func get_countdown() -> float:
	return maxf(_get_countdown_at(_input_number + 1), 0.0) if _newest else 0.0


## What the host's countdown will show just before it uses an input.
func _get_countdown_at(number: int) -> float:
	var steps := number - _newest.guest_input - 1
	return _newest.phase_left - float(steps) / Engine.physics_ticks_per_second


func _predict(delta: float) -> void:
	if _waiting.size() >= MAX_WAITING_INPUTS:
		return  # The connection is stuck, so wait for it.
	_input_number += 1
	var entry := {
		number = _input_number, input = duel.guest.read_input(), seen = _view_tick,
		round_number = _newest.round_number,
		opponent = { position = duel.host.global_position, layer = duel.host.collision_layer },
	}
	duel.guest.simulate(_limit(entry), delta)
	entry.state = duel.guest.get_state()
	_waiting.append(entry)


func _send_inputs() -> void:
	if _waiting.is_empty():
		return
	var packet := PackedFloat32Array([_waiting[-1].number])
	for i in mini(_waiting.size(), REPEATED_INPUTS):
		var entry := _waiting[-1 - i]
		var input: PlayerInput = entry.input
		packet.append_array([
			input.move.x, input.move.y, input.aim.x, input.aim.y, input.aim.z,
			input.buttons, entry.seen, entry.round_number,
		])
	NetworkSession.instance.send_inputs(packet)
