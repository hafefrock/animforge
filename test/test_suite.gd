extends Node

const ProjectType := preload("res://scripts/animforge_project.gd")
const AssetPipelineType := preload("res://scripts/animforge_asset_pipeline.gd")
const TimelineType := preload("res://scripts/animforge_timeline.gd")

var _failures := PackedStringArray()
var _checks := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_project_identity()
	_test_project_format()
	_test_asset_pipeline()
	_test_timeline_production()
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

func _test_project_format() -> void:
	var model: AnimForgeProject = ProjectType.new()
	var document := model.new_document()
	var valid := model.validate_document(document)
	_check(bool(valid["ok"]), "default project document must validate")
	_check(int(document["format_version"]) == 1, "project format version must be one")
	_check((document["tracks"] as Array).size() == 4, "default project must contain four tracks")
	(document["assets"] as Array).append({"id": "sprite_01", "kind": "image", "path": "assets/sprite.png"})
	var save_result := model.save_document("user://animforge_test_project.json", document)
	_check(bool(save_result["ok"]), "valid project must save")
	var loaded := model.load_document("user://animforge_test_project.json")
	_check(bool(loaded["ok"]), "saved project must load")
	_check((loaded["document"]["assets"] as Array).size() == 1, "round-trip must preserve assets")
	var invalid := document.duplicate(true)
	(invalid["assets"] as Array)[0]["path"] = "/absolute/device/path.png"
	_check(not bool(model.validate_document(invalid)["ok"]), "absolute asset paths must be rejected")

func _test_asset_pipeline() -> void:
	var pipeline: AnimForgeAssetPipeline = AssetPipelineType.new()
	_check(pipeline.is_supported("hero.png"), "PNG must be supported")
	_check(pipeline.is_supported("hero.svg"), "SVG must be supported")
	_check(not pipeline.is_supported("hero.exe"), "unsupported files must be rejected")
	var asset := pipeline.create_asset("hero_sheet.png")
	asset["width"] = 256
	asset["height"] = 64
	var sliced := pipeline.slice_sprite_sheet(asset, 4, 1, "walk", 8)
	_check((sliced["clips"] as Array).size() == 1, "sprite slicing must create a clip")
	_check((sliced["clips"][0]["frames"] as Array).size() == 4, "4-column sheet must create four frames")
	_check(int(sliced["clips"][0]["fps"]) == 8, "sprite clip must preserve FPS")
	var relinked := pipeline.relink_asset(sliced, "renamed_sheet.png")
	_check(str(relinked["path"]) == "assets/renamed_sheet.png", "relink must keep asset paths relative")
	var procedural := pipeline.make_procedural_sheet("grid", 2, 2, 12)
	_check(str(procedural["license"]).contains("procedural"), "procedural sheet must include license metadata")

func _test_timeline_production() -> void:
	var timeline: AnimForgeTimeline = TimelineType.new()
	add_child(timeline)
	await get_tree().process_frame
	timeline.set_snap(true, 30)
	timeline.set_playhead(1.03)
	_check(is_equal_approx(timeline.playhead, 1.0333333), "timeline must snap to frame boundaries")
	timeline.add_property_keyframe("object / walk", "opacity", 0.5, "ease-in")
	_check((timeline.keyframe_data["object / walk"] as Array).size() == 1, "property keyframe must be stored")
	var clip := timeline.add_clip("object / walk", 1.0, 5.0, "walk")
	_check(timeline.trim_clip("object / walk", 0, 1.0, 4.0), "clip must be trimmable")
	_check(timeline.split_clip("object / walk", 0, 2.0), "clip must be splittable")
	_check((timeline.clips["object / walk"] as Array).size() == 2, "split must create two clips")
	_check(timeline.duplicate_clip("object / walk", 0), "clip must be duplicable")
	timeline.set_track_state("object / walk", "locked", true)
	_check(bool(timeline.track_meta["object / walk"]["locked"]), "track lock state must persist")
	timeline.copy_keyframes("object / walk")
	timeline.set_playhead(7.0)
	timeline.paste_keyframes("background")
	_check((timeline.keyframe_data["background"] as Array).size() == 1, "keyframes must support copy and paste")
	_check(timeline.toggle_onion_skin(), "onion skin must toggle on")
	_check(timeline.rename_track("dialog", "title"), "track must be renameable")
	timeline.queue_free()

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
	_check((instance.get("project_document")["tracks"][1]["keyframes"] as Array).size() == 1, "manual keyframe must sync into project JSON")
	instance.call("_on_undo_pressed")
	_check(not (timeline.get("extra_keys") as Dictionary).has("object / walk"), "undo must remove the latest keyframe snapshot")
	instance.call("_on_redo_pressed")
	_check((timeline.get("extra_keys") as Dictionary).has("object / walk"), "redo must restore the keyframe snapshot")
	instance.call("_on_generate_code")
	_check(str(instance.get("ai_output").text).contains("extends Node2D"), "AI assistant must produce an editable GDScript draft")
	instance.call("_on_apply_code")
	_check((timeline.get("extra_keys") as Dictionary).has("camera"), "applying a code draft must update the timeline")
	_check(str(instance.get("status_label").text).contains("camera keyframe"), "apply action must report a useful status")
	instance.call("_on_save_pressed")
	instance.call("_on_new_project")
	_check((timeline.get("extra_keys") as Dictionary).is_empty(), "new project must clear timeline extras")
	instance.call("_on_open_project")
	_check((timeline.get("extra_keys") as Dictionary).has("object / walk"), "open must restore saved timeline keyframes")

	instance.queue_free()
	await get_tree().process_frame

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
