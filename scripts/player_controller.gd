class_name PlayerController
extends CharacterBody3D

@export var walk_speed: float = 4.6       # ~15 ft/sec
@export var sprint_speed: float = 9.2     # ~30 ft/sec
@export var mouse_sensitivity: float = 0.0022
@export var eye_height: float = 1.70      # ~5.58 ft

var head: Node3D
var camera: Camera3D
var audio_listener: AudioListener3D
var rotating_frame_ref: Node3D = null

var mouse_look_enabled: bool = true
var pitch_rad: float = -0.10

func _ready() -> void:
	# Build first-person capsule collider, head pivot, camera, and 3D audio listener
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.80
	col.shape = capsule
	col.position = Vector3(0.0, 0.90, 0.0)
	add_child(col)

	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, eye_height, 0.0)
	head.rotation.x = pitch_rad
	add_child(head)

	camera = Camera3D.new()
	camera.name = "FirstPersonCamera"
	camera.fov = 74.0
	camera.near = 0.05
	camera.far = 260.0
	head.add_child(camera)
	camera.make_current()

	audio_listener = AudioListener3D.new()
	audio_listener.name = "SpatialAudioListener"
	camera.add_child(audio_listener)
	audio_listener.make_current()

	recenter_to_origin()

func set_mouse_look(enabled: bool) -> void:
	mouse_look_enabled = enabled
	if enabled:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func recenter_to_origin() -> void:
	# Spawn directly at coordinate (0, 0) in the center of the 5x5 ft crosshair
	global_position = Vector3(0.0, 0.0, 0.0)
	velocity = Vector3.ZERO
	rotation.y = 0.0
	pitch_rad = -0.10
	if head != null:
		head.rotation.x = pitch_rad

func _unhandled_input(event: InputEvent) -> void:
	if not mouse_look_enabled:
		return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		rotate_y(-mm.relative.x * mouse_sensitivity)
		pitch_rad = clampf(pitch_rad - mm.relative.y * mouse_sensitivity, deg_to_rad(-82.0), deg_to_rad(82.0))
		if head != null:
			head.rotation.x = pitch_rad

func _physics_process(delta: float) -> void:
	var input_vec := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_forward", "move_backward")
	)
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()

	var move_dir: Vector3 = (global_transform.basis * Vector3(input_vec.x, 0.0, input_vec.y))
	move_dir.y = 0.0
	if move_dir.length_squared() > 0.0001:
		move_dir = move_dir.normalized()

	var target_speed: float = sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	velocity.x = move_toward(velocity.x, move_dir.x * target_speed, delta * 36.0)
	velocity.z = move_toward(velocity.z, move_dir.z * target_speed, delta * 36.0)

	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	# Keep player inside the rotating 100 ft x 100 ft outer square boundary
	# (never interferes inside the stationary 98 ft diameter inscribed circle)
	_clamp_inside_rotating_square()

func _clamp_inside_rotating_square() -> void:
	var limit: float = ArenaConstants.PLAYER_SQUARE_CLAMP_M
	var frame_rot_y: float = 0.0
	if rotating_frame_ref != null:
		frame_rot_y = rotating_frame_ref.rotation.y

	var pos_xz := Vector2(global_position.x, global_position.z)
	# Transform into the rotating square's local frame (inverse of +frame_rot_y)
	var cos_a: float = cos(frame_rot_y)
	var sin_a: float = sin(frame_rot_y)
	var local_x: float = pos_xz.x * cos_a - pos_xz.y * sin_a
	var local_z: float = pos_xz.x * sin_a + pos_xz.y * cos_a

	var clamped_x: float = clampf(local_x, -limit, limit)
	var clamped_z: float = clampf(local_z, -limit, limit)

	if not is_equal_approx(local_x, clamped_x) or not is_equal_approx(local_z, clamped_z):
		# Transform clamped local coords back to world space
		var world_x: float = clamped_x * cos_a + clamped_z * sin_a
		var world_z: float = -clamped_x * sin_a + clamped_z * cos_a
		global_position.x = world_x
		global_position.z = world_z
