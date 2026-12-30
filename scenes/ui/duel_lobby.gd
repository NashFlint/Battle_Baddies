extends Node
## Connects two players for an online duel. One hosts and the other joins.

const CHARACTER_SELECT := "res://scenes/ui/character_select.tscn"

@onready var _session := NetworkSession.instance
@onready var _host_button: Button = %HostButton
@onready var _join_button: Button = %JoinButton
@onready var _address: LineEdit = %Address
@onready var _status: Label = %Status


func _ready() -> void:
	_host_button.pressed.connect(_on_host_pressed)
	_join_button.pressed.connect(_on_join_pressed)
	_address.text_submitted.connect(func(_text: String) -> void: _on_join_pressed())
	%BackButton.pressed.connect(_on_back_pressed)
	_session.opponent_joined.connect(_on_opponent_joined)
	_session.join_failed.connect(_on_join_failed)
	_host_button.grab_focus()


func _on_host_pressed() -> void:
	var problem := _session.host()
	if problem:
		_status.text = problem
		return
	_set_busy(true)
	_status.text = "Waiting for an opponent on port %d (UDP)\nThis computer's local address: %s" % [
		_session.port, _get_local_addresses()
	]


func _on_join_pressed() -> void:
	var problem := _session.join(_address.text.strip_edges())
	if problem:
		_status.text = problem
		return
	_set_busy(true)
	_status.text = "Connecting..."


func _on_back_pressed() -> void:
	# The first press stops hosting or joining, and the next one leaves.
	if _session.is_active:
		_session.leave()
		_set_busy(false)
		_status.text = ""
	else:
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_opponent_joined() -> void:
	get_tree().change_scene_to_file(CHARACTER_SELECT)


func _on_join_failed(reason: String) -> void:
	_set_busy(false)
	_status.text = reason


func _set_busy(busy: bool) -> void:
	_host_button.disabled = busy
	_join_button.disabled = busy
	_address.editable = not busy
	%BackButton.text = "Cancel" if busy else "Back"


## The addresses a router can forward the port to.
func _get_local_addresses() -> String:
	var found: Array[String] = []
	for address in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10."):
			found.append(address)
		elif address.begins_with("172."):
			var second := address.get_slice(".", 1).to_int()
			if second >= 16 and second <= 31:
				found.append(address)
	return ", ".join(found) if found else "not found"
