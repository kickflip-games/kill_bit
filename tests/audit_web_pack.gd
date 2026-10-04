extends SceneTree
## Mount the Web PCK with its 4.6 runtime and use an absolute --script path.
## Validates active courses/solver/recorder and excludes FPS/tests/editor addons.
var files: Array[String] = []
func _initialize() -> void:
    call_deferred("audit")
func crawl(path: String) -> void:
    for file in DirAccess.get_files_at(path):
        files.append(path.path_join(file))
    for directory in DirAccess.get_directories_at(path):
        crawl(path.path_join(directory))
func audit() -> void:
    crawl("res://")
    var forbidden: Array[String] = []
    for file in files:
        if (file.begins_with("res://addons/") and not file.begins_with("res://addons/logger/")) or file.begins_with("res://scenes/general/debug_menu/") or file.begins_with("res://archive/") or file.begins_with("res://scenes/enemies/") or file.begins_with("res://scenes/weapons/") or file.begins_with("res://scenes/pickups/") or file.begins_with("res://scenes/FXs/") or file.begins_with("res://tests/") or file.begins_with("res://tools/"):
            forbidden.append(file)
    var expected := ResourceLoader.exists("res://levels/parkour/rooftop_trial.tscn") and ResourceLoader.exists("res://scenes/parkour/anchor_pull.gd") and ResourceLoader.exists("res://scenes/parkour/air_control.gd") and ResourceLoader.exists("res://scenes/parkour/run_recorder.gd") and ResourceLoader.exists("res://scenes/parkour/grapple_controller.tscn") and ResourceLoader.exists("res://levels/parkour/riptide.tscn") and ResourceLoader.exists("res://levels/parkour/switchyard.tscn") and ResourceLoader.exists("res://levels/parkour/parkour_trial.tscn")
    expected = expected and ResourceLoader.exists("res://levels/parkour/rooftop_city_district.tscn") and ResourceLoader.exists("res://levels/parkour/parkour_trial_city_scenery.tscn") and ResourceLoader.exists("res://levels/parkour/riptide_city_scenery.tscn") and ResourceLoader.exists("res://levels/parkour/switchyard_city_scenery.tscn") and ResourceLoader.exists("res://scenes/parkour/city_roof.tres") and ResourceLoader.exists("res://scenes/parkour/city_sky.tres")
    expected = expected and ResourceLoader.exists("res://levels/parkour/MainCityRun.tscn") and ResourceLoader.exists("res://scenes/parkour/city_checkpoint.gd")
    var city_runtime_instances := false
    if expected:
        var packed = load("res://levels/parkour/MainCityRun.tscn") as PackedScene
        if packed:
            var city = packed.instantiate()
            city_runtime_instances = city != null and city.has_node("Player") and city.has_node("FinishGate") and city.checkpoint_paths.size() == 6
            if city:
                # This offline probe never enters the tree. HUD constructs its
                # mobile Control eagerly but parents it only in _ready(), so
                # the probe must free that detached allocation explicitly.
                var hud := city.get_node_or_null("Player/Hud")
                if hud:
                    var controls := hud.get("mobile_controls") as Node
                    if controls and controls.get_parent() == null:
                        controls.free()
                        hud.set("mobile_controls", null)
                city.free()
    print("VEILRUN_PACK_AUDIT ",JSON.stringify({"resource_files":files.size(),"forbidden":forbidden,"all_courses_and_grapple":expected,"city_runtime_instances_without_editor_addons":city_runtime_instances,"application_name":ProjectSettings.get_setting("application/config/name")}))
    var sound = root.get_node("SoundManager")
    for child in sound.get_children():
        if child is AudioStreamPlayer:
            child.stop()
            child.stream = null
    if current_scene:
        current_scene.queue_free()
    await process_frame
    await process_frame
    OS.delay_msec(150)
    quit(0 if forbidden.is_empty() and expected and city_runtime_instances else 1)
