class_name Commons extends Node

# in THOUSANDS of kilometers
var max_real_dist: float = 5000000.0
var min_real_dist: float = 1.0
var near_clip: float = 10.0    # closest possible fake distance
var far_clip: float = 1000.0   # farthest possible fake distance

# Logarithmic mapping function: [min_real_dist, max_real_dist] to [near_clip, far_clip]
# Used to get a "fake distance" from the virtual background camera based on real distance.
func get_log_distance(dist: float) -> float:
	var real_dist = dist
	if real_dist < min_real_dist:
		real_dist = min_real_dist

	var t = log(real_dist / min_real_dist + 1.0) / log(max_real_dist / min_real_dist + 1.0)
	return lerp(near_clip, far_clip, clamp(t, 0.0, 1.0))

func get_fake_pos(pos: Vector3, log_dist: float) -> Vector3:
	return pos * log_dist

# Compute scale so that the planet's angular size is preserved at the fake distance
func get_fake_scale(real_radius: float, real_dist: float, fake_dist: float) -> float:
	# Real planetary angular radius
	var angular_radius = atan(real_radius / real_dist)

	# Fake radius that gives the same angular radius at fake_dist
	var fake_radius = tan(angular_radius) * fake_dist
	
	# Scale relative to planet’s base mesh radius (1.0 in this case)
	return fake_radius
