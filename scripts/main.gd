class_name MainController
extends Node3D

const DEMO_TRACK_PATH: String = "res://assets/audio/demo_electronic_loop.mp3"

var arena_builder: ArenaBuilder
var player: PlayerController
var ui: ControlPanelUI

var speaker_buses: Array[String] = []
var current_stream: AudioStream = null
var current_track_title: String = "demo_electronic_loop.mp3 (CC0)"
var is_playing: bool = false
var is_paused: bool = false
var paused_position: float = 0.0
var loop_enabled: bool = true

var rotation_direction: int = 0 # -1 = CCW, 0 = STOPPED, +1 = CW
var rotation_rpm: float = 3.0
var outer_angle_deg: float = 0.0
var master_volume_percent: float = 100.0
var sync_check_timer: float = 0.0

func _ready() -> void:
	_setup_audio_buses()

	arena_builder = ArenaBuilder.new()
	arena_builder.name = "Arena"
	add_child(arena_builder)
	arena_builder.build_arena(speaker_buses)

	player = PlayerController.new()
	player.name = "FirstPersonPlayer"
	player.rotating_frame_ref = arena_builder.rotating_outer_frame
	add_child(player)
	player.recenter_to_origin()

	ui = ControlPanelUI.new()
	ui.name = "ControlPanelUI"
	add_child(ui)
	_connect_ui_signals()

	# Start in mouse-look walk mode right at (0,0); Tab unlocks cursor for controls
	player.set_mouse_look(true)
	ui.set_walk_mode_indicator(true)

	# Preload the bundled CC0 demo loop so the user can test immediately or upload any file
	_load_track(DEMO_TRACK_PATH, false)

func _setup_audio_buses() -> void:
	speaker_buses.clear()
	for i in range(4):
		var bname: String = "Speaker%d" % (i + 1)
		if AudioServer.get_bus_index(bname) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bname)
			AudioServer.set_bus_send(idx, "Master")
		speaker_buses.append(bname)

func _connect_ui_signals() -> void:
	ui.upload_song_requested.connect(func(path: String) -> void: _load_track(path, true))
	ui.load_demo_requested.connect(func() -> void: _load_track(DEMO_TRACK_PATH, true))
	ui.play_pause_requested.connect(_toggle_play_pause)
	ui.stop_audio_requested.connect(_stop_audio)
	ui.loop_toggled.connect(_on_loop_toggled)
	ui.seek_requested.connect(_seek_audio)

	ui.master_volume_changed.connect(_on_master_volume_changed)
	ui.sync_all_volumes_requested.connect(_on_sync_all_volumes)
	ui.speaker_volume_changed.connect(_on_speaker_volume_changed)
	ui.speaker_mute_toggled.connect(_on_speaker_mute_toggled)

	ui.rotation_direction_changed.connect(func(dir: int) -> void: rotation_direction = dir)
	ui.rotation_speed_changed.connect(func(rpm: float) -> void: rotation_rpm = clampf(rpm, 0.0, 20.0))
	ui.reset_rotation_requested.connect(_reset_outer_rotation)

	ui.range_rings_toggled.connect(func(show_r: bool) -> void:
		for spk in arena_builder.speakers:
			spk.set_range_ring_visible(show_r)
	)
	ui.aim_beams_toggled.connect(func(show_b: bool) -> void:
		for spk in arena_builder.speakers:
			spk.set_aim_beam_visible(show_b)
	)
	ui.recenter_requested.connect(func() -> void: player.recenter_to_origin())
	ui.resume_walk_requested.connect(func() -> void: _set_walk_mode(true))

func _set_walk_mode(walk: bool) -> void:
	player.set_mouse_look(walk)
	ui.set_walk_mode_indicator(walk)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_controls"):
		_set_walk_mode(not player.mouse_look_enabled)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			_set_walk_mode(false)
			get_viewport().set_input_as_handled()
	if event.is_action_pressed("recenter_player"):
		player.recenter_to_origin()
		get_viewport().set_input_as_handled()

func _load_track(path: String, auto_play: bool) -> void:
	var result: Dictionary = AudioLoader.load_audio_file(path)
	if not result.get("ok", false):
		ui.set_track_info(current_track_title, str(result.get("error", "Audio load failed.")), true)
		return

	_stop_audio()
	current_stream = result["stream"] as AudioStream
	AudioLoader.set_stream_loop(current_stream, loop_enabled)
	current_track_title = str(result.get("title", "Audio Track"))

	for spk in arena_builder.speakers:
		spk.audio_player.stream = current_stream

	var dur: float = current_stream.get_length() if current_stream != null else 0.0
	ui.set_track_info(current_track_title, "Synced across all 4 corner speakers (100 ft max output).", false)
	ui.set_playback_state(false, 0.0, dur)

	if auto_play:
		_start_all_speakers_at(0.0)

func _start_all_speakers_at(pos_sec: float) -> void:
	if current_stream == null:
		return
	var dur: float = current_stream.get_length()
	var clamped_pos: float = clampf(pos_sec, 0.0, maxf(0.0, dur - 0.05))
	for spk in arena_builder.speakers:
		spk.audio_player.play(clamped_pos)
	is_playing = true
	is_paused = false
	paused_position = clamped_pos

func _toggle_play_pause() -> void:
	if current_stream == null:
		return
	if is_playing:
		paused_position = _get_master_playback_position()
		for spk in arena_builder.speakers:
			spk.audio_player.stop()
		is_playing = false
		is_paused = true
	else:
		var start_pos: float = paused_position if is_paused else 0.0
		_start_all_speakers_at(start_pos)

func _stop_audio() -> void:
	for spk in arena_builder.speakers:
		spk.audio_player.stop()
	is_playing = false
	is_paused = false
	paused_position = 0.0
	var dur: float = current_stream.get_length() if current_stream != null else 0.0
	ui.set_playback_state(false, 0.0, dur)

func _seek_audio(time_sec: float) -> void:
	if current_stream == null:
		return
	paused_position = time_sec
	if is_playing:
		_start_all_speakers_at(time_sec)
	else:
		ui.set_playback_state(false, time_sec, current_stream.get_length())

func _on_loop_toggled(enabled: bool) -> void:
	loop_enabled = enabled
	AudioLoader.set_stream_loop(current_stream, enabled)

func _on_master_volume_changed(percent: float) -> void:
	master_volume_percent = percent
	for i in range(arena_builder.speakers.size()):
		var spk: SpeakerTower = arena_builder.speakers[i]
		spk.set_master_percent(percent)
		ui.set_speaker_ui_volume(i, spk.volume_percent, ArenaConstants.SPEAKER_MAX_RANGE_FT * spk.get_effective_output_ratio(), spk.muted)

func _on_sync_all_volumes(percent: float) -> void:
	for i in range(arena_builder.speakers.size()):
		var spk: SpeakerTower = arena_builder.speakers[i]
		spk.set_volume_percent(percent)
		ui.set_speaker_ui_volume(i, spk.volume_percent, ArenaConstants.SPEAKER_MAX_RANGE_FT * spk.get_effective_output_ratio(), spk.muted)

func _on_speaker_volume_changed(index: int, percent: float) -> void:
	if index < 0 or index >= arena_builder.speakers.size():
		return
	var spk: SpeakerTower = arena_builder.speakers[index]
	spk.set_volume_percent(percent)
	ui.set_speaker_ui_volume(index, spk.volume_percent, ArenaConstants.SPEAKER_MAX_RANGE_FT * spk.get_effective_output_ratio(), spk.muted)

func _on_speaker_mute_toggled(index: int, is_muted: bool) -> void:
	if index < 0 or index >= arena_builder.speakers.size():
		return
	var spk: SpeakerTower = arena_builder.speakers[index]
	spk.set_muted(is_muted)
	ui.set_speaker_ui_volume(index, spk.volume_percent, ArenaConstants.SPEAKER_MAX_RANGE_FT * spk.get_effective_output_ratio(), spk.muted)

func _reset_outer_rotation() -> void:
	outer_angle_deg = 0.0
	if arena_builder.rotating_outer_frame != null:
		arena_builder.rotating_outer_frame.rotation.y = 0.0

func _get_master_playback_position() -> float:
	if arena_builder.speakers.is_empty():
		return 0.0
	var p: AudioStreamPlayer3D = arena_builder.speakers[0].audio_player
	if p.playing:
		return p.get_playback_position()
	return paused_position

func _process(delta: float) -> void:
	# Rotate ONLY the outer square edge & 4 corner speakers from their current angle!
	# Top-down right-handed Godot Y-axis:
	#   CW  (+1) => decrease rotation.y
	#   CCW (-1) => increase rotation.y
	if rotation_direction != 0 and rotation_rpm > 0.001 and arena_builder.rotating_outer_frame != null:
		var deg_per_sec: float = rotation_rpm * 6.0 # 1 RPM = 360 deg / 60 sec = 6 deg/sec
		var delta_deg: float = deg_per_sec * delta * float(rotation_direction)
		outer_angle_deg = fposmod(outer_angle_deg + delta_deg, 360.0)
		arena_builder.rotating_outer_frame.rotation.y = deg_to_rad(-outer_angle_deg)

	# Keep playback UI & multi-speaker synchronization tight
	if is_playing and current_stream != null:
		var still_playing: bool = false
		for spk in arena_builder.speakers:
			if spk.audio_player.playing:
				still_playing = true
				break
		if not still_playing:
			is_playing = false
			is_paused = false
			paused_position = 0.0
			ui.set_playback_state(false, 0.0, current_stream.get_length())
		else:
			var pos: float = _get_master_playback_position()
			ui.set_playback_state(true, pos, current_stream.get_length())
			sync_check_timer += delta
			if sync_check_timer >= 0.75:
				sync_check_timer = 0.0
				_resync_speakers_if_drifted(pos)

	var vu_levels: Array[float] = []
	for spk in arena_builder.speakers:
		vu_levels.append(spk.current_level_linear)

	ui.update_live_telemetry(
		player.global_position,
		outer_angle_deg,
		rotation_direction,
		rotation_rpm,
		vu_levels
	)

func _resync_speakers_if_drifted(ref_pos: float) -> void:
	for i in range(1, arena_builder.speakers.size()):
		var p: AudioStreamPlayer3D = arena_builder.speakers[i].audio_player
		if p.playing and absf(p.get_playback_position() - ref_pos) > 0.045:
			p.seek(ref_pos)
