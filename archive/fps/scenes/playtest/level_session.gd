extends CanvasLayer

const UI = preload("res://scenes/playtest/playtest_ui.gd")
var player: CharacterBody3D
var elapsed := 0.0
var enemies: Array[Node] = []
var objective: Label
var beat_square: ColorRect
var beat_label: Label
var exit: Area3D
var finished := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	var scene := get_tree().current_scene
	scene.process_mode = Node.PROCESS_MODE_PAUSABLE
	scene.set_process(false)
	scene.set_process_input(false)
	EnemyDirector.process_mode = Node.PROCESS_MODE_DISABLED
	GameManager.kill_count = 0
	player = get_tree().get_first_node_in_group("player")
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.beat_dash_mode = true
	player.air_dash_enabled = false
	player.set_collision_mask_value(2, false)
	player.camera.current = true
	player.camera.rotation.x = 0.0
	if DebugFlyCamera.is_active():
		DebugFlyCamera.toggle()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if scene.is_ancestor_of(enemy):
			enemies.append(enemy)
			enemy.stagger_visuals_enabled = false
			enemy.unstagger()
			enemy.process_mode = Node.PROCESS_MODE_PAUSABLE
	if not player.gameplay_active:
		player.hud._on_start_pressed()
	player.hud.gun_control.hide()
	player.hud.ammo_label.hide()
	player.hud.show_beat_debug = false
	player.health.died.connect(GameFlow.retry_stage)
	var legacy_overlay := scene.get_node_or_null("TrialOverlay")
	if legacy_overlay:
		legacy_overlay.hide()
	exit = scene.get_node_or_null("ExitTrigger")
	if exit and GameFlow.STAGES[GameFlow.stage_index].goal == "clear_exit":
		exit.set_deferred("monitoring", false)
	# Lower the old cover blocks for the introductory playtest room.
	if GameFlow.stage_index == 0:
		for name in ["TraversalCoverWest", "TraversalCoverCenter", "TraversalCoverEast", "TraversalCoverNorth"]:
			var cover := scene.get_node_or_null(name) as CSGBox3D
			if cover:
				cover.position.y = -0.5
				cover.size.y = 1.0
	_build_hud()
	GameManager.kill_registered.connect(_update_objective)
	_update_objective()

func _build_hud() -> void:
	var header := VBoxContainer.new()
	header.position = Vector2(20, 42)
	header.size = Vector2(1000, 100)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(header)
	header.add_child(UI.label("%d / %d  ·  %s" % [GameFlow.stage_index + 1, GameFlow.STAGES.size(), GameFlow.STAGES[GameFlow.stage_index].title], 24))
	var stage_hint: String = GameFlow.STAGES[GameFlow.stage_index].hint
	if player.hud.mobile_controls.enabled:
		stage_hint = stage_hint.replace("Left click", "Tap DASH")
	header.add_child(UI.label(stage_hint, 18))
	objective = UI.label("", 18)
	header.add_child(objective)
	var cue := Control.new()
	cue.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	cue.position -= Vector2(90, 86)
	cue.size = Vector2(180, 72)
	cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cue)
	beat_square = ColorRect.new()
	beat_square.position = Vector2(78, 0)
	beat_square.size = Vector2(24, 24)
	cue.add_child(beat_square)
	beat_label = UI.label("ON THE BEAT", 16)
	beat_label.position = Vector2(0, 32)
	beat_label.size = Vector2(180, 28)
	beat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cue.add_child(beat_label)

func _process(delta: float) -> void:
	if finished or get_tree().paused or not player.gameplay_active:
		return
	elapsed += delta
	GameFlow.run_seconds += delta
	if player.global_position.y < -5.0:
		GameFlow.retry_stage()
	var offset: float = SoundManager.nearest_beat_offset(SoundManager.song_position())
	var pulse := absf(offset) < 0.09
	beat_square.color = Color.WHITE if pulse else Color(0.28, 0.28, 0.28)
	beat_square.scale = Vector2.ONE * (1.2 if pulse else 1.0)
	beat_label.text = ("TAP DASH" if player.hud.mobile_controls.enabled else "CLICK NOW") if pulse else "ON THE BEAT"
	if player.weapon.is_attack_armed():
		beat_label.text = "QUEUED"
	elif player.weapon.timing_feedback_active() and player.weapon.last_timing_result == "MISS":
		beat_label.text = "WAIT FOR BEAT"

func _update_objective() -> void:
	var remaining := 0
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.is_dead:
			remaining += 1
	var goal: String = GameFlow.STAGES[GameFlow.stage_index].goal
	var controls_hint := "II pause" if player.hud.mobile_controls.enabled else "R retry  ·  Esc pause"
	objective.text = ("REACH EXIT" if goal == "exit" else "%d ENEMIES LEFT" % remaining) + "  ·  " + controls_hint
	if remaining == 0 and goal == "clear_exit":
		exit.set_deferred("monitoring", true)
		objective.text = "ROOM CLEAR — FIND EXIT"
	elif remaining == 0 and goal == "clear":
		GameFlow.complete_stage()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R or event.keycode == KEY_F5:
			GameFlow.retry_stage()

func show_result(final: bool) -> void:
	finished = true
	player.gameplay_active = false
	player.hud.game_started = false
	player.hud.mobile_controls.set_active(false)
	player.hud.combo_meter.set_active(false)
	player.hud.speedlines.hide()
	player.hud.pause_screen.hide()
	player.hud.is_paused = false
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	SoundManager.play_sfx(SoundManager.SFX_WIN)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.8)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme = UI.theme()
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	column.add_child(UI.label("PLAYTEST COMPLETE" if final else "STAGE CLEAR", 38))
	column.add_child(UI.label("%s  ·  %.2f seconds  ·  %d retries" % [GameFlow.STAGES[GameFlow.stage_index].title, elapsed, GameFlow.stage_deaths]))
	if final:
		column.add_child(UI.label("Run time %.2f seconds  |  %d kills  |  %d retries" % [GameFlow.run_seconds, GameFlow.kills, GameFlow.deaths]))
		column.add_child(UI.label("Was the beat readable?\nWhich room felt best? Where did movement feel awkward?", 18))
	var next := UI.button("PLAY AGAIN" if final else "NEXT STAGE", func(): GameFlow.start_run() if final else GameFlow.next_stage())
	column.add_child(next)
	column.add_child(UI.button("RETRY THIS STAGE", GameFlow.retry_stage))
	column.add_child(UI.button("MAIN MENU", GameFlow.return_to_menu))
	next.grab_focus()
