@tool
extends "res://assets/model_import.gd"
## Also sets up swinging hair and loose clothes, using the settings VRoid stored for the character.

## VRoid gave the hair no weight, which left it floating after quick moves.
const HAIR_WEIGHT := 0.6
## Keeps skirts hanging down during quick moves.
const SKIRT_WEIGHT := 2.0


func _post_import(scene: Node) -> Object:
	super(scene)
	var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D")[0]
	# Movement happens in physics steps, so the hair has to follow in the same steps.
	skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS
	var path := get_source_file().get_basename() + "_hair.json"
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))

	var hair := SpringBoneSimulator3D.new()
	hair.name = "Hair Physics"
	skeleton.add_child(hair)
	hair.owner = scene
	hair.setting_count = spec.hair.size()
	for i in spec.hair.size():
		var strand: Dictionary = spec.hair[i]
		hair.set_root_bone_name(i, strand.root)
		hair.set_end_bone_name(i, strand.end)
		# Lets the last bone of each strand swing too.
		hair.set_extend_end_bone(i, true)
		hair.set_end_bone_length(i, 0.05)
		hair.set_stiffness(i, strand.stiffness)
		hair.set_drag(i, strand.drag)
		hair.set_gravity(i, SKIRT_WEIGHT if "Skirt" in strand.root else HAIR_WEIGHT)
		hair.set_radius(i, strand.radius)
		hair.set_enable_all_child_collisions(i, true)
	for i in spec.colliders.size():
		var body: Dictionary = spec.colliders[i]
		var ball := SpringBoneCollisionSphere3D.new()
		ball.name = "Body%d" % i
		hair.add_child(ball)
		ball.owner = scene
		ball.bone_name = body.bone
		ball.radius = body.radius
		ball.position_offset = Vector3(body.offset[0], body.offset[1], body.offset[2])
	return scene
