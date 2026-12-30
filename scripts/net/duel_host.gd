class_name DuelHost
## Runs the real duel on the host's computer. It decides movement, damage and
## rounds for both players. The guest's hits are checked against where the host's
## character was on the guest's screen, so lag doesn't make good hits miss.

## Longest time to look back for a hit, in steps (0.3 seconds).
const MAX_REWIND := 18
## How often to check whether the guest's inputs are piling up, in steps.
const QUEUE_CHECK := 20
## Most inputs that may be waiting before some are thrown away.
const MAX_QUEUE := 60
const INPUT_HEADER := 1
const INPUT_SIZE := 8

var duel: Duel
var snapshot := DuelSnapshot.new()

## Inputs from the guest that haven't been used yet, by number.
var _queue: Dictionary[int, Dictionary] = {}
var _last_input := 0
var _has_started := false
var _shortest_queue := MAX_QUEUE
var _check_left := QUEUE_CHECK
var _extra_inputs := 0
## Stops a changed game from moving faster than time allows.
var _allowance := 0.0
## Where the host's character was, by step.
var _history: Dictionary[int, Dictionary] = {}


func _init(the_duel: Duel) -> void:
	duel = the_duel
	duel.guest.abilities[&"movement_ability"].push_mode = Leap.Push.LATER


## Reads a packet: the newest input number, then the newest inputs, latest first.
func receive_inputs(packet: PackedFloat32Array) -> void:
	if packet.size() < INPUT_HEADER + INPUT_SIZE:
		return
	if (packet.size() - INPUT_HEADER) % INPUT_SIZE != 0:
		return
	for value in packet:
		if not is_finite(value):
			return
	var newest := int(packet[0])
	for i in (packet.size() - INPUT_HEADER) / INPUT_SIZE:
		var number := newest - i
		if number <= _last_input or number > _last_input + MAX_QUEUE * 4 or _queue.has(number):
			continue
		var from := INPUT_HEADER + i * INPUT_SIZE
		var input := PlayerInput.new()
		input.move = Vector2(packet[from], packet[from + 1]).limit_length(1.0)
		input.aim = Vector3(
			clampf(packet[from + 2], -100.0, 100.0), clampf(packet[from + 3], -10.0, 10.0),
			clampf(packet[from + 4], -100.0, 100.0)
		)
		input.buttons = int(packet[from + 5]) & 7
		_queue[number] = {
			input = input, seen = int(packet[from + 6]), round_number = int(packet[from + 7]),
		}


func step(delta: float) -> void:
	snapshot.tick += 1
	var fighting := snapshot.phase == Duel.Phase.FIGHT
	duel.host.health.locked = not fighting
	duel.guest.health.locked = not fighting

	# Both players act before anyone is declared the winner, so the host gets no
	# advantage when both would win in the same step.
	var input := duel.host.read_input()
	duel.host.simulate(input if fighting else input.frozen(), delta)
	for i in _count_inputs_to_use():
		_simulate_guest(_take_input(), delta)

	_history[snapshot.tick] = {
		position = duel.host.global_position, layer = duel.host.collision_layer,
	}
	_history.erase(snapshot.tick - MAX_REWIND - 1)
	_update_rounds(delta)
	_write_snapshot()


## Uses one input per step. If the queue never gets short, a few extra are used to
## catch up. If it is empty, the guest's character waits, and nothing is guessed.
func _count_inputs_to_use() -> int:
	_allowance = minf(_allowance + 1.0, 30.0)
	if not _has_started:
		if _queue.size() < 2:
			return 0
		_has_started = true

	_shortest_queue = mini(_shortest_queue, _queue.size())
	_check_left -= 1
	if _check_left <= 0:
		_extra_inputs = clampi(_shortest_queue - 2, 0, 10)
		_shortest_queue = MAX_QUEUE
		_check_left = QUEUE_CHECK

	var count := mini(1, _queue.size())
	if _extra_inputs > 0 and _queue.size() > 1:
		_extra_inputs -= 1
		count = 2
	return mini(count, int(_allowance))


func _take_input() -> Dictionary:
	_allowance -= 1.0
	var number := _last_input + 1
	if not _queue.has(number):
		# This one got lost for good, so continue with the next one that arrived.
		number = _queue.keys().min()
	var entry := _queue[number]
	_queue.erase(number)
	_last_input = number
	if _queue.size() > MAX_QUEUE:
		_queue.clear()
	return entry


func _simulate_guest(entry: Dictionary, delta: float) -> void:
	var input: PlayerInput = entry.input
	if snapshot.phase != Duel.Phase.FIGHT or entry.round_number != snapshot.round_number:
		input = input.frozen()

	# Puts the host's character back where the guest saw it, only for this moment.
	var host := duel.host
	var now := { position = host.global_position, layer = host.collision_layer }
	var seen := clampi(entry.seen, snapshot.tick - MAX_REWIND, snapshot.tick - 1)
	var past: Dictionary = _history.get(seen, now)
	host.global_position = past.position
	host.collision_layer = past.layer
	duel.guest.simulate(input, delta)
	host.global_position = now.position
	host.collision_layer = now.layer
	(duel.guest.abilities[&"movement_ability"] as Leap).finish_push()


func _update_rounds(delta: float) -> void:
	if snapshot.phase == Duel.Phase.WAITING:
		if NetworkSession.instance.opponent_loaded:
			_start_round()
		return
	if snapshot.phase == Duel.Phase.FIGHT:
		var host_lost := duel.host.health.is_dead()
		var guest_lost := duel.guest.health.is_dead()
		if host_lost or guest_lost:
			_end_round(host_lost, guest_lost)
		return
	if snapshot.phase == Duel.Phase.MATCH_END:
		if duel.wants_rematch and NetworkSession.instance.opponent_wants_rematch:
			duel.wants_rematch = false
			NetworkSession.instance.reset_duel()
			snapshot.host_wins = 0
			snapshot.guest_wins = 0
			_start_round()
		return

	snapshot.phase_left = maxf(snapshot.phase_left - delta, 0.0)
	if snapshot.phase_left <= 0.0:
		if snapshot.phase == Duel.Phase.COUNTDOWN:
			snapshot.phase = Duel.Phase.FIGHT
		else:
			_start_round()


func _start_round() -> void:
	snapshot.phase = Duel.Phase.COUNTDOWN
	snapshot.phase_left = duel.countdown_time
	snapshot.round_number += 1
	duel.place_players()
	duel.host.health.reset()
	duel.guest.health.reset()
	_history.clear()


func _end_round(host_lost: bool, guest_lost: bool) -> void:
	snapshot.last_winner = 0
	if not host_lost:
		snapshot.last_winner = 1
		snapshot.host_wins += 1
	elif not guest_lost:
		snapshot.last_winner = 2
		snapshot.guest_wins += 1
	if maxi(snapshot.host_wins, snapshot.guest_wins) >= duel.wins_needed:
		snapshot.phase = Duel.Phase.MATCH_END
	else:
		snapshot.phase = Duel.Phase.ROUND_END
		snapshot.phase_left = duel.round_end_time


func _write_snapshot() -> void:
	snapshot.guest_input = _last_input
	snapshot.host_health = duel.host.health.current
	snapshot.guest_health = duel.guest.health.current
	snapshot.host_state = duel.host.get_state()
	snapshot.guest_state = duel.guest.get_state()
	NetworkSession.instance.send_snapshot(snapshot.pack())
