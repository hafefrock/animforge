extends Node

var _failures := PackedStringArray()
var _checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_project_identity()
	await _test_editor_scene()
	if _failures.is_empty():
		print("[animforge-tests] PASS: %d checks" % _checks)
		get_tree().quit(0)
		return
	for failure: String in _failures:
		push_error("[animforge-tests] " + failure)
	print("[animforge-tests] FAIL: %d failures across %d checks" % [_failures.size(), _checks])
	get_tree().quit(1)

func _test_project_identity() -> void:
	_check(ProjectSettings.get_setting("application/config/name") == "AnimForge", "project identity must be AnimForge")
	_check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/main.tscn", "main scene must point to the editor")
	_check(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand", "editor viewport must fill portrait and desktop surfaces")
	_check(not bool(ProjectSettings.get_setting("application/boot_splash/show_image")), "generic image splash must be disabled")

func _test_editor_scene() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	_check(packed != null, "AnimForge editor scene must load")
	if packed == null:
		return
	var instance := packed.instantiate()
	get_tree().root.add_child(instance)
	await get_tree().process_frame
	await get_tree().process_frame

	_check(instance.get("stage") != null, "editor must create a procedural preview stage")
	_check(instance.get("timeline") != null, "editor must create a timeline")
	_check(instance.get("ai_output") != null, "editor must create the code assistant output")
	var stage: Node = instance.get("stage") as Node
	var timeline: Node = instance.get("timeline") as Node
	_check(stage.get("duration") == 12.0, "preview duration must default to 12 seconds")
	_check(stage.get("example_scene") == false, "editor must start with an empty canvas")
	_check(timeline.get("track_names").size() == 4, "timeline must expose four editing tracks")

	instance.call("_on_playhead_changed", 5.0)
	_check(is_equal_approx(float(stage.get("playhead")), 5.0), "scrubbing must move the preview playhead")
	instance.call("_on_add_keyframe")
	_check((timeline.get("extra_keys") as Dictionary).has("object / walk"), "manual keyframe must be stored on the object track")
	instance.call("_on_generate_code")
	_check(str(instance.get("ai_output").text).contains("extends Node2D"), "AI assistant must produce an editable GDScript draft")
	instance.call("_on_apply_code")
	_check((timeline.get("extra_keys") as Dictionary).has("camera"), "applying a code draft must update the timeline")
	_check(str(instance.get("status_label").text).contains("camera keyframe"), "apply action must report a useful status")

	instance.queue_free()
	await get_tree().process_frame

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
