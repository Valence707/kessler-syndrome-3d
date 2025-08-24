extends Node3D

var player

# in THOUSANDS of kilometers
var max_real_dist: float = 5000000.0
var near_clip: float = 10.0    # closest possible fake distance
var far_clip: float = 1000.0   # farthest possible fake distance
var cur_time_sec: float = 0.0
var time_scale: float = 100000.0
var orbital_body
var commons: Commons = Commons.new()

func _ready() -> void:
	orbital_body = preload("res://orbitalbody.tscn")
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	player = $FG/VP/Player
	player.anchor_body = get_sun()
	player.update_anchor_body.connect(_on_update_anchor_body)
	
	# Load orbital information from JSON
	var json = JSON.new()
	var json_file = FileAccess.get_file_as_string("res://data/orbital_bodies.json")
	var json_data = json.parse_string(json_file)
	if json_data:
		for body_name in json_data:
			if body_name != "_comment":
				var new_body = orbital_body.instantiate()
				new_body.data = json_data[body_name]
				$BG.add_child(new_body)
	
	for planet in get_tree().get_nodes_in_group("planets"):
		planet.label = Label.new()
		planet.label.text = str(planet.name)
		$FG/VP/UI/Game.add_child(planet.label)

func _physics_process(delta: float) -> void:
	cur_time_sec = (time_scale * Time.get_ticks_msec()) / 1000.0
	
	# adjust sunlight energy and direction based on player's distance from Sun to be realistic.
	if player.position.length() > 0.0:
		$BG/Sunlight.look_at(player.position.normalized(), Vector3.UP)
	
	for planet in get_tree().get_nodes_in_group("planets"):

		# Update real position relative to player movement
		var cam_dist = planet.solar_pos - player.position
		var real_dist = cam_dist.length()

		# Map to fake distance using log curve
		var fake_dist = commons.get_log_distance(real_dist)

		# Scale so angular size is preserved
		var planet_scale = commons.get_fake_scale(planet.equatorial_radius, real_dist, fake_dist)
		var planet_fake_pos = cam_dist.normalized() * fake_dist
		if not $BG/CamRotate/CamPitch/Cam.is_position_behind(planet_fake_pos):
			var new_label_pos = $BG/CamRotate/CamPitch/Cam.unproject_position(planet_fake_pos)
			planet.label.set_position(new_label_pos)
			planet.label.visible = true
		else:
			planet.label.visible = false

		if planet_scale < 2.0 and planet.name != "Sun":
			planet.visible = false
			planet.get_node("Dot").visible = true

		else:
			planet.visible = true
			planet.get_node("Dot").visible = false
			# Place the planet along its real direction, but at fake distance
			planet.set_position(planet_fake_pos)
			planet.set_scale(Vector3(planet_scale, planet_scale*(planet.polar_radius / planet.equatorial_radius), planet_scale))

	# Sync background camera rotation with player camera
	$BG/CamRotate.rotation.y = $FG/VP/Player/CamRotate.rotation.y
	$BG/CamRotate/CamPitch.rotation.x = $FG/VP/Player/CamRotate/CamPitch.rotation.x
	
	# Debug text
	$FG/VP/UI/Debug/DebugText.text = "DEBUG
Current Time: {0} seconds
Player Solar Position: {1}
Player Local Position: {2}
Player Linear Velocity: {3}
Player Anchor Body: {4}
Player Chunk: {4}
	".format([
		cur_time_sec,
		player.position,
		player.position,
		player.linear_velocity.length(),
		player.anchor_body,
		#player.chunk
])

func _on_update_anchor_body(body, anchor):
	if anchor != "none":
		body.anchor_body = anchor
		body.last_anchor_body = body.anchor_body
	else:
		body.anchor_body = null

func get_sun():
	for body in get_tree().get_nodes_in_group("planets"):
		if body.name == "Sun":
			return body
			
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if OS.get_keycode_string(event.keycode) == "Q":
			get_tree().quit()
		
		elif OS.get_keycode_string(event.keycode) == "Escape":
			if Input.is_action_just_pressed("escape"):
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED)
