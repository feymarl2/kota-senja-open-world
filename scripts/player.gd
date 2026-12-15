## player.gd — the on-foot character.
##
## A CharacterBody3D with a capsule collider and a simple primitive body
## (torso/head/arms/legs) whose limbs swing while walking. Movement is
## camera-relative: main.gd feeds `move_input` (x = strafe, y = forward)
## from the touch joystick or WASD, already rotated by the camera yaw.
extends CharacterBody3D

const WALK_SPEED := 4.2
const RUN_SPEED := 7.0
const TURN_SPEED := 12.0

var move_input := Vector2.ZERO   # set every physics frame by main.gd
var want_run := false
var controls_enabled := true
var speed_now := 0.0             # horizontal speed, for the HUD

var _body: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _walk_phase := 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4  # world + vehicles
	floor_snap_length = 0.4
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	_build_body()

func _build_body() -> void:
	_body = Node3D.new()
	add_child(_body)
	var skin := Mat.solid(Color(0.85, 0.62, 0.45))
	var shirt := Mat.solid(Color(0.15, 0.55, 0.60))
	var pants := Mat.solid(Color(0.20, 0.22, 0.38))
	var cap := Mat.solid(Color(0.85, 0.30, 0.25))
	Mat.box(_body, Vector3(0.52, 0.72, 0.30), Vector3(0, 1.12, 0), shirt, "Torso")
	Mat.sphere(_body, 0.21, Vector3(0, 1.72, 0), skin, "Head")
	Mat.cylinder(_body, 0.23, 0.10, Vector3(0, 1.88, 0), cap, "Cap", 14)
	Mat.box(_body, Vector3(0.30, 0.05, 0.22), Vector3(0, 1.84, -0.26), cap, "CapBrim")
	_arm_l = _limb(Vector3(-0.34, 1.42, 0), shirt, 0.62)
	_arm_r = _limb(Vector3(0.34, 1.42, 0), shirt, 0.62)
	_leg_l = _limb(Vector3(-0.15, 0.78, 0), pants, 0.76)
	_leg_r = _limb(Vector3(0.15, 0.78, 0), pants, 0.76)

## A limb pivots at the shoulder/hip so rotation.x swings it naturally.
func _limb(pivot: Vector3, material: Material, length: float) -> Node3D:
	var node := Node3D.new()
	node.position = pivot
	_body.add_child(node)
	Mat.box(node, Vector3(0.16, length, 0.18), Vector3(0, -length * 0.5, 0), material, "Limb")
	return node

func _physics_process(delta: float) -> void:
	var input := move_input if controls_enabled else Vector2.ZERO
	var target_speed := RUN_SPEED if want_run else WALK_SPEED
	var wish := Vector3(input.x, 0.0, input.y)
	if wish.length() > 1.0:
		wish = wish.normalized()
	velocity.x = wish.x * target_speed * minf(input.length(), 1.0)
	velocity.z = wish.z * target_speed * minf(input.length(), 1.0)
	velocity.y = -9.8 if not is_on_floor() else -1.0
	move_and_slide()
	speed_now = Vector2(velocity.x, velocity.z).length()

	if wish.length() > 0.05:
		var target_yaw := atan2(-wish.x, -wish.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, TURN_SPEED * delta)
		_walk_phase += delta * speed_now * 2.4
	else:
		_walk_phase = lerpf(_walk_phase, roundf(_walk_phase / PI) * PI, 10.0 * delta)
	var swing := sin(_walk_phase) * clampf(speed_now / WALK_SPEED, 0.0, 1.4) * 0.7
	_arm_l.rotation.x = swing
	_arm_r.rotation.x = -swing
	_leg_l.rotation.x = -swing
	_leg_r.rotation.x = swing
	_body.position.y = absf(cos(_walk_phase)) * 0.05 * clampf(speed_now / WALK_SPEED, 0.0, 1.0)

## Hide/show the body + collider when entering/leaving the car.
func set_in_vehicle(in_vehicle: bool) -> void:
	visible = not in_vehicle
	set_physics_process(not in_vehicle)
	for child in get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).disabled = in_vehicle
