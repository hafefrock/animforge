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

func _ready() -> void:
	custom_minimum_size = Vector2(420.0, 184.0)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	queue_redraw()

func set_playhead(value: float) -> void:
	playhead = clampf(value, 0.0, duration)
	queue_redraw()

func add_keyframe(track_name: String = "object / walk") -> void:
	if not extra_keys.has(track_name):
		extra_keys[track_name] = []
	(extra_keys[track_name] as Array).append(playhead)
	keyframe_added.emit(track_name, playhead)
	queue_redraw()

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
	playhead = clampf((x - track_left) / track_width * duration, 0.0, duration)
	playhead_changed.emit(playhead)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0c1321"))
	var font := ThemeDB.fallback_font
	var track_left := 154.0
	var track_width := maxf(size.x - track_left - 20.0, 80.0)
	var ruler_y := 31.0
	draw_rect(Rect2(0, 0, size.x, 30), Color("151f32"))
	draw_string(font, Vector2(18.0, 20.0), "TIMELINE", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, CYAN)
	draw_string(font, Vector2(track_left, 20.0), "0s", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, MUTED)
	for second in range(0, int(duration) + 1):
		var x := track_left + track_width * float(second) / duration
		draw_line(Vector2(x, ruler_y), Vector2(x, size.y), Color(0.55, 0.72, 0.9, 0.1), 1.0)
		if second > 0:
			draw_string(font, Vector2(x - 8.0, 20.0), "%ds" % second, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, MUTED)

	for index in track_names.size():
		var y := 48.0 + float(index) * 31.0
		draw_rect(Rect2(0, y - 17.0, size.x, 30.0), Color(PANEL, 0.72 if index % 2 == 0 else 0.4))
		draw_string(font, Vector2(18.0, y + 4.0), track_names[index], HORIZONTAL_ALIGNMENT_LEFT, 125.0, 12, TEXT if index == 1 else MUTED)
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
