extends SceneTree
## Photographs the arena floor from above for the panel behind the HUD.
## Usage: godot --path . --audio-driver Dummy --script concepts/source/build_hud_background.gd

const OUT := "res://assets/ui/celestial/hud_stone.png"
## The bottom edge sits below the window, so the panel looks like a tab.
## Size on the HUD, how sharp the picture is, and the part of the floor it shows.
const PANEL := Vector2(440, 140)
const SHARPNESS := 4
const FLOOR_CENTER := Vector2(0, 11.6)
const FLOOR_WIDTH := 9.8
const CORNER := 18.0
const EDGE_DARK := Color("14183a")
const EDGE_LIGHT := Color("aebfe8")


func _initialize() -> void:
	run()


func run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(PANEL) * SHARPNESS
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
	view.add_child(arena)
	for type in ["GPUParticles3D", "CPUParticles3D"]:
		for sparkles in arena.find_children("*", type, true, false):
			sparkles.hide()
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = FLOOR_WIDTH
	camera.position = Vector3(FLOOR_CENTER.x, 10, FLOOR_CENTER.y)
	camera.rotation_degrees.x = -90.0
	camera.make_current()
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGBA8)
	_shape(picture)
	picture.save_png(OUT)
	print("saved ", picture.get_size())
	quit()


## Rounds the corners and gives the slab the dark gap and light edge of the stones.
func _shape(picture: Image) -> void:
	var half := PANEL / 2.0
	for y in picture.get_height():
		for x in picture.get_width():
			var spot := (Vector2(x, y) + Vector2.ONE * 0.5) / SHARPNESS - half
			var q := spot.abs() - half + Vector2.ONE * CORNER
			var edge := q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - CORNER
			if edge < -6.0:
				continue
			var color := picture.get_pixel(x, y)
			color = color.lerp(EDGE_LIGHT, clampf((edge + 5.0) * SHARPNESS, 0.0, 1.0))
			color = color.lerp(EDGE_DARK, clampf((edge + 3.0) * SHARPNESS, 0.0, 1.0))
			color.a = clampf(-edge * SHARPNESS, 0.0, 1.0)
			picture.set_pixel(x, y, color)
