extends Control
class_name AnimForgeStage

signal time_changed(value: float)

const BG_TOP := Color("0b1020")
const BG_BOTTOM := Color("182b46")
const CYAN := Color("5ee7d4")
const PURPLE := Color("9b8cff")
const TEXT := Color("eaf2ff")
const MUTED := Color("91a4bd")
const ORANGE := Color("ffb86b")

var duration := 12.0
var playhead := 2.8
var playing := false
var preview_scale := 1.0
var example_scene := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	if playing:
		playhead += delta
		if playhead > duration:
			playhead = 0.0
		time_changed.emit(playhead)
		queue_redraw()

func set_time(value: float) -> void:
	playhead = clampf(value, 0.0, duration)
	queue_redraw()

func set_playing(value: bool) -> void:
	playing = value
	queue_redraw()

func toggle_playing() -> bool:
	playing = not playing
	return playing

func set_example_scene(value: bool) -> void:
	example_scene = value
	queue_redraw()

func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	draw_rect(bounds, Color("09101c"))
	if size.x < 80.0 or size.y < 80.0:
		return

	var stage_rect := Rect2(Vector2(28.0, 42.0), Vector2(maxf(size.x - 56.0, 80.0), maxf(size.y - 82.0, 80.0)))
	if example_scene:
		_draw_stage(stage_rect)
	else:
		_draw_empty_stage(stage_rect)
	_draw_header()
	_draw_footer(stage_rect)

func _draw_empty_stage(rect: Rect2) -> void:
	draw_rect(rect, Color("0d1727"))
	draw_rect(rect, Color(CYAN, 0.45), false, 1.0)
	var center := rect.get_center()
	draw_circle(center - Vector2(0, 22), 22.0, Color("162943"))
	draw_line(center - Vector2(10, 22), center + Vector2(10, -22), CYAN, 2.0)
	draw_line(center - Vector2(10, 22), center + Vector2(-10, 8), CYAN, 2.0)
	draw_line(center + Vector2(10, -22), center + Vector2(10, 8), CYAN, 2.0)
	var font := ThemeDB.fallback_font
	draw_string(font, center + Vector2(-74, 42), "EMPTY CANVAS", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, TEXT)
	draw_string(font, center + Vector2(-112, 62), "Add an asset or load the example scene", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, MUTED)

func _draw_stage(rect: Rect2) -> void:
	# Procedural gradient bands: a lightweight background that can later become SVG/shader output.
	var bands := 18
	for index in bands:
		var ratio := float(index) / float(bands - 1)
		draw_rect(Rect2(rect.position + Vector2(0.0, rect.size.y * ratio), Vector2(rect.size.x, rect.size.y / float(bands) + 2.0)), BG_TOP.lerp(BG_BOTTOM, ratio))

	# Soft grid and horizon help users read the camera frame while editing.
	for x in range(0, int(rect.size.x), 48):
		draw_line(rect.position + Vector2(x, 0), rect.position + Vector2(x, rect.size.y), Color(0.35, 0.55, 0.75, 0.07), 1.0)
	for y in range(0, int(rect.size.y), 48):
		draw_line(rect.position + Vector2(0, y), rect.position + Vector2(rect.size.x, y), Color(0.35, 0.55, 0.75, 0.07), 1.0)

	# Stars and moon are code-drawn, making this a useful procedural-background example.
	var stars := [Vector2(0.12, 0.22), Vector2(0.21, 0.16), Vector2(0.34, 0.28), Vector2(0.49, 0.13), Vector2(0.68, 0.2), Vector2(0.82, 0.12), Vector2(0.9, 0.3)]
	for index in stars.size():
		var twinkle := 0.55 + 0.35 * sin(playhead * 2.4 + float(index))
		draw_circle(rect.position + Vector2(rect.size.x * stars[index].x, rect.size.y * stars[index].y), 2.0, Color(0.75, 0.9, 1.0, twinkle))
	draw_circle(rect.position + Vector2(rect.size.x * 0.82, rect.size.y * 0.2), 34.0, Color(0.95, 0.86, 0.62, 0.88))
	draw_circle(rect.position + Vector2(rect.size.x * 0.84, rect.size.y * 0.17), 34.0, Color("17263f"))

	# Parallax mountain layers.
	var far := PackedVector2Array([
		rect.position + Vector2(0, rect.size.y * 0.62),
		rect.position + Vector2(rect.size.x * 0.14, rect.size.y * 0.42),
		rect.position + Vector2(rect.size.x * 0.3, rect.size.y * 0.62),
		rect.position + Vector2(rect.size.x * 0.47, rect.size.y * 0.38),
		rect.position + Vector2(rect.size.x * 0.68, rect.size.y * 0.62),
		rect.position + Vector2(rect.size.x * 0.84, rect.size.y * 0.45),
		rect.position + Vector2(rect.size.x, rect.size.y * 0.62),
		rect.position + Vector2(rect.size.x, rect.size.y),
		rect.position + Vector2(0, rect.size.y),
	])
	draw_colored_polygon(far, Color("1c3150"))
	var near := PackedVector2Array([
		rect.position + Vector2(0, rect.size.y * 0.74),
		rect.position + Vector2(rect.size.x * 0.16, rect.size.y * 0.54),
		rect.position + Vector2(rect.size.x * 0.33, rect.size.y * 0.73),
		rect.position + Vector2(rect.size.x * 0.56, rect.size.y * 0.5),
		rect.position + Vector2(rect.size.x * 0.76, rect.size.y * 0.72),
		rect.position + Vector2(rect.size.x, rect.size.y * 0.57),
		rect.position + Vector2(rect.size.x, rect.size.y),
		rect.position + Vector2(0, rect.size.y),
	])
	draw_colored_polygon(near, Color("122238"))

	# A small procedural city in the middle distance.
	var ground_y := rect.position.y + rect.size.y * 0.8
	for index in 14:
		var building_w := 18.0 + float((index * 13) % 24)
		var building_h := 38.0 + float((index * 19) % 72)
		var building_x := rect.position.x + float(index) * rect.size.x / 13.0 - building_w * 0.5
		draw_rect(Rect2(building_x, ground_y - building_h, building_w, building_h), Color("0c1728"))
		for window_y in range(3, int(building_h - 8.0), 15):
			var on := ((index + window_y + int(playhead * 2.0)) % 5) != 0
			if on:
				draw_rect(Rect2(building_x + 5.0, ground_y - building_h + float(window_y), 4.0, 6.0), Color(1.0, 0.74, 0.38, 0.5))

	# Ground and a few animated rain strokes demonstrate effect layers.
	draw_rect(Rect2(rect.position.x, ground_y, rect.size.x, rect.end.y - ground_y), Color("0a1422"))
	for index in 18:
		var rain_x := rect.position.x + fmod(float(index * 67) + playhead * 95.0, rect.size.x)
		var rain_y := rect.position.y + fmod(float(index * 41) + playhead * 130.0, rect.size.y * 0.72)
		draw_line(Vector2(rain_x, rain_y), Vector2(rain_x - 5.0, rain_y + 18.0), Color(0.45, 0.82, 0.95, 0.22), 1.0)

	# Character path and a simple code-drawn sprite placeholder.
	var progress := fmod(playhead / duration, 1.0)
	var character := Vector2(lerpf(rect.position.x + 100.0, rect.end.x - 100.0, progress), ground_y - 54.0)
	var bob := sin(playhead * 8.0) * 3.0 if playing else 0.0
	_draw_character(character + Vector2(0.0, bob), progress)

	# Camera frame is intentionally visible so manual editing has an obvious reference.
	draw_rect(Rect2(rect.position + Vector2(18.0, 18.0), rect.size - Vector2(36.0, 36.0)), Color(CYAN, 0.55), false, 1.0)
	draw_line(rect.position + Vector2(rect.size.x * progress, 18.0), rect.position + Vector2(rect.size.x * progress, rect.size.y - 18.0), Color(CYAN, 0.28), 1.0)

func _draw_character(pos: Vector2, progress: float) -> void:
	var swing := sin(playhead * 8.0) * 9.0
	var shadow := Color(0.0, 0.0, 0.0, 0.32)
	_draw_ellipse_shape(pos + Vector2(0, 28), Vector2(25, 7), shadow)
	draw_circle(pos + Vector2(0, -24), 16.0, Color("f2b5a7"))
	draw_rect(Rect2(pos + Vector2(-17, -10), Vector2(34, 39)), Color("5ee7d4"), true)
	draw_colored_polygon(PackedVector2Array([pos + Vector2(-17, -10), pos + Vector2(17, -10), pos + Vector2(10, -19), pos + Vector2(-10, -19)]), Color("9b8cff"))
	draw_line(pos + Vector2(-10, 28), pos + Vector2(-14 + swing, 51), PURPLE, 7.0)
	draw_line(pos + Vector2(10, 28), pos + Vector2(14 - swing, 51), PURPLE, 7.0)
	draw_line(pos + Vector2(-17, 0), pos + Vector2(-30 - swing * 0.4, 16), ORANGE, 6.0)
	draw_line(pos + Vector2(17, 0), pos + Vector2(30 + swing * 0.4, 16), ORANGE, 6.0)
	draw_circle(pos + Vector2(-6, -26), 3.0, Color("172238"))
	draw_circle(pos + Vector2(6, -26), 3.0, Color("172238"))

func _draw_ellipse_shape(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in 24:
		var angle := TAU * float(index) / 24.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)

func _draw_header() -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(30.0, 22.0), "LIVE PREVIEW", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, CYAN)
	draw_string(font, Vector2(138.0, 22.0), "CANVAS / SCENE_01", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, MUTED)
	var state := "PLAYING" if playing else "READY"
	draw_string(font, Vector2(size.x - 86.0, 22.0), state, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, CYAN if playing else MUTED)

func _draw_footer(rect: Rect2) -> void:
	var font := ThemeDB.fallback_font
	var label := "EXAMPLE SCENE  •  PROCEDURAL LAYERS  •  CAMERA FRAME" if example_scene else "EMPTY CANVAS  •  ADD LAYERS TO BEGIN  •  CAMERA FRAME"
	draw_string(font, Vector2(rect.position.x, size.y - 13.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, MUTED)
	draw_string(font, Vector2(size.x - 86.0, size.y - 13.0), "%0.2fs" % playhead, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, TEXT)
