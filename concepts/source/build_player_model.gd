extends SceneTree
## Builds the player's animations and model scene.
## Usage: godot --headless --path . --script concepts/source/build_player_model.gd
##
## A pose is a set of numbers (degrees and metres, before scaling). The solver places
## the body, puts the feet on their spots, and keeps both hands on the sword.
## Attack animations use 1.0 for the moment of the hit and 2.0 for the end of the
## attack. After that they return to the guard, which is reached at 3.0.

const HANDS_APART := 0.165
const HAND_TILT := 0.5

## baz/bel: where the blade points (sideways, up). roll: which way the edge faces,
## 0 is down and 90 is her left. gaz/gr/gy: where the right hand is, around the body.
## Yaw is positive toward her left. l and r are the feet.
const GUARD := {
	hx = 0.0, hy = -0.035, hz = -0.02, hyaw = 9.0, tyaw = 14.0, lean = 13.0, side = 0.0, look = 0.0, nod = 2.0,
	baz = 0.0, bel = 37.0, roll = 0.0, gaz = 0.0, gr = 0.335, gy = 0.95, elbows = 0.0,
	lx = 0.11, ly = 0.02, lz = -0.21, lyaw = 23.0, lpitch = 9.0, rx = -0.09, ry = 0.0, rz = 0.17, ryaw = -7.0, rpitch = 0.0,
}

## What differs between characters. Other scripts extend this one and change it.
var dir := "res://assets/characters/player/"
var model_name := "player"
var scene_name := "PlayerModel"
var scene_path := "res://scenes/player/player_model.tscn"
var animator := "res://scenes/player/player_animator.gd"
var guard: Dictionary = GUARD
var actions := ["swing_1", "swing_2", "swing_3", "strike", "leap"]

var sk: Skeleton3D


func _initialize() -> void:
	run()


func key(time: float, ease_type: String, changes: Dictionary) -> Dictionary:
	return { time = time, ease = ease_type, changes = changes }


func run() -> void:
	await process_frame
	var model: Node = load(dir + model_name + ".glb").instantiate()
	root.add_child(model)
	sk = model.find_children("*", "Skeleton3D")[0]
	for m in sk.get_children():
		if m is SkeletonModifier3D:
			m.active = false

	var lib := AnimationLibrary.new()
	# The pose that blending is measured from. Without it, blends can turn the long way.
	lib.add_animation("RESET", bake(0.1, 1, false, func(_t: float) -> Dictionary: return guard))
	lib.add_animation("idle", bake(3.0, 12, true, idle))
	for d in [["run_forward", Vector2(0, 1)], ["run_back", Vector2(0, -1)], ["run_left", Vector2(1, 0)], ["run_right", Vector2(-1, 0)]]:
		lib.add_animation(d[0], bake(0.46, 24, true, run_pose.bind(d[1])))

	add_attacks(lib)
	print("animations saved ", ResourceSaver.save(lib, dir + model_name + "_animations.tres"))
	model.free()
	build_scene()
	quit()


func add_attacks(lib: AnimationLibrary) -> void:
	# Combo: right to left, left to right, then a wide lunging cut.
	var end_1 := { baz = 122.0, bel = 8.0, roll = 95.0, tyaw = 45.0, hyaw = 18.0, gaz = 48.0, gr = 0.31, gy = 0.98, lean = 12.0 }
	var end_2 := { baz = -122.0, bel = 8.0, roll = -95.0, tyaw = -45.0, hyaw = -14.0, gaz = -48.0, gr = 0.31, gy = 0.98, lean = 12.0 }
	lib.add_animation("swing_1", keyed(3.0, [key(0, "", {}),
		key(0.4, "out", { baz = -115.0, bel = 18.0, roll = 80.0, tyaw = -45.0, hyaw = -12.0, gaz = -50.0, gr = 0.30, gy = 1.03 }),
		key(1.0, "in", { baz = 0.0, bel = 0.0, roll = 90.0, tyaw = 0.0, hyaw = 5.0, gaz = 0.0, gr = 0.39, gy = 0.99, lean = 16.0, rz = 0.22 }),
		key(1.4, "out", end_1), key(2.0, "io", { baz = 126.0 }), key(3.0, "io", GUARD)]))
	lib.add_animation("swing_2", keyed(3.0, [key(0, "", end_1),
		key(0.4, "out", { baz = 128.0, bel = 18.0, roll = -80.0, tyaw = 50.0, gaz = 52.0, gy = 1.03 }),
		key(1.0, "in", { baz = 0.0, bel = 0.0, roll = -90.0, tyaw = 0.0, hyaw = 0.0, gaz = 0.0, gr = 0.39, gy = 0.99, lean = 16.0 }),
		key(1.4, "out", end_2), key(2.0, "io", { baz = -126.0 }), key(3.0, "io", GUARD)]))
	lib.add_animation("swing_3", keyed(3.0, [key(0, "", end_2),
		key(0.6, "out", { baz = -155.0, bel = 35.0, roll = 65.0, tyaw = -62.0, hyaw = -28.0, gaz = -62.0, gr = 0.28, gy = 1.12, hz = -0.07, hy = -0.08 }),
		key(1.0, "in", { baz = 0.0, bel = -4.0, roll = 90.0, tyaw = 5.0, hyaw = 5.0, gaz = 0.0, gr = 0.40, gy = 0.93, hz = 0.10, hy = -0.13, lean = 24.0, rz = 0.42, lz = -0.26, lpitch = 30.0, ly = 0.05 }),
		key(1.35, "out", { baz = 135.0, bel = 2.0, roll = 95.0, tyaw = 62.0, hyaw = 25.0, gaz = 58.0, gr = 0.30, gy = 0.95 }),
		key(2.0, "io", { baz = 140.0, bel = 8.0, hz = 0.06 }), key(3.0, "io", GUARD)]))
	lib.add_animation("strike", keyed(3.0, [key(0, "", {}),
		key(0.25, "io", { bel = 128.0, gr = 0.17, gy = 1.47, elbows = 1.0, tyaw = 4.0, hyaw = 4.0, lean = -4.0, nod = 0.0 }),
		key(0.88, "io", { bel = 146.0, gr = 0.12, gy = 1.49, lean = -10.0, hy = -0.08, hz = -0.07 }),
		key(1.0, "in", { bel = -14.0, gr = 0.41, gy = 0.84, elbows = 0.0, lean = 30.0, hy = -0.15, hz = 0.09, rz = 0.42, lz = -0.26, lpitch = 30.0, ly = 0.05 }),
		key(1.12, "out", { bel = -20.0, gy = 0.80, lean = 34.0 }), key(1.6, "io", { bel = -18.0 }),
		key(2.0, "io", { bel = 10.0, gy = 0.88, lean = 20.0, hy = -0.08, hz = 0.03 }), key(3.0, "io", GUARD)]))
	# Leap: 0 is take-off, 1 is landing, and the guard is reached at 2.
	lib.add_animation("leap", keyed(2.0, [key(0, "", { hy = -0.14, lean = 26.0 }),
		key(0.18, "out", { hy = 0.0, lean = 4.0, bel = 115.0, gr = 0.20, gy = 1.42, elbows = 1.0, lx = 0.09, ly = 0.06, lz = -0.30, lpitch = 55.0, rx = -0.09, ry = 0.20, rz = 0.10, rpitch = 25.0, tyaw = 4.0, hyaw = 4.0 }),
		key(0.55, "io", { bel = 146.0, gr = 0.12, gy = 1.49, lean = -8.0, ly = 0.24, lz = -0.28, lpitch = 65.0, ry = 0.34, rz = 0.20, rpitch = 15.0 }),
		key(0.80, "io", { bel = 140.0, lean = 6.0, ly = 0.10, lz = -0.22, lpitch = 30.0, ry = 0.14, rz = 0.26, rpitch = 0.0 }),
		key(1.0, "in", { bel = -24.0, gr = 0.40, gy = 0.72, elbows = 0.0, lean = 38.0, hy = -0.24, hz = 0.0, lx = 0.14, ly = 0.05, lz = -0.24, lpitch = 32.0, rx = -0.12, ry = 0.0, rz = 0.30 }), key(2.0, "io", GUARD)]))


# ---------- poses over time ----------
func idle(t: float) -> Dictionary:
	var p := guard.duplicate()
	var breath := sin(t * TAU)
	p.gy += 0.008 * breath
	p.hy -= 0.006 + 0.006 * sin(t * TAU - 0.8)
	p.lean -= 1.2 * breath
	p.bel += 1.5 * sin(t * TAU - 0.6)
	return p


## One full run cycle. The feet move against the direction of travel while on the ground.
func run_pose(t: float, direction: Vector2) -> Dictionary:
	const STRIDE := 0.62
	const ON_GROUND := 0.38
	var p := guard.duplicate()
	var sideways := direction.x
	var turn_hips := 38.0 * sideways
	p.hyaw = turn_hips + 8.0 * sin(t * TAU) * absf(direction.y)
	p.tyaw = 8.0 + 12.0 * sideways - 5.0 * sin(t * TAU)
	p.lean = 13.0 + 9.0 * direction.y
	p.side = -8.0 * sideways
	p.hz = 0.02 * direction.y
	p.hy = -0.065 - 0.028 * cos(t * TAU * 2.0 - 0.9)
	p.gy += 0.012 * cos(t * TAU * 2.0 - 0.4) - 0.02
	p.bel = 32.0 + 2.0 * sin(t * TAU * 2.0)
	p.baz = -4.0 * sin(t * TAU)
	for foot in [["l", 0.0, 0.07], ["r", 0.5, -0.07]]:
		var phase := fposmod(t + foot[1], 1.0)
		var along: float
		var up := 0.0
		var pitch: float
		if phase < ON_GROUND:
			var q := phase / ON_GROUND
			along = lerpf(0.5, -0.5, q)
			pitch = lerpf(-6.0, 38.0, q * q) if direction.y >= 0.0 else lerpf(35.0, 0.0, q)
			up = 0.05 * sin(deg_to_rad(maxf(pitch, 0.0))) * 1.6
		else:
			var q := (phase - ON_GROUND) / (1.0 - ON_GROUND)
			along = -0.5 * cos(q * PI)
			pitch = lerpf(38.0, -6.0, smoothstep(0.25, 1.0, q)) + 28.0 * sin(q * PI) * maxf(direction.y, 0.0)
			up = 0.05 * (1.0 - q) + (0.24 if direction.y > 0.0 else 0.15) * sin(q * PI)
		var spot := Vector2(foot[2], 0).rotated(-deg_to_rad(turn_hips)) + direction * along * STRIDE
		p[foot[0] + "x"] = spot.x
		p[foot[0] + "z"] = spot.y
		p[foot[0] + "y"] = up
		p[foot[0] + "yaw"] = turn_hips
		p[foot[0] + "pitch"] = pitch
	return p


func keyed(length: float, keys: Array) -> Animation:
	var poses := []
	var p := guard.duplicate()
	for k in keys:
		p = p.merged(k.changes, true)
		poses.append(p)
	return bake(length, 60, false, func(t: float) -> Dictionary:
		t *= length
		var i := 0
		while i < keys.size() - 2 and t > keys[i + 1].time:
			i += 1
		var q := clampf(inverse_lerp(keys[i].time, keys[i + 1].time, t), 0.0, 1.0)
		match keys[i + 1].ease:
			"in": q = q * q
			"out": q = 1.0 - (1.0 - q) * (1.0 - q)
			"io": q = smoothstep(0.0, 1.0, q)
		var out := {}
		for n in guard:
			out[n] = lerpf(poses[i][n], poses[i + 1][n], q)
		return out)


func bake(length: float, steps: int, loops: bool, pose_at: Callable) -> Animation:
	var anim := Animation.new()
	anim.length = length
	anim.step = length / steps
	anim.loop_mode = Animation.LOOP_LINEAR if loops else Animation.LOOP_NONE
	var tracks := {}
	for i in sk.get_bone_count():
		var bone := sk.get_bone_name(i)
		if bone.begins_with("J_Bip"):
			tracks[i] = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tracks[i], "Skeleton3D:" + bone)
	var hips := b("C_Hips")
	var hip_track := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(hip_track, "Skeleton3D:J_Bip_C_Hips")
	for s in steps + 1:
		solve(pose_at.call(float(s) / steps))
		for i in tracks:
			anim.rotation_track_insert_key(tracks[i], length * s / steps, sk.get_bone_pose_rotation(i))
		anim.position_track_insert_key(hip_track, length * s / steps, sk.get_bone_pose_position(hips))
	anim.optimize(0.002, 0.002, 4)
	return anim


# ---------- solver ----------
func b(bone: String) -> int:
	return sk.find_bone("J_Bip_" + bone)


func at(i: int) -> Vector3:
	return sk.get_bone_global_pose(i).origin


func rest_at(i: int) -> Vector3:
	return sk.get_bone_global_rest(i).origin


## Rotates a bone from its rest pose, in the character's space.
func turn(i: int, q: Basis) -> void:
	var parent := sk.get_bone_parent(i)
	var goal := q * sk.get_bone_global_rest(i).basis
	if parent >= 0:
		goal = sk.get_bone_global_pose(parent).basis.inverse() * goal
	sk.set_bone_pose_rotation(i, goal.get_rotation_quaternion())


func rot(yaw: float, pitch: float, side := 0.0) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(pitch)) * Basis(Vector3.BACK, deg_to_rad(side))


## Bends a two-part limb so its end reaches the target, with the joint toward pole.
func limb(upper: int, lower: int, end: int, target: Vector3, pole: Vector3) -> void:
	var from := at(upper)
	var a := rest_at(upper).distance_to(rest_at(lower))
	var c := rest_at(lower).distance_to(rest_at(end))
	var d := clampf(from.distance_to(target), absf(a - c) + 0.01, (a + c) * 0.998)
	var dir := (target - from).normalized()
	var out := (pole - dir * pole.dot(dir)).normalized()
	var x := (a * a - c * c + d * d) / (2.0 * d)
	var joint := from + dir * x + out * sqrt(maxf(a * a - x * x, 0.0))
	turn(upper, Basis(Quaternion((rest_at(lower) - rest_at(upper)).normalized(), (joint - from).normalized())))
	turn(lower, Basis(Quaternion((rest_at(end) - rest_at(lower)).normalized(), (from + dir * d - joint).normalized())))


func solve(p: Dictionary) -> void:
	var hips := b("C_Hips")
	sk.set_bone_pose_position(hips, sk.get_bone_rest(hips).origin + Vector3(p.hx, p.hy, p.hz))
	turn(hips, rot(p.hyaw, p.lean * 0.15, p.side * 0.3))
	turn(b("C_Spine"), rot(lerpf(p.hyaw, p.tyaw, 0.35), p.lean * 0.4, p.side * 0.6))
	turn(b("C_Chest"), rot(lerpf(p.hyaw, p.tyaw, 0.7), p.lean * 0.7, p.side * 0.8))
	var torso := rot(p.tyaw, p.lean, p.side)
	turn(b("C_UpperChest"), torso)
	turn(b("C_Neck"), rot(lerpf(p.look, p.tyaw, 0.4), p.lean * 0.4 + p.nod))
	turn(b("C_Head"), rot(lerpf(p.look, p.tyaw, 0.15), p.lean * 0.15 + p.nod))

	for side in [["L", "l", 1.0], ["R", "r", -1.0]]:
		var n: String = side[0]
		var foot := b(n + "_Foot")
		var spot := Vector3(p[side[1] + "x"], rest_at(foot).y + p[side[1] + "y"], p[side[1] + "z"])
		var yaw: float = p[side[1] + "yaw"]
		var pitch: float = p[side[1] + "pitch"]
		limb(b(n + "_UpperLeg"), b(n + "_LowerLeg"), foot, spot, rot(lerpf(p.hyaw, yaw, 0.5), 0) * Vector3(side[2] * 0.15, 0, 1))
		turn(foot, rot(yaw, pitch))
		# Toes stay flat while the ball of the foot is on the ground.
		turn(b(n + "_ToeBase"), rot(yaw, pitch * clampf(p[side[1] + "y"] / 0.08 - 0.8, 0.0, 1.0)))

	solve_arms(p, torso)


func solve_arms(p: Dictionary, torso: Basis) -> void:
	var az := deg_to_rad(p.baz)
	var el := deg_to_rad(p.bel)
	var blade := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))
	var edge := Vector3(sin(az) * sin(el), -cos(el), cos(az) * sin(el)).rotated(blade, deg_to_rad(p.roll))
	var gaz := deg_to_rad(p.gaz)
	var grip := Vector3(sin(gaz) * p.gr + p.hx, p.gy, cos(gaz) * p.gr + p.hz)
	var hands := []
	for side in [["R", -1.0], ["L", 1.0]]:
		var s: float = side[1]
		turn(b(side[0] + "_Shoulder"), torso * Basis(Vector3.UP, -s * 0.38) * Basis(Vector3.BACK, s * lerpf(-0.10, 0.35, p.elbows)))
		var fingers := edge.rotated(blade, -s * HAND_TILT)
		var basis := Basis(fingers * s, blade.cross(fingers * s), blade)
		var to_wrist: Vector3 = basis * Vector3(-s * 0.062, 0.030, 0) - (blade * HANDS_APART if s > 0.0 else Vector3.ZERO)
		hands.append({ n = side[0], s = s, basis = basis, to_wrist = to_wrist })
	# If an arm can't reach, bring the whole sword closer so both hands stay on it.
	for i in 40:
		for h in hands:
			var from := at(b(h.n + "_UpperArm"))
			var reach := (rest_at(b(h.n + "_UpperArm")).distance_to(rest_at(b(h.n + "_Hand")))) * 0.99
			var arm: Vector3 = grip + h.to_wrist - from
			if arm.length() > reach:
				grip -= arm.normalized() * (arm.length() - reach)
	for h in hands:
		var s: float = h.s
		var pole := (rot(p.tyaw, 0) * Vector3(s * 0.55, -1, -0.1)).lerp(rot(p.tyaw, 0) * Vector3(s, -0.1, 0.5), p.elbows)
		limb(b(h.n + "_UpperArm"), b(h.n + "_LowerArm"), b(h.n + "_Hand"), grip + h.to_wrist, pole)
		turn(b(h.n + "_Hand"), h.basis)
		for finger in ["Index", "Middle", "Ring", "Little"]:
			var curl := 0.0
			for k in 3:
				curl += [1.05, 1.35, 0.8][k]
				turn(b(h.n + "_" + finger + str(k + 1)), h.basis * Basis(Vector3.BACK, -s * curl))
		for k in 3:
			turn(b(h.n + "_Thumb" + str(k + 1)), h.basis * Basis(Vector3.BACK, -s * [1.4, 0.6, -0.2][k]) * Basis(Vector3.UP, s * 0.1))


# ---------- scene ----------
func build_scene() -> void:
	var top := Node3D.new()
	top.name = scene_name
	top.set_script(load(animator))
	var character: Node = load(dir + model_name + ".glb").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	character.name = "Character"
	add(top, top, character)
	var player := AnimationPlayer.new()
	player.name = "Animations"
	add(top, top, player)
	player.root_node = NodePath("../Character")
	player.add_animation_library("", load(dir + model_name + "_animations.tres"))
	var tree := AnimationTree.new()
	tree.name = "AnimationTree"
	add(top, top, tree)
	tree.root_node = NodePath("../Character")
	tree.anim_player = NodePath("../Animations")
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.tree_root = build_tree()
	add_weapons(top)
	var scene := PackedScene.new()
	scene.pack(top)
	print("scene saved ", ResourceSaver.save(scene, scene_path))
	top.free()


func add_weapons(top: Node) -> void:
	var hand := BoneAttachment3D.new()
	hand.name = "RightHand"
	add(top, top, hand)
	hand.bone_name = "J_Bip_R_Hand"
	hand.use_external_skeleton = true
	hand.external_skeleton = NodePath("../Character/Skeleton3D")
	var katana: Node3D = load("res://assets/weapons/katana/katana.glb").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	katana.name = "Katana"
	add(top, hand, katana)
	var held := Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0))
	katana.transform = Transform3D(Basis(Vector3.BACK, -HAND_TILT) * held, Vector3(-0.062, -0.030, 0))


func add(top: Node, parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = top


func clip(animation: StringName) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = animation
	return node


## Running and idling, with attacks blended over the upper and the lower body.
func build_tree() -> AnimationNodeBlendTree:
	var t := AnimationNodeBlendTree.new()
	var directions := AnimationNodeBlendSpace2D.new()
	directions.sync = true
	for d in [["run_forward", Vector2(0, 1)], ["run_back", Vector2(0, -1)], ["run_left", Vector2(-1, 0)], ["run_right", Vector2(1, 0)]]:
		directions.add_blend_point(clip(d[0]), d[1], -1, d[0])
	t.add_node("idle", clip("idle"), Vector2(-600, -200))
	t.add_node("run_direction", directions, Vector2(-800, 0))
	t.add_node("run_speed", AnimationNodeTimeScale.new(), Vector2(-600, 0))
	t.add_node("moving", AnimationNodeBlend2.new(), Vector2(-350, -100))
	t.connect_node("run_speed", 0, "run_direction")
	t.connect_node("moving", 0, "idle")
	t.connect_node("moving", 1, "run_speed")

	# Each half of the body needs its own copy, as an output can only be used once.
	var before := "moving"
	for part in ["lower", "upper"]:
		var pick := AnimationNodeTransition.new()
		var top := 200.0 if part == "lower" else 900.0
		pick.input_count = actions.size()
		pick.xfade_time = 0.05
		t.add_node(part + "_action", pick, Vector2(-350, top))
		for i in actions.size():
			var node: String = part + "_" + actions[i]
			pick.set_input_name(i, actions[i])
			pick.set_input_reset(i, false)
			t.add_node(node, clip(actions[i]), Vector2(-1000, top + i * 120.0))
			t.add_node(node + "_hold", AnimationNodeTimeScale.new(), Vector2(-800, top + i * 120.0))
			t.add_node(node + "_seek", AnimationNodeTimeSeek.new(), Vector2(-600, top + i * 120.0))
			t.connect_node(node + "_hold", 0, node)
			t.connect_node(node + "_seek", 0, node + "_hold")
			t.connect_node(part + "_action", i, node + "_seek")

		var blend := AnimationNodeBlend2.new()
		blend.filter_enabled = true
		for bone in animated_bones():
			var is_lower := bone.contains("Leg") or bone.contains("Foot") or bone.contains("Toe") or bone.contains("Hips")
			if is_lower == (part == "lower"):
				blend.set_filter_path("Skeleton3D:" + bone, true)
		t.add_node(part + "_body", blend, Vector2(-100 if part == "lower" else 150, 0))
		t.connect_node(part + "_body", 0, before)
		t.connect_node(part + "_body", 1, part + "_action")
		before = part + "_body"
	t.connect_node("output", 0, before)
	return t


func animated_bones() -> Array[String]:
	var names: Array[String] = []
	var animation := (load(dir + model_name + "_animations.tres") as AnimationLibrary).get_animation("idle")
	for i in animation.get_track_count():
		var bone := String(animation.track_get_path(i)).get_slice(":", 1)
		if bone not in names:
			names.append(bone)
	return names
