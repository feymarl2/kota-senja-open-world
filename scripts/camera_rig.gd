## camera_rig.gd — third-person follow / chase camera.
##
## The rig chases a target (player on foot, car while driving). Dragging on
## the right half of the screen orbits yaw/pitch; while driving, the yaw
## slowly auto-aligns behind the car so touch players rarely need to drag.
extends Node3D

var target: Node3D
var yaw := 0.0
var pitch := 0.32
var distance := 9.0
var driving := false

var _camera: Camera3D
var _smooth_pos := Vector3.ZERO
var _initialised := false

func _ready() -> void:
	_camera = Camera3D.new()
	_camera.fov = 62.0
	_camera.far = 260.0
	_camera.current = true
	add_child(_camera)

## Called by main.gd for touch/mouse drags (pixels).
func apply_drag(relative: Vector2) -> void:
	yaw -= relative.x * 0.005
	pitch = clampf(pitch + relative.y * 0.004, 0.06, 1.15)

func snap_to_target() -> void:
	_initialised = false

func _process(delta: float) -> void:
	if target == null:
		return
	var anchor := target.global_position + Vector3(0, 2.0 if driving else 1.7, 0)
	if driving:
		# ease behind the car (target faces -Z, camera sits at +Z of it)
		var behind := target.rotation.y + PI
		yaw = lerp_angle(yaw, behind, clampf(delta * 1.6, 0.0, 1.0))
	var want_distance := 11.5 if driving else 8.5
	distance = lerpf(distance, want_distance, clampf(delta * 3.0, 0.0, 1.0))
	var offset := Vector3(
		sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	var desired := anchor + offset
	desired.y = maxf(desired.y, 1.2)  # never under the street
	if not _initialised:
		_smooth_pos = desired
		_initialised = true
	_smooth_pos = _smooth_pos.lerp(desired, clampf(delta * 7.0, 0.0, 1.0))
	_camera.global_position = _smooth_pos
	_camera.look_at(anchor, Vector3.UP)
