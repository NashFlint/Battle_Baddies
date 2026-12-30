class_name DuelSnapshot
## Everything about a duel at one moment, sent from the host to the guest.

const HEADER_SIZE := 10

## The host's step number this describes.
var tick := 0
## The guest's last input that is included.
var guest_input := 0
var phase := 0
## Seconds until the next phase.
var phase_left := 0.0
## Counts every round of every match. Characters start over when it changes.
var round_number := 0
var host_wins := 0
var guest_wins := 0
## Who won the last round: 1 is the host, 2 is the guest and 0 is a draw.
var last_winner := 0
var host_health := 0.0
var guest_health := 0.0
var host_state: PackedFloat32Array
var guest_state: PackedFloat32Array


func pack() -> PackedFloat32Array:
	var packet := PackedFloat32Array([
		tick, guest_input, phase, phase_left, round_number,
		host_wins, guest_wins, last_winner, host_health, guest_health,
	])
	packet.append_array(host_state)
	packet.append_array(guest_state)
	return packet


## Returns null if the packet doesn't have the right size.
static func unpack(packet: PackedFloat32Array, host_size: int, guest_size: int) -> DuelSnapshot:
	if packet.size() != HEADER_SIZE + host_size + guest_size:
		return null
	var snapshot := DuelSnapshot.new()
	snapshot.tick = int(packet[0])
	snapshot.guest_input = int(packet[1])
	snapshot.phase = int(packet[2])
	snapshot.phase_left = packet[3]
	snapshot.round_number = int(packet[4])
	snapshot.host_wins = int(packet[5])
	snapshot.guest_wins = int(packet[6])
	snapshot.last_winner = int(packet[7])
	snapshot.host_health = packet[8]
	snapshot.guest_health = packet[9]
	snapshot.host_state = packet.slice(HEADER_SIZE, HEADER_SIZE + host_size)
	snapshot.guest_state = packet.slice(HEADER_SIZE + host_size)
	return snapshot
