extends Node3D

@onready var player: CharacterBody3D = $PlayerSpawn/Player
@onready var stopwatch: Label = $TrialOverlay/Stopwatch

@export var direct_hook_mode := true

var elapsed := 0.0

func _ready() -> void:
	GameManager.kill_count = 0
	EnemyDirector.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().paused = false
	Engine.time_scale = 1.0
	if DebugFlyCamera.is_active():
		DebugFlyCamera.toggle()
	player.camera.current = true
	if direct_hook_mode:
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if not enemy is BaseEnemy:
				continue
			enemy.health.max_health = 999
			enemy.health.current_health = 999
			enemy.stagger_duration = 3600.0
			enemy.stagger_visuals_enabled = false
			enemy.stagger()
			enemy.get_node("Hurtbox").set_deferred("monitoring", false)
			if enemy is EnemyShooter:
				enemy.can_shoot = false
	call_deferred("_start_trial")

func _exit_tree() -> void:
	GameManager.player = null
	EnemyDirector.process_mode = Node.PROCESS_MODE_INHERIT

func _start_trial() -> void:
	player.get_node("Hud")._on_start_pressed()
	if direct_hook_mode:
		var hud := player.get_node("Hud")
		hud.show_beat_debug = true
		hud.gun_control.hide()
		hud.ammo_label.hide()

func _process(delta: float) -> void:
	if player.gameplay_active and not get_tree().paused:
		elapsed += delta
		stopwatch.text = "%05.2f  |  F5 restart" % elapsed

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F5:
		get_tree().paused = false
		get_tree().reload_current_scene()
