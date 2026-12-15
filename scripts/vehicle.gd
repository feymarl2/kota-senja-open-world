## vehicle.gd — arcade car the player can enter and drive.
##
## Deliberately NOT a VehicleBody3D: a CharacterBody3D with a simple
## bicycle-style steering model (speed + heading) is far more predictable
## on touch controls, never flips, and is easy for a beginner team to tune.
## It still has real collision against buildings/props/boundary.
##
## Adding a second car: instance this script on another CharacterBody3D,
## call setup(colour), park it somewhere — main.gd finds the nearest car
## in the "vehicles" group when the player taps ENTER.
extends CharacterBody3D

const MAX_SPEED := 26.0        # m/s  (~94 km/h)
const MAX_REVERSE := 8.0
const ACCEL := 14.0
const BRAKE := 26.0
const DRAG := 0.55             # rolling resistance per second
const STEER_RATE := 1.55       # rad/s at full lock, scaled by speed

var throttle := 0.0            # -1..1, set by main.gd (gas/brake buttons)
var steering := 0.0            # -1..1, set by main.gd (joystick x / A,D)
var driver_inside := false
var speed := 0.0               # signed m/s along heading

var _wheels: Array[MeshInstance3D] = []
var _front_pivots: Array[Node3D] = []
var _body: Node3D

func setup(paint: Color) -> void:
	add_to_group("vehicles")
	collision_layer = 4
	collision_mask = 1  # world only; NPCs/traffic avoid the player instead
	floor_snap_length = 0.4
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.1, 4.3)
	shape.shape = box
	shape.position.y = 0.60  # box bottom rests exactly on y=0
	add_child(shape)
	_build_body(paint)

func _build_body(paint: Color) -> void:
	_body = Node3D.new()
	add_child(_body)
	var paint_mat := Mat.solid(paint, 0.35)
	var glass := Mat.solid(Color(0.12, 0.18, 0.28), 0.15)
	var trim := Mat.solid(Color(0.10, 0.10, 0.12), 0.7)
	var headlight := Mat.solid(Color(1.0, 0.95, 0.75), 0.3, 2.5)
	var taillight := Mat.solid(Color(0.9, 0.15, 0.15), 0.3, 1.8)
	# lower body + cabin (front of the car faces -Z, Godot convention)
	Mat.box(_body, Vector3(1.9, 0.55, 4.3), Vector3(0, 0.62, 0), paint_mat, "Body")
	Mat.box(_body, Vector3(1.7, 0.28, 1.1), Vector3(0, 0.82, -1.55), paint_mat, "Hood")
	Mat.box(_body, Vector3(1.66, 0.55, 2.0), Vector3(0, 1.16, 0.25), glass, "Cabin")
	Mat.box(_body, Vector3(1.74, 0.10, 2.1), Vector3(0, 1.48, 0.25), paint_mat, "Roof")
	Mat.box(_body, Vector3(1.92, 0.30, 0.25), Vector3(0, 0.42, -2.18), trim, "BumperF")
	Mat.box(_body, Vector3(1.92, 0.30, 0.25), Vector3(0, 0.42, 2.18), trim, "BumperR")
	for sx in [-0.62, 0.62]:
		Mat.box(_body, Vector3(0.42, 0.18, 0.08), Vector3(sx, 0.72, -2.16), headlight, "Headlight")
		Mat.box(_body, Vector3(0.42, 0.16, 0.08), Vector3(sx, 0.74, 2.16), taillight, "Taillight")
	# wheels: front pair steers visually, all four spin with speed
	var tyre := Mat.solid(Color(0.07, 0.07, 0.08), 0.95)
	var hub := Mat.solid(Color(0.75, 0.75, 0.78), 0.4)
	for wx in [-0.88, 0.88]:
		for wz in [-1.45, 1.45]:
			var pivot := Node3D.new()
			pivot.position = Vector3(wx, 0.38, wz)
			_body.add_child(pivot)
			var wheel := Mat.cylinder(pivot, 0.38, 0.30, Vector3.ZERO, tyre, "Wheel", 18)
			wheel.rotation_degrees = Vector3(0, 0, 90)
			var cap := Mat.cylinder(wheel, 0.18, 0.32, Vector3.ZERO, hub, "Hub", 12)
			cap.rotation_degrees = Vector3(90, 0, 0)
			_wheels.append(wheel)
			if wz < 0.0:
				_front_pivots.append(pivot)

func _physics_process(delta: float) -> void:
	if driver_inside:
		if throttle > 0.0:
			speed += ACCEL * throttle * delta
		elif throttle < 0.0:
			# brake first, then reverse once (nearly) stopped
			speed += (BRAKE if speed > 0.5 else ACCEL * 0.7) * throttle * delta
		speed -= speed * DRAG * delta
		if absf(throttle) < 0.05 and absf(speed) < 0.25:
			speed = 0.0
		speed = clampf(speed, -MAX_REVERSE, MAX_SPEED)
		# steering authority grows with speed, fades at a standstill
		var authority := clampf(absf(speed) / 6.0, 0.0, 1.0)
		rotation.y -= steering * STEER_RATE * authority * signf(speed) * delta
	else:
		speed = move_toward(speed, 0.0, BRAKE * delta)

	var forward := -global_transform.basis.z
	velocity = forward * speed
	velocity.y = -9.8 if not is_on_floor() else -1.0
	move_and_slide()
	# a head-on hit kills most of the speed instead of grinding along walls
	if absf(speed) > 3.0:
		for i in get_slide_collision_count():
			if get_slide_collision(i).get_normal().y < 0.5:  # wall, not floor
				speed *= 0.45
				break

	for wheel in _wheels:
		wheel.rotate_object_local(Vector3.UP, -speed * delta / 0.38)
	for pivot in _front_pivots:
		pivot.rotation.y = lerpf(pivot.rotation.y, -steering * 0.5, 10.0 * delta)
	# gentle body roll/pitch sells the arcade physics
	_body.rotation.z = lerpf(_body.rotation.z, steering * clampf(speed / MAX_SPEED, -1.0, 1.0) * 0.05, 6.0 * delta)
	_body.rotation.x = lerpf(_body.rotation.x, -throttle * 0.02, 6.0 * delta)

func speed_kmh() -> float:
	return absf(speed) * 3.6
