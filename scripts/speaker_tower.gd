class_name SpeakerTower
extends Node3D

const SUBWOOFER_SCENE: PackedScene = preload("res://assets/models/speakers/home-theater-subwoofer.glb")
const MONITOR_SCENE: PackedScene = preload("res://assets/models/speakers/studio-monitor-speaker.glb")
const FLOODLIGHT_SCENE: PackedScene = preload("res://assets/models/flood_lights/flood_lights_1k.gltf")
const CABLES_SCENE: PackedScene = preload("res://assets/models/cables/modular_electric_cables_1k.gltf")

var speaker_index: int = 0
var accent_color: Color = Color.CYAN
var bus_name: String = "Master"

var volume_percent: float = 80.0
var master_percent: float = 100.0
var muted: bool = false
var current_level_linear: float = 0.0

var audio_player: AudioStreamPlayer3D
var status_label: Label3D
var vu_bar_mesh: MeshInstance3D
var vu_bar_material: StandardMaterial3D
var range_ring: MeshInstance3D
var aim_beam: MeshInstance3D
var speaker_visual_root: Node3D
var corner_spot: SpotLight3D

func setup(index: int, color: Color, audio_bus: String) -> void:
	speaker_index = index
	accent_color = color
	bus_name = audio_bus
	name = "SpeakerTower_%d" % (index + 1)

	_build_base_plinth()
	_build_open_source_speaker_stack()
	_build_stage_props()
	_build_audio_player()
	_build_visual_indicators()
	_apply_volume()

func _build_base_plinth() -> void:
	# Heavy industrial acoustic isolation platform sitting flush on the corner deck
	var plinth_body := StaticBody3D.new()
	plinth_body.name = "TowerCollision"
	add_child(plinth_body)

	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(2.4, 4.4, 2.0)
	col.shape = box_shape
	col.position = Vector3(0.0, 2.2, 0.0)
	plinth_body.add_child(col)

	var plinth_mesh := MeshInstance3D.new()
	var plinth_box := BoxMesh.new()
	plinth_box.size = Vector3(2.4, 0.28, 1.95)
	plinth_mesh.mesh = plinth_box
	plinth_mesh.position = Vector3(0.0, 0.14, 0.0)
	var plinth_mat := StandardMaterial3D.new()
	plinth_mat.albedo_color = Color(0.11, 0.12, 0.14)
	plinth_mat.metallic = 0.72
	plinth_mat.roughness = 0.38
	plinth_mesh.material_override = plinth_mat
	add_child(plinth_mesh)

	# Glowing accent rim on front edge of plinth
	var trim := MeshInstance3D.new()
	var trim_box := BoxMesh.new()
	trim_box.size = Vector3(2.44, 0.06, 0.08)
	trim.mesh = trim_box
	trim.position = Vector3(0.0, 0.24, -0.96)
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = accent_color
	trim_mat.emission_enabled = true
	trim_mat.emission = accent_color
	trim_mat.emission_energy_multiplier = 2.4
	trim.material_override = trim_mat
	add_child(trim)

func _build_open_source_speaker_stack() -> void:
	speaker_visual_root = Node3D.new()
	speaker_visual_root.name = "SpeakerModels"
	add_child(speaker_visual_root)

	# NOTE: look_at((0,0,0)) aligns -Z directly toward the arena center (0,0).
	# Mint CC0 GLB speakers face +Z by default, so we rotate them 180 deg around Y
	# so their woofers/cones face -Z (directly across 0,0 toward the opposite corner).

	# 1. Massive lower CC0 Home Theater Subwoofer base
	var sub_scale: float = 1.28
	var sub_instance: Node3D = SUBWOOFER_SCENE.instantiate() as Node3D
	sub_instance.name = "CC0_Subwoofer"
	sub_instance.scale = Vector3(sub_scale, sub_scale * 1.08, sub_scale)
	# GLB Y bounds are [-0.958, +0.943]; place bottom flush on plinth top (Y = 0.28)
	var sub_height: float = (0.943 + 0.958) * (sub_scale * 1.08)
	var sub_base_y: float = 0.28 + 0.958 * (sub_scale * 1.08)
	sub_instance.position = Vector3(0.0, sub_base_y, 0.0)
	sub_instance.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	speaker_visual_root.add_child(sub_instance)

	# 2. Upper CC0 Studio Monitor Speaker mounted directly atop the subwoofer
	var mon_scale: float = 1.15
	var mon_instance: Node3D = MONITOR_SCENE.instantiate() as Node3D
	mon_instance.name = "CC0_StudioMonitor"
	mon_instance.scale = Vector3(mon_scale, mon_scale, mon_scale)
	var mon_base_y: float = 0.28 + sub_height + 0.948 * mon_scale - 0.04
	mon_instance.position = Vector3(0.0, mon_base_y, 0.0)
	mon_instance.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	speaker_visual_root.add_child(mon_instance)

func _build_stage_props() -> void:
	# Real CC0 Poly Haven stage floodlight positioned to the side of the speaker tower
	var light_prop: Node3D = FLOODLIGHT_SCENE.instantiate() as Node3D
	light_prop.name = "CC0_FloodLight"
	light_prop.position = Vector3(1.85, 0.0, -0.35)
	light_prop.scale = Vector3(1.35, 1.35, 1.35)
	light_prop.rotation_degrees = Vector3(0.0, 210.0, 0.0)
	add_child(light_prop)

	# Real CC0 Poly Haven modular electric cables routed neatly at the speaker base
	var cables_prop: Node3D = CABLES_SCENE.instantiate() as Node3D
	cables_prop.name = "CC0_StageCables"
	cables_prop.position = Vector3(-1.45, 0.01, 0.55)
	cables_prop.scale = Vector3(1.1, 1.1, 1.1)
	add_child(cables_prop)

	# Warm/tinted spotlight illuminating the speaker rig and casting light inward
	corner_spot = SpotLight3D.new()
	corner_spot.name = "TowerAccentSpot"
	corner_spot.position = Vector3(1.85, 2.8, -0.5)
	corner_spot.light_color = accent_color.lerp(Color.WHITE, 0.55)
	corner_spot.light_energy = 4.5
	corner_spot.spot_range = 16.0
	corner_spot.spot_angle = 52.0
	corner_spot.shadow_enabled = false
	add_child(corner_spot)
	corner_spot.look_at_from_position(corner_spot.position, Vector3(0.0, 1.8, -4.0), Vector3.UP)

func _build_audio_player() -> void:
	audio_player = AudioStreamPlayer3D.new()
	audio_player.name = "SpatialAudioPlayer"
	audio_player.bus = bus_name
	# Acoustic driver height (~7.5 ft) facing -Z toward (0,0)
	audio_player.position = Vector3(0.0, 2.3, -0.75)
	# Exact 100-foot maximum acoustic output (30.48 meters)
	audio_player.max_distance = ArenaConstants.SPEAKER_MAX_RANGE_M
	audio_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	audio_player.unit_size = 10.0
	audio_player.max_db = 4.0
	# Realistic forward speaker projection facing diagonally inward across (0,0)
	audio_player.emission_angle_enabled = true
	audio_player.emission_angle_degrees = 75.0
	audio_player.emission_angle_filter_attenuation_db = -5.5
	audio_player.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	add_child(audio_player)

func _build_visual_indicators() -> void:
	# Floating 3D tower ID & live volume label cleanly above the speaker stack
	status_label = Label3D.new()
	status_label.name = "SpeakerStatusLabel"
	status_label.position = Vector3(0.0, 6.18, 0.0)
	status_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	status_label.pixel_size = 0.011
	status_label.font_size = 46
	status_label.outline_size = 10
	status_label.modulate = accent_color.lerp(Color.WHITE, 0.3)
	status_label.text = "%s\n80%% · 80 ft" % ArenaConstants.SPEAKER_SHORT_TAGS[speaker_index]
	add_child(status_label)

	# Live reactive VU level bar mounted cleanly above the upper cabinet front edge
	vu_bar_mesh = MeshInstance3D.new()
	vu_bar_mesh.name = "LiveVUBar"
	var vu_box := BoxMesh.new()
	vu_box.size = Vector3(1.6, 0.14, 0.12)
	vu_bar_mesh.mesh = vu_box
	vu_bar_mesh.position = Vector3(0.0, 5.26, -0.58)
	vu_bar_material = StandardMaterial3D.new()
	vu_bar_material.albedo_color = accent_color
	vu_bar_material.emission_enabled = true
	vu_bar_material.emission = accent_color
	vu_bar_material.emission_energy_multiplier = 2.0
	vu_bar_mesh.material_override = vu_bar_material
	add_child(vu_bar_mesh)

	# Toggleable 100-foot acoustic output coverage ring (radius = 30.48 m)
	range_ring = _create_circle_ring_mesh(
		ArenaConstants.SPEAKER_MAX_RANGE_M,
		0.14,
		96,
		Color(accent_color.r, accent_color.g, accent_color.b, 0.42)
	)
	range_ring.name = "RangeRing100Ft"
	range_ring.position = Vector3(0.0, 0.035 + float(speaker_index) * 0.004, 0.0)
	range_ring.visible = false
	add_child(range_ring)

	# Toggleable diagonal aim beam extending from each corner speaker directly to (0, 0)
	aim_beam = MeshInstance3D.new()
	aim_beam.name = "DiagonalAimBeam"
	var beam_len: float = ArenaConstants.SPEAKER_CORNER_OFFSET_M * sqrt(2.0)
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(0.075, 0.022, beam_len)
	aim_beam.mesh = beam_mesh
	aim_beam.position = Vector3(0.0, 0.045 + float(speaker_index) * 0.002, -beam_len * 0.5)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.albedo_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.55)
	aim_beam.material_override = beam_mat
	aim_beam.visible = true
	add_child(aim_beam)

func _create_circle_ring_mesh(radius: float, thickness: float, segments: int, color: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner_r: float = maxf(0.05, radius - thickness * 0.5)
	var outer_r: float = radius + thickness * 0.5
	for i in range(segments):
		var a0: float = TAU * float(i) / float(segments)
		var a1: float = TAU * float(i + 1) / float(segments)
		var p0_in := Vector3(cos(a0) * inner_r, 0.0, sin(a0) * inner_r)
		var p0_out := Vector3(cos(a0) * outer_r, 0.0, sin(a0) * outer_r)
		var p1_in := Vector3(cos(a1) * inner_r, 0.0, sin(a1) * inner_r)
		var p1_out := Vector3(cos(a1) * outer_r, 0.0, sin(a1) * outer_r)

		st.set_normal(Vector3.UP)
		st.add_vertex(p0_in)
		st.add_vertex(p0_out)
		st.add_vertex(p1_out)

		st.add_vertex(p0_in)
		st.add_vertex(p1_out)
		st.add_vertex(p1_in)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	mi.material_override = mat
	return mi

func set_volume_percent(val: float) -> void:
	volume_percent = clampf(val, 0.0, 100.0)
	_apply_volume()

func set_master_percent(val: float) -> void:
	master_percent = clampf(val, 0.0, 100.0)
	_apply_volume()

func set_muted(is_muted: bool) -> void:
	muted = is_muted
	_apply_volume()

func get_effective_output_ratio() -> float:
	if muted:
		return 0.0
	return (volume_percent / 100.0) * (master_percent / 100.0)

func _apply_volume() -> void:
	var ratio: float = get_effective_output_ratio()
	if audio_player != null:
		if ratio <= 0.001:
			audio_player.volume_db = -80.0
		else:
			audio_player.volume_db = linear_to_db(ratio)

	# Scale visual 100 ft coverage ring & label to reflect current effective output
	if range_ring != null:
		var visual_scale: float = maxf(0.02, ratio)
		range_ring.scale = Vector3(visual_scale, 1.0, visual_scale)

	if status_label != null:
		if muted or volume_percent <= 0.01:
			status_label.text = "%s\nMUTED" % ArenaConstants.SPEAKER_SHORT_TAGS[speaker_index]
		else:
			var eff_ft: float = ArenaConstants.SPEAKER_MAX_RANGE_FT * ratio
			status_label.text = "%s\n%d%% · %.0f ft" % [
				ArenaConstants.SPEAKER_SHORT_TAGS[speaker_index],
				roundi(volume_percent),
				eff_ft,
			]

func set_range_ring_visible(show_ring: bool) -> void:
	if range_ring != null:
		range_ring.visible = show_ring

func set_aim_beam_visible(show_beam: bool) -> void:
	if aim_beam != null:
		aim_beam.visible = show_beam

func _process(delta: float) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	var target_level: float = 0.0
	if bus_idx >= 0 and audio_player != null and audio_player.playing and not muted:
		var peak_l: float = AudioServer.get_bus_peak_volume_left_db(bus_idx, 0)
		var peak_r: float = AudioServer.get_bus_peak_volume_right_db(bus_idx, 0)
		var peak_db: float = maxf(peak_l, peak_r)
		target_level = clampf(inverse_lerp(-54.0, 0.0, peak_db), 0.0, 1.0)

	current_level_linear = lerpf(current_level_linear, target_level, minf(1.0, delta * 14.0))

	if vu_bar_mesh != null:
		var active_ratio: float = get_effective_output_ratio()
		var bar_w: float = clampf(0.08 + current_level_linear * 0.92, 0.08, 1.0) * maxf(0.15, active_ratio)
		vu_bar_mesh.scale = Vector3(bar_w, 1.0 + current_level_linear * 0.45, 1.0)
		if vu_bar_material != null:
			vu_bar_material.emission_energy_multiplier = 0.4 if muted else (1.2 + current_level_linear * 4.5)

	# Subtle acoustic cabinet pulse when bass hits
	if speaker_visual_root != null:
		var pulse: float = 1.0 + current_level_linear * 0.025
		speaker_visual_root.scale = Vector3(pulse, 1.0 + current_level_linear * 0.015, pulse)
