extends SceneTree
# Solves a two-handed guard stance and writes it as an animation plus the model scene.
const DIR := "res://assets/characters/player/"
var sk: Skeleton3D
var want := {}  # bone index -> desired global basis
var X := Vector3.RIGHT; var Y := Vector3.UP; var Z := Vector3.BACK
func _initialize(): run()
func b(n) -> int: return sk.find_bone("J_Bip_" + n)
func rest(i) -> Basis: return sk.get_bone_global_rest(i).basis
func gpos(i) -> Vector3: return sk.get_bone_global_pose(i).origin
func turn(i: int, q: Basis):  # rotate a bone from its rest direction, in character space
	var parent := sk.get_bone_parent(i)
	var g := q * rest(i)
	sk.set_bone_pose_rotation(i, (sk.get_bone_global_pose(parent).basis.inverse() * g if parent >= 0 else g).get_rotation_quaternion())
func aim(from: Vector3, to: Vector3) -> Basis: return Basis(Quaternion(from.normalized(), to.normalized()))
func limb(up: int, low: int, end: int, target: Vector3, pole: Vector3, axis: Vector3):
	var s := gpos(up); var l1 := sk.get_bone_global_rest(up).origin.distance_to(sk.get_bone_global_rest(low).origin)
	var l2 := sk.get_bone_global_rest(low).origin.distance_to(sk.get_bone_global_rest(end).origin)
	var d := s.distance_to(target); if d > (l1 + l2) * .995: print("REACH ", sk.get_bone_name(up), " ", d, "/", l1 + l2)
	d = minf(d, (l1 + l2) * .995)
	var dir := (target - s).normalized(); var p := (pole - dir * pole.dot(dir)).normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2 * d); var elbow := s + dir * a + p * sqrt(maxf(l1 * l1 - a * a, 0))
	var r1 := (sk.get_bone_global_rest(low).origin - sk.get_bone_global_rest(up).origin); var r2 := sk.get_bone_global_rest(end).origin - sk.get_bone_global_rest(low).origin
	turn(up, aim(r1, elbow - s)); turn(low, aim(r2, s + dir * d - elbow))
func run():
	await process_frame
	var model = load(DIR + "player.glb").instantiate(); root.add_child(model)
	sk = model.find_children("*", "Skeleton3D")[0]
	for m in sk.get_children(): if m is SkeletonModifier3D: m.active = false
	# Body: slightly lowered, right foot forward, leaning a little into the guard.
	var hip := b("C_Hips"); sk.set_bone_pose_position(hip, sk.get_bone_rest(hip).origin + Vector3(0, -0.035, -0.02))
	turn(hip, Basis(Y, 0.15)); turn(b("C_Spine"), Basis(Y, 0.12) * Basis(X, 0.06)); turn(b("C_Chest"), Basis(Y, 0.08) * Basis(X, 0.08)); turn(b("C_UpperChest"), Basis(Y, 0.05) * Basis(X, 0.08))
	turn(b("C_Neck"), Basis(X, 0.03)); turn(b("C_Head"), Basis(X, 0.03))
	var ankle := sk.get_bone_global_rest(b("L_Foot")).origin.y
	limb(b("R_UpperLeg"), b("R_LowerLeg"), b("R_Foot"), Vector3(-0.09, ankle, 0.17), Vector3(-0.15, 0, 1), Y)
	limb(b("L_UpperLeg"), b("L_LowerLeg"), b("L_Foot"), Vector3(0.11, ankle + 0.02, -0.21), Vector3(0.25, 0, 1), Y)
	turn(b("R_Foot"), Basis(Y, -0.12)); turn(b("L_Foot"), Basis(Y, 0.4) * Basis(X, 0.15)); turn(b("L_ToeBase"), Basis(Y, 0.4))
	# Sword: held in front of the waist, tip forward and up.
	var blade := Vector3(0.0, 0.6, 0.8).normalized()
	var grip := Vector3(-0.005, 0.95, 0.315); var grip_l := grip - blade * 0.165
	for side in [["R", grip, -1.0], ["L", grip_l, 1.0]]:
		var s: float = side[2]
		turn(b(side[0] + "_Shoulder"), Basis(Y, -s * 0.38) * Basis(Z, -s * 0.10))
		# Fingers wrap down and around; index finger side toward the blade.
		var f := Vector3(-s * 0.45, -0.8, 0.0); f = (f - blade * f.dot(blade)).normalized()
		var bx := f * s; var h := Basis(bx, blade.cross(bx), blade)
		var wrist: Vector3 = side[1] - f * 0.062 + h.y * 0.030
		limb(b(side[0] + "_UpperArm"), b(side[0] + "_LowerArm"), b(side[0] + "_Hand"), wrist, Vector3(s * 0.55, -1, -0.1), X)
		turn(b(side[0] + "_Hand"), h)
		for fn in ["Index", "Middle", "Ring", "Little"]:
			var sum := 0.0
			for k in 3:
				sum += [1.05, 1.35, 0.8][k]
				turn(b(side[0] + "_" + fn + str(k + 1)), h * Basis(Z, -s * sum))
		turn(b(side[0] + "_Thumb1"), h * Basis(Z, -s * 1.4) * Basis(Y, s * 0.1)); turn(b(side[0] + "_Thumb2"), h * Basis(Z, -s * 0.6) * Basis(Y, s * 0.1)); turn(b(side[0] + "_Thumb3"), h * Basis(Z, s * 0.2) * Basis(Y, s * 0.1))
	var anim := Animation.new(); anim.loop_mode = Animation.LOOP_LINEAR; anim.length = 1.0
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i); if not n.begins_with("J_Bip"): continue
		if not sk.get_bone_pose_rotation(i).is_equal_approx(sk.get_bone_rest(i).basis.get_rotation_quaternion()):
			var t := anim.add_track(Animation.TYPE_ROTATION_3D); anim.track_set_path(t, "Skeleton3D:" + n); anim.rotation_track_insert_key(t, 0, sk.get_bone_pose_rotation(i))
	var t := anim.add_track(Animation.TYPE_POSITION_3D); anim.track_set_path(t, "Skeleton3D:J_Bip_C_Hips"); anim.position_track_insert_key(t, 0, sk.get_bone_pose_position(hip))
	var lib := AnimationLibrary.new(); lib.add_animation("guard", anim)
	ResourceSaver.save(lib, DIR + "player_animations.tres")
	model.free()
	# The model scene: character, stance, and the katana in the right hand.
	var top := Node3D.new(); top.name = "PlayerModel"
	var ch = load(DIR + "player.glb").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE); ch.name = "Character"; top.add_child(ch); ch.owner = top
	var ap := AnimationPlayer.new(); ap.name = "Animations"; top.add_child(ap); ap.owner = top
	ap.root_node = NodePath("../Character"); ap.add_animation_library("", load(DIR + "player_animations.tres")); ap.autoplay = "guard"
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	var hand := BoneAttachment3D.new(); hand.name = "RightHand"; top.add_child(hand); hand.owner = top
	hand.bone_name = "J_Bip_R_Hand"; hand.use_external_skeleton = true; hand.external_skeleton = NodePath("../Character/Skeleton3D")
	var k = load("res://assets/weapons/katana/katana.glb").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE); k.name = "Katana"; hand.add_child(k); k.owner = top
	k.transform = Transform3D(Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)), Vector3(-0.062, -0.030, 0))
	var ps := PackedScene.new(); ps.pack(top); print("saved ", ResourceSaver.save(ps, "res://scenes/player/player_model.tscn")); top.free(); quit()
