class_name Vector3_64
extends Node

var x: float = 0.0:
	get:
		return x
	set(x):
		x = x

var y: float = 0.0:
	get:
		return y
	set(y):
		y = y

var z: float = 0.0:
	get:
		return z
	set(z):
		z = z

func _init(x: float = 0.0, y: float = 0.0, z:float = 0.0):
	x = x
	y = y
	z = z
