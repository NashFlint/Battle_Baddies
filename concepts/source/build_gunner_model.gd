extends "build_player_model.gd"
## Builds the pistol character's animations and model scene.
## Usage: godot --headless --path . --script concepts/source/build_gunner_model.gd
##
## Shots, the heavy shot: 1.0 is the moment of firing, 2.0 is the end, and the guard is
## reached at 3.0. Reload ends in the guard at 1.0, and the dash ends at 1.0 and is
## back in the guard at 2.0.

## g(r/l)x/y/z: where each hand is. g(r/l)a, g(r/l)e: where the barrel points
## (sideways toward her left, and up). ge(r/l): how far the elbow sticks out.
const GUN_GUARD := {
	hx = 0.0, hy = -0.03, hz = -0.01, hyaw = 12.0, tyaw = 8.0, lean = 9.0, side = 0.0, look = 0.0, nod = 1.0,
	grx = -0.17, gry = 0.98, grz = 0.27, gra = 4.0, gre = 8.0, ger = 0.15,
	glx = 0.13, gly = 1.02, glz = 0.34, gla = -4.0, gle = 8.0, gel = 0.15,
	lx = 0.12, ly = 0.0, lz = 0.13, lyaw = 8.0, lpitch = 0.0, rx = -0.11, ry = 0.02, rz = -0.18, ryaw = -24.0, rpitch = 9.0,
}
const EXTENDED := {
	tyaw = 0.0, hyaw = 6.0, lean = 11.0,
	grx = -0.10, gry = 1.10, grz = 0.47, gra = 0.0, gre = 0.0, glx = 0.10, gly = 1.10, glz = 0.47, gla = 0.0, gle = 0.0, ger = 0.25, gel = 0.25,
}


func _initialize() -> void:
	dir = "res://assets/characters/gunner/"
	model_name = "gunner"
	scene_name = "GunnerModel"
	scene_path = "res://scenes/player/gunner_model.tscn"
	animator = "res://scenes/player/gunner_animator.gd"
	guard = GUN_GUARD
	actions = ["shot_right", "shot_left", "reload", "heavy_shot", "dash"]
	super()


func add_attacks(lib: AnimationLibrary) -> void:
	lib.add_animation("shot_right", keyed(3.0, [key(0, "", {}), key(1.0, "out", EXTENDED),
		key(1.35, "out", { grz = 0.37, gry = 1.16, gre = 34.0, tyaw = -9.0, lean = 7.0 }), key(2.0, "io", EXTENDED), key(3.0, "io", GUN_GUARD)]))
	lib.add_animation("shot_left", keyed(3.0, [key(0, "", {}), key(1.0, "out", EXTENDED),
		key(1.35, "out", { glz = 0.37, gly = 1.16, gle = 34.0, tyaw = 9.0, lean = 7.0 }), key(2.0, "io", EXTENDED), key(3.0, "io", GUN_GUARD)]))
	# Both pistols flick open, drop to the hips for fresh rounds, and snap back up.
	lib.add_animation("reload", keyed(2.0, [key(0, "", EXTENDED),
		key(0.06, "out", { grz = 0.37, gry = 1.16, gre = 34.0, tyaw = -9.0 }),
		key(0.16, "out", { grx = -0.17, gry = 1.12, grz = 0.24, gre = 72.0, gra = -20.0, glx = 0.17, gly = 1.12, glz = 0.24, gle = 72.0, gla = 20.0, tyaw = 6.0, lean = 4.0, nod = 6.0 }),
		key(0.40, "io", { grx = -0.23, gry = 0.83, grz = 0.10, gre = -38.0, gra = -14.0, glx = 0.23, gly = 0.83, glz = 0.10, gle = -38.0, gla = 14.0, lean = 13.0, nod = 12.0, ger = 0.5, gel = 0.5 }),
		key(0.52, "io", { gry = 0.79, gly = 0.79 }), key(0.62, "io", { gry = 0.85, gly = 0.85 }),
		key(0.82, "out", { grx = -0.17, gry = 1.10, grz = 0.30, gre = 46.0, gra = 0.0, glx = 0.15, gly = 1.12, glz = 0.34, gle = 46.0, gla = 0.0, lean = 6.0, nod = 0.0, ger = 0.15, gel = 0.15 }),
		key(1.0, "io", GUN_GUARD), key(2.0, "io", GUN_GUARD)]))
	# Both pistols side by side, braced for the kick.
	lib.add_animation("heavy_shot", keyed(3.0, [key(0, "", {}),
		key(0.55, "out", { grx = -0.045, gry = 1.15, grz = 0.44, gra = 0.0, gre = 0.0, glx = 0.045, gly = 1.15, glz = 0.44, gla = 0.0, gle = 0.0, ger = 0.5, gel = 0.5, tyaw = 0.0, hyaw = 0.0, lean = 15.0, hy = -0.09, hz = 0.02, lz = 0.22, rz = -0.25, rpitch = 22.0, ry = 0.04 }),
		key(1.0, "io", { grz = 0.46, glz = 0.46, lean = 16.0 }),
		key(1.18, "out", { gry = 1.30, gly = 1.30, grz = 0.27, glz = 0.27, gre = 62.0, gle = 62.0, lean = -9.0, hz = -0.08, hy = -0.06, nod = -4.0 }),
		key(2.0, "io", { gry = 1.12, gly = 1.12, grz = 0.36, glz = 0.36, gre = 18.0, gle = 18.0, lean = 6.0, hz = -0.03 }), key(3.0, "io", GUN_GUARD)]))
	# Low and fast, with the pistols trailing behind.
	lib.add_animation("dash", keyed(2.0, [key(0, "", {}),
		key(0.25, "out", { hy = -0.17, hz = 0.06, lean = 40.0, nod = -14.0, tyaw = 0.0, hyaw = 0.0, grx = -0.30, gry = 0.86, grz = -0.16, gre = -30.0, gra = -165.0, glx = 0.30, gly = 0.86, glz = -0.16, gle = -30.0, gla = 165.0, ger = 0.3, gel = 0.3, lx = 0.09, ly = 0.07, lz = 0.33, lpitch = -8.0, rx = -0.09, ry = 0.17, rz = -0.42, rpitch = 62.0, ryaw = -4.0 }),
		key(0.80, "io", { hy = -0.19, lean = 42.0, rz = -0.45, ry = 0.13 }),
		key(1.0, "io", { hy = -0.12, lean = 20.0, ly = 0.0, lpitch = 0.0, rz = -0.32, ry = 0.05, rpitch = 30.0, nod = -4.0, gra = -40.0, gla = 40.0, grz = 0.05, glz = 0.05, grx = -0.26, glx = 0.26 }), key(2.0, "io", GUN_GUARD)]))


func idle(t: float) -> Dictionary:
	var p := guard.duplicate()
	var breath := sin(t * TAU)
	p.gry += 0.007 * breath
	p.gly += 0.007 * sin(t * TAU - 0.4)
	p.hy -= 0.006 + 0.006 * sin(t * TAU - 0.8)
	p.lean -= 1.2 * breath
	p.gre += 2.0 * sin(t * TAU - 0.6)
	p.gle += 2.0 * sin(t * TAU - 1.0)
	return p


func run_pose(t: float, direction: Vector2) -> Dictionary:
	# The sword's run moves the legs. Its own numbers for the sword are left out.
	var full := guard.merged({ gy = 0.0, bel = 0.0, baz = 0.0 })
	var own := guard
	guard = full
	var p := super(t, direction)
	guard = own
	p.tyaw = 12.0 * direction.x - 7.0 * sin(t * TAU)
	var bob := 0.014 * cos(t * TAU * 2.0 - 0.4) - 0.03
	p.gry += bob
	p.gly += bob
	p.grz += 0.035 * sin(t * TAU)
	p.glz -= 0.035 * sin(t * TAU)
	p.gre += 3.0 * sin(t * TAU * 2.0)
	p.gle += 3.0 * sin(t * TAU * 2.0)
	return p


func solve_arms(p: Dictionary, torso: Basis) -> void:
	for side in [["R", -1.0, "r"], ["L", 1.0, "l"]]:
		var n: String = side[0]
		var s: float = side[1]
		var k: String = side[2]
		var out: float = p["ge" + k]
		turn(b(n + "_Shoulder"), torso * Basis(Vector3.UP, -s * 0.22))
		var barrel := rot(p["g" + k + "a"], -p["g" + k + "e"])
		var forward := barrel * Vector3.BACK
		var up := barrel * Vector3.UP
		var hand := Basis(forward * s, up.cross(forward * s), up)
		var wrist := Vector3(p["g" + k + "x"] + p.hx, p["g" + k + "y"], p["g" + k + "z"] + p.hz) + hand * Vector3(-s * 0.062, 0.030, 0)
		var pole := rot(p.tyaw, 0) * Vector3(s * lerpf(0.35, 1.2, out), -1.0, -0.25)
		limb(b(n + "_UpperArm"), b(n + "_LowerArm"), b(n + "_Hand"), wrist, pole)
		turn(b(n + "_Hand"), hand)
		for finger in ["Index", "Middle", "Ring", "Little"]:
			var bends := [0.35, 0.75, 0.5] if finger == "Index" else [1.05, 1.35, 0.8]
			var curl := 0.0
			for i in 3:
				curl += bends[i]
				turn(b(n + "_" + finger + str(i + 1)), hand * Basis(Vector3.BACK, -s * curl))
		for i in 3:
			turn(b(n + "_Thumb" + str(i + 1)), hand * Basis(Vector3.BACK, -s * [0.7, 0.4, 0.1][i]) * Basis(Vector3.UP, s * 0.5))


func add_weapons(top: Node) -> void:
	for side in [["R", -1.0, "Right"], ["L", 1.0, "Left"]]:
		var s: float = side[1]
		var hand := BoneAttachment3D.new()
		hand.name = side[2] + "Hand"
		add(top, top, hand)
		hand.bone_name = "J_Bip_%s_Hand" % side[0]
		hand.use_external_skeleton = true
		hand.external_skeleton = NodePath("../Character/Skeleton3D")
		var pistol: Node3D = load("res://assets/weapons/pistol/pistol.glb").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		pistol.name = "Pistol"
		add(top, hand, pistol)
		pistol.transform = Transform3D(Basis(Vector3(0, -s, 0), Vector3(0, 0, 1), Vector3(-s, 0, 0)), Vector3(s * 0.062, -0.030, 0))
		var muzzle := Marker3D.new()
		muzzle.name = "Muzzle"
		add(top, hand, muzzle)
		muzzle.transform = pistol.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.056, -0.24))
