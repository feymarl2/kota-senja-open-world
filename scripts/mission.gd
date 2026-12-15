## mission.gd — the one complete delivery mission.
##
## State machine: TO_PICKUP -> TO_DROPOFF -> DONE / FAILED (timer).
## Markers are a glowing ring + light beacon + floating package, visible
## across the city; the minimap and HUD read `current_target()` from here.
##
## Adding a second mission: copy this node, move pickup/dropoff, change the
## texts — or turn MISSIONS into a list and step through it in _advance().
extends Node3D

signal state_changed(text: String)
signal finished(success: bool, seconds_left: float)

const PICKUP := Vector3(-60.0, 0.0, -60.0)    # NW intersection
const DROPOFF := Vector3(60.0, 0.0, 60.0)     # SE intersection
const TIME_LIMIT := 180.0
const REACH_RADIUS := 4.5

enum State { TO_PICKUP, TO_DROPOFF, DONE, FAILED }
var state: State = State.TO_PICKUP
var time_left := TIME_LIMIT

var _pickup_marker: Node3D
var _dropoff_marker: Node3D
var _package: MeshInstance3D
var _spin := 0.0

func _ready() -> void:
	_pickup_marker = _make_marker(PICKUP, Color(0.30, 0.95, 0.45))
	_dropoff_marker = _make_marker(DROPOFF, Color(1.0, 0.55, 0.20))
	_dropoff_marker.visible = false
	var cardboard := Mat.solid(Color(0.72, 0.55, 0.35))
	_package = Mat.box(_pickup_marker, Vector3(0.8, 0.8, 0.8),
			Vector3(0, 1.2, 0), cardboard, "Package")
	Mat.box(_package, Vector3(0.84, 0.18, 0.84), Vector3.ZERO,
			Mat.solid(Color(0.85, 0.30, 0.25)), "PackageTape")

func _make_marker(at: Vector3, color: Color) -> Node3D:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	Mat.cylinder(root, REACH_RADIUS, 0.12, Vector3(0, 0.10, 0),
			Mat.ghost(color, 0.30), "Ring", 36)
	Mat.cylinder(root, 1.1, 26.0, Vector3(0, 13.0, 0),
			Mat.ghost(color, 0.16), "Beacon", 20)
	return root

func current_target() -> Vector3:
	return PICKUP if state == State.TO_PICKUP else DROPOFF

func objective_text() -> String:
	match state:
		State.TO_PICKUP:
			return "Pick up the package at the green marker"
		State.TO_DROPOFF:
			return "Deliver the package to the orange marker"
		State.DONE:
			return "Delivery complete!"
		_:
			return "Out of time!"

## main.gd calls this every physics frame with the active actor position
## (player on foot, car while driving — either may carry the package).
func tick(delta: float, actor_pos: Vector3) -> void:
	_spin += delta
	if is_instance_valid(_package):
		_package.rotation.y = _spin * 1.4
		_package.position.y = 1.2 + sin(_spin * 2.2) * 0.22
	if state == State.DONE or state == State.FAILED:
		return
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		state = State.FAILED
		state_changed.emit(objective_text())
		finished.emit(false, 0.0)
		return
	var flat := Vector2(actor_pos.x, actor_pos.z)
	var goal := current_target()
	if flat.distance_to(Vector2(goal.x, goal.z)) <= REACH_RADIUS:
		if state == State.TO_PICKUP:
			state = State.TO_DROPOFF
			_pickup_marker.visible = false
			_dropoff_marker.visible = true
			state_changed.emit(objective_text())
		else:
			state = State.DONE
			_dropoff_marker.visible = false
			state_changed.emit(objective_text())
			finished.emit(true, time_left)

func restart() -> void:
	state = State.TO_PICKUP
	time_left = TIME_LIMIT
	_pickup_marker.visible = true
	_dropoff_marker.visible = false
	state_changed.emit(objective_text())
