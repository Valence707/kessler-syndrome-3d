extends Node3D

var mouse_aim = Vector3()
var accel = 100000.0
var debug_text: String
var debug
var player
var player_cam_rotate
var player_cam_pitch

var start_pos_local_cube
var start_pos_planet_cube
var start_pos_stellar_cube
var start_pos_galactic_cube

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	$BG/TestPlayer.linear_damp = 0.1
	debug = $BG/UI/Debug/DebugText
	player = $BG/TestPlayer
	player_cam_rotate = $BG/TestPlayer/CamRotate
	player_cam_pitch = $BG/TestPlayer/CamRotate/CamPitch
	player.chunk_update.connect(_on_player_chunk_update)
	player.position = Vector3(player.local_chunk_size/2, player.local_chunk_size/2, player.local_chunk_size/2)
	
	start_pos_local_cube = player.local_chunk_size/2
	start_pos_planet_cube = player.local_chunk_size*player.large_chunk_size/2
	start_pos_stellar_cube = player.local_chunk_size*pow(player.large_chunk_size, 2)/2
	start_pos_galactic_cube = player.local_chunk_size*pow(player.large_chunk_size, 3)/2

	$BG/LocalCube.mesh.set_size(Vector3(start_pos_local_cube*2, 1, start_pos_local_cube*2))
	$BG/LocalCube.set_position(Vector3(start_pos_local_cube, 0, start_pos_local_cube))

	$BG/PlanetCube.mesh.set_size(Vector3(start_pos_planet_cube*2, 1, start_pos_planet_cube*2))
	$BG/PlanetCube.set_position(Vector3(start_pos_planet_cube, 0, start_pos_planet_cube))

	$BG/StellarCube.mesh.set_size(Vector3(start_pos_stellar_cube*2, 1, start_pos_stellar_cube*2))
	$BG/StellarCube.set_position(Vector3((start_pos_stellar_cube), 0, (start_pos_stellar_cube)))

	$BG/GalacticCube.mesh.set_size(Vector3(start_pos_galactic_cube*2, 1, start_pos_galactic_cube*2))
	$BG/GalacticCube.set_position(Vector3((start_pos_galactic_cube), 0, (start_pos_galactic_cube)))

func _process(delta: float) -> void:
	
	## <--- Move cubes according player's chunk positions --->
	$BG/PlanetCube.position.x 
	
	## <--- Quit --->
	if Input.is_action_just_pressed("q"):
		get_tree().quit()
	
	## <--- Uncapture mouse --->
	if Input.is_action_just_pressed("escape"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED)

	## <--- Teleport player an arbitrary "smaller" distance to test floating point precision --->
	var small_teleport_axis = Input.get_axis("j", "u")
	if Input.is_action_just_pressed("u") or Input.is_action_just_pressed("j"):
		var dir = -player_cam_pitch.get_node("Cam").global_basis.z * small_teleport_axis
		player.position += dir * 100000.0
		player.update_chunks()
		player.update_chunk()
		
	## <--- Teleport player an arbitrary "massive" distance to test floating point precision --->
	var large_teleport_axis = Input.get_axis("k", "i")
	if Input.is_action_just_pressed("i") or Input.is_action_just_pressed("k"):
		var dir = -player_cam_pitch.get_node("Cam").global_basis.z * large_teleport_axis
		player.position += dir * 1000000000.0
		player.update_chunks()
		player.update_chunk()
		
	var player_global_pos = player.get_global_pos_in_chunk()

	debug_text = "Player position in Local chunk: {0}
Chunk coordinates:
	Local:    {1}
	Planet:   {2}
	Stellar:  {3}
	Galactic: {4}
Global positions:
	Vector3 (32 bit):  {5}
	Chunked (64 bit): ({6}, {7}, {8})
Distances from origin:
	Native:     {9}
	Chunked: {10}

	".format([
		player.position,
		player.local_chunk,
		player.planet_chunk,
		player.stellar_chunk,
		player.galactic_chunk,
		player.real_pos,
		player_global_pos[0],
		player_global_pos[1],
		player_global_pos[2],
		player.real_pos.length(),
		sqrt(pow(player_global_pos[0], 2)+pow(player_global_pos[1], 2)+pow(player_global_pos[2], 2))
	])

	debug.text = debug_text
	$FG/Viewport/FarPlayer.position = player.real_pos
	$FG/Viewport/FarPlayer/CamRotate.rotation.y = player_cam_rotate.rotation.y
	$FG/Viewport/FarPlayer/CamRotate/CamPitch.rotation.x = player_cam_pitch.rotation.x

func _on_player_chunk_update(local, planet, stellar, galactic):
	var local_pos_offset = Vector3(
		local.x*player.local_chunk_size,
		local.y*player.local_chunk_size,
		local.z*player.local_chunk_size
	)

	var planet_pos_offset = Vector3(
		planet.x*player.local_chunk_size*player.large_chunk_size,
		planet.y*player.local_chunk_size*player.large_chunk_size,
		planet.z*player.local_chunk_size*player.large_chunk_size
	)

	var stellar_pos_offset = Vector3(
		stellar.x*player.local_chunk_size*pow(player.large_chunk_size, 2),
		stellar.y*player.local_chunk_size*pow(player.large_chunk_size, 2),
		stellar.z*player.local_chunk_size*pow(player.large_chunk_size, 2)
	)

	var galactic_pos_offset = Vector3(
		galactic.x*player.local_chunk_size*pow(player.large_chunk_size, 3),
		galactic.y*player.local_chunk_size*pow(player.large_chunk_size, 3),
		galactic.z*player.local_chunk_size*pow(player.large_chunk_size, 3)
	)

	$BG/PlanetCube.position += -local_pos_offset
	$BG/StellarCube.position += -planet_pos_offset - local_pos_offset
	$BG/GalacticCube.position += -stellar_pos_offset - planet_pos_offset - local_pos_offset


func _on_instructions_button_button_up() -> void:
	$BG/UI/Debug/Instructions.visible = not $BG/UI/Debug/Instructions.visible
