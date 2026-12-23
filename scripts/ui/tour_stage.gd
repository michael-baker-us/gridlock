class_name TourStage
extends SubViewport
## Small, isolated 3D scenes. The road camera, weather and simulation stay put.
var lens := Camera3D.new()

func setup(backdrop: Color, elevation: float) -> void:
	own_world_3d = true
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = backdrop
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("#ecf5ff")
	sky.ambient_light_energy = 0.52
	lens.environment = sky
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.rotation_degrees.x = -elevation
	add_child(lens)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_color = Color("#fff1d5")
	sun.light_energy = 0.95
	add_child(sun)

func frame(rect: Rect2, height: float, focus: Vector3) -> void:
	# Keep the render cost bounded on Retina phones.
	var pixels := Vector2i((rect.size * minf(2.0, 800.0 / rect.size.x)).round())
	if pixels != size: size = pixels
	lens.size = height
	lens.position = focus + lens.basis.z * (height + 40.0)

func batch(town: Town, group: Node3D) -> void:
	var parts: Array[MeshInstance3D] = []
	parts.assign(group.find_children("*", "MeshInstance3D", true, false))
	town._colored_batch(group, parts)
