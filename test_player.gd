extends RigidBody3D

var local_chunk = Vector3i.ZERO
var planet_chunk = Vector3i.ZERO
var stellar_chunk = Vector3i.ZERO
var galactic_chunk = Vector3i.ZERO

var last_local_chunk = Vector3i.ZERO
var last_planet_chunk = Vector3i.ZERO
var last_stellar_chunk = Vector3i.ZERO
var last_galactic_chunk = Vector3i.ZERO

var stellar
var local_chunk_size = 1000.000
var large_chunk_size = 2
var input_dir
var mouse_aim = Vector3()
var accel = 1000.0

var real_pos = Vector3.ZERO

signal chunk_update
func _physics_process(delta: float) -> void:
	## <--- Get player movement input --->
	input_dir = Vector3(Input.get_axis("a", "d"), Input.get_axis("shift", "space"), Input.get_axis("w", "s")).normalized()

	if Input.is_action_pressed("e"):
		linear_damp = 10.0
	else:
		linear_damp = 1.0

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

	if input_dir.length() > 0.0:
		# Use only yaw (CamRotate), ignore pitch
		var yaw_basis = $CamRotate.global_transform.basis

		# Project forward/right onto the XZ plane
		var forward = yaw_basis.z
		forward.y = 0
		forward = forward.normalized()
		
		var right = yaw_basis.x
		right.y = 0
		right = right.normalized()

		# Build movement from input_dir (x = left/right, z = forward/back, y = up/down)
		var force_dir = (forward * input_dir.z) + (right * input_dir.x) + Vector3.UP * input_dir.y
		force_dir = force_dir.normalized()

		apply_central_force(force_dir * accel)

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if linear_velocity.length() > 0.0:
		update_chunks()

	# If chunk update detected, emit chunk update signal for world
	if local_chunk != last_local_chunk:
		update_chunk()
		
	# Update player's "real position" for comparison purposes
	var chunk_pos_offset = Vector3(local_chunk + planet_chunk + stellar_chunk*int(pow(large_chunk_size, 2)) + galactic_chunk*int(pow(large_chunk_size, 3)))
	real_pos = Vector3(
		position.x+local_chunk_size*float(chunk_pos_offset.x),
		position.y+local_chunk_size*float(chunk_pos_offset.y),
		position.z+local_chunk_size*float(chunk_pos_offset.z)
	)

func update_chunks():
	## Do checks every frame
	local_chunk.x += 1 if position.x >= local_chunk_size else -1 if position.x < 0 else 0.0
	position.x += local_chunk_size if position.x < 0 else -local_chunk_size if position.x >= local_chunk_size else 0.0
	local_chunk.y += 1 if position.y >= local_chunk_size else -1 if position.y < 0 else 0.0
	position.y += local_chunk_size if position.y < 0 else -local_chunk_size if position.y >= local_chunk_size else 0.0
	local_chunk.z += 1 if position.z >= local_chunk_size else -1 if position.z < 0 else 0.0
	position.z += local_chunk_size if position.z < 0 else -local_chunk_size if position.z >= local_chunk_size else 0.0
	
	## Adjust to do checks less often (maybe every 10 frames)
	planet_chunk.x += 1 if local_chunk.x >= large_chunk_size else -1 if local_chunk.x < 0 else 0.0
	local_chunk.x += large_chunk_size if local_chunk.x < 0 else -large_chunk_size if local_chunk.x >= large_chunk_size else 0.0
	planet_chunk.y += 1 if local_chunk.y >= large_chunk_size else -1 if local_chunk.y < 0 else 0.0
	local_chunk.y += large_chunk_size if local_chunk.y < 0 else -large_chunk_size if local_chunk.y >= large_chunk_size else 0.0
	planet_chunk.z += 1 if local_chunk.z >= large_chunk_size else -1 if local_chunk.z < 0 else 0.0
	local_chunk.z += large_chunk_size if local_chunk.z < 0 else -large_chunk_size if local_chunk.z >= large_chunk_size else 0.0
	
	## Adjust to do checks EVEN less often (maybe every 100 frames)
	stellar_chunk.x += 1 if planet_chunk.x >= large_chunk_size else -1 if planet_chunk.x < 0 else 0.0
	planet_chunk.x += large_chunk_size if planet_chunk.x < 0 else -large_chunk_size if planet_chunk.x >= large_chunk_size else 0.0
	stellar_chunk.y += 1 if planet_chunk.y >= large_chunk_size else -1 if planet_chunk.y < 0 else 0.0
	planet_chunk.y += large_chunk_size if planet_chunk.y < 0 else -large_chunk_size if planet_chunk.y >= large_chunk_size else 0.0
	stellar_chunk.z += 1 if planet_chunk.z >= large_chunk_size else -1 if planet_chunk.z < 0 else 0.0
	planet_chunk.z += large_chunk_size if planet_chunk.z < 0 else -large_chunk_size if planet_chunk.z >= large_chunk_size else 0.0
	
	## Adjust to do checks EXTREMELY less often (Maybe every 1000 frames)
	galactic_chunk.x += 1 if stellar_chunk.x >= large_chunk_size else -1 if stellar_chunk.x < 0 else 0.0
	stellar_chunk.x += large_chunk_size if stellar_chunk.x < 0 else -large_chunk_size if stellar_chunk.x >= large_chunk_size else 0.0
	galactic_chunk.y += 1 if stellar_chunk.y >= large_chunk_size else -1 if stellar_chunk.y < 0 else 0.0
	stellar_chunk.y += large_chunk_size if stellar_chunk.y < 0 else -large_chunk_size if stellar_chunk.y >= large_chunk_size else 0.0
	galactic_chunk.z += 1 if stellar_chunk.z >= large_chunk_size else -1 if stellar_chunk.z < 0 else 0.0
	stellar_chunk.z += large_chunk_size if stellar_chunk.z < 0 else -large_chunk_size if stellar_chunk.z >= large_chunk_size else 0.0

func update_chunk():
	chunk_update.emit(
		local_chunk-last_local_chunk,
		planet_chunk-last_planet_chunk,
		stellar_chunk-last_stellar_chunk,
		galactic_chunk-last_galactic_chunk
	)
	last_local_chunk = local_chunk
	last_planet_chunk = planet_chunk
	last_stellar_chunk = stellar_chunk
	last_galactic_chunk = galactic_chunk

func _input(event):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mouse_aim = event.relative

func get_global_pos_in_chunk():
	return [
		snapped(position.x + local_chunk_size*(local_chunk.x+planet_chunk.x*large_chunk_size+stellar_chunk.x*pow(large_chunk_size, 2)+galactic_chunk.x*pow(large_chunk_size, 3)), 0.001),
		snapped(position.y + local_chunk_size*(local_chunk.y+planet_chunk.y*large_chunk_size+stellar_chunk.y*pow(large_chunk_size, 2)+galactic_chunk.y*pow(large_chunk_size, 3)), 0.001),
		snapped(position.z + local_chunk_size*(local_chunk.z+planet_chunk.z*large_chunk_size+stellar_chunk.z*pow(large_chunk_size, 2)+galactic_chunk.z*pow(large_chunk_size, 3)), 0.001),
	]
