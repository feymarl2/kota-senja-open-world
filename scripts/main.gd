## main.gd — bootstrap + game state + input routing.
##
## The scene tree is built in code so every system is one readable script:
##   city_builder.gd  procedural city (roads, buildings, props, collision)
##   player.gd        on-foot character        vehicle.gd   arcade car
##   camera_rig.gd    follow/chase camera      mission.gd   delivery mission
##   npc.gd           pedestrians              traffic.gd   ambient cars
##   hud.gd           banner/timer/minimap     touch_controls.gd joystick+buttons
##
## Input priority: demo driver (only with --demo) > touch > keyboard.
## Launch flags (desktop/testing only, harmless on Android):
##   --demo        scripted autoplay: walk -> drive -> deliver -> exit
##   --demo-test   same, faster clock, quits with exit code 0/1 (CI smoke test)
extends Node3D

const CityBuilder := preload("res://scripts/city_builder.gd")
const PlayerScript := preload("res://scripts/player.gd")
const VehicleScript := preload("res://scripts/vehicle.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const MissionScript := preload("res://scripts/mission.gd")
const NpcScript := preload("res://scripts/npc.gd")
const TrafficScript := preload("res://scripts/traffic.gd")
const HudScript := preload("res://scripts/hud.gd")
const TouchScript := preload("res://scripts/touch_controls.gd")
const DemoScript := preload("res://scripts/demo_driver.gd")

const PLAYER_SPAWN := Vector3(7.0, 0.3, 15.0)
const CAR_SPAWN := Vector3(2.4, 0.3, 8.0)  # parked in the northbound lane

var player: CharacterBody3D
var car: CharacterBody3D
var mission: Node3D
var camera_rig: Node3D
var hud: CanvasLayer
var touch: CanvasLayer
var driving := false
var paused := false

# External input written by demo_driver.gd (ignored unless demo mode).
var ext_move := Vector2.ZERO
var ext_run := false
var ext_throttle := 0.0
var ext_steering := 0.0

var _demo_mode := false
var _demo_test := false
var _fps_samples: Array[float] = []
var _drag_touch_id := -1
var _npcs: Array[Node3D] = []
var _traffic: Array[Node3D] = []

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_demo_mode = "--demo" in args or "--demo-test" in args
	_demo_test = "--demo-test" in args
	if _demo_test:
		Engine.time_scale = 3.0

	var city := CityBuilder.new()
	city.name = "City"
	add_child(city)

	player = PlayerScript.new()
	player.name = "Player"
	player.position = PLAYER_SPAWN
	add_child(player)

	car = VehicleScript.new()
	car.name = "PlayerCar"
	car.position = CAR_SPAWN
	add_child(car)
	car.setup(Color(0.15, 0.40, 0.85))

	mission = MissionScript.new()
	mission.name = "Mission"
	add_child(mission)
	mission.state_changed.connect(_on_mission_state)
	mission.finished.connect(_on_mission_finished)

	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.target = player
	camera_rig.yaw = 0.6

	_spawn_ambient_life()

	hud = HudScript.new()
	add_child(hud)
	hud.set_mission(mission.objective_text())
	hud.resume_pressed.connect(func() -> void: set_paused(false))
	hud.restart_pressed.connect(restart_mission)

	touch = TouchScript.new()
	add_child(touch)
	touch.enter_pressed.connect(toggle_enter)
	touch.pause_pressed.connect(func() -> void: set_paused(not paused))

	if _demo_mode:
		var demo := DemoScript.new()
		demo.main = self
		add_child(demo)
		hud.toast("Demo mode — scripted autoplay")
	else:
		hud.toast("Walk to the blue car, tap ENTER CAR")

func _spawn_ambient_life() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var lines := [-60.0, -30.0, 0.0, 30.0, 60.0]
	# 14 pedestrians patrolling random block sidewalks
	for n in 14:
		var i := rng.randi() % 4
		var j := rng.randi() % 4
		var centre := Vector2((lines[i] + lines[i + 1]) * 0.5,
				(lines[j] + lines[j + 1]) * 0.5)
		var npc := NpcScript.new()
		add_child(npc)
		npc.setup(centre, 10.4, rng)
		npc.avoid_target = player
		_npcs.append(npc)
	# 6 traffic cars on assorted rectangular loops
	var loops := [[0, 2, 0, 2], [2, 4, 1, 3], [1, 3, 2, 4],
			[0, 3, 3, 4], [3, 4, 0, 2], [1, 2, 0, 4]]
	for spec in loops:
		var t := TrafficScript.new()
		add_child(t)
		t.setup([lines[spec[0]], lines[spec[1]]],
				[lines[spec[2]], lines[spec[3]]], rng)
		_traffic.append(t)
	for t in _traffic:
		var obs: Array[Node3D] = [player, car]
		obs.append_array(_traffic)
		t.obstacles = obs

# ------------------------------------------------------------------- input
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_E:
				toggle_enter()
			KEY_P, KEY_ESCAPE:
				set_paused(not paused)
			KEY_R:
				restart_mission()
	# camera orbit: drags that start on the right half, not on a button
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		var vp := get_viewport().get_visible_rect().size
		if t.pressed and t.position.x > vp.x * 0.45 and t.position.y < vp.y * 0.62:
			_drag_touch_id = t.index
		elif not t.pressed and t.index == _drag_touch_id:
			_drag_touch_id = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _drag_touch_id:
			camera_rig.apply_drag(d.relative)

func _physics_process(delta: float) -> void:
	if paused:
		return
	var actor: Node3D = car if driving else player
	if driving:
		player.global_position = car.global_position  # keep exit point sane
	mission.tick(delta, actor.global_position)

	if _demo_mode:
		_apply_demo_input()
	else:
		_apply_player_input()

	# ENTER button visibility + NPC avoidance target follows the actor
	var near_car := player.global_position.distance_to(car.global_position) < 4.0
	touch.set_enter_visible(near_car)
	for npc in _npcs:
		npc.avoid_target = actor

func _apply_demo_input() -> void:
	if driving:
		car.throttle = ext_throttle
		car.steering = ext_steering
	else:
		player.move_input = ext_move
		player.want_run = ext_run

func _apply_player_input() -> void:
	# keyboard vector (also the desktop fallback for the joystick)
	var kb := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		kb.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		kb.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		kb.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		kb.y += 1.0
	var joy: Vector2 = touch.joy_vector
	var stick := joy if joy.length() > 0.05 else kb

	if driving:
		car.steering = clampf(stick.x, -1.0, 1.0)
		var throttle := 0.0
		if touch.gas_held or Input.is_physical_key_pressed(KEY_W) \
				or Input.is_physical_key_pressed(KEY_UP):
			throttle += 1.0
		if touch.brake_held or Input.is_physical_key_pressed(KEY_S) \
				or Input.is_physical_key_pressed(KEY_DOWN):
			throttle -= 1.0
		car.throttle = throttle
	else:
		# camera-relative movement: stick up = away from camera
		var yaw: float = camera_rig.yaw
		var forward := Vector2(-sin(yaw), -cos(yaw))
		var right := Vector2(cos(yaw), -sin(yaw))
		player.move_input = right * stick.x + forward * -stick.y
		player.want_run = touch.run_held or Input.is_physical_key_pressed(KEY_SHIFT)

func _process(_delta: float) -> void:
	hud.set_timer(mission.time_left)
	if driving:
		hud.set_state("Driving  •  %d km/h" % int(car.speed_kmh()))
	else:
		hud.set_state("On foot  •  %s" % ("running" if player.speed_now > 5.0 else "walking"))
	var mm = hud.minimap
	mm.player_pos = car.global_position if driving else player.global_position
	mm.player_yaw = car.rotation.y if driving else player.rotation.y
	mm.car_pos = car.global_position
	mm.target_pos = mission.current_target()
	mm.target_color = Color(0.3, 0.95, 0.45) if mission.state == 0 \
			else Color(1.0, 0.55, 0.20)
	if _demo_mode and Engine.get_frames_drawn() % 30 == 0:
		_fps_samples.append(Engine.get_frames_per_second())

# -------------------------------------------------------------- enter/exit
func toggle_enter() -> void:
	if paused:
		return
	if driving:
		driving = false
		car.driver_inside = false
		car.throttle = 0.0
		car.steering = 0.0
		# step out on the driver's side, clear of the car body
		var side := car.global_transform.basis.x
		player.global_position = car.global_position + side * -2.0 + Vector3(0, 0.3, 0)
		player.set_in_vehicle(false)
		camera_rig.target = player
		camera_rig.driving = false
		touch.set_driving(false)
		hud.toast("On foot")
	elif player.global_position.distance_to(car.global_position) < 4.5:
		driving = true
		car.driver_inside = true
		player.set_in_vehicle(true)
		player.global_position = car.global_position
		camera_rig.target = car
		camera_rig.driving = true
		touch.set_driving(true)
		hud.toast("Driving — GAS to go, stick to steer")

func set_paused(value: bool) -> void:
	paused = value
	get_tree().paused = value
	hud.show_pause(value)
	# HUD + touch must stay clickable while the tree is paused
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	touch.process_mode = Node.PROCESS_MODE_ALWAYS

func restart_mission() -> void:
	hud.hide_end()
	set_paused(false)
	mission.restart()
	hud.set_mission(mission.objective_text())
	hud.toast("New delivery — pick up the package")

func _on_mission_state(text: String) -> void:
	hud.set_mission(text)
	hud.toast(text)

func _on_mission_finished(success: bool, seconds_left: float) -> void:
	print("[mission] finished success=%s seconds_left=%.1f" % [success, seconds_left])
	if not _demo_mode:
		hud.show_end(success, seconds_left)

func on_demo_finished(elapsed: float) -> void:
	var avg_fps := 0.0
	if not _fps_samples.is_empty():
		for f in _fps_samples:
			avg_fps += f
		avg_fps /= _fps_samples.size()
	var ok: bool = mission.state == 2  # Mission.State.DONE
	print("[demo] DEMO_COMPLETE success=%s elapsed=%.1fs avg_fps=%.1f" %
			[ok, elapsed, avg_fps])
	# demo mode is a recording/test tool: always exit when it finishes
	get_tree().quit(0 if ok else 1)
