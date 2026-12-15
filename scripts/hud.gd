## hud.gd — mission banner, timer, speed/state, minimap, pause & end screens.
extends CanvasLayer

signal resume_pressed
signal restart_pressed

const Minimap := preload("res://scripts/minimap.gd")

var minimap: Control
var _mission_label: Label
var _timer_label: Label
var _state_label: Label
var _toast_label: Label
var _toast_time := 0.0
var _pause_panel: PanelContainer
var _end_panel: PanelContainer
var _end_title: Label
var _end_body: Label

func _ready() -> void:
	layer = 1
	_mission_label = _label(30, HORIZONTAL_ALIGNMENT_CENTER)
	_mission_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_mission_label.offset_top = 18
	_mission_label.offset_left = 260
	_mission_label.offset_right = -260
	add_child(_mission_label)

	_timer_label = _label(34, HORIZONTAL_ALIGNMENT_CENTER)
	_timer_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_timer_label.offset_top = 58
	_timer_label.offset_left = 260
	_timer_label.offset_right = -260
	add_child(_timer_label)

	_state_label = _label(28, HORIZONTAL_ALIGNMENT_RIGHT)
	_state_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_state_label.position = Vector2(-340, -70)
	_state_label.size = Vector2(300, 44)
	add_child(_state_label)

	_toast_label = _label(30, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.position = Vector2(-400, 150)
	_toast_label.size = Vector2(800, 48)
	_toast_label.modulate.a = 0.0
	add_child(_toast_label)

	minimap = Minimap.new()
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.position = Vector2(-214, 24)
	minimap.size = Vector2(190, 190)
	add_child(minimap)

	_pause_panel = _make_panel("Paused",
		"Left stick: walk / steer\nDrag right side: camera\nENTER CAR near the blue car\nGAS + BRAKE/REVERSE while driving\n\nKeyboard: WASD, Shift run, E enter/exit,\nP pause, R restart mission",
		"Resume", func() -> void: resume_pressed.emit())
	_end_panel = _make_panel("", "", "Play again",
		func() -> void: restart_pressed.emit())
	_end_title = _end_panel.get_meta("title")
	_end_body = _end_panel.get_meta("body")

func _label(font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _make_panel(title: String, body: String, button_text: String,
		on_press: Callable) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-300, -240)
	panel.size = Vector2(600, 480)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.15, 0.92)
	style.border_color = Color(0.95, 0.55, 0.20)
	style.set_border_width_all(3)
	style.set_corner_radius_all(20)
	style.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", style)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 22)
	panel.add_child(vbox)
	var title_label := _label(44, HORIZONTAL_ALIGNMENT_CENTER)
	title_label.text = title
	vbox.add_child(title_label)
	var body_label := _label(26, HORIZONTAL_ALIGNMENT_CENTER)
	body_label.text = body
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(body_label)
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(280, 72)
	button.add_theme_font_size_override("font_size", 30)
	button.pressed.connect(on_press)
	var centre := CenterContainer.new()
	centre.add_child(button)
	vbox.add_child(centre)
	panel.visible = false
	panel.set_meta("title", title_label)
	panel.set_meta("body", body_label)
	add_child(panel)
	return panel

func set_mission(text: String) -> void:
	_mission_label.text = text

func set_timer(seconds: float) -> void:
	var s := int(ceil(seconds))
	_timer_label.text = "%d:%02d" % [s / 60, s % 60]
	_timer_label.add_theme_color_override("font_color",
			Color(1.0, 0.35, 0.30) if seconds < 30.0 else Color.WHITE)

func set_state(text: String) -> void:
	_state_label.text = text

func toast(text: String) -> void:
	_toast_label.text = text
	_toast_label.modulate.a = 1.0
	_toast_time = 2.6

func show_pause(value: bool) -> void:
	_pause_panel.visible = value

func show_end(success: bool, seconds_left: float) -> void:
	_end_title.text = "Delivery complete!" if success else "Out of time"
	_end_body.text = ("Package delivered with %d seconds to spare.\nKota Senja thanks you, courier." % int(seconds_left)) \
			if success else "The customer cancelled. Try the route again —\nthe blue car is faster than walking."
	_end_panel.visible = true

func hide_end() -> void:
	_end_panel.visible = false

func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time < 0.6:
			_toast_label.modulate.a = maxf(_toast_time / 0.6, 0.0)
	minimap.queue_redraw()
