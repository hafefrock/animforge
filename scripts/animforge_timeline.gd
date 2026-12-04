extends Control
class_name AnimForgeTimeline

signal playhead_changed(value: float)
signal keyframe_added(track_name: String, value: float)

const CYAN := Color("5ee7d4")
const PURPLE := Color("9b8cff")
const ORANGE := Color("ffb86b")
const TEXT := Color("eaf2ff")
const MUTED := Color("91a4bd")
const PANEL := Color("111a2a")

var duration := 12.0
var playhead := 2.8
var dragging := false
var extra_keys: Dictionary = {}
var track_names := ["camera", "object / walk", "background", "dialog"]
var track_meta: Dictionary = {}
var keyframe_data: Dictionary = {}
var clips: Dictionary = {}
var clipboard: Array = []
var snap_enabled := true
var snap_fps := 30
var timeline_zoom := 1.0
var onion_skin_enabled := false

func _ready() -> void:
	custom_minimum_size = Vector2(420.0, 184.0)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for track_name in track_names:
		track_meta[track_name] = {"locked": false, "hidden": false, "solo": false, "muted": false}
		keyframe_data[track_name] = []
		clips[track_name] = []
	queue_redraw()

func set_playhead(value: float) -> void:
	playhead = _snap_time(clampf(value, 0.0, duration))
	queue_redraw()

func add_keyframe(track_name: String = "object / walk") -> void:
	if not track_meta.has(track_name):
		add_track(track_name, "custom")
	var time := _snap_time(playhead)
	if not extra_keys.has(track_name):
		extra_keys[track_name] = []
	(extra_keys[track_name] as Array).append(time)
	(keyframe_data[track_name] as Array).append({"time": time, "property": "transform", "value": {}, "easing": "linear"})
	keyframe_added.emit(track_name, time)
	queue_redraw()

func add_track(track_name: String, track_type: String = "custom") -> void:
	if track_names.has(track_name):
		return
	track_names.append(track_name)
	track_meta[track_name] = {"locked": false, "hidden": false, "solo": false, "muted": false, "type": track_type}
	keyframe_data[track_name] = []
	clips[track_name] = []
	queue_redraw()

func rename_track(old_name: String, new_name: String) -> bool:
	if not track_names.has(old_name) or new_name.strip_edges().is_empty() or track_names.has(new_name):
		return false
	var index := track_names.find(old_name)
	track_names[index] = new_name
	track_meta[new_name] = track_meta[old_name]
	keyframe_data[new_name] = keyframe_data[old_name]
	clips[new_name] = clips[old_name]
	track_meta.erase(old_name)
	keyframe_data.erase(old_name)
	clips.erase(old_name)
	if extra_keys.has(old_name):
		extra_keys[new_name] = extra_keys[old_name]
		extra_keys.erase(old_name)
	queue_redraw()
	return true

func set_track_state(track_name: String, state: String, value: bool) -> void:
	if track_meta.has(track_name):
		(track_meta[track_name] as Dictionary)[state] = value
		queue_redraw()

func add_property_keyframe(track_name: String, property: String, value, easing: String = "linear") -> void:
	if not track_meta.has(track_name):
		add_track(track_name)
	var time := _snap_time(playhead)
	(keyframe_data[track_name] as Array).append({"time": time, "property": property, "value": value, "easing": easing})
	if not extra_keys.has(track_name):
		extra_keys[track_name] = []
	(extra_keys[track_name] as Array).append(time)
	keyframe_added.emit(track_name, time)
	queue_redraw()

func add_clip(track_name: String, start: float, end: float, clip_name: String = "clip") -> Dictionary:
	if not track_meta.has(track_name):
		add_track(track_name)
	var clip := {"name": clip_name, "start": _snap_time(start), "end": _snap_time(maxf(end, start)), "selected": true}
	(clips[track_name] as Array).append(clip)
	queue_redraw()
	return clip

func trim_clip(track_name: String, index: int, start: float, end: float) -> bool:
	if not clips.has(track_name) or index < 0 or index >= (clips[track_name] as Array).size():
		return false
	var clip: Dictionary = clips[track_name][index]
	clip["start"] = _snap_time(start)
	clip["end"] = _snap_time(maxf(end, start))
	queue_redraw()
	return true

func split_clip(track_name: String, index: int, at: float) -> bool:
	if not clips.has(track_name) or index < 0 or index >= (clips[track_name] as Array).size():
		return false
	var source: Dictionary = clips[track_name][index]
	var split_time := _snap_time(at)
	if split_time <= float(source["start"]) or split_time >= float(source["end"]):
		return false
	var second := source.duplicate(true)
	second["start"] = split_time
	second["name"] = str(source["name"]) + "_split"
	source["end"] = split_time
	(clips[track_name] as Array).insert(index + 1, second)
	queue_redraw()
	return true

func duplicate_clip(track_name: String, index: int) -> bool:
	if not clips.has(track_name) or index < 0 or index >= (clips[track_name] as Array).size():
		return false
	var copy: Dictionary = (clips[track_name] as Array)[index].duplicate(true)
	copy["start"] = minf(float(copy["start"]) + (float(copy["end"]) - float(copy["start"])), duration)
	copy["end"] = minf(float(copy["end"]) + (float(copy["end"]) - float(copy["start"])), duration)
	(clips[track_name] as Array).append(copy)
	queue_redraw()
	return true

func delete_clip(track_name: String, index: int) -> bool:
	if not clips.has(track_name) or index < 0 or index >= (clips[track_name] as Array).size():
		return false
	(clips[track_name] as Array).remove_at(index)
	queue_redraw()
	return true

func ripple_edit(track_name: String, from_time: float, delta: float) -> void:
	for clip_variant in clips.get(track_name, []):
		var clip: Dictionary = clip_variant
		if float(clip["start"]) >= from_time:
			clip["start"] = clampf(float(clip["start"]) + delta, 0.0, duration)
			clip["end"] = clampf(float(clip["end"]) + delta, 0.0, duration)
	queue_redraw()

func set_snap(enabled: bool, fps: int = 30) -> void:
	snap_enabled = enabled
	snap_fps = maxi(fps, 1)

func set_zoom(value: float) -> void:
	timeline_zoom = clampf(value, 0.5, 4.0)
	queue_redraw()

func toggle_onion_skin() -> bool:
	onion_skin_enabled = not onion_skin_enabled
	queue_redraw()
	return onion_skin_enabled

func copy_keyframes(track_name: String) -> void:
	clipboard = (keyframe_data.get(track_name, []) as Array).duplicate(true)

func paste_keyframes(track_name: String) -> void:
	if clipboard.is_empty():
		return
	if not keyframe_data.has(track_name):
		add_track(track_name)
	for keyframe in clipboard:
		var pasted: Dictionary = keyframe.duplicate(true)
		pasted["time"] = _snap_time(float(pasted["time"]) + playhead)
		(keyframe_data[track_name] as Array).append(pasted)
		if not extra_keys.has(track_name):
			extra_keys[track_name] = []
		(extra_keys[track_name] as Array).append(pasted["time"])
	queue_redraw()

func _snap_time(value: float) -> float:
	if not snap_enabled:
		return value
	return snapped(value, 1.0 / float(maxi(snap_fps, 1)))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = true
			_set_from_pointer(event.position.x)
		else:
			dragging = false
	elif event is InputEventMouseMotion and dragging:
		_set_from_pointer(event.position.x)
	elif event is InputEventScreenTouch:
		if event.pressed:
			dragging = true
			_set_from_pointer(event.position.x)
		else:
			dragging = false
	elif event is InputEventScreenDrag and dragging:
		_set_from_pointer(event.position.x)

func _set_from_pointer(x: float) -> void:
	var track_left := 154.0
	var track_width := maxf(size.x - track_left - 20.0, 80.0)
	playhead = _snap_time(clampf((x - track_left) / track_width * duration, 0.0, duration))
	playhead_changed.emit(playhead)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0c1321"))
	var font := ThemeDB.fallback_font
	var track_left := 154.0
	var track_width := maxf(size.x - track_left - 20.0, 80.0)
	var ruler_y := 31.0
	draw_rect(Rect2(0, 0, size.x, 30), Color("151f32"))
	draw_string(font, Vector2(18.0, 20.0), "TIMELINE  •  %s  •  %0.1fx" % ["SNAP" if snap_enabled else "FREE", timeline_zoom], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, CYAN)
	draw_string(font, Vector2(track_left, 20.0), "0s", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, MUTED)
	for second in range(0, int(duration) + 1):
		var x := track_left + track_width * float(second) / duration
		draw_line(Vector2(x, ruler_y), Vector2(x, size.y), Color(0.55, 0.72, 0.9, 0.1), 1.0)
		if second > 0:
			draw_string(font, Vector2(x - 8.0, 20.0), "%ds" % second, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, MUTED)

	for index in track_names.size():
		var y := 48.0 + float(index) * 31.0
		draw_rect(Rect2(0, y - 17.0, size.x, 30.0), Color(PANEL, 0.72 if index % 2 == 0 else 0.4))
		var track_name: String = track_names[index]
		var state: Dictionary = track_meta.get(track_name, {})
		var prefix := "· " if not bool(state.get("hidden", false)) else "× "
		prefix = "L " if bool(state.get("locked", false)) else prefix
		draw_string(font, Vector2(18.0, y + 4.0), prefix + track_name, HORIZONTAL_ALIGNMENT_LEFT, 125.0, 12, TEXT if index == 1 else MUTED)
		for clip_variant in clips.get(track_name, []):
			var clip: Dictionary = clip_variant
			var clip_x := track_left + track_width * float(clip["start"]) / duration
			var clip_w := maxf(track_width * (float(clip["end"]) - float(clip["start"])) / duration, 4.0)
			draw_rect(Rect2(clip_x, y - 12.0, clip_w, 8.0), Color(CYAN, 0.35), true)
		var keys := _base_keys(index)
		if extra_keys.has(track_names[index]):
			keys.append_array(extra_keys[track_names[index]])
		for key in keys:
			var x: float = track_left + track_width * float(key) / duration
			var color := CYAN if index == 1 else (PURPLE if index == 0 else ORANGE)
			_draw_diamond(Vector2(x, y), color)

	var cursor_x := track_left + track_width * playhead / duration
	draw_line(Vector2(cursor_x, 29.0), Vector2(cursor_x, size.y), CYAN, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(cursor_x - 6, 29), Vector2(cursor_x + 6, 29), Vector2(cursor_x, 37)]), CYAN)
	draw_string(font, Vector2(size.x - 82.0, size.y - 9.0), "%0.2fs" % playhead, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, TEXT)

func _base_keys(index: int) -> Array:
	match index:
		0:
			return [0.0, 5.0, 9.0]
		1:
			return [0.0, 3.0, 6.0, 9.0, 12.0]
		2:
			return [0.0, 12.0]
		_:
			return [2.0, 7.0]

func _draw_diamond(center: Vector2, color: Color) -> void:
	var points := PackedVector2Array([
		center + Vector2(0, -6),
		center + Vector2(6, 0),
		center + Vector2(0, 6),
		center + Vector2(-6, 0),
	])
	draw_colored_polygon(points, color)
