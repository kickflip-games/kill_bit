extends SceneTree
## Fresh Compatibility snapshots. Static desktop views do not establish play FPS.
const Settings = preload("res://scenes/parkour/presentation_settings.gd")
const VIEWS := [
	{"name":"01_eaves", "position":Vector3(0,29,12), "target":Vector3(-4,26,-75)},
	{"name":"02_chimneys", "position":Vector3(0,34,-278), "target":Vector3(0,33,-390)},
	{"name":"03_blackglass", "position":Vector3(0,39,-500), "target":Vector3(0,13,-690)},
	{"name":"04_underway", "position":Vector3(0,14,-795), "target":Vector3(0,12,-935)},
	{"name":"05_bell_turn", "position":Vector3(0,20,-1070), "target":Vector3(48,27,-1125)},
	{"name":"06_high_ward", "position":Vector3(130,35,-1130), "target":Vector3(199,85,-1224)},
	{"name":"07_final_send", "position":Vector3(130,77,-1340), "target":Vector3(130,53,-1658)},
]

func _initialize() -> void:
	call_deferred("render_views")

func render_views() -> void:
	var original_strength: float = Settings.effects_strength
	Settings.effects_strength = 0.0
	root.size = Vector2i(1280, 720)
	var course = load("res://levels/parkour/MainCityRun.tscn").instantiate()
	course.clock.save_path = "user://main_city_render_%d.cfg" % OS.get_process_id()
	root.add_child(course)
	current_scene = course
	await physics_frame
	course.set_physics_process(false)
	course.player.set_physics_process(false)
	load("res://tests/audio_test_cleanup.gd").stop_voices(self)
	DirAccess.make_dir_recursive_absolute("res://build/main_city_previews")
	for i in range(150):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/main_city_previews/00_ready_hud.png")
	course.player.hud.hide()
	for child in course.get_children():
		if child is CanvasLayer:
			child.hide()
	var camera := Camera3D.new()
	camera.fov = 75
	camera.far = 700
	course.add_child(camera)
	camera.make_current()
	for view in VIEWS:
		camera.global_position = view.position
		camera.look_at(view.target)
		for i in range(120):
			await process_frame
		await RenderingServer.frame_post_draw
		var path: String = "res://build/main_city_previews/%s.png" % view.name
		var error := root.get_texture().get_image().save_png(path)
		print("MAIN_CITY_RENDER ", JSON.stringify({"view":view.name,"save_error":error,
			"path":ProjectSettings.globalize_path(path),
			"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			"triangles":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			"fps":Performance.get_monitor(Performance.TIME_FPS)}))
	Settings.effects_strength = original_strength
	root.get_node("GameManager").player = null
	load("res://tests/audio_test_cleanup.gd").stop_voices(self)
	course.queue_free()
	current_scene = null
	await process_frame
	await process_frame
	load("res://tests/audio_test_cleanup.gd").drain_mixer()
	quit()
