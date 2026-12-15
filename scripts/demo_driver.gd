## demo_driver.gd — scripted autoplay used for the gameplay video and the
## automated smoke test. It only runs when the game is launched with
## `--demo` (see main.gd); it drives the REAL input paths (same variables
## the touch controls write), walks to the car, enters, drives the road
## grid to pickup A, then to dropoff B, exits, and reports success.
## A human player never sees this code run.
extends Node

var main: Node  # main.gd, set before adding to the tree

var _phase := 0
var _waypoints: Array[Vector3] = []
var _wp := 0
var _wait := 0.0
var _elapsed := 0.0
var _phase_time := 0.0

func _ready() -> void:
	# Road-grid route: north on x=0, west on z=-60 to pickup,
	# east on z=-60, south on x=60 to dropoff.
	_waypoints = [
		Vector3(2.4, 0, -62.4), Vector3(-62.4, 0, -62.4),      # -> pickup A
		Vector3(-62.4, 0, 57.6), Vector3(57.6, 0, 57.6),       # -> dropoff B
	]

func _physics_process(delta: float) -> void:
	_elapsed += delta
	_phase_time += delta
	if _wait > 0.0:
		_wait -= delta
		return
	match _phase:
		0:  # walk to the car door
			var door: Vector3 = main.car.global_position + Vector3(2.2, 0, 0)
			if _walk_towards(door, true):
				main.toggle_enter()
				_phase = 1
				_phase_time = 0.0
				_wait = 0.6
				print("[demo] entered car at %.1fs" % _elapsed)
		1:  # drive the route; mission.gd detects pickup/dropoff itself
			if _wp < _waypoints.size():
				if _drive_towards(_waypoints[_wp], _wp == _waypoints.size() - 1):
					print("[demo] waypoint %d reached at %.1fs" % [_wp, _elapsed])
					_wp += 1
			else:
				main.ext_throttle = -1.0 if main.car.speed > 0.3 else 0.0
				if absf(main.car.speed) <= 0.3:
					main.toggle_enter()
					_phase = 2
					_phase_time = 0.0
					_wait = 0.5
					print("[demo] exited car at %.1fs" % _elapsed)
		2:  # stroll away from the car for the closing shot
			var away: Vector3 = main.car.global_position + Vector3(6.0, 0, 6.0)
			if _walk_towards(away, false) or _phase_time > 3.5:
				_phase = 3
				main.on_demo_finished(_elapsed)
		_:
			main.ext_move = Vector2.ZERO

func _walk_towards(goal: Vector3, run: bool) -> bool:
	var to: Vector3 = goal - main.player.global_position
	to.y = 0.0
	if to.length() < 0.7:
		main.ext_move = Vector2.ZERO
		main.ext_run = false
		return true
	var dir := to.normalized()
	main.ext_move = Vector2(dir.x, dir.z)
	main.ext_run = run
	return false

func _drive_towards(goal: Vector3, final: bool) -> bool:
	var to: Vector3 = goal - main.car.global_position
	to.y = 0.0
	var dist := to.length()
	if dist < (3.2 if final else 5.0):
		return true
	var dir := to.normalized()
	var desired_yaw := atan2(-dir.x, -dir.z)
	var err := wrapf(desired_yaw - main.car.rotation.y, -PI, PI)
	main.ext_steering = clampf(-err * 1.9, -1.0, 1.0)
	# speed cap by heading error: slow right down for corners so the
	# arcade car never overshoots into a building
	var target_speed := 17.0
	if absf(err) > 0.55:
		target_speed = 4.5
	elif absf(err) > 0.25:
		target_speed = 8.0
	if dist < 16.0:
		target_speed = minf(target_speed, 6.0 + dist * 0.5)
	main.ext_throttle = clampf((target_speed - main.car.speed) / 5.0, -1.0, 1.0)
	return false
