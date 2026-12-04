extends Control

const StageType := preload("res://scripts/animforge_stage.gd")
const TimelineType := preload("res://scripts/animforge_timeline.gd")
const ProjectType := preload("res://scripts/animforge_project.gd")
const AssetPipelineType := preload("res://scripts/animforge_asset_pipeline.gd")

const BG := Color("080d17")
const PANEL := Color("10192a")
const PANEL_2 := Color("141f33")
const BORDER := Color("263955")
const TEXT := Color("eaf2ff")
const MUTED := Color("91a4bd")
const CYAN := Color("5ee7d4")
const PURPLE := Color("9b8cff")
const ORANGE := Color("ffb86b")

var stage: AnimForgeStage
var timeline: AnimForgeTimeline
var play_button: Button
var time_label: Label
var status_label: Label
var ai_prompt: LineEdit
var ai_output: TextEdit
var selected_label: Label
var zoom_value: Label
var inspector_zoom: HSlider
var mobile_hint: Label
var editor_body: HBoxContainer
var asset_panel: Control
var right_panel: Control
var topbar_mark: Control
var topbar_crumb: Control
var topbar_badge: Control
var workspace_modes: HBoxContainer
var mobile_tabs: HBoxContainer
var project_meta: Label
var aspect_ratio: OptionButton
var undo_button: Button
var redo_button: Button
var project_model: AnimForgeProject
var project_document: Dictionary
var asset_pipeline: AnimForgeAssetPipeline
var media_bin: VBoxContainer
var selected_asset_id := ""
var asset_file_dialog: FileDialog
var slice_columns: SpinBox
var slice_rows: SpinBox
var slice_fps: SpinBox
var undo_stack: Array = []
var redo_stack: Array = []
var restoring_snapshot := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)
	project_model = ProjectType.new()
	project_document = project_model.new_document()
	asset_pipeline = AssetPipelineType.new()
	project_document["assets"].append(asset_pipeline.make_procedural_sheet("robot_sprite_sheet", 4, 1, 8))
	project_document["assets"].append(asset_pipeline.create_asset("city_night.svg", "procedural_scene"))
	project_document["assets"].append(asset_pipeline.create_asset("rain_particles.tres", "particle"))
	project_document["assets"].append(asset_pipeline.create_asset("dialogue_text", "text"))
	_build_editor()
	_record_snapshot()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	# Small ambient rails keep the editor from feeling like a generic form.
	draw_line(Vector2(0, 64), Vector2(size.x, 64), Color(BORDER, 0.7), 1.0)

func _build_editor() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	root.add_child(_build_topbar())
	root.add_child(_build_workspace_bar())
	editor_body = HBoxContainer.new()
	editor_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	editor_body.add_theme_constant_override("separation", 0)
	root.add_child(editor_body)
	asset_panel = _build_asset_panel()
	editor_body.add_child(asset_panel)
	editor_body.add_child(_build_center_panel())
	right_panel = _build_right_panel()
	editor_body.add_child(right_panel)

	var timeline_panel := PanelContainer.new()
	timeline_panel.custom_minimum_size.y = 208.0
	timeline_panel.add_theme_stylebox_override("panel", _style(PANEL, BORDER, 0))
	root.add_child(timeline_panel)
	timeline = TimelineType.new()
	timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline.playhead_changed.connect(_on_playhead_changed)
	timeline.keyframe_added.connect(_on_keyframe_added)
	timeline_panel.add_child(timeline)

	_update_responsive_mode()
	resized.connect(_update_responsive_mode)

func _build_workspace_bar() -> Control:
	var bar := PanelContainer.new()
	bar.custom_minimum_size.y = 46.0
	bar.add_theme_stylebox_override("panel", _style(Color("0b1423"), BORDER, 0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.add_theme_constant_override("margin_left", 16)
	row.add_theme_constant_override("margin_right", 16)
	bar.add_child(row)
	var title := _small_label("PROJECT  •  Untitled Animation")
	title.add_theme_color_override("font_color", TEXT)
	row.add_child(title)
	project_meta = _small_label("Scene 01  •  12.00s  •  1280×720")
	row.add_child(project_meta)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	workspace_modes = HBoxContainer.new()
	workspace_modes.add_theme_constant_override("separation", 4)
	for mode in ["Edit", "Preview", "Export"]:
		var mode_button := _button(mode, mode == "Edit")
		mode_button.custom_minimum_size = Vector2(78.0, 30.0)
		mode_button.pressed.connect(func() -> void: status_label.text = "Workspace mode: %s" % mode)
		workspace_modes.add_child(mode_button)
	row.add_child(workspace_modes)
	mobile_tabs = HBoxContainer.new()
	mobile_tabs.visible = false
	mobile_tabs.add_theme_constant_override("separation", 3)
	for tab in ["Asset", "Inspector", "Timeline", "AI"]:
		var tab_button := _button(tab, tab == "Asset")
		tab_button.custom_minimum_size = Vector2(70.0, 30.0)
		tab_button.pressed.connect(func() -> void: _show_mobile_panel(tab))
		mobile_tabs.add_child(tab_button)
	row.add_child(mobile_tabs)
	undo_button = _button("Undo", false)
	undo_button.pressed.connect(_on_undo_pressed)
	row.add_child(undo_button)
	redo_button = _button("Redo", false)
	redo_button.pressed.connect(_on_redo_pressed)
	row.add_child(redo_button)
	return bar

func _build_topbar() -> Control:
	var bar := PanelContainer.new()
	bar.custom_minimum_size.y = 64.0
	bar.add_theme_stylebox_override("panel", _style(Color("0d1524"), BORDER, 0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_theme_constant_override("margin_left", 18)
	row.add_theme_constant_override("margin_right", 18)
	bar.add_child(row)

	var brand := Label.new()
	brand.text = "ANIMFORGE"
	brand.add_theme_font_size_override("font_size", 22)
	brand.add_theme_color_override("font_color", TEXT)
	row.add_child(brand)
	var mark := Label.new()
	topbar_mark = mark
	mark.text = "  /  2D MOTION STUDIO"
	mark.add_theme_font_size_override("font_size", 11)
	mark.add_theme_color_override("font_color", CYAN)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)
	var crumb := Label.new()
	topbar_crumb = crumb
	crumb.text = "  project / untitled_scene"
	crumb.add_theme_font_size_override("font_size", 12)
	crumb.add_theme_color_override("font_color", MUTED)
	crumb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(crumb)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var badge := Label.new()
	topbar_badge = badge
	badge.text = "CODE-ONLY AI"
	badge.add_theme_font_size_override("font_size", 10)
	badge.add_theme_color_override("font_color", PURPLE)
	badge.add_theme_stylebox_override("normal", _style(Color(PURPLE, 0.1), Color(PURPLE, 0.5), 6))
	row.add_child(badge)
	var new_button := _button("New", false)
	new_button.pressed.connect(_on_new_project)
	row.add_child(new_button)
	var open_button := _button("Open", false)
	open_button.pressed.connect(_on_open_project)
	row.add_child(open_button)
	var import_button := _button("Import", false)
	import_button.pressed.connect(_on_import_pressed)
	row.add_child(import_button)
	var save_button := _button("Save", false)
	save_button.pressed.connect(_on_save_pressed)
	row.add_child(save_button)
	var export_button := _button("Export", true)
	export_button.pressed.connect(_on_export_pressed)
	row.add_child(export_button)
	return bar

func _build_asset_panel() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 220.0
	panel.add_theme_stylebox_override("panel", _style(PANEL, BORDER, 0))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	column.add_child(_section_title("MEDIA BIN"))
	column.add_child(_small_label("ASSETS  •  DRAG TO TIMELINE"))
	media_bin = VBoxContainer.new()
	media_bin.add_theme_constant_override("separation", 6)
	column.add_child(media_bin)
	_refresh_media_bin()
	column.add_child(_divider())
	column.add_child(_section_title("SPRITE SHEET SLICER"))
	var slice_row := HBoxContainer.new()
	slice_columns = _spin_box(1, 32, 4)
	slice_rows = _spin_box(1, 32, 1)
	slice_fps = _spin_box(1, 60, 8)
	slice_row.add_child(_small_label("C"))
	slice_row.add_child(slice_columns)
	slice_row.add_child(_small_label("R"))
	slice_row.add_child(slice_rows)
	slice_row.add_child(_small_label("FPS"))
	slice_row.add_child(slice_fps)
	column.add_child(slice_row)
	var slice_button := _button("Slice selected • preview clip", false)
	slice_button.pressed.connect(_slice_selected_asset)
	column.add_child(slice_button)
	column.add_child(_section_title("PROJECT LAYERS"))
	column.add_child(_asset_button("[CAM]  main_camera", "Camera2D • 1280 × 720", CYAN))
	column.add_child(_asset_button("[AUD]  audio_track", "Audio • empty route", MUTED))
	column.add_child(_section_title("CANVAS"))
	aspect_ratio = OptionButton.new()
	aspect_ratio.add_item("16:9  •  1280 × 720")
	aspect_ratio.add_item("9:16  •  720 × 1280")
	aspect_ratio.add_item("1:1  •  1080 × 1080")
	aspect_ratio.add_item("Custom  •  project size")
	aspect_ratio.custom_minimum_size.y = 34.0
	aspect_ratio.item_selected.connect(func(index: int) -> void:
		project_meta.text = "Scene 01  •  12.00s  •  %s" % aspect_ratio.get_item_text(index).split("  •  ")[1]
		status_label.text = "Canvas ratio updated • %s" % aspect_ratio.get_item_text(index)
	)
	column.add_child(aspect_ratio)
	var stretch := Control.new()
	stretch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(stretch)
	var tip := _small_label("TIP  •  Add assets now, then keyframe their properties in the timeline.")
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(tip)
	return panel

func _build_center_panel() -> Control:
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 0)
	var stage_panel := PanelContainer.new()
	stage_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_panel.add_theme_stylebox_override("panel", _style(Color("0a1220"), BORDER, 0))
	stage = StageType.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.time_changed.connect(_on_stage_time_changed)
	stage_panel.add_child(stage)
	center.add_child(stage_panel)
	center.add_child(_build_transport())
	return center

func _build_transport() -> Control:
	var bar := PanelContainer.new()
	bar.custom_minimum_size.y = 54.0
	bar.add_theme_stylebox_override("panel", _style(PANEL_2, BORDER, 0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.add_theme_constant_override("margin_left", 18)
	row.add_theme_constant_override("margin_right", 18)
	bar.add_child(row)
	play_button = _button(">>  Play", true)
	play_button.pressed.connect(_on_play_pressed)
	row.add_child(play_button)
	var stop := _button("Reset", false)
	stop.tooltip_text = "Reset playhead"
	stop.pressed.connect(func() -> void:
		stage.set_playing(false)
		stage.set_time(0.0)
		_on_playhead_changed(0.0)
	)
	row.add_child(stop)
	var add_key := _button("+  Add keyframe", false)
	add_key.pressed.connect(_on_add_keyframe)
	row.add_child(add_key)
	var example := _button("Load example", false)
	example.pressed.connect(func() -> void:
		stage.set_example_scene(true)
		status_label.text = "Example scene loaded • replace it with your own layers"
	)
	row.add_child(example)
	var snap := _button("Snap", false)
	snap.pressed.connect(func() -> void:
		timeline.set_snap(not timeline.snap_enabled, 30)
		status_label.text = "Frame snapping %s" % ("enabled" if timeline.snap_enabled else "disabled")
	)
	row.add_child(snap)
	var onion := _button("Onion", false)
	onion.pressed.connect(func() -> void:
		var enabled := timeline.toggle_onion_skin()
		status_label.text = "Onion skin %s" % ("enabled" if enabled else "disabled")
	)
	row.add_child(onion)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	time_label = Label.new()
	time_label.text = "00:02.80  /  00:12.00"
	time_label.add_theme_font_size_override("font_size", 12)
	time_label.add_theme_color_override("font_color", TEXT)
	row.add_child(time_label)
	var fps := Label.new()
	fps.text = "  30 FPS"
	fps.add_theme_font_size_override("font_size", 11)
	fps.add_theme_color_override("font_color", MUTED)
	row.add_child(fps)
	return bar

func _build_right_panel() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 302.0
	panel.add_theme_stylebox_override("panel", _style(PANEL, BORDER, 0))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	margin.add_child(column)
	column.add_child(_section_title("INSPECTOR"))
	selected_label = _small_label("SELECTED  •  object / walk")
	selected_label.add_theme_color_override("font_color", CYAN)
	column.add_child(selected_label)
	column.add_child(_property_row("Position X", "420 px"))
	column.add_child(_property_row("Position Y", "356 px"))
	column.add_child(_property_row("Opacity", "100 %"))
	var zoom_row := HBoxContainer.new()
	var zoom_caption := _small_label("Camera zoom")
	zoom_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zoom_row.add_child(zoom_caption)
	zoom_value = _small_label("1.00×")
	zoom_row.add_child(zoom_value)
	column.add_child(zoom_row)
	inspector_zoom = HSlider.new()
	inspector_zoom.min_value = 0.5
	inspector_zoom.max_value = 2.0
	inspector_zoom.step = 0.05
	inspector_zoom.value = 1.0
	inspector_zoom.value_changed.connect(func(value: float) -> void:
		zoom_value.text = "%0.2f×" % value
	)
	column.add_child(inspector_zoom)
	var key_row := HBoxContainer.new()
	for property in ["position", "scale", "rotation", "opacity"]:
		var key_button := _button("K " + property, false)
		key_button.custom_minimum_size = Vector2(62.0, 30.0)
		key_button.pressed.connect(func() -> void: _on_property_keyframe(property))
		key_row.add_child(key_button)
	column.add_child(key_row)
	column.add_child(_divider())
	column.add_child(_section_title("AI CODE ASSISTANT"))
	var mode := _small_label("LOCAL DRAFT  •  NO IMAGE GENERATION")
	mode.add_theme_color_override("font_color", PURPLE)
	column.add_child(mode)
	ai_prompt = LineEdit.new()
	ai_prompt.placeholder_text = "Describe a motion or background..."
	ai_prompt.text = "Move the object right and zoom camera at 5s"
	ai_prompt.custom_minimum_size.y = 36.0
	ai_prompt.add_theme_stylebox_override("normal", _style(Color("0b1322"), BORDER, 6))
	ai_prompt.add_theme_stylebox_override("focus", _style(Color("101d31"), CYAN, 6))
	column.add_child(ai_prompt)
	var generate := _button("Generate code draft", true)
	generate.pressed.connect(_on_generate_code)
	column.add_child(generate)
	ai_output = TextEdit.new()
	ai_output.custom_minimum_size.y = 188.0
	ai_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ai_output.editable = false
	ai_output.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	ai_output.add_theme_font_size_override("font_size", 11)
	ai_output.add_theme_color_override("font_color", Color("c8d7ed"))
	ai_output.add_theme_stylebox_override("normal", _style(Color("090f1b"), BORDER, 6))
	ai_output.text = _default_code()
	column.add_child(ai_output)
	var apply := _button("Apply draft to scene", false)
	apply.pressed.connect(_on_apply_code)
	column.add_child(apply)
	status_label = _small_label("Ready • preview is procedural and editable")
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", CYAN)
	column.add_child(status_label)
	return panel

func _section_title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", MUTED)
	return label

func _small_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", MUTED)
	return label

func _button(text: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 34.0
	button.add_theme_font_size_override("font_size", 12)
	var accent := CYAN if primary else BORDER
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_stylebox_override("normal", _style(Color("162239") if primary else Color("111b2c"), accent, 6))
	button.add_theme_stylebox_override("hover", _style(Color("203454"), CYAN, 6))
	button.add_theme_stylebox_override("pressed", _style(Color("0f1a2b"), CYAN, 6))
	return button

func _spin_box(minimum: int, maximum: int, value: int) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.value = value
	spin.step = 1.0
	spin.custom_minimum_size.x = 44.0
	spin.custom_minimum_size.y = 30.0
	return spin

func _refresh_media_bin() -> void:
	if media_bin == null:
		return
	for child in media_bin.get_children():
		child.queue_free()
	for asset_variant in project_document.get("assets", []):
		var asset: Dictionary = asset_variant
		var kind := str(asset.get("kind", "image"))
		var accent := CYAN if kind.contains("image") or kind.contains("sprite") else (PURPLE if kind.contains("scene") else ORANGE)
		var button := _asset_button("[" + kind.to_upper() + "]  " + str(asset.get("name", "asset")), "%s • %s" % [str(asset.get("source_name", "local")), _clip_summary(asset)], accent)
		button.pressed.connect(func() -> void: _select_asset(str(asset.get("id", ""))))
		media_bin.add_child(button)

func _clip_summary(asset: Dictionary) -> String:
	var clips: Array = asset.get("clips", [])
	return "%d-frame clip" % clips[0].get("frames", []).size() if not clips.is_empty() else "no clip"

func _select_asset(asset_id: String) -> void:
	selected_asset_id = asset_id
	var asset := asset_pipeline.find_asset(project_document, asset_id)
	if asset.is_empty():
		return
	status_label.text = "Selected asset • %s • %s" % [asset["name"], _clip_summary(asset)]

func _slice_selected_asset() -> void:
	if selected_asset_id.is_empty():
		status_label.text = "Select a sprite sheet in the media bin first"
		return
	for index in project_document["assets"].size():
		var asset: Dictionary = project_document["assets"][index]
		if str(asset.get("id", "")) == selected_asset_id:
			project_document["assets"][index] = asset_pipeline.slice_sprite_sheet(asset, int(slice_columns.value), int(slice_rows.value), "custom", int(slice_fps.value))
			_refresh_media_bin()
			status_label.text = "Sprite clip ready • %d×%d at %d FPS" % [slice_columns.value, slice_rows.value, slice_fps.value]
			_record_snapshot()
			return

func _asset_button(title: String, subtitle: String, accent: Color) -> Button:
	var button := Button.new()
	button.text = title + "\n" + subtitle
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 48.0
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_stylebox_override("normal", _style(Color("111b2c"), Color(accent, 0.35), 6))
	button.add_theme_stylebox_override("hover", _style(Color("1a2942"), accent, 6))
	button.pressed.connect(func() -> void:
		status_label.text = "Selected asset • " + title.strip_edges()
	)
	return button

func _property_row(name: String, value: String) -> Control:
	var row := HBoxContainer.new()
	var left := _small_label(name)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var right := _small_label(value)
	right.add_theme_color_override("font_color", TEXT)
	row.add_child(right)
	return row

func _divider() -> Control:
	var line := ColorRect.new()
	line.color = Color(BORDER, 0.7)
	line.custom_minimum_size.y = 1.0
	return line

func _style(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 7.0
	box.content_margin_bottom = 7.0
	return box

func _on_play_pressed() -> void:
	var active := stage.toggle_playing()
	play_button.text = "||  Pause" if active else ">>  Play"
	status_label.text = "Preview playing • scrub timeline or pause to edit" if active else "Preview paused • ready for manual edits"

func _on_playhead_changed(value: float) -> void:
	stage.set_time(value)
	_update_time_label(value)

func _on_stage_time_changed(value: float) -> void:
	if timeline != null:
		timeline.set_playhead(value)
	_update_time_label(value)

func _update_time_label(value: float) -> void:
	if time_label != null:
		time_label.text = "%s  /  00:12.00" % _format_time(value)

func _format_time(value: float) -> String:
	var seconds := int(floor(value))
	var hundredths := int(round((value - float(seconds)) * 100.0))
	return "%02d:%02d.%02d" % [seconds / 60, seconds % 60, hundredths]

func _sync_document_from_editor() -> void:
	if project_document.is_empty() or timeline == null:
		return
	var tracks: Array = project_document["tracks"]
	for track_variant in tracks:
		var track: Dictionary = track_variant
		var track_name := str(track["name"])
		track["keyframes"] = (timeline.keyframe_data.get(track_name, []) as Array).duplicate(true)
		track["clips"] = (timeline.clips.get(track_name, []) as Array).duplicate(true)

func _apply_document(document: Dictionary) -> bool:
	var validation := project_model.validate_document(document)
	if not bool(validation["ok"]):
		status_label.text = "Project rejected • %s" % validation["error"]
		return false
	restoring_snapshot = true
	project_document = document.duplicate(true)
	var metadata: Dictionary = project_document["project"]
	stage.duration = float(metadata["duration"])
	timeline.duration = float(metadata["duration"])
	timeline.extra_keys.clear()
	timeline.keyframe_data.clear()
	timeline.clips.clear()
	for track_variant in project_document["tracks"]:
		var track: Dictionary = track_variant
		var restored: Array = []
		for keyframe_variant in track["keyframes"]:
			var keyframe: Dictionary = keyframe_variant
			restored.append(float(keyframe["time"]))
		if not restored.is_empty():
			timeline.extra_keys[str(track["name"])] = restored
		timeline.keyframe_data[str(track["name"])] = (track.get("keyframes", []) as Array).duplicate(true)
		timeline.clips[str(track["name"])] = (track.get("clips", []) as Array).duplicate(true)
	timeline.queue_redraw()
	restoring_snapshot = false
	return true

func _record_snapshot() -> void:
	if restoring_snapshot:
		return
	_sync_document_from_editor()
	undo_stack.append(project_document.duplicate(true))
	if undo_stack.size() > 30:
		undo_stack.pop_front()
	redo_stack.clear()
	if undo_button != null:
		undo_button.disabled = undo_stack.size() <= 1
	if redo_button != null:
		redo_button.disabled = redo_stack.is_empty()

func _on_undo_pressed() -> void:
	if undo_stack.size() <= 1:
		return
	redo_stack.append(undo_stack.pop_back())
	_apply_document(undo_stack.back().duplicate(true))
	status_label.text = "Undo applied • project snapshot restored"
	undo_button.disabled = undo_stack.size() <= 1
	redo_button.disabled = false

func _on_redo_pressed() -> void:
	if redo_stack.is_empty():
		return
	var snapshot: Dictionary = redo_stack.pop_back()
	undo_stack.append(snapshot.duplicate(true))
	_apply_document(snapshot.duplicate(true))
	status_label.text = "Redo applied • project snapshot restored"
	undo_button.disabled = false
	redo_button.disabled = redo_stack.is_empty()

func _on_new_project() -> void:
	project_document = project_model.new_document()
	_apply_document(project_document)
	undo_stack.clear()
	redo_stack.clear()
	_record_snapshot()
	status_label.text = "New project created • empty canvas ready"

func _on_open_project() -> void:
	var result := project_model.load_document(AnimForgeProject.AUTOSAVE_PATH)
	if not bool(result["ok"]):
		status_label.text = "Open unavailable • %s" % result["error"]
		return
	if _apply_document(result["document"]):
		undo_stack.clear()
		redo_stack.clear()
		_record_snapshot()
		status_label.text = "Autosaved project opened • timeline restored"

func _on_add_keyframe() -> void:
	timeline.add_keyframe("object / walk")
	_record_snapshot()
	status_label.text = "Keyframe added at %s • manual edit applied" % _format_time(timeline.playhead)

func _on_property_keyframe(property: String) -> void:
	var value: Variant = {"x": 420.0, "y": 356.0} if property == "position" else (1.0 if property == "scale" else (0.0 if property == "rotation" else 1.0))
	timeline.add_property_keyframe("object / walk", property, value, "ease-in-out")
	_record_snapshot()
	status_label.text = "%s keyframe added at %s" % [property.capitalize(), _format_time(timeline.playhead)]

func _on_keyframe_added(track_name: String, value: float) -> void:
	selected_label.text = "SELECTED  •  %s  @  %s" % [track_name, _format_time(value)]

func _on_generate_code() -> void:
	var prompt := ai_prompt.text.strip_edges()
	if prompt.is_empty():
		prompt = "Create a simple motion"
	ai_output.text = _generate_code_for(prompt)
	status_label.text = "Draft generated locally • review it before Apply"

func _on_apply_code() -> void:
	timeline.add_keyframe("camera")
	_record_snapshot()
	status_label.text = "Draft applied • camera keyframe added at %s" % _format_time(timeline.playhead)

func _generate_code_for(prompt: String) -> String:
	var lower := prompt.to_lower()
	var lines := [
		"# AnimForge local code draft",
		"# Prompt: %s" % prompt,
		"extends Node2D",
		"",
		"@export var duration := 12.0",
		"@onready var object = $Object",
		"@onready var camera = $Camera2D",
		"",
		"func animate_scene() -> void:",
	]
	if lower.contains("background") or lower.contains("hujan") or lower.contains("rain"):
		lines.append("\t# Procedural layer: keep visuals code-only and editable.")
		lines.append("\t$ProceduralBackground.rain_enabled = true")
	if lower.contains("zoom") or lower.contains("kamera") or lower.contains("camera"):
		lines.append("\tvar tween := create_tween().set_parallel(true)")
		lines.append("\ttween.tween_property(camera, \"zoom\", Vector2(1.25, 1.25), 1.2).set_delay(5.0)")
	if lower.contains("walk") or lower.contains("jalan") or lower.contains("gerak"):
		lines.append("\tobject.play(\"walk\")")
		lines.append("\tcreate_tween().tween_property(object, \"position:x\", 860.0, 4.0)")
	else:
		lines.append("\t# Add keyframes or property tweens here.")
	lines.append("\t# Safe to edit manually before applying.")
	return "\n".join(lines)

func _default_code() -> String:
	return "# AnimForge local code draft\n# No remote generation or image API is used.\n\nextends Node2D\n\nfunc animate_scene() -> void:\n\t$Object.play(\"walk\")\n\tcreate_tween().tween_property($Object, \"position:x\", 860.0, 4.0)\n\t# Add SVG, shader, particle or camera code here."

func _on_import_pressed() -> void:
	if asset_file_dialog == null:
		asset_file_dialog = FileDialog.new()
		asset_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
		asset_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		asset_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp, *.svg ; 2D image and sprite sheet"])
		asset_file_dialog.files_selected.connect(_on_files_selected)
		add_child(asset_file_dialog)
	asset_file_dialog.popup_centered_ratio(0.8)
	status_label.text = "Choose PNG, JPG, WebP, SVG, or a sprite sheet"

func _on_files_selected(paths: PackedStringArray) -> void:
	var imported := 0
	for path in paths:
		var imported_asset := asset_pipeline.import_asset(path)
		if not bool(imported_asset["ok"]):
			continue
		project_document["assets"].append(imported_asset["asset"])
		imported += 1
	_refresh_media_bin()
	_record_snapshot()
	status_label.text = "%d asset(s) added to media bin • paths stored relatively" % imported

func _on_save_pressed() -> void:
	_sync_document_from_editor()
	var result := project_model.autosave(project_document)
	status_label.text = "Project snapshot autosaved locally" if bool(result["ok"]) else "Autosave failed • %s" % result["error"]

func _on_export_pressed() -> void:
	status_label.text = "Render queue ready • MP4/MediaCodec adapter is the next milestone"

func _update_responsive_mode() -> void:
	if editor_body == null:
		return
	var portrait := size.x < 900.0 or size.y > size.x * 1.05
	asset_panel.visible = not portrait
	right_panel.visible = not portrait
	if mobile_tabs != null:
		mobile_tabs.visible = portrait
	if workspace_modes != null:
		workspace_modes.visible = not portrait
	if topbar_mark != null:
		topbar_mark.visible = not portrait
	if topbar_crumb != null:
		topbar_crumb.visible = not portrait
	if topbar_badge != null:
		topbar_badge.visible = not portrait
	if timeline != null:
		timeline.custom_minimum_size.y = 176.0 if portrait else 208.0

func _show_mobile_panel(tab: String) -> void:
	asset_panel.visible = tab == "Asset"
	right_panel.visible = tab == "Inspector" or tab == "AI"
	if tab == "Timeline":
		status_label.text = "Timeline dock selected • scrub to edit"
	elif tab == "AI":
		status_label.text = "AI code assistant selected • review before Apply"
	else:
		status_label.text = "%s panel selected" % tab
