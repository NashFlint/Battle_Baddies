extends SceneTree
## Photographs a character with their weapon, using the game's own renderer.
## Usage: godot --path . --audio-driver Dummy --script concepts/source/take_portrait.gd -- <player or gunner>
## Writes a full-body picture with a transparent background, and the round HUD icon.

const SIZE := 2400
const VIEW_ANGLE := 20.0
## The part of the picture used for the icon, as shares of its width.
const ICON_CENTERS := { player = Vector2(0.47, 0.315), gunner = Vector2(0.5, 0.3) }
const ICON_WIDTH := 0.225
const ICON_SIZE := 376


var _character: String
var _folder: String


func _initialize() -> void:
	_character = OS.get_cmdline_user_args()[0]
	_folder = "res://assets/characters/%s/portraits/" % _character
	run()


func run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)

	var model: Node = load("res://scenes/player/%s_model.tscn" % _character).instantiate()
	model.set_script(null)
	model.get_node("AnimationTree").active = false
	view.add_child(model)
	model.get_node("Animations").play("idle")

	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.4
	view.add_child(world)

	const CENTER := Vector3(0, 0.85, 0)
	var direction := Vector3(0, 0.06, 1).rotated(Vector3.UP, deg_to_rad(VIEW_ANGLE)).normalized()
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.fov = 25.0
	camera.look_at_from_position(CENTER + direction * 5.0, CENTER)
	camera.make_current()
	var light := DirectionalLight3D.new()
	view.add_child(light)
	light.shadow_enabled = true
	light.look_at_from_position(direction.rotated(Vector3.UP, 0.6) + Vector3(0, 0.8, 0), Vector3.ZERO)

	# Gives the hair time to settle.
	for i in 90:
		await process_frame
	await RenderingServer.frame_post_draw
	var photo := view.get_texture().get_image()
	photo.convert(Image.FORMAT_RGBA8)
	_save_icon(photo)
	var used := photo.get_used_rect().grow(24).intersection(Rect2i(0, 0, SIZE, SIZE))
	photo.get_region(used).save_png(_folder + "full_body.png")
	print("saved ", used)
	quit()


## Places the photo on the HUD's sky-blue circle.
func _save_icon(photo: Image) -> void:
	var width := int(ICON_WIDTH * SIZE)
	var corner := Vector2i(ICON_CENTERS[_character] * SIZE) - Vector2i.ONE * width / 2
	var face := photo.get_region(Rect2i(corner, Vector2i.ONE * width))
	face.resize(ICON_SIZE, ICON_SIZE, Image.INTERPOLATE_LANCZOS)
	var icon := Image.create(ICON_SIZE, ICON_SIZE, false, Image.FORMAT_RGBA8)
	var radius := ICON_SIZE / 2.0
	for y in ICON_SIZE:
		for x in ICON_SIZE:
			var spot := Vector2(x + 0.5, y + 0.5)
			var glow := spot.distance_to(Vector2(radius, ICON_SIZE * 0.35)) / radius
			var sky := Color("bff0ee").lerp(Color("4c9fc0"), clampf(glow, 0.0, 1.0))
			var color := sky.blend(face.get_pixel(x, y))
			color.a = clampf(radius - spot.distance_to(Vector2(radius, radius)) + 0.5, 0.0, 1.0)
			icon.set_pixel(x, y, color)
	icon.save_png(_folder + "hud_icon.png")
