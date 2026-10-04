extends Node

const MENU = "res://scenes/playtest/main_menu.tscn"
const SESSION = preload("res://scenes/playtest/level_session.gd")
const STAGES = [
	{"path": "res://levels/MainTestingLevel.tscn", "title": "FIRST BLOOD", "goal": "clear_exit", "hint": "Aim at an enemy. Left click when the square flashes. Clear the room, then find EXIT."},
	{"path": "res://levels/traversal_tests/traversal_01_basic_hook.tscn", "title": "CROSS THE GAP", "goal": "exit", "hint": "Jump toward anchor 1. Dash through it on the beat and land safely."},
	{"path": "res://levels/traversal_tests/traversal_02_hook_dash.tscn", "title": "KEEP MOMENTUM", "goal": "exit", "hint": "Dash through anchor 1. Keep moving toward the landing platform."},
	{"path": "res://levels/traversal_tests/traversal_03_hook_chain.tscn", "title": "CHAIN REACTION", "goal": "exit", "hint": "Aim at 1, then 2, then 3. Use the next beat to launch the next dash."},
	{"path": "res://levels/traversal_tests/traversal_04_vertical.tscn", "title": "UPWARD", "goal": "exit", "hint": "Face the elevated enemies. Chain them to reach the top. Ledges let you recover."},
	{"path": "res://levels/traversal_tests/traversal_05_gauntlet.tscn", "title": "RUN THE GAUNTLET", "goal": "exit", "hint": "Dash through enemies on the beat. Land, turn, and keep the chain going."},
	{"path": "res://levels/box_arena.tscn", "title": "THE BOX", "goal": "clear", "hint": "Clear the arena. Use enemies to cross the room and avoid the spikes."},
]

var active := false
var practice := false
var stage_index := 0
var stage_deaths := 0
var deaths := 0
var kills := 0
var run_seconds := 0.0
var transitioning := false
var stage_complete := false
var results: Array[Dictionary] = []
var _load_token := 0
var session: Node = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Log.current_log_level = Log.LogLevel.INFO
	GameManager.kill_registered.connect(_on_kill)

func start_run(index: int = 0, practice_only: bool = false) -> void:
	if transitioning:
		return
	active = true
	practice = practice_only
	stage_index = clampi(index, 0, STAGES.size() - 1)
	stage_deaths = 0
	deaths = 0
	kills = 0
	run_seconds = 0.0
	results.clear()
	SoundManager.music_player.play()
	SoundManager._last_song_position = 0.0
	_queue_load_stage()

func _queue_load_stage() -> void:
	transitioning = true
	stage_complete = false
	call_deferred("_load_stage")

func _load_stage() -> void:
	if not active:
		return
	transitioning = true
	stage_complete = false
	session = null
	_load_token += 1
	var token := _load_token
	get_tree().paused = false
	Engine.time_scale = 1.0
	var error := get_tree().change_scene_to_file(STAGES[stage_index].path)
	if error != OK:
		push_error("Could not load playtest stage: " + STAGES[stage_index].path)
		return_to_menu()
		return
	# Scene changes finish at the end of the frame; configure after _ready runs.
	await get_tree().process_frame
	await get_tree().process_frame
	if token != _load_token or not active:
		return
	session = SESSION.new()
	session.name = "PlaytestSession"
	get_tree().current_scene.add_child(session)
	transitioning = false

func retry_stage() -> void:
	if not active or transitioning:
		return
	if stage_complete and not results.is_empty():
		results.pop_back()
	stage_deaths += 1
	deaths += 1
	_queue_load_stage()

func complete_stage() -> void:
	if not active or transitioning or stage_complete or not is_instance_valid(session):
		return
	stage_complete = true
	results.append({"title": STAGES[stage_index].title, "seconds": session.elapsed, "retries": stage_deaths})
	session.show_result(practice or stage_index == STAGES.size() - 1)

func next_stage() -> void:
	if not stage_complete or transitioning:
		return
	stage_index += 1
	stage_deaths = 0
	_queue_load_stage()

func return_to_menu() -> void:
	_load_token += 1
	active = false
	transitioning = false
	stage_complete = false
	session = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameManager.player = null
	SoundManager.music_player.stop()
	get_tree().call_deferred("change_scene_to_file", MENU)

func _on_kill() -> void:
	if active and not transitioning and not stage_complete:
		kills += 1
