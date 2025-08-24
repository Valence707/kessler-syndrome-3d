extends Node3D

@export var albedo_texture: Texture2D

## Equatorial radius in THOUSANDS of kilometers.
@export var equatorial_radius: float

## Polar radius in THOUSANDS of kilometers
@export var polar_radius: float

## 3D position vector in THOUSANDS of kilometers. Later update to octree or other smart data structure.
@export var solar_pos: Vector3

## The angle between a planet's rotational axis and its orbital axis in degrees.
@export var axial_tilt: float

## In meters/second
@export var equatorial_rotation_velocity: float

## Type of planetary body (star or planet)
@export var star: bool = false

## Planet has atmosphere
@export var has_atmosphere: bool = false

## Orbital semi-major axis
@export var semi_major_axis: float

## Eccentricity of orbit
@export var eccentricity: float

## Inclination of orbit (degrees, J2000 ecliptic)
@export var inclination: float

## Longitude of ascending node (degrees, J2000 ecliptic)
@export var longitude_of_ascending_node: float

## Argument of Periapsis (degrees)
@export var argument_of_periapsis: float

## Mean anomaly at epoch (degrees)
@export var mean_anomaly_at_epoch: float = 0.0

## Epoch
@export var epoch: float = 0.0

## Orbital parent: the name of the body being orbited. Default is the Sun.
@export var anchor_body: Node3D

## Own mass
@export var mass: float

## Interval (in physics steps) between orbital position updates.
@export var orbit_update_interval: int = 10

## Sun
@export var sun: Node3D

## Orbit time in seconds
@export var orbit_time: float

@export var central_mass: float

var data
var label
var rotation_speed:float = 0.0
var last_orbital_update: float
var commons: Commons = Commons.new()
var world
var soi_radius

func _ready() -> void:
	world = get_tree().get_root().get_node("World")
	if name != "Sun":
		anchor_body = world.get_sun()
		soi_radius = equatorial_radius*10.0

	if anchor_body:
		central_mass = anchor_body.mass

	var new_mat = StandardMaterial3D.new()
	new_mat.albedo_texture = albedo_texture
	$Rotation.rotate_x(deg_to_rad(axial_tilt))
	rotation_speed = equatorial_rotation_velocity / (equatorial_radius*200.0)
	if star:
		new_mat.shading_mode = 0

	if polar_radius < 0.0:
		polar_radius = equatorial_radius

	$Rotation/Mesh.set_surface_override_material(0, new_mat)

const G = 6.67430e-6 # km^3 / kg / s^2 (scaled to 1000 km units)

var t
func _physics_process(delta: float) -> void:
	if name != "Sun":
		var new_pos = anchor_body.solar_pos - get_position_kepler(world.cur_time_sec) / 10.0
		solar_pos = new_pos

func get_position_kepler(t: float) -> Vector3:
	var mu = G * central_mass
	var n = sqrt(mu / pow(semi_major_axis, 3)) # mean motion
	var m = mean_anomaly_at_epoch + n * (t - epoch)

	# Solve Kepler's equation for E
	var e = m
	for i in range(10): # Newton-Raphson iteration
		e -= (e - eccentricity * sin(e) - m) / (1 - eccentricity * cos(e))

	var ν = 2.0 * atan2(sqrt(1+eccentricity) * sin(e/2), sqrt(1-eccentricity) * cos(e/2))
	var r = semi_major_axis * (1 - eccentricity * cos(e))

	var pos_orb = Vector3(r * cos(ν), 0, r * sin(ν))

	# Rotate from orbital plane into 3D
	var ascend_node_rot = deg_to_rad(longitude_of_ascending_node)
	var i = deg_to_rad(inclination)
	var periapsis_arg = deg_to_rad(argument_of_periapsis)

	var rot = Basis()
	rot = Basis(Vector3(0,1,0), ascend_node_rot) * Basis(Vector3(1,0,0), i) * Basis(Vector3(0,1,0), periapsis_arg)

	return rot * pos_orb
