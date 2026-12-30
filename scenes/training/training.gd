extends Node3D
## The training fight. Uses the character picked in the character select menu.


func _enter_tree() -> void:
	var data := CharacterData.get_all()[CharacterData.training_choice]
	$Hud.character = data
	$Enemy/HurtSound.sound = data.hit_sound
	var old: Player = $Player
	if old.scene_file_path == data.scene.resource_path:
		return

	# Nothing in the scene is ready yet, so a different character can take over.
	var player: Player = data.scene.instantiate()
	player.transform = old.transform
	var place := old.get_index()
	remove_child(old)
	old.queue_free()
	player.name = "Player"
	add_child(player)
	move_child(player, place)
	$Enemy.target = player
	$CameraRig.target = player
	$Hud.player = player
	$DefeatScreen.character = player
	$Soundtrack.characters = [player, $Enemy] as Array[Node3D]
