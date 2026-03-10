extends Node

var combat_system

var map_size := Vector2i(8, 8)
var max_elevation := 2 

var floor_meshes = []

func _ready():
	# Allow access to combat system
	call_deferred("get_combat_sys")

func get_combat_sys():
	combat_system = get_node("/root/Main/CombatSystem/CombatSystemScript")

func generate_encounter(player_data: Dictionary):
	if not combat_system:
		combat_system = get_node("/root/Main/CombatSystem/CombatSystemScript")
		
	# Clear old floor
	for m in floor_meshes:
		if is_instance_valid(m):
			m.queue_free()
	floor_meshes.clear()
	
	# Materials
	var grass_mat = StandardMaterial3D.new()
	grass_mat.albedo_color = Color(0.2, 0.8, 0.2)
	var rock_mat = StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.5, 0.5, 0.5)

	# 1. Procedural generation of Terrain
	for x in range(map_size.x):
		for z in range(map_size.y):
			# Base floor
			spawn_cube(Vector3(x, 0, z), grass_mat)
			
			if randf() > 0.8:
				var h = randi() % max_elevation + 1
				for y in range(1, h + 1):
					spawn_cube(Vector3(x, y, z), grass_mat)
			elif randf() > 0.9:
				var current_h = get_terrain_height(x, z)
				spawn_cube(Vector3(x, current_h + 1, z), rock_mat)
	
	# 2. Player setup
	var hero_pos = Vector3i(2, get_terrain_height(2, 2) + 1, 2)
	spawn_entity(player_data.name, hero_pos, true, player_data)
	
	# 3. Enemy setup
	var enemy_count = clampi(player_data.level, 1, 4)
	for i in range(enemy_count):
		var rx = randi_range(map_size.x / 2, map_size.x - 1)
		var rz = randi_range(0, map_size.y - 1)
		var h = get_terrain_height(rx, rz) + 1
		
		var monster_data = {
			"name": "Goblin %d" % (i+1),
			"stats": {"STR": 8, "DEX": 14, "CON": 10},
			"hp": 7, "movement_speed": 30, "ac": 15
		}
		spawn_entity(monster_data.name, Vector3i(rx, h, rz), false, monster_data)
	
	combat_system.start_combat()

func get_terrain_height(x: int, z: int) -> int:
	# Simplified height mapping. True grid tracking implies a 3D array or dict.
	# For simplicity in this demo, everything is somewhat flat when querying from here
	# but visual blocks overlap. We return 0 or 1 for base entity height
	return 0

func spawn_cube(pos: Vector3, mat: StandardMaterial3D):
	var mesh_inst = MeshInstance3D.new()
	var box = BoxMesh.new()
	mesh_inst.mesh = box
	mesh_inst.set_surface_override_material(0, mat)
	mesh_inst.position = pos
	
	# Add physics
	var body = StaticBody3D.new()
	var shape = CollisionShape3D.new()
	var shape_box = BoxShape3D.new()
	shape_box.size = Vector3(1, 1, 1)
	shape.shape = shape_box
	body.add_child(shape)
	body.collision_layer = 1 # Layer 1: Ground
	body.collision_mask = 1
	mesh_inst.add_child(body)
	body.set_meta("is_ground", true)
	
	add_child(mesh_inst)
	floor_meshes.append(mesh_inst)

func spawn_entity(id: String, grid_pos: Vector3i, is_player: bool, stats: Dictionary):
	var mesh_inst = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	var mat = StandardMaterial3D.new()
	if is_player:
		mat.albedo_color = Color(0.2, 0.4, 1.0) # Blue for player
	else:
		mat.albedo_color = Color(1.0, 0.2, 0.2) # Red for enemies
		
	mesh_inst.mesh = sphere
	mesh_inst.set_surface_override_material(0, mat)
	# Center horizontally, place on top of ground vertically. Godot centers are 0.5 offset vertically 
	mesh_inst.position = Vector3(grid_pos.x, grid_pos.y + 0.5, grid_pos.z)
	
	# Add physics for clicking
	var body = StaticBody3D.new()
	body.input_ray_pickable = true
	body.collision_layer = 2 # Layer 2: Entities
	body.collision_mask = 2
	var shape = CollisionShape3D.new()
	var shape_sphere = SphereShape3D.new()
	shape_sphere.radius = 0.7 # Ligeramente más grande para facilitar el clic
	shape.shape = shape_sphere
	body.add_child(shape)
	mesh_inst.add_child(body)
	body.set_meta("entity_id", id)
	
	add_child(mesh_inst)
	
	combat_system.register_combatant(id, grid_pos, is_player, stats, mesh_inst)

var highlight_meshes = []

func draw_highlights(origin_pos: Vector3i, range_feet: float, type: String):
	# Clear old
	for m in highlight_meshes:
		if is_instance_valid(m):
			m.queue_free()
	highlight_meshes.clear()
	
	if type == "None": return
	
	var squares = int(range_feet / 5.0)
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	
	if type == "Move":
		mat.albedo_color = Color(0.2, 0.5, 1.0, 0.4) # Transparent blue
	elif type == "Attack":
		mat.albedo_color = Color(1.0, 0.2, 0.2, 0.4) # Transparent red
		
	var quad = QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	quad.orientation = PlaneMesh.FACE_Y
	
	for x in range(origin_pos.x - squares, origin_pos.x + squares + 1):
		for z in range(origin_pos.z - squares, origin_pos.z + squares + 1):
			if x >= 0 and x < map_size.x and z >= 0 and z < map_size.y:
				# Plot highlight
				var mi = MeshInstance3D.new()
				mi.mesh = quad
				mi.set_surface_override_material(0, mat)
				# Draw sligtly above ground
				mi.position = Vector3(x, get_terrain_height(x, z) + 0.51, z)
				add_child(mi)
				highlight_meshes.append(mi)
