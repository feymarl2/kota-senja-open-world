## traffic.gd — ambient traffic cars.
##
## Each car follows a rectangular loop in the right-hand lane of the road
## grid (offset 2.4 m from the centre line), so it never clips buildings.
## Basic avoidance: it brakes to a stop when the player, the player's car,
## or another traffic car is within 7 m ahead in its lane.
extends Node3D

const PAINTS := [Color(0.75, 0.25, 0.25), Color(0.25, 0.45, 0.80),
		Color(0.90, 0.75, 0.25), Color(0.45, 0.70, 0.45),
		Color(0.85, 0.85, 0.88), Color(0.30, 0.30, 0.34)]
const LANE := 2.4

var _waypoints: Array[Vector3] = []
var _next := 0
var _cruise := 8.0
var _speed := 0.0
var obstacles: Array[Node3D] = []  # player, player car, other traffic

## Loop around the rectangle spanned by two road lines on each axis.
## Waypoints are pre-offset into the right-hand lane for the direction of
## travel (counter-clockwise loop = right-hand traffic).
func setup(x_lines: Array, z_lines: Array, rng: RandomNumberGenerator) -> void:
	var x0: float = x_lines[0]
	var x1: float = x_lines[1]
	var z0: float = z_lines[0]
	var z1: float = z_lines[1]
	# Right-hand traffic: eastbound uses the south lane (z1+LANE),
	# northbound the east lane (x1+LANE), westbound z0-LANE, southbound x0-LANE.
	_waypoints = [
		Vector3(x1 + LANE, 0.0, z1 + LANE),  # turn north
		Vector3(x1 + LANE, 0.0, z0 - LANE),  # turn west
		Vector3(x0 - LANE, 0.0, z0 - LANE),  # turn south
		Vector3(x0 - LANE, 0.0, z1 + LANE),  # turn east
	]
	# Note: corners cut slightly across the intersection, like a real turn.
	_next = rng.randi() % 4
	position = _waypoints[_next].lerp(_waypoints[(_next + 1) % 4], rng.randf())
	_cruise = rng.randf_range(6.5, 9.5)
	_speed = _cruise
	_build_body(PAINTS[rng.randi() % PAINTS.size()])

func _build_body(paint: Color) -> void:
	var paint_mat := Mat.solid(paint, 0.4)
	var glass := Mat.solid(Color(0.12, 0.18, 0.28), 0.15)
	var tyre := Mat.solid(Color(0.07, 0.07, 0.08), 0.95)
	var headlight := Mat.solid(Color(1.0, 0.95, 0.75), 0.3, 2.0)
	Mat.box(self, Vector3(1.85, 0.55, 4.1), Vector3(0, 0.60, 0), paint_mat, "Body")
	Mat.box(self, Vector3(1.62, 0.52, 1.9), Vector3(0, 1.12, 0.2), glass, "Cabin")
	for sx in [-0.6, 0.6]:
		Mat.box(self, Vector3(0.4, 0.16, 0.08), Vector3(sx, 0.70, -2.06), headlight, "Headlight")
	for wx in [-0.85, 0.85]:
		for wz in [-1.35, 1.35]:
			var wheel := Mat.cylinder(self, 0.36, 0.28, Vector3(wx, 0.36, wz), tyre, "Wheel", 14)
			wheel.rotation_degrees = Vector3(0, 0, 90)

func _process(delta: float) -> void:
	if _waypoints.is_empty():
		return
	var goal := _waypoints[_next]
	var to_goal := goal - position
	to_goal.y = 0.0
	if to_goal.length() < 2.2:
		_next = (_next + 1) % _waypoints.size()
		return
	var dir := to_goal.normalized()
	# avoidance: anything close ahead in our lane -> brake
	var blocked := false
	for ob in obstacles:
		if ob == self or not is_instance_valid(ob):
			continue
		var to := ob.global_position - position
		to.y = 0.0
		var ahead := to.dot(dir)
		var side := absf(to.cross(Vector3.UP).dot(dir))
		if ahead > 0.0 and ahead < 7.5 and side < 1.8:
			blocked = true
			break
	var target := 0.0 if blocked else _cruise
	_speed = move_toward(_speed, target, (10.0 if blocked else 4.0) * delta)
	position += dir * _speed * delta
	if _speed > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 3.2 * delta)
