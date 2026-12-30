extends CanvasLayer
## Shows the score, the countdown, and who won during an online duel.

@export var duel: Duel

@onready var _score: Label = %Score
@onready var _ping: Label = %Ping
@onready var _message: Label = %Message


func _process(_delta: float) -> void:
	_score.text = "You  %d – %d  Opponent" % [duel.get_own_wins(), duel.get_opponent_wins()]
	_ping.text = "Ping %d ms" % NetworkSession.instance.get_ping()
	_message.text = _get_message()


func _get_message() -> String:
	match duel.get_phase():
		Duel.Phase.WAITING:
			return "Waiting for the opponent"
		Duel.Phase.COUNTDOWN:
			var seconds := ceili(duel.get_countdown())
			return str(seconds) if seconds > 0 else ""
		Duel.Phase.ROUND_END:
			return ["Draw", "Round won", "Round lost"][duel.get_last_result()]
		Duel.Phase.MATCH_END:
			var result := "Victory" if duel.get_last_result() > 0 else "Defeated"
			return "%s\n%s\nPress Esc for the main menu" % [result, _get_rematch_text()]
	return ""


func _get_rematch_text() -> String:
	if duel.wants_rematch:
		return "Waiting for the opponent to accept a rematch"
	if NetworkSession.instance.opponent_wants_rematch:
		return "Your opponent wants a rematch. Press R to accept"
	return "Press R for a rematch"
