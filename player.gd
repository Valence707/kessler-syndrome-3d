extends RigidBody3D

var input_dir: Vector3
var mouse_aim: Vector2
var accel: float = 10000.0
var anchor_body: Node3D
var last_anchor_body
var planets
var anchor_chunk = Vector3i()

signal update_anchor_body
var world

func _ready() -> void:
	world = get_parent().get_parent().get_parent()
	planets = get_tree().get_nodes_in_group("planets")
	update_anchor_body.emit(self, world.get_sun())

var planet_dir
func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("tab"):
		if anchor_body:
			update_anchor_body.emit(self, "none")
		elif last_anchor_body:
			update_anchor_body.emit(self, last_anchor_body)

	# Detect SOI changes
	if anchor_body.name == "Sun":
		for planet in planets:
			var planet_offset = (position - planet.position)

			# Enter planet's SOI, switch anchor to planet
			if planet.name != "Sun" and planet_offset.length() < planet.soi_radius:
				anchor_body = planet
				position = planet_offset
				print("ENTERED SOI OF "+anchor_body.name+" POS "+str(position))

	else:
		# Exit planet's SOI if distance exceeds SOI radius + buffer amount, set anchor body as sun
		if position.length() > anchor_body.soi_radius + 10.0:
			print("LEFT SOI OF "+anchor_body.name)
			anchor_body = world.get_sun()

	## <--- Move the player --->
	if input_dir.length() > 0.0:
		# Convert input_dir (local WASD/Shift/Space) into camera-facing direction
		var cam_basis = $CamRotate/CamPitch.global_transform.basis
		var force_dir = (cam_basis * input_dir).normalized()

		# Apply full 6DOF movement (WASD+up/down relative to camera)
		apply_central_force(force_dir * accel) # tweak multiplier for acceleration

	# Stop movement if e key pressed.
	linear_damp = 5.0 if Input.is_action_pressed("e") else 0.0

	if Input.is_action_just_pressed("down_key"):
		accel = 1000.0 if accel == 10.0 else 10.0

	## <--- Rotate the camera --->
	if mouse_aim.length() > 0.0:
		$CamRotate.rotate_y(deg_to_rad(-mouse_aim.x / 10.0))
		$CamRotate/CamPitch.rotate_x(deg_to_rad(-mouse_aim.y / 10.0))

		# Optional: clamp vertical pitch
		$CamRotate/CamPitch.rotation.x = clamp(
			$CamRotate/CamPitch.rotation.x,
			deg_to_rad(-89),
			deg_to_rad(89)
		)
		mouse_aim = Vector2.ZERO

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		input_dir = Vector3(Input.get_axis("a", "d"), Input.get_axis("shift", "space"), Input.get_axis("w", "s")).normalized()

	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mouse_aim = event.relative
