extends Node3D

@export var challenge_name := "Hook traversal"
@export_multiline var route_hint := "Follow the numbered enemies to EXIT."
@export var combat_room := false
@export var allow_air_dash := false
@export var show_debug := true

@onready var player = $PlayerSpawn/Player
@onready var stopwatch: Label = $TrialOverlay/Stopwatch
var elapsed := 0.0
var restarting := false

func _ready() -> void:
	GameManager.kill_count = 0
	EnemyDirector.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().paused = false
	Engine.time_scale = 1.0
	if DebugFlyCamera.is_active():
		DebugFlyCamera.toggle()
	player.camera.current = true
	player.traversal_test_mode = true
	player.set_collision_mask_value(2, false)
	player.air_dash_enabled = allow_air_dash
	for enemy in $Anchors.get_children():
		if not enemy is BaseEnemy:
			continue
		enemy.traversal_anchor = true
		enemy.corpse_hook_grace = 2.0
		enemy.stagger_duration = 3600.0
		enemy.health.max_health = 2
		enemy.health.current_health = 2
		enemy.get_node("Hurtbox").set_deferred("monitoring", false)
		if not combat_room:
			enemy.stagger()
		if enemy is EnemyShooter:
			enemy.fire_rate = 3.0
			enemy.burst_count = 1
			enemy.can_shoot = combat_room
	player.health.died.connect(restart)
	call_deferred("_start_trial")

func _start_trial() -> void:
	player.weapon.current_ammo = player.weapon.max_ammo
	player.weapon.ammo_changed.emit(player.weapon.current_ammo, player.weapon.max_ammo)
	player.hud._on_start_pressed()
	player.hud.show_beat_debug = false
	$TrialOverlay/Hint.text = route_hint + "\nWASD move  |  Space jump" + (" / air dash" if allow_air_dash else "") + "  |  RMB hook / release  |  LMB shoot\nF5 restart  |  1–5 select room"
	$TrialOverlay.visible = show_debug

func _exit_tree() -> void:
	GameManager.player = null
	EnemyDirector.process_mode = Node.PROCESS_MODE_INHERIT

func _process(delta: float) -> void:
	if not player.gameplay_active or get_tree().paused:
		return
	elapsed += delta
	# Fallback for falling beyond the visible lava area's bounds.
	if player.global_position.y < -5.0:
		restart()
	var target := "none"
	if is_instance_valid(player.weapon.aim_assist_target):
		target = player.weapon.aim_assist_target.name
	stopwatch.text = "%s  |  %05.2f  |  target: %s" % [challenge_name, elapsed, target]

func restart() -> void:
	if GameFlow.active:
		GameFlow.retry_stage()
		return
	if restarting:
		return
	restarting = true
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().call_deferred("reload_current_scene")

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F5:
		restart()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_5:
		var rooms := ["traversal_01_basic_hook", "traversal_02_hook_dash", "traversal_03_hook_chain", "traversal_04_vertical", "traversal_05_gauntlet"]
		get_tree().paused = false
		get_tree().call_deferred("change_scene_to_file", "res://levels/traversal_tests/%s.tscn" % rooms[event.keycode - KEY_1])
