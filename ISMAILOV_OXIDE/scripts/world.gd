extends Node3D

@export var island_size: float = 160.0
@export var tree_count: int = 52
@export var rock_count: int = 34
@export var animal_count: int = 10

var bark_mat: StandardMaterial3D
var foliage_mat: StandardMaterial3D
var grass_mat: StandardMaterial3D
var soil_mat: StandardMaterial3D
var rock_mat: StandardMaterial3D
var wood_mat: StandardMaterial3D
var metal_mat: StandardMaterial3D
var fur_mat: StandardMaterial3D

@onready var sun_light: DirectionalLight3D = $DirectionalLight3D
@onready var env_container: Node3D = $Environment
@onready var effects_container: Node3D = $Effects

func _ready() -> void:
	_init_materials()
	_build_rolling_island_terrain()
	_build_smooth_hills_and_buildings()
	_populate_large_trees()
	_populate_rounded_boulders()
	_populate_wildlife()
	_apply_graphics_settings()
	var sm := get_node_or_null("/root/Main/SettingsManager")
	if sm != null and not sm.settings_changed.is_connected(_apply_graphics_settings):
		sm.settings_changed.connect(_apply_graphics_settings)

func _init_materials() -> void:
	bark_mat = StandardMaterial3D.new()
	bark_mat.albedo_texture = preload("res://assets/textures/bark.png")
	bark_mat.roughness = 0.88

	foliage_mat = StandardMaterial3D.new()
	foliage_mat.albedo_texture = preload("res://assets/textures/foliage.png")
	foliage_mat.roughness = 0.78

	grass_mat = StandardMaterial3D.new()
	grass_mat.albedo_texture = preload("res://assets/textures/grass.png")
	grass_mat.uv1_scale = Vector3(28, 28, 1)
	grass_mat.roughness = 0.90

	soil_mat = StandardMaterial3D.new()
	soil_mat.albedo_texture = preload("res://assets/textures/soil.png")
	soil_mat.uv1_scale = Vector3(14, 14, 1)
	soil_mat.roughness = 0.94

	rock_mat = StandardMaterial3D.new()
	rock_mat.albedo_texture = preload("res://assets/textures/rock.png")
	rock_mat.roughness = 0.82

	wood_mat = StandardMaterial3D.new()
	wood_mat.albedo_texture = preload("res://assets/textures/wood_planks.png")
	wood_mat.roughness = 0.78

	metal_mat = StandardMaterial3D.new()
	metal_mat.albedo_texture = preload("res://assets/textures/gun_metal.png")
	metal_mat.metallic = 0.65
	metal_mat.roughness = 0.35

	fur_mat = StandardMaterial3D.new()
	fur_mat.albedo_texture = preload("res://assets/textures/fur.png")
	fur_mat.roughness = 0.88

func _apply_graphics_settings() -> void:
	var sm := get_node_or_null("/root/Main/SettingsManager")
	if sm != null and sun_light != null:
		sun_light.shadow_enabled = bool(sm.shadows_enabled)

func _height_at(x: float, z: float) -> float:
	var dist_center: float = Vector2(x, z - 10.0).length()
	var flat_factor: float = clampf((dist_center - 10.0) / 28.0, 0.0, 1.0)
	var wave_h: float = sin(x * 0.065) * cos(z * 0.065) * 3.4 + sin((x + z) * 0.04) * 2.1
	return maxf(-0.2, wave_h * flat_factor)

func _build_rolling_island_terrain() -> void:
	# Smooth subdivided terrain mesh with natural undulations
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid: int = 44
	var step: float = island_size / float(grid)
	var half: float = island_size * 0.5

	for gz in range(grid):
		for gx in range(grid):
			var x0: float = -half + float(gx) * step
			var z0: float = -half + float(gz) * step
			var x1: float = x0 + step
			var z1: float = z0 + step

			var p00 := Vector3(x0, _height_at(x0, z0), z0)
			var p10 := Vector3(x1, _height_at(x1, z0), z0)
			var p01 := Vector3(x0, _height_at(x0, z1), z1)
			var p11 := Vector3(x1, _height_at(x1, z1), z1)

			var uv00 := Vector2(float(gx) / float(grid), float(gz) / float(grid))
			var uv10 := Vector2(float(gx + 1) / float(grid), float(gz) / float(grid))
			var uv01 := Vector2(float(gx) / float(grid), float(gz + 1) / float(grid))
			var uv11 := Vector2(float(gx + 1) / float(grid), float(gz + 1) / float(grid))

			st.set_uv(uv00); st.add_vertex(p00)
			st.set_uv(uv10); st.add_vertex(p10)
			st.set_uv(uv11); st.add_vertex(p11)

			st.set_uv(uv00); st.add_vertex(p00)
			st.set_uv(uv11); st.add_vertex(p11)
			st.set_uv(uv01); st.add_vertex(p01)

	st.generate_normals()
	var terrain_mesh: ArrayMesh = st.commit()

	var ground := StaticBody3D.new()
	ground.name = "IslandTerrain"
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.mesh = terrain_mesh
	mesh_inst.material_override = grass_mat

	var col := CollisionShape3D.new()
	col.shape = terrain_mesh.create_trimesh_shape()

	ground.add_child(mesh_inst)
	ground.add_child(col)
	env_container.add_child(ground)

func _build_smooth_hills_and_buildings() -> void:
	# Smoothly rounded hills & ridge domes around the island horizon (no sharp cones)
	for i in range(18):
		var ang: float = (float(i) / 18.0) * TAU
		var dist: float = 64.0 + float(i % 3) * 8.0
		var hill := MeshInstance3D.new()
		var sph := SphereMesh.new()
		var rad: float = 18.0 + float(i % 4) * 5.0
		var h: float = 12.0 + float(i % 5) * 4.0
		sph.radius = rad
		sph.height = h * 2.0
		sph.radial_segments = 16
		sph.rings = 8
		hill.mesh = sph
		hill.material_override = grass_mat if i % 2 == 0 else rock_mat
		hill.position = Vector3(cos(ang) * dist, -1.5, sin(ang) * dist)
		env_container.add_child(hill)

	# Small survival outpost cabin near spawn
	var cabin := StaticBody3D.new()
	var cx: float = 8.5
	var cz: float = 4.5
	var cy: float = _height_at(cx, cz)
	cabin.position = Vector3(cx, cy + 1.5, cz)
	var w_mesh := MeshInstance3D.new()
	var w_box := BoxMesh.new()
	w_box.size = Vector3(4.5, 3.0, 0.35)
	w_mesh.mesh = w_box
	w_mesh.material_override = wood_mat
	var w_col := CollisionShape3D.new()
	var w_shape := BoxShape3D.new()
	w_shape.size = w_box.size
	w_col.shape = w_shape
	cabin.add_child(w_mesh)
	cabin.add_child(w_col)
	env_container.add_child(cabin)

func _populate_large_trees() -> void:
	var dest_script := preload("res://scripts/destructible.gd")
	for i in range(tree_count):
		var ang: float = float(i) * 2.3999632
		var radius: float = 12.0 + sqrt(float(i) / float(tree_count)) * 44.0
		var tx: float = cos(ang) * radius
		var tz: float = sin(ang) * radius
		if absf(tx) < 4.0 and tz > 0.0 and tz < 18.0:
			tx += 9.0

		var ground_y: float = _height_at(tx, tz)
		var scale_f: float = 1.0 + float(i % 5) * 0.22
		var trunk_h: float = 6.8 * scale_f
		var trunk_r: float = 0.52 * scale_f

		var tree := StaticBody3D.new()
		tree.set_script(dest_script)
		tree.max_hp = 60.0 * scale_f
		tree.drop_item = "wood"
		tree.drop_amount = 4 + (i % 4)
		tree.is_rock = false
		tree.position = Vector3(tx, ground_y, tz)

		var trunk_mesh := MeshInstance3D.new()
		var trunk_cyl := CylinderMesh.new()
		trunk_cyl.top_radius = trunk_r * 0.72
		trunk_cyl.bottom_radius = trunk_r
		trunk_cyl.height = trunk_h
		trunk_cyl.radial_segments = 10
		trunk_mesh.mesh = trunk_cyl
		trunk_mesh.material_override = bark_mat
		trunk_mesh.position = Vector3(0.0, trunk_h * 0.5, 0.0)

		var trunk_col := CollisionShape3D.new()
		var trunk_shape := CylinderShape3D.new()
		trunk_shape.radius = trunk_r
		trunk_shape.height = trunk_h
		trunk_col.shape = trunk_shape
		trunk_col.position = Vector3(0.0, trunk_h * 0.5, 0.0)

		tree.add_child(trunk_mesh)
		tree.add_child(trunk_col)

		for tier in range(3):
			var crown_mesh := MeshInstance3D.new()
			var crown_cyl := CylinderMesh.new()
			var tier_scale: float = 1.0 - float(tier) * 0.24
			crown_cyl.top_radius = 0.16 * scale_f * tier_scale
			crown_cyl.bottom_radius = 2.8 * scale_f * tier_scale
			crown_cyl.height = 3.2 * scale_f * (1.0 - float(tier) * 0.12)
			crown_cyl.radial_segments = 10
			crown_mesh.mesh = crown_cyl
			crown_mesh.material_override = foliage_mat
			crown_mesh.position = Vector3(0.0, trunk_h * 0.72 + float(tier) * (1.85 * scale_f), 0.0)
			tree.add_child(crown_mesh)

		env_container.add_child(tree)

func _populate_rounded_boulders() -> void:
	# Smooth, rounded organic boulders instead of sharp boxes
	var dest_script := preload("res://scripts/destructible.gd")
	for i in range(rock_count):
		var ang: float = float(i) * 1.91 + 0.7
		var radius: float = 10.5 + sqrt(float(i) / float(rock_count)) * 42.0
		var rx: float = cos(ang) * radius
		var rz: float = sin(ang) * radius
		if absf(rx) < 4.0 and rz > 0.0 and rz < 18.0:
			rx -= 8.5

		var ground_y: float = _height_at(rx, rz)
		var r_size: float = 1.35 + float(i % 4) * 0.45

		var rock := StaticBody3D.new()
		rock.set_script(dest_script)
		rock.max_hp = 75.0
		rock.drop_item = "stone"
		rock.drop_amount = 3 + (i % 3)
		rock.is_rock = true
		rock.position = Vector3(rx, ground_y + r_size * 0.48, rz)
		rock.rotation = Vector3(float(i) * 0.25, float(i) * 0.85, float(i) * 0.18)
		rock.scale = Vector3(1.25, 0.82, 1.08)

		var r_mesh := MeshInstance3D.new()
		var r_sph := SphereMesh.new()
		r_sph.radius = r_size
		r_sph.height = r_size * 2.0
		r_sph.radial_segments = 14
		r_sph.rings = 8
		r_mesh.mesh = r_sph
		r_mesh.material_override = rock_mat

		var r_col := CollisionShape3D.new()
		var r_shape := SphereShape3D.new()
		r_shape.radius = r_size
		r_col.shape = r_shape

		rock.add_child(r_mesh)
		rock.add_child(r_col)
		env_container.add_child(rock)

func _populate_wildlife() -> void:
	var wild_script := preload("res://scripts/wildlife.gd")
	for i in range(animal_count):
		var ang: float = (float(i) / float(animal_count)) * TAU
		var dist: float = 18.0 + float(i % 3) * 11.0
		var ax: float = cos(ang) * dist
		var az: float = sin(ang) * dist
		var ay: float = _height_at(ax, az) + 1.0

		var animal := CharacterBody3D.new()
		animal.set_script(wild_script)
		animal.position = Vector3(ax, ay, az)

		var body_mesh := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.42
		cap.height = 1.45
		body_mesh.mesh = cap
		body_mesh.rotation_degrees = Vector3(90, 0, 0)
		body_mesh.material_override = fur_mat

		var head_mesh := MeshInstance3D.new()
		var h_sph := SphereMesh.new()
		h_sph.radius = 0.26
		h_sph.height = 0.52
		head_mesh.mesh = h_sph
		head_mesh.position = Vector3(0.0, 0.34, -0.78)
		head_mesh.material_override = fur_mat

		var col := CollisionShape3D.new()
		var c_shape := SphereShape3D.new()
		c_shape.radius = 0.55
		col.shape = c_shape

		animal.add_child(body_mesh)
		animal.add_child(head_mesh)
		animal.add_child(col)
		env_container.add_child(animal)

func spawn_impact(pos: Vector3) -> void:
	if effects_container == null:
		return
	var spark := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.09
	sph.height = 0.18
	spark.mesh = sph
	spark.material_override = metal_mat
	spark.position = pos
	effects_container.add_child(spark)
	var timer := get_tree().create_timer(0.18)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(spark):
			spark.queue_free()
	)
