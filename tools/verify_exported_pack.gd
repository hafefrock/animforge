extends SceneTree

var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	_check(ProjectSettings.get_setting("application/config/name") == "AnimForge", "exported identity")
	_check(ResourceLoader.exists("res://scenes/main.tscn"), "exported main scene")
	_check(ResourceLoader.exists("res://scripts/animforge_stage.gd"), "procedural stage script")
	_check(ResourceLoader.exists("res://scripts/animforge_timeline.gd"), "timeline script")
	_check(not ResourceLoader.exists("res://test/test_suite.tscn"), "test scene excluded")
	_check(not ResourceLoader.exists("res://tools/capture_native.gd"), "native capture tool excluded")

	var packed := load("res://scenes/main.tscn") as PackedScene
	_check(packed != null, "main scene loads from pack")
	if packed != null:
		var main := packed.instantiate()
		root.add_child(main)
		await process_frame
		await process_frame
		_check(main.get("stage") != null, "pack boots procedural stage")
		_check(main.get("timeline") != null, "pack boots timeline")
		_check(main.get("ai_output") != null, "pack boots code assistant")
		main.call("_on_playhead_changed", 5.0)
		var stage: Node = main.get("stage") as Node
		_check(is_equal_approx(float(stage.get("playhead")), 5.0), "pack scrubbing updates preview")
		main.call("_on_add_keyframe")
		var timeline: Node = main.get("timeline") as Node
		_check((timeline.get("extra_keys") as Dictionary).has("object / walk"), "pack stores manual keyframes")
		main.queue_free()
		await process_frame

	if _failures.is_empty():
		print("[exported-pack] PASS: identity, editor scene, procedural preview, timeline, code assistant")
		quit(0)
	else:
		for failure: String in _failures:
			push_error("[exported-pack] " + failure)
		quit(1)

func _check(condition: bool, context: String) -> void:
	if not condition and context not in _failures:
		_failures.append(context)
