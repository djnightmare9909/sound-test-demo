class_name ControlPanelUI
extends CanvasLayer

signal upload_song_requested(file_path: String)
signal load_demo_requested()
signal play_pause_requested()
signal stop_audio_requested()
signal loop_toggled(enabled: bool)
signal seek_requested(time_sec: float)

signal master_volume_changed(percent: float)
signal sync_all_volumes_requested(percent: float)
signal speaker_volume_changed(index: int, percent: float)
signal speaker_mute_toggled(index: int, muted: bool)

signal rotation_direction_changed(direction: int) # -1 = CCW, 0 = STOP, +1 = CW
signal rotation_speed_changed(rpm: float)
signal reset_rotation_requested()

signal range_rings_toggled(visible: bool)
signal aim_beams_toggled(visible: bool)
signal recenter_requested()
signal resume_walk_requested()

const FONT_UI: Font = preload("res://assets/fonts/Inter.ttf")
const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono.ttf")

var file_dialog: FileDialog
var telemetry_pos_label: Label
var telemetry_quad_label: Label
var telemetry_rot_label: Label
var telemetry_track_label: Label
var mode_banner_label: Label
var center_reticle: Control

var track_name_label: Label
var status_msg_label: Label
var play_pause_btn: Button
var time_label: Label
var seek_slider: HSlider
var loop_check: CheckButton

var master_slider: HSlider
var master_val_label: Label
var speaker_sliders: Array[HSlider] = []
var speaker_val_labels: Array[Label] = []
var speaker_mute_btns: Array[Button] = []
var speaker_vu_bars: Array[ProgressBar] = []

var ccw_btn: Button
var stop_rot_btn: Button
var cw_btn: Button
var speed_slider: HSlider
var speed_val_label: Label
var angle_readout_label: Label

var range_check: CheckButton
var beams_check: CheckButton

var console_panel: PanelContainer
var is_dragging_seek: bool = false
var current_duration: float = 0.0

func _ready() -> void:
	layer = 10
	_setup_theme()
	_build_reticle()
	_build_top_telemetry_bar()
	_build_studio_console()
	_build_bottom_hint_bar()
	_build_file_dialog()

func _setup_theme() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

func _get_root() -> Control:
	return get_node("HUDRoot") as Control

func _make_panel_style(bg: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func _make_button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _style_button(btn: Button, accent: Color = Color(0.24, 0.68, 0.92), active: bool = false) -> void:
	btn.add_theme_font_override("font", FONT_UI)
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	var normal_bg: Color = accent.darkened(0.55) if active else Color(0.12, 0.16, 0.22, 0.95)
	var normal_border: Color = accent if active else Color(0.24, 0.30, 0.40)
	btn.add_theme_stylebox_override("normal", _make_button_style(normal_bg, normal_border))
	btn.add_theme_stylebox_override("hover", _make_button_style(Color(0.18, 0.24, 0.33, 0.98), accent))
	btn.add_theme_stylebox_override("pressed", _make_button_style(accent.darkened(0.45), accent))

func _make_label(text: String, size: int = 13, color: Color = Color(0.90, 0.93, 0.98), mono: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT_MONO if mono else FONT_UI)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _build_reticle() -> void:
	center_reticle = Control.new()
	center_reticle.name = "CenterReticle"
	center_reticle.set_anchors_preset(Control.PRESET_CENTER)
	center_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_get_root().add_child(center_reticle)

	var dot := ColorRect.new()
	dot.color = Color(1.0, 0.92, 0.55, 0.85)
	dot.size = Vector2(4, 4)
	dot.position = Vector2(-2, -2)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_reticle.add_child(dot)

func _build_top_telemetry_bar() -> void:
	var bar := PanelContainer.new()
	bar.name = "TopTelemetryBar"
	bar.position = Vector2(16, 14)
	bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.12, 0.84), Color(0.22, 0.58, 0.78, 0.55), 8))
	_get_root().add_child(bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	bar.add_child(hb)

	var title := _make_label("QUADSOUND ARENA 3D", 14, Color(0.32, 0.90, 1.0))
	hb.add_child(title)

	telemetry_pos_label = _make_label("POS: (0.0 ft, 0.0 ft)", 13, Color(0.98, 0.86, 0.35), true)
	hb.add_child(telemetry_pos_label)

	telemetry_quad_label = _make_label("CENTER (0, 0)", 13, Color(0.75, 0.94, 0.82), true)
	hb.add_child(telemetry_quad_label)

	telemetry_rot_label = _make_label("EDGE: 0.0° · STOPPED", 13, Color(0.98, 0.68, 0.28), true)
	hb.add_child(telemetry_rot_label)

	telemetry_track_label = _make_label("TRACK: Demo Loop", 13, Color(0.84, 0.88, 0.95), false)
	hb.add_child(telemetry_track_label)

func _build_studio_console() -> void:
	console_panel = PanelContainer.new()
	console_panel.name = "StudioControlConsole"
	console_panel.anchor_left = 1.0
	console_panel.anchor_right = 1.0
	console_panel.anchor_top = 0.0
	console_panel.anchor_bottom = 1.0
	console_panel.offset_left = -386
	console_panel.offset_right = -14
	console_panel.offset_top = 12
	console_panel.offset_bottom = -12
	console_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.12, 0.88), Color(0.24, 0.34, 0.48, 0.72), 12))
	_get_root().add_child(console_panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	console_panel.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	scroll.add_child(vb)

	# Header
	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var h_lbl := _make_label("ACOUSTIC CONTROL CONSOLE", 15, Color(0.32, 0.90, 1.0))
	h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_lbl)
	var walk_btn := Button.new()
	walk_btn.text = "Walk [Tab]"
	_style_button(walk_btn, Color(0.25, 0.85, 0.65))
	walk_btn.pressed.connect(func() -> void: resume_walk_requested.emit())
	hdr.add_child(walk_btn)

	vb.add_child(HSeparator.new())

	# --- SECTION 1: AUDIO UPLOAD & PLAYBACK ---
	vb.add_child(_make_label("1. AUDIO SOURCE (ALL 4 SPEAKERS SYNCED)", 12, Color(0.62, 0.78, 0.94)))

	var upload_row := HBoxContainer.new()
	upload_row.add_theme_constant_override("separation", 8)
	vb.add_child(upload_row)

	var upload_btn := Button.new()
	upload_btn.text = "Upload Song (File Explorer)..."
	upload_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(upload_btn, Color(0.24, 0.82, 1.0))
	upload_btn.pressed.connect(_on_open_file_dialog)
	upload_row.add_child(upload_btn)

	var demo_btn := Button.new()
	demo_btn.text = "Demo"
	_style_button(demo_btn)
	demo_btn.pressed.connect(func() -> void: load_demo_requested.emit())
	upload_row.add_child(demo_btn)

	track_name_label = _make_label("Loaded: demo_electronic_loop.mp3 (CC0)", 12, Color(0.95, 0.95, 0.98))
	track_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(track_name_label)

	status_msg_label = _make_label("Ready — 100 ft max acoustic range per speaker", 11, Color(0.55, 0.88, 0.72))
	status_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(status_msg_label)

	var transport_row := HBoxContainer.new()
	transport_row.add_theme_constant_override("separation", 8)
	vb.add_child(transport_row)

	play_pause_btn = Button.new()
	play_pause_btn.text = "▶ Play"
	play_pause_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(play_pause_btn, Color(0.25, 0.90, 0.55))
	play_pause_btn.pressed.connect(func() -> void: play_pause_requested.emit())
	transport_row.add_child(play_pause_btn)

	var stop_btn := Button.new()
	stop_btn.text = "■ Stop"
	_style_button(stop_btn, Color(0.95, 0.35, 0.35))
	stop_btn.pressed.connect(func() -> void: stop_audio_requested.emit())
	transport_row.add_child(stop_btn)

	loop_check = CheckButton.new()
	loop_check.text = "Loop"
	loop_check.button_pressed = true
	loop_check.add_theme_font_override("font", FONT_UI)
	loop_check.add_theme_font_size_override("font_size", 12)
	loop_check.toggled.connect(func(v: bool) -> void: loop_toggled.emit(v))
	transport_row.add_child(loop_check)

	var scrub_row := HBoxContainer.new()
	scrub_row.add_theme_constant_override("separation", 8)
	vb.add_child(scrub_row)

	seek_slider = HSlider.new()
	seek_slider.min_value = 0.0
	seek_slider.max_value = 100.0
	seek_slider.step = 0.1
	seek_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seek_slider.drag_started.connect(func() -> void: is_dragging_seek = true)
	seek_slider.drag_ended.connect(func(_changed: bool) -> void:
		is_dragging_seek = false
		seek_requested.emit(seek_slider.value)
	)
	scrub_row.add_child(seek_slider)

	time_label = _make_label("0:00 / 0:00", 11, Color(0.80, 0.86, 0.94), true)
	scrub_row.add_child(time_label)

	vb.add_child(HSeparator.new())

	# --- SECTION 2: 4-SPEAKER VOLUME CONTROLS ---
	var vol_hdr := HBoxContainer.new()
	vb.add_child(vol_hdr)
	var v_lbl := _make_label("2. SPEAKER VOLUMES (MAX 100 FT EACH)", 12, Color(0.62, 0.78, 0.94))
	v_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_hdr.add_child(v_lbl)
	var sync_btn := Button.new()
	sync_btn.text = "All 100%"
	_style_button(sync_btn)
	sync_btn.pressed.connect(func() -> void: sync_all_volumes_requested.emit(100.0))
	vol_hdr.add_child(sync_btn)

	# Master volume row
	var m_row := HBoxContainer.new()
	m_row.add_theme_constant_override("separation", 8)
	vb.add_child(m_row)
	m_row.add_child(_make_label("Master", 12, Color(1.0, 0.88, 0.45)))
	master_slider = HSlider.new()
	master_slider.min_value = 0.0
	master_slider.max_value = 100.0
	master_slider.value = 100.0
	master_slider.step = 1.0
	master_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	master_slider.value_changed.connect(func(v: float) -> void:
		master_val_label.text = "%3d%%" % roundi(v)
		master_volume_changed.emit(v)
	)
	m_row.add_child(master_slider)
	master_val_label = _make_label("100%", 12, Color(1.0, 0.88, 0.45), true)
	m_row.add_child(master_val_label)

	# Individual Speaker 1..4 rows
	speaker_sliders.clear()
	speaker_val_labels.clear()
	speaker_mute_btns.clear()
	speaker_vu_bars.clear()

	for i in range(4):
		var col: Color = ArenaConstants.SPEAKER_COLORS[i]
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 3)
		vb.add_child(box)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 8)
		box.add_child(top_r)

		var swatch := ColorRect.new()
		swatch.color = col
		swatch.custom_minimum_size = Vector2(10, 10)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top_r.add_child(swatch)

		var spk_lbl := _make_label(ArenaConstants.SPEAKER_NAMES[i], 12, col.lerp(Color.WHITE, 0.35))
		spk_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_r.add_child(spk_lbl)

		var val_lbl := _make_label("80% · 80 ft", 11, Color(0.88, 0.92, 0.98), true)
		top_r.add_child(val_lbl)
		speaker_val_labels.append(val_lbl)

		var mute_btn := Button.new()
		mute_btn.text = "Mute"
		mute_btn.toggle_mode = true
		_style_button(mute_btn, Color(0.95, 0.32, 0.38))
		var spk_idx: int = i
		mute_btn.toggled.connect(func(pressed: bool) -> void:
			mute_btn.text = "Muted" if pressed else "Mute"
			speaker_mute_toggled.emit(spk_idx, pressed)
		)
		top_r.add_child(mute_btn)
		speaker_mute_btns.append(mute_btn)

		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 100.0
		slider.value = 80.0
		slider.step = 1.0
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(func(v: float) -> void:
			speaker_volume_changed.emit(spk_idx, v)
		)
		box.add_child(slider)
		speaker_sliders.append(slider)

		var vu := ProgressBar.new()
		vu.min_value = 0.0
		vu.max_value = 1.0
		vu.value = 0.0
		vu.show_percentage = false
		vu.custom_minimum_size = Vector2(0, 6)
		var fill_sb := StyleBoxFlat.new()
		fill_sb.bg_color = col
		fill_sb.set_corner_radius_all(3)
		var bg_sb := StyleBoxFlat.new()
		bg_sb.bg_color = Color(0.10, 0.13, 0.18)
		bg_sb.set_corner_radius_all(3)
		vu.add_theme_stylebox_override("fill", fill_sb)
		vu.add_theme_stylebox_override("background", bg_sb)
		box.add_child(vu)
		speaker_vu_bars.append(vu)

	vb.add_child(HSeparator.new())

	# --- SECTION 3: OUTER SQUARE EDGE ROTATION ---
	vb.add_child(_make_label("3. OUTER SQUARE ROTATION (FROM CURRENT ANGLE)", 12, Color(0.62, 0.78, 0.94)))

	var dir_row := HBoxContainer.new()
	dir_row.add_theme_constant_override("separation", 6)
	vb.add_child(dir_row)

	ccw_btn = Button.new()
	ccw_btn.text = "⟲ Counter-CW"
	ccw_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(ccw_btn, Color(0.24, 0.84, 0.98), false)
	ccw_btn.pressed.connect(func() -> void:
		_highlight_rotation_dir(-1)
		rotation_direction_changed.emit(-1)
	)
	dir_row.add_child(ccw_btn)

	stop_rot_btn = Button.new()
	stop_rot_btn.text = "■ Stop"
	_style_button(stop_rot_btn, Color(0.95, 0.45, 0.35), true)
	stop_rot_btn.pressed.connect(func() -> void:
		_highlight_rotation_dir(0)
		rotation_direction_changed.emit(0)
	)
	dir_row.add_child(stop_rot_btn)

	cw_btn = Button.new()
	cw_btn.text = "⟳ Clockwise"
	cw_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(cw_btn, Color(0.98, 0.65, 0.18), false)
	cw_btn.pressed.connect(func() -> void:
		_highlight_rotation_dir(1)
		rotation_direction_changed.emit(1)
	)
	dir_row.add_child(cw_btn)

	var spd_row := HBoxContainer.new()
	spd_row.add_theme_constant_override("separation", 8)
	vb.add_child(spd_row)
	spd_row.add_child(_make_label("Speed", 12))
	speed_slider = HSlider.new()
	speed_slider.min_value = 0.0
	speed_slider.max_value = 20.0
	speed_slider.step = 0.25
	speed_slider.value = 3.0
	speed_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_slider.value_changed.connect(func(v: float) -> void:
		speed_val_label.text = "%.2f RPM (%.0f°/s)" % [v, v * 6.0]
		rotation_speed_changed.emit(v)
	)
	spd_row.add_child(speed_slider)
	speed_val_label = _make_label("3.00 RPM (18°/s)", 11, Color(0.98, 0.80, 0.38), true)
	spd_row.add_child(speed_val_label)

	var preset_row := HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 6)
	vb.add_child(preset_row)
	for rpm_val in [1.0, 3.0, 6.0, 12.0]:
		var pb := Button.new()
		pb.text = "%d RPM" % int(rpm_val)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_button(pb)
		var target_rpm: float = rpm_val
		pb.pressed.connect(func() -> void: speed_slider.value = target_rpm)
		preset_row.add_child(pb)

	var angle_row := HBoxContainer.new()
	angle_row.add_theme_constant_override("separation", 8)
	vb.add_child(angle_row)
	angle_readout_label = _make_label("Current Angle: 0.0° · STOPPED", 12, Color(0.84, 0.90, 0.96), true)
	angle_readout_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	angle_row.add_child(angle_readout_label)
	var reset_rot_btn := Button.new()
	reset_rot_btn.text = "Reset 0°"
	_style_button(reset_rot_btn)
	reset_rot_btn.pressed.connect(func() -> void: reset_rotation_requested.emit())
	angle_row.add_child(reset_rot_btn)

	vb.add_child(HSeparator.new())

	# --- SECTION 4: VISUAL AIDS & NAVIGATION ---
	vb.add_child(_make_label("4. ARENA OVERLAYS & NAVIGATION", 12, Color(0.62, 0.78, 0.94)))

	range_check = CheckButton.new()
	range_check.text = "Show 100 ft Acoustic Range Rings"
	range_check.button_pressed = false
	range_check.add_theme_font_override("font", FONT_UI)
	range_check.add_theme_font_size_override("font_size", 12)
	range_check.toggled.connect(func(v: bool) -> void: range_rings_toggled.emit(v))
	vb.add_child(range_check)

	beams_check = CheckButton.new()
	beams_check.text = "Show Diagonal Speaker Aim Beams"
	beams_check.button_pressed = true
	beams_check.add_theme_font_override("font", FONT_UI)
	beams_check.add_theme_font_size_override("font_size", 12)
	beams_check.toggled.connect(func(v: bool) -> void: aim_beams_toggled.emit(v))
	vb.add_child(beams_check)

	var recenter_btn := Button.new()
	recenter_btn.text = "Teleport Back to Center (0, 0)  [R]"
	_style_button(recenter_btn, Color(1.0, 0.82, 0.22))
	recenter_btn.pressed.connect(func() -> void: recenter_requested.emit())
	vb.add_child(recenter_btn)

func _build_bottom_hint_bar() -> void:
	var pill := PanelContainer.new()
	pill.name = "BottomHintPill"
	pill.anchor_left = 0.0
	pill.anchor_top = 1.0
	pill.anchor_bottom = 1.0
	pill.offset_left = 16
	pill.offset_top = -44
	pill.offset_bottom = -12
	pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.12, 0.84), Color(0.24, 0.34, 0.48, 0.65), 8))
	_get_root().add_child(pill)

	mode_banner_label = _make_label(
		"WALK MODE  |  [WASD] Walk  ·  [SHIFT] Sprint  ·  [TAB] Unlock Mouse for Controls  ·  [R] Center (0,0)",
		12,
		Color(0.86, 0.92, 0.98)
	)
	pill.add_child(mode_banner_label)

func _build_file_dialog() -> void:
	file_dialog = FileDialog.new()
	file_dialog.name = "AudioUploadDialog"
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.use_native_dialog = true
	file_dialog.title = "Select Audio Track (.mp3, .wav, .ogg)"
	file_dialog.filters = PackedStringArray(["*.mp3, *.wav, *.ogg ; Audio Files (*.mp3, *.wav, *.ogg)"])
	file_dialog.file_selected.connect(func(path: String) -> void:
		upload_song_requested.emit(path)
	)
	add_child(file_dialog)

func _on_open_file_dialog() -> void:
	file_dialog.popup_centered_ratio(0.65)

func set_walk_mode_indicator(is_walking: bool) -> void:
	if center_reticle != null:
		center_reticle.visible = is_walking
	if mode_banner_label != null:
		if is_walking:
			mode_banner_label.text = "WALK MODE  |  [WASD] Walk  ·  [SHIFT] Sprint  ·  [TAB] Unlock Mouse for Controls  ·  [R] Center (0,0)"
			mode_banner_label.add_theme_color_override("font_color", Color(0.86, 0.94, 1.0))
		else:
			mode_banner_label.text = "CONSOLE MODE (Cursor Unlocked)  |  Adjust sliders or upload audio  ·  Press [TAB] to resume Mouse-Look"
			mode_banner_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))

func set_track_info(title: String, status_text: String, is_error: bool = false) -> void:
	track_name_label.text = "Loaded: " + title
	telemetry_track_label.text = "TRACK: " + title
	status_msg_label.text = status_text
	status_msg_label.add_theme_color_override(
		"font_color",
		Color(0.98, 0.42, 0.42) if is_error else Color(0.55, 0.88, 0.72)
	)

func set_playback_state(is_playing: bool, pos_sec: float, duration_sec: float) -> void:
	play_pause_btn.text = "❚❚ Pause" if is_playing else "▶ Play"
	current_duration = maxf(0.0, duration_sec)
	if not is_dragging_seek:
		seek_slider.max_value = maxf(0.1, current_duration)
		seek_slider.value = clampf(pos_sec, 0.0, seek_slider.max_value)
	time_label.text = "%s / %s" % [_fmt_time(pos_sec), _fmt_time(current_duration)]

func set_speaker_ui_volume(index: int, percent: float, effective_ft: float, is_muted: bool) -> void:
	if index < 0 or index >= speaker_sliders.size():
		return
	speaker_sliders[index].set_value_no_signal(percent)
	if is_muted or percent <= 0.01:
		speaker_val_labels[index].text = "MUTED"
	else:
		speaker_val_labels[index].text = "%d%% · %.0f ft" % [roundi(percent), effective_ft]

func update_live_telemetry(player_pos_m: Vector3, angle_deg: float, rot_dir: int, rpm: float, vu_levels: Array[float]) -> void:
	var x_ft: float = ArenaConstants.m_to_ft(player_pos_m.x)
	var z_ft: float = ArenaConstants.m_to_ft(player_pos_m.z)
	telemetry_pos_label.text = "POS: (%+.1f ft, %+.1f ft)" % [x_ft, z_ft]
	telemetry_quad_label.text = ArenaConstants.get_quadrant_label(player_pos_m)

	var dir_str: String = "STOPPED"
	if rot_dir > 0 and rpm > 0.01:
		dir_str = "CW %.2f RPM" % rpm
	elif rot_dir < 0 and rpm > 0.01:
		dir_str = "CCW %.2f RPM" % rpm

	var norm_deg: float = fposmod(angle_deg, 360.0)
	telemetry_rot_label.text = "EDGE: %.1f° · %s" % [norm_deg, dir_str]
	angle_readout_label.text = "Current Angle: %.1f° · %s" % [norm_deg, dir_str]

	for i in range(mini(vu_levels.size(), speaker_vu_bars.size())):
		speaker_vu_bars[i].value = vu_levels[i]

func _highlight_rotation_dir(dir: int) -> void:
	_style_button(ccw_btn, Color(0.24, 0.84, 0.98), dir < 0)
	_style_button(stop_rot_btn, Color(0.95, 0.45, 0.35), dir == 0)
	_style_button(cw_btn, Color(0.98, 0.65, 0.18), dir > 0)

func _fmt_time(sec: float) -> String:
	var total: int = maxi(0, int(floor(sec)))
	var mins: int = int(floor(float(total) / 60.0))
	var rem: int = total % 60
	return "%d:%02d" % [mins, rem]
