## city_builder.gd — builds the whole original city block from primitives.
##
## Layout (all units = metres): a 5x5 road grid. Roads run along
## x/z = -60, -30, 0, 30, 60 (10 m wide). The 16 blocks between them hold
## buildings, sidewalks, trees, lamps and props. The playable area is
## fenced by low barriers at +/-78 so the player can never fall off the map.
##
## To grow the city: add values to ROAD_LINES (keep the 30 m spacing) and
## the blocks/buildings/props regenerate automatically.
extends Node3D

const ROAD_LINES := [-60.0, -30.0, 0.0, 30.0, 60.0]
const ROAD_WIDTH := 10.0
const WORLD_HALF := 78.0

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 20261215  # fixed seed: the city is identical on every device
	_build_sky_and_light()
	_build_ground_and_roads()
	_build_blocks()
	_build_boundary()

# ---------------------------------------------------------------- sky / sun
func _build_sky_and_light() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.35, 0.75)
	sky_mat.sky_horizon_color = Color(0.98, 0.62, 0.38)  # "senja" = dusk
	sky_mat.ground_bottom_color = Color(0.20, 0.18, 0.25)
	sky_mat.ground_horizon_color = Color(0.85, 0.55, 0.40)
	sky_mat.sun_angle_max = 12.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.92, 0.62, 0.45)
	env.fog_density = 0.0016  # hides the map edge, cheap on mobile
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.82, 0.62)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 140.0
	add_child(sun)

# ------------------------------------------------------------- ground/roads
func _build_ground_and_roads() -> void:
	var grass := Mat.solid(Color(0.32, 0.52, 0.30))
	Mat.box(self, Vector3(WORLD_HALF * 2.0 + 40.0, 1.0, WORLD_HALF * 2.0 + 40.0),
			Vector3(0, -0.51, 0), grass, "Ground", true)

	var asphalt := Mat.solid(Color(0.16, 0.16, 0.18), 0.98)
	var paint := Mat.solid(Color(0.95, 0.90, 0.70), 0.8)
	var span := WORLD_HALF * 2.0
	for line in ROAD_LINES:
		# vertical road (runs along z) and horizontal road (runs along x)
		Mat.box(self, Vector3(ROAD_WIDTH, 0.06, span), Vector3(line, 0.03, 0), asphalt, "RoadV")
		Mat.box(self, Vector3(span, 0.06, ROAD_WIDTH), Vector3(0, 0.035, line), asphalt, "RoadH")
		# dashed centre lines
		var d := -WORLD_HALF + 4.0
		while d < WORLD_HALF - 4.0:
			if not _near_crossing(d):
				Mat.box(self, Vector3(0.28, 0.02, 2.4), Vector3(line, 0.08, d), paint, "Dash")
				Mat.box(self, Vector3(2.4, 0.02, 0.28), Vector3(d, 0.085, line), paint, "Dash")
			d += 6.0

func _near_crossing(v: float) -> bool:
	for line in ROAD_LINES:
		if absf(v - line) < ROAD_WIDTH * 0.75:
			return true
	return false

# ------------------------------------------------------------------- blocks
func _build_blocks() -> void:
	var sidewalk := Mat.solid(Color(0.62, 0.62, 0.64), 0.95)
	var facades: Array[Material] = [
		Mat.facade_material(Color(0.72, 0.58, 0.48), 0.35, 11),
		Mat.facade_material(Color(0.55, 0.60, 0.72), 0.30, 22),
		Mat.facade_material(Color(0.78, 0.70, 0.60), 0.40, 33),
		Mat.facade_material(Color(0.50, 0.55, 0.58), 0.25, 44),
	]
	var roof := Mat.solid(Color(0.30, 0.28, 0.32), 0.98)

	for i in range(ROAD_LINES.size() - 1):
		for j in range(ROAD_LINES.size() - 1):
			var cx: float = (ROAD_LINES[i] + ROAD_LINES[i + 1]) * 0.5
			var cz: float = (ROAD_LINES[j] + ROAD_LINES[j + 1]) * 0.5
			var block: float = ROAD_LINES[i + 1] - ROAD_LINES[i] - ROAD_WIDTH  # 20 m
			# raised sidewalk slab the whole block sits on
			Mat.box(self, Vector3(block + 1.6, 0.24, block + 1.6),
					Vector3(cx, 0.12, cz), sidewalk, "Sidewalk")  # visual only: curbs never block walking/driving
			if i == 2 and j == 2:
				_build_plaza(cx, cz)  # spawn block: open plaza by the parked car
				_scatter_props(cx, cz, block)
				continue
			# 2-4 buildings per block, kept off the sidewalk edge
			var count := _rng.randi_range(2, 4)
			var slots := [Vector2(-5.2, -5.2), Vector2(5.2, -5.2),
					Vector2(-5.2, 5.2), Vector2(5.2, 5.2)]
			slots.shuffle()
			for k in count:
				var w := _rng.randf_range(6.5, 9.0)
				var h := _rng.randf_range(9.0, 26.0)
				var pos := Vector3(cx + slots[k].x, 0.24 + h * 0.5, cz + slots[k].y)
				Mat.box(self, Vector3(w, h, w), pos,
						facades[_rng.randi() % facades.size()], "Building", true)
				Mat.box(self, Vector3(w + 0.5, 0.5, w + 0.5),
						Vector3(pos.x, 0.24 + h + 0.25, pos.z), roof, "Roof")
			_scatter_props(cx, cz, block)

func _build_plaza(cx: float, cz: float) -> void:
	var stone := Mat.solid(Color(0.70, 0.68, 0.66), 0.9)
	var water := Mat.solid(Color(0.25, 0.55, 0.80), 0.25)
	Mat.cylinder(self, 3.2, 0.7, Vector3(cx, 0.55, cz), stone, "Fountain", 24)
	Mat.cylinder(self, 2.8, 0.75, Vector3(cx, 0.62, cz), water, "FountainWater", 24)
	Mat.cylinder(self, 0.35, 2.0, Vector3(cx, 1.4, cz), stone, "FountainPost", 12)
	Mat.sphere(self, 0.55, Vector3(cx, 2.6, cz), water, "FountainTop")
	var bench := Mat.solid(Color(0.45, 0.32, 0.20))
	for a in [0.0, PI * 0.5, PI, PI * 1.5]:
		var bx := cx + sin(a) * 5.2
		var bz := cz + cos(a) * 5.2
		Mat.box(self, Vector3(2.0, 0.5, 0.6), Vector3(bx, 0.5, bz), bench, "Bench", true)

func _scatter_props(cx: float, cz: float, block: float) -> void:
	var trunk := Mat.solid(Color(0.35, 0.24, 0.16))
	var leaf := Mat.solid(Color(0.22, 0.48, 0.26))
	var pole := Mat.solid(Color(0.25, 0.25, 0.28), 0.6)
	var lamp := Mat.solid(Color(1.0, 0.85, 0.55), 0.4, 2.0)
	var crate := Mat.solid(Color(0.62, 0.45, 0.28))
	var half := block * 0.5 + 0.4
	# trees + lamps on the four sidewalk corners
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var px: float = cx + sx * half
			var pz: float = cz + sz * half
			if _rng.randf() < 0.75:
				Mat.cylinder(self, 0.16, 1.6, Vector3(px, 1.0, pz), trunk, "Trunk", 8)
				Mat.sphere(self, _rng.randf_range(1.1, 1.5), Vector3(px, 2.6, pz), leaf, "Tree")
			else:
				Mat.cylinder(self, 0.09, 4.4, Vector3(px, 2.4, pz), pole, "LampPost", 8)
				Mat.sphere(self, 0.28, Vector3(px, 4.7, pz), lamp, "Lamp")
	# a couple of crates / bins as street props (with collision)
	for n in 2:
		var px: float = cx + _rng.randf_range(-half, half)
		var pz: float = cz + (half if _rng.randf() < 0.5 else -half)
		Mat.box(self, Vector3(0.9, 0.9, 0.9), Vector3(px, 0.7, pz), crate, "Crate", true)

# ----------------------------------------------------------------- boundary
func _build_boundary() -> void:
	var barrier := Mat.solid(Color(0.85, 0.45, 0.20), 0.85)
	var h := WORLD_HALF
	Mat.box(self, Vector3(h * 2.0, 1.1, 0.6), Vector3(0, 0.55, -h), barrier, "BarrierN", true)
	Mat.box(self, Vector3(h * 2.0, 1.1, 0.6), Vector3(0, 0.55, h), barrier, "BarrierS", true)
	Mat.box(self, Vector3(0.6, 1.1, h * 2.0), Vector3(-h, 0.55, 0), barrier, "BarrierW", true)
	Mat.box(self, Vector3(0.6, 1.1, h * 2.0), Vector3(h, 0.55, 0), barrier, "BarrierE", true)
