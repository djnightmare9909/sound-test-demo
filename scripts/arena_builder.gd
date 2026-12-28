class_name ArenaBuilder
extends Node3D

const HDRI_TEX: Texture2D = preload("res://assets/hdri/small_hangar_01_2k.hdr")

const CONCRETE_DIFF: Texture2D = preload("res://assets/textures/concrete_floor_03/concrete_floor_03_Diffuse.jpg")
const CONCRETE_NOR: Texture2D = preload("res://assets/textures/concrete_floor_03/concrete_floor_03_nor_gl.jpg")
const CONCRETE_ROUGH: Texture2D = preload("res://assets/textures/concrete_floor_03/concrete_floor_03_Rough.jpg")

const METAL_DIFF: Texture2D = preload("res://assets/textures/metal_plate/metal_plate_Diffuse.jpg")
const METAL_NOR: Texture2D = preload("res://assets/textures/metal_plate/metal_plate_nor_gl.jpg")
const METAL_ROUGH: Texture2D = preload("res://assets/textures/metal_plate/metal_plate_Rough.jpg")

const TRACK_DIFF: Texture2D = preload("res://assets/textures/rubberized_track/rubberized_track_Diffuse.jpg")
const TRACK_NOR: Texture2D = preload("res://assets/textures/rubberized_track/rubberized_track_nor_gl.jpg")
const TRACK_ROUGH: Texture2D = preload("res://assets/textures/rubberized_track/rubberized_track_Rough.jpg")

var stationary_arena: Node3D
var rotating_outer_frame: Node3D
var speakers: Array[SpeakerTower] = []

func build_arena(speaker_buses: Array[String]) -> void:
	_build_environment_and_lighting()

	stationary_arena = Node3D.new()
	stationary_arena.name = "StationaryArena"
	add_child(stationary_arena)

	rotating_outer_frame = Node3D.new()
	rotating_outer_frame.name = "RotatingOuterFrame"
	add_child(rotating_outer_frame)

	_build_stationary_subfloor()
	_build_stationary_inner_circle()
	_build_quadrant_lines_and_grid()
	_build_center_crosshair_marker()
	_build_inscribed_circle_seam()

	_build_rotating_outer_square_deck()
	_build_rotating_perimeter_rails()
	_build_corner_speakers(speaker_buses)

func _build_environment_and_lighting() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = HDRI_TEX
	sky_mat.energy_multiplier = 0.85
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.14
	env.glow_hdr_threshold = 1.15
	env.fog_enabled = true
	env.fog_light_color = Color(0.11, 0.13, 0.17)
	env.fog_density = 0.0028

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "KeyLight"
	sun.light_color = Color(0.97, 0.98, 1.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.rotation_degrees = Vector3(-54.0, 28.0, 0.0)
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.name = "FillLight"
	fill.light_color = Color(0.72, 0.84, 1.0)
	fill.light_energy = 0.4
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-35.0, -142.0, 0.0)
	add_child(fill)

func _build_stationary_subfloor() -> void:
	# Continuous level walkable floor spanning well beyond the rotating square corners (70.71 ft)
	var body := StaticBody3D.new()
	body.name = "WalkableSubfloor"
	stationary_arena.add_child(body)

	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(160.0, 0.5, 160.0)
	col.shape = box_shape
	col.position = Vector3(0.0, -0.25, 0.0)
	body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(160.0, 160.0)
	mesh_inst.mesh = plane
	mesh_inst.position = Vector3(0.0, -0.006, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = TRACK_DIFF
	mat.normal_enabled = true
	mat.normal_texture = TRACK_NOR
	mat.roughness_texture = TRACK_ROUGH
	mat.albedo_color = Color(0.20, 0.22, 0.27)
	mat.uv1_scale = Vector3(48.0, 48.0, 1.0)
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

func _build_stationary_inner_circle() -> void:
	# The stationary 98 ft diameter circular interior (R = 49 ft) that NEVER rotates
	var r: float = ArenaConstants.INNER_CIRCLE_RADIUS_M
	var segs: int = 128

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_scale: float = 0.28
	for i in range(segs):
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs)
		var p0 := Vector3(cos(a0) * r, 0.0, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, 0.0, sin(a1) * r)

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(Vector3.ZERO)

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(p0.x * uv_scale, p0.z * uv_scale))
		st.add_vertex(p0)

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(p1.x * uv_scale, p1.z * uv_scale))
		st.add_vertex(p1)

	var mi := MeshInstance3D.new()
	mi.name = "StationaryInnerCircleFloor"
	mi.mesh = st.commit()
	mi.position = Vector3(0.0, 0.002, 0.0)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = CONCRETE_DIFF
	mat.normal_enabled = true
	mat.normal_texture = CONCRETE_NOR
	mat.normal_scale = 0.7
	mat.roughness_texture = CONCRETE_ROUGH
	mat.albedo_color = Color(0.68, 0.71, 0.76)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	stationary_arena.add_child(mi)

func _build_quadrant_lines_and_grid() -> void:
	var grid_root := Node3D.new()
	grid_root.name = "StationaryQuadrantLines"
	stationary_arena.add_child(grid_root)

	var r: float = ArenaConstants.INNER_CIRCLE_RADIUS_M
	var axis_len: float = r * 2.0

	# Always-visible glowing main quadrant divider lines (X = 0 and Z = 0)
	var line_mat := StandardMaterial3D.new()
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.albedo_color = Color(0.28, 0.92, 1.0, 1.0)
	line_mat.emission_enabled = true
	line_mat.emission = Color(0.28, 0.92, 1.0, 1.0)
	line_mat.emission_energy_multiplier = 1.65

	# Dark contrast backing beneath the glowing lines so they stay readable at every distance
	var backing_mat := StandardMaterial3D.new()
	backing_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	backing_mat.albedo_color = Color(0.04, 0.06, 0.09, 1.0)

	# North-South (Z axis, X = 0) & East-West (X axis, Z = 0)
	_add_floor_bar(grid_root, Vector3(0.0, 0.011, 0.0), Vector3(0.22, 0.006, axis_len), backing_mat)
	_add_floor_bar(grid_root, Vector3(0.0, 0.014, 0.0), Vector3(0.11, 0.006, axis_len), line_mat)
	_add_floor_bar(grid_root, Vector3(0.0, 0.011, 0.0), Vector3(axis_len, 0.006, 0.22), backing_mat)
	_add_floor_bar(grid_root, Vector3(0.0, 0.014, 0.0), Vector3(axis_len, 0.006, 0.11), line_mat)

	# Subtle 10-foot reference grid clipped cleanly inside the R = 49 ft stationary circle
	var sub_grid_mat := StandardMaterial3D.new()
	sub_grid_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sub_grid_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sub_grid_mat.albedo_color = Color(0.58, 0.78, 0.92, 0.24)

	for step_ft in [-40, -30, -20, -10, 10, 20, 30, 40]:
		var offset_m: float = ArenaConstants.ft_to_m(float(step_ft))
		var half_chord: float = sqrt(maxf(0.0, r * r - offset_m * offset_m))
		if half_chord > 0.2:
			_add_floor_bar(grid_root, Vector3(offset_m, 0.007, 0.0), Vector3(0.032, 0.004, half_chord * 2.0), sub_grid_mat)
			_add_floor_bar(grid_root, Vector3(0.0, 0.007, offset_m), Vector3(half_chord * 2.0, 0.004, 0.032), sub_grid_mat)

	# Foot-scale tick labels along the N/S/E/W axes
	for dist_ft in [10, 20, 30, 40]:
		var d_m: float = ArenaConstants.ft_to_m(float(dist_ft))
		_add_floor_label(grid_root, "%d'" % dist_ft, Vector3(0.45, 0.02, -d_m), 26, Color(0.62, 0.92, 1.0, 0.85))
		_add_floor_label(grid_root, "%d'" % dist_ft, Vector3(0.45, 0.02, d_m), 26, Color(0.62, 0.92, 1.0, 0.85))
		_add_floor_label(grid_root, "%d'" % dist_ft, Vector3(d_m, 0.02, -0.45), 26, Color(0.62, 0.92, 1.0, 0.85))
		_add_floor_label(grid_root, "%d'" % dist_ft, Vector3(-d_m, 0.02, -0.45), 26, Color(0.62, 0.92, 1.0, 0.85))

	# Quadrant floor labels inside the 4 stationary quadrants
	var q_pos: float = ArenaConstants.ft_to_m(24.0)
	_add_floor_label(grid_root, "QUADRANT 1\nNORTH-WEST", Vector3(-q_pos, 0.02, -q_pos), 44, Color(0.55, 0.88, 0.98, 0.55))
	_add_floor_label(grid_root, "QUADRANT 2\nNORTH-EAST", Vector3(q_pos, 0.02, -q_pos), 44, Color(0.98, 0.78, 0.45, 0.55))
	_add_floor_label(grid_root, "QUADRANT 3\nSOUTH-EAST", Vector3(q_pos, 0.02, q_pos), 44, Color(0.96, 0.55, 0.78, 0.55))
	_add_floor_label(grid_root, "QUADRANT 4\nSOUTH-WEST", Vector3(-q_pos, 0.02, q_pos), 44, Color(0.52, 0.94, 0.72, 0.55))

	# Cardinal compass markers near the circular seam
	var c_dist: float = ArenaConstants.ft_to_m(45.5)
	_add_floor_label(grid_root, "N", Vector3(0.0, 0.022, -c_dist), 56, Color(0.95, 0.98, 1.0, 0.92))
	_add_floor_label(grid_root, "S", Vector3(0.0, 0.022, c_dist), 56, Color(0.95, 0.98, 1.0, 0.92))
	_add_floor_label(grid_root, "E", Vector3(c_dist, 0.022, 0.0), 56, Color(0.95, 0.98, 1.0, 0.92))
	_add_floor_label(grid_root, "W", Vector3(-c_dist, 0.022, 0.0), 56, Color(0.95, 0.98, 1.0, 0.92))

func _build_center_crosshair_marker() -> void:
	# Exact 5 ft x 5 ft circle (diameter 5.0 ft / radius 2.5 ft = 0.762 m) with crisp crosshair at (0,0)
	var center_root := Node3D.new()
	center_root.name = "CenterOriginMarker5x5Ft"
	stationary_arena.add_child(center_root)

	var r: float = ArenaConstants.CENTER_CIRCLE_RADIUS_M # 0.762 m

	# Subtle dark metallic disc inside the 5 ft circle so the crosshair pops sharply
	var pad := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.012
	cyl.radial_segments = 64
	pad.mesh = cyl
	pad.position = Vector3(0.0, 0.008, 0.0)
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.08, 0.11, 0.16, 0.92)
	pad_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pad_mat.roughness = 0.35
	pad.material_override = pad_mat
	center_root.add_child(pad)

	# Bright golden-amber 5 ft diameter outer circle ring
	var gold_color := Color(1.0, 0.82, 0.18, 1.0)
	var outer_ring := _create_flat_ring(r, 0.075, 72, gold_color, 2.2)
	outer_ring.position = Vector3(0.0, 0.018, 0.0)
	center_root.add_child(outer_ring)

	# Inner precision target ring (radius 1.0 ft)
	var inner_ring := _create_flat_ring(ArenaConstants.ft_to_m(1.0), 0.032, 48, Color(0.32, 0.94, 1.0, 1.0), 1.8)
	inner_ring.position = Vector3(0.0, 0.019, 0.0)
	center_root.add_child(inner_ring)

	# Crisp crosshair arms right across the 5 ft circle intersecting directly at (0, 0)
	var cross_mat := StandardMaterial3D.new()
	cross_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cross_mat.albedo_color = gold_color
	cross_mat.emission_enabled = true
	cross_mat.emission = gold_color
	cross_mat.emission_energy_multiplier = 2.4

	_add_floor_bar(center_root, Vector3(0.0, 0.021, 0.0), Vector3(0.055, 0.006, r * 2.0), cross_mat)
	_add_floor_bar(center_root, Vector3(0.0, 0.021, 0.0), Vector3(r * 2.0, 0.006, 0.055), cross_mat)

	# Exact origin bullseye pip at (0, 0)
	var pip := MeshInstance3D.new()
	var pip_cyl := CylinderMesh.new()
	pip_cyl.top_radius = 0.06
	pip_cyl.bottom_radius = 0.06
	pip_cyl.height = 0.012
	pip.mesh = pip_cyl
	pip.position = Vector3(0.0, 0.022, 0.0)
	pip.material_override = cross_mat
	center_root.add_child(pip)

	_add_floor_label(center_root, "(0, 0) ORIGIN · 5 FT × 5 FT", Vector3(0.0, 0.024, r + 0.34), 24, gold_color)

func _build_inscribed_circle_seam() -> void:
	# Mechanical circular seam collar at R = 49.0 ft marking the exact cutoff before the 100x100 ft square
	var seam_r: float = ArenaConstants.INNER_CIRCLE_RADIUS_M
	var steel_ring := _create_flat_ring(seam_r + 0.04, 0.24, 128, Color(0.18, 0.22, 0.28, 1.0), 0.0)
	seam_r = ArenaConstants.INNER_CIRCLE_RADIUS_M
	steel_ring.position = Vector3(0.0, 0.013, 0.0)
	stationary_arena.add_child(steel_ring)

	var glow_ring := _create_flat_ring(seam_r, 0.06, 128, Color(0.28, 0.85, 1.0, 0.95), 1.7)
	glow_ring.position = Vector3(0.0, 0.019, 0.0)
	stationary_arena.add_child(glow_ring)

func _build_rotating_outer_square_deck() -> void:
	# Exact triangulated square-minus-circle corner deck:
	# Everything OUTSIDE R = 49.25 ft out to the 100 ft x 100 ft square (±50 ft) rotates!
	var half_s: float = ArenaConstants.ARENA_HALF_M
	var inner_r: float = ArenaConstants.OUTER_CUTOUT_RADIUS_M
	var segs: int = 160

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_scale: float = 0.32

	for i in range(segs):
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs)
		var dir0 := Vector2(cos(a0), sin(a0))
		var dir1 := Vector2(cos(a1), sin(a1))

		var in0 := Vector3(dir0.x * inner_r, 0.0, dir0.y * inner_r)
		var in1 := Vector3(dir1.x * inner_r, 0.0, dir1.y * inner_r)

		var t0: float = half_s / maxf(absf(dir0.x), absf(dir0.y))
		var t1: float = half_s / maxf(absf(dir1.x), absf(dir1.y))
		var out0 := Vector3(dir0.x * t0, 0.0, dir0.y * t0)
		var out1 := Vector3(dir1.x * t1, 0.0, dir1.y * t1)

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(in0.x * uv_scale, in0.z * uv_scale))
		st.add_vertex(in0)
		st.set_uv(Vector2(out0.x * uv_scale, out0.z * uv_scale))
		st.add_vertex(out0)
		st.set_uv(Vector2(out1.x * uv_scale, out1.z * uv_scale))
		st.add_vertex(out1)

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(in0.x * uv_scale, in0.z * uv_scale))
		st.add_vertex(in0)
		st.set_uv(Vector2(out1.x * uv_scale, out1.z * uv_scale))
		st.add_vertex(out1)
		st.set_uv(Vector2(in1.x * uv_scale, in1.z * uv_scale))
		st.add_vertex(in1)

	var mi := MeshInstance3D.new()
	mi.name = "RotatingSquareCornerDecks"
	mi.mesh = st.commit()
	mi.position = Vector3(0.0, 0.005, 0.0)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = METAL_DIFF
	mat.normal_enabled = true
	mat.normal_texture = METAL_NOR
	mat.roughness_texture = METAL_ROUGH
	mat.metallic = 0.55
	mat.albedo_color = Color(0.48, 0.53, 0.60)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	rotating_outer_frame.add_child(mi)

func _build_rotating_perimeter_rails() -> void:
	# The 100 ft x 100 ft outer square edge frame — visibly rotating around the stationary circle!
	var rails_root := Node3D.new()
	rails_root.name = "RotatingSquarePerimeterEdge"
	rotating_outer_frame.add_child(rails_root)

	var half_s: float = ArenaConstants.ARENA_HALF_M
	var full_s: float = ArenaConstants.ARENA_SIZE_M
	var curb_h: float = 0.42
	var curb_w: float = 0.36

	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_texture = METAL_DIFF
	metal_mat.normal_enabled = true
	metal_mat.normal_texture = METAL_NOR
	metal_mat.roughness_texture = METAL_ROUGH
	metal_mat.metallic = 0.7
	metal_mat.albedo_color = Color(0.28, 0.32, 0.38)
	metal_mat.uv1_scale = Vector3(12.0, 1.0, 1.0)

	var led_mat := StandardMaterial3D.new()
	led_mat.albedo_color = Color(0.98, 0.62, 0.16, 1.0)
	led_mat.emission_enabled = true
	led_mat.emission = Color(0.98, 0.62, 0.16, 1.0)
	led_mat.emission_energy_multiplier = 2.0

	var edges: Array[Dictionary] = [
		{"pos": Vector3(0.0, curb_h * 0.5, -half_s), "size": Vector3(full_s + curb_w, curb_h, curb_w), "led_pos": Vector3(0.0, curb_h + 0.03, -half_s), "led_size": Vector3(full_s, 0.06, 0.10)},
		{"pos": Vector3(0.0, curb_h * 0.5, half_s), "size": Vector3(full_s + curb_w, curb_h, curb_w), "led_pos": Vector3(0.0, curb_h + 0.03, half_s), "led_size": Vector3(full_s, 0.06, 0.10)},
		{"pos": Vector3(-half_s, curb_h * 0.5, 0.0), "size": Vector3(curb_w, curb_h, full_s + curb_w), "led_pos": Vector3(-half_s, curb_h + 0.03, 0.0), "led_size": Vector3(0.10, 0.06, full_s)},
		{"pos": Vector3(half_s, curb_h * 0.5, 0.0), "size": Vector3(curb_w, curb_h, full_s + curb_w), "led_pos": Vector3(half_s, curb_h + 0.03, 0.0), "led_size": Vector3(0.10, 0.06, full_s)},
	]

	for e in edges:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = e["size"]
		m.mesh = b
		m.position = e["pos"]
		m.material_override = metal_mat
		rails_root.add_child(m)

		var lm := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = e["led_size"]
		lm.mesh = lb
		lm.position = e["led_pos"]
		lm.material_override = led_mat
		rails_root.add_child(lm)

	# Structural corner stanchion posts & midpoint indicator bollards along the rotating 100 ft edge
	for s_sign in ArenaConstants.SPEAKER_CORNER_SIGNS:
		var post := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.65, 1.5, 0.65)
		post.mesh = pb
		post.position = Vector3(s_sign.x * half_s, 0.75, s_sign.y * half_s)
		post.material_override = metal_mat
		rails_root.add_child(post)

	# Visual rotation-motion posts spaced along each 100 ft edge so movement is unmistakable
	for edge_idx in range(4):
		for offset_ft in [-30.0, -15.0, 0.0, 15.0, 30.0]:
			var om: float = ArenaConstants.ft_to_m(offset_ft)
			var pos := Vector3.ZERO
			match edge_idx:
				0: pos = Vector3(om, 0.55, -half_s)
				1: pos = Vector3(om, 0.55, half_s)
				2: pos = Vector3(-half_s, 0.55, om)
				3: pos = Vector3(half_s, 0.55, om)
			var bollard := MeshInstance3D.new()
			var b_cyl := CylinderMesh.new()
			b_cyl.top_radius = 0.11
			b_cyl.bottom_radius = 0.14
			b_cyl.height = 1.1
			bollard.mesh = b_cyl
			bollard.position = pos
			bollard.material_override = metal_mat
			rails_root.add_child(bollard)

func _build_corner_speakers(speaker_buses: Array[String]) -> void:
	speakers.clear()
	var corner_off: float = ArenaConstants.SPEAKER_CORNER_OFFSET_M

	for i in range(4):
		var signs: Vector2 = ArenaConstants.SPEAKER_CORNER_SIGNS[i]
		var tower := SpeakerTower.new()
		rotating_outer_frame.add_child(tower)
		tower.setup(i, ArenaConstants.SPEAKER_COLORS[i], speaker_buses[i])

		var pos := Vector3(signs.x * corner_off, 0.0, signs.y * corner_off)
		# Aim each corner speaker directly diagonally across (0, 0, 0) toward the opposite corner!
		tower.look_at_from_position(pos, Vector3.ZERO, Vector3.UP)
		speakers.append(tower)

func _add_floor_bar(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)

func _add_floor_label(parent: Node3D, text: String, pos: Vector3, font_size: int, color: Color) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	lbl.pixel_size = 0.0085
	lbl.font_size = font_size
	lbl.outline_size = 6
	lbl.modulate = color
	parent.add_child(lbl)

func _create_flat_ring(radius: float, thickness: float, segments: int, color: Color, emission_energy: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner_r: float = maxf(0.02, radius - thickness * 0.5)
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
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emission_energy > 0.0:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_energy
	else:
		mat.albedo_color = color
		mat.metallic = 0.65
		mat.roughness = 0.35
	mi.material_override = mat
	return mi
