## touch_controls.gd — virtual joystick (bottom-left) + action buttons.
##
## The joystick is a custom-drawn Control that tracks one touch; buttons are
## plain Buttons (they work with touch and mouse). main.gd reads
## `joy_vector`, `gas_held`, `brake_held` every frame and listens to
## `enter_pressed` / `pause_pressed`. Camera drag is handled in main.gd
## from raw InputEventScreenDrag on the right half of the screen.
extends CanvasLayer

signal enter_pressed
signal pause_pressed
signal restart_pressed
signal resume_pressed

var joy_vector := Vector2.ZERO  # x right, y down (screen space)
var gas_held := false
var brake_held := false
var driving := false             # toggles which buttons are visible

var _joy_base: Control
var _joy_knob_pos := Vector2.ZERO
var _joy_touch_id := -1
var _btn_enter: Button
var _btn_gas: Button
var _btn_brake: Button
var _btn_run: Button
var run_held := false

const JOY_RADIUS := 78.0

func _ready() -> void:
	layer = 2
	_joy_base = Control.new()
	_joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.position = Vector2(36, -216)
	_joy_base.size = Vector2(180, 180)
	_joy_base.mouse_filter = Control.MOUSE_FILTER_STOP
	_joy_base.gui_input.connect(_on_joy_input)
	_joy_base.draw.connect(_draw_joy)
	add_child(_joy_base)

	_btn_enter = _make_button("ENTER\nCAR", Vector2(-196, -196), Vector2(150, 84))
	_btn_enter.pressed.connect(func() -> void: enter_pressed.emit())
	_btn_gas = _make_button("GAS", Vector2(-196, -300), Vector2(150, 92))
	_btn_gas.button_down.connect(func() -> void: gas_held = true)
	_btn_gas.button_up.connect(func() -> void: gas_held = false)
	_btn_brake = _make_button("BRAKE /\nREVERSE", Vector2(-196, -196), Vector2(150, 84))
	_btn_brake.button_down.connect(func() -> void: brake_held = true)
	_btn_brake.button_up.connect(func() -> void: brake_held = false)
	_btn_run = _make_button("RUN", Vector2(-196, -300), Vector2(150, 92))
	_btn_run.button_down.connect(func() -> void: run_held = true)
	_btn_run.button_up.connect(func() -> void: run_held = false)
	var btn_pause := _make_button("II", Vector2(24, 24), Vector2(64, 64), true)
	btn_pause.pressed.connect(func() -> void: pause_pressed.emit())
	set_driving(false)

func _make_button(text: String, offset: Vector2, btn_size: Vector2,
		top_left: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 26)
	if top_left:
		b.set_anchors_preset(Control.PRESET_TOP_LEFT)
	else:
		b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.position = offset
	b.size = btn_size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.16, 0.62)
	style.border_color = Color(1, 1, 1, 0.45)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	b.add_theme_stylebox_override("normal", style)
	var pressed := style.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.95, 0.55, 0.20, 0.80)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover", style)
	b.add_theme_color_override("font_color", Color.WHITE)
	add_child(b)
	return b

func set_driving(value: bool) -> void:
	driving = value
	_btn_gas.visible = value
	_btn_brake.visible = value
	_btn_run.visible = not value
	_btn_enter.text = "EXIT\nCAR" if value else "ENTER\nCAR"
	if not value:
		gas_held = false
		brake_held = false

## Show the ENTER button only when a car is in reach (or always while driving).
func set_enter_visible(value: bool) -> void:
	_btn_enter.visible = value or driving

# ------------------------------------------------------------- joystick
# Handled in _input with viewport coordinates (unambiguous for touch),
# claiming only touches that start inside the joystick's rect.
func _on_joy_input(_event: InputEvent) -> void:
	pass

func _input(event: InputEvent) -> void:
	var centre := _joy_base.global_position + _joy_base.size * 0.5
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _joy_touch_id == -1 and \
				_joy_base.get_global_rect().grow(30.0).has_point(t.position):
			_joy_touch_id = t.index
			_update_joy(t.position - centre)
			get_viewport().set_input_as_handled()
		elif not t.pressed and t.index == _joy_touch_id:
			_joy_touch_id = -1
			joy_vector = Vector2.ZERO
			_joy_knob_pos = Vector2.ZERO
			_joy_base.queue_redraw()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _joy_touch_id:
			_update_joy(d.position - centre)
			get_viewport().set_input_as_handled()

func _update_joy(offset: Vector2) -> void:
	var clamped := offset.limit_length(JOY_RADIUS)
	_joy_knob_pos = clamped
	joy_vector = clamped / JOY_RADIUS
	if joy_vector.length() < 0.12:
		joy_vector = Vector2.ZERO
	_joy_base.queue_redraw()

func _draw_joy() -> void:
	var centre := _joy_base.size * 0.5
	_joy_base.draw_circle(centre, JOY_RADIUS + 12.0, Color(0.08, 0.10, 0.16, 0.45))
	_joy_base.draw_arc(centre, JOY_RADIUS + 12.0, 0, TAU, 48, Color(1, 1, 1, 0.4), 2.0)
	_joy_base.draw_circle(centre + _joy_knob_pos, 38.0, Color(1, 1, 1, 0.55))
