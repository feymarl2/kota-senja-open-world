## npc.gd — ambient pedestrians.
##
## Each pedestrian walks a rectangular loop on the sidewalk around one city
## block, so by construction they never clip through buildings. They pause
## briefly at corners and step aside (stop) if the player/car is right in
## front of them. No physics bodies: cheap enough for dozens on mobile.
extends Node3D

const SHIRTS := [Color(0.85, 0.45, 0.30), Color(0.35, 0.60, 0.85),
		Color(0.55, 0.80, 0.45), Color(0.90, 0.75, 0.35),
		Color(0.75, 0.50, 0.85), Color(0.90, 0.90, 0.90)]

var _waypoints: Array[Vector3] = []
var _next := 0
var _speed := 1.4
var _pause := 0.0
var _phase := 0.0
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var avoid_target: Node3D  # player or car, set by main.gd

## `block_centre` + `half` describe the sidewalk rectangle to patrol.
func setup(block_centre: Vector2, half: float, rng: RandomNumberGenerator) -> void:
	var corners := [
		Vector3(block_centre.x - half, 0.24, block_centre.y - half),
		Vector3(block_centre.x + half, 0.24, block_centre.y - half),
		Vector3(block_centre.x + half, 0.24, block_centre.y + half),
		Vector3(block_centre.x - half, 0.24, block_centre.y + half),
	]
	if rng.randf() < 0.5:
		corners.reverse()
	for c in corners:
		_waypoints.append(c)
	_next = rng.randi() % 4
	position = _waypoints[_next].lerp(_waypoints[(_next + 1) % 4], rng.randf())
	_speed = rng.randf_range(1.1, 1.9)
	_build_body(SHIRTS[rng.randi() % SHIRTS.size()])

func _build_body(shirt_color: Color) -> void:
	var skin := Mat.solid(Color(0.80, 0.58, 0.42))
	var shirt := Mat.solid(shirt_color)
	var pants := Mat.solid(Color(0.28, 0.28, 0.34))
	Mat.box(self, Vector3(0.48, 0.68, 0.28), Vector3(0, 1.10, 0), shirt, "Torso")
	Mat.sphere(self, 0.20, Vector3(0, 1.68, 0), skin, "Head")
	_arm_l = _limb(Vector3(-0.32, 1.40, 0), shirt, 0.58)
	_arm_r = _limb(Vector3(0.32, 1.40, 0), shirt, 0.58)
	_leg_l = _limb(Vector3(-0.14, 0.76, 0), pants, 0.74)
	_leg_r = _limb(Vector3(0.14, 0.76, 0), pants, 0.74)

func _limb(pivot: Vector3, material: Material, length: float) -> Node3D:
	var node := Node3D.new()
	node.position = pivot
	add_child(node)
	Mat.box(node, Vector3(0.15, length, 0.17), Vector3(0, -length * 0.5, 0), material, "Limb")
	return node

func _process(delta: float) -> void:
	if _waypoints.is_empty():
		return
	if _pause > 0.0:
		_pause -= delta
		return
	# basic avoidance: stop rather than walk through the player / car
	if avoid_target != null:
		var to := avoid_target.global_position - global_position
		to.y = 0.0
		if to.length() < 1.6:
			return
	var goal := _waypoints[_next]
	var to_goal := goal - position
	to_goal.y = 0.0
	if to_goal.length() < 0.4:
		_next = (_next + 1) % _waypoints.size()
		if randf() < 0.35:
			_pause = randf_range(0.6, 2.2)  # idle at the corner
		return
	var dir := to_goal.normalized()
	position += dir * _speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 8.0 * delta)
	_phase += delta * _speed * 3.4
	var swing := sin(_phase) * 0.55
	_arm_l.rotation.x = swing
	_arm_r.rotation.x = -swing
	_leg_l.rotation.x = -swing
	_leg_r.rotation.x = swing
