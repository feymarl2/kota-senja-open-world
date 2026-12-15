## minimap.gd — top-right minimap drawn with immediate-mode 2D.
## North-up: roads as light lines, player as a white arrow, the car as a
## blue square, the mission target as a pulsing dot.
extends Control

var world_half := 82.0
var player_pos := Vector3.ZERO
var player_yaw := 0.0
var car_pos := Vector3.ZERO
var target_pos := Vector3.ZERO
var target_color := Color(0.3, 0.95, 0.45)
var road_lines: Array = [-60.0, -30.0, 0.0, 30.0, 60.0]

func _ready() -> void:
	custom_minimum_size = Vector2(190, 190)
	mouse_filter = MOUSE_FILTER_IGNORE

func _w2m(p: Vector3) -> Vector2:
	var s := size.x / (world_half * 2.0)
	return Vector2((p.x + world_half) * s, (p.z + world_half) * s)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.10, 0.16, 0.72))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.35), false, 2.0)
	var road_col := Color(0.85, 0.85, 0.88, 0.55)
	for line in road_lines:
		var a := _w2m(Vector3(line, 0, -world_half))
		var b := _w2m(Vector3(line, 0, world_half))
		draw_line(a, b, road_col, 5.0)
		var c := _w2m(Vector3(-world_half, 0, line))
		var d := _w2m(Vector3(world_half, 0, line))
		draw_line(c, d, road_col, 5.0)
	# mission target (pulsing)
	var pulse := 6.0 + sin(Time.get_ticks_msec() / 220.0) * 2.0
	draw_circle(_w2m(target_pos), pulse, target_color)
	draw_circle(_w2m(target_pos), 3.0, Color.WHITE)
	# car
	var cp := _w2m(car_pos)
	draw_rect(Rect2(cp - Vector2(4, 4), Vector2(8, 8)), Color(0.35, 0.65, 1.0))
	# player arrow (faces -Z at yaw 0 => up on the map)
	var pp := _w2m(player_pos)
	var fwd := Vector2(sin(-player_yaw), -cos(player_yaw))
	var side := Vector2(-fwd.y, fwd.x)
	draw_colored_polygon(PackedVector2Array([
		pp + fwd * 9.0, pp - fwd * 6.0 + side * 5.0, pp - fwd * 6.0 - side * 5.0]),
		Color.WHITE)
	draw_string(get_theme_default_font(), Vector2(8, 20), "N",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
