extends Node

func _ready():
	# For simplicity, we create the main pieces dynamically mapped directly to nodes.
	var map_gen_script = load("res://map_generator.gd").new()
	map_gen_script.name = "MapGeneratorScript"
	$MapGenerator.add_child(map_gen_script)
	
	var combat_sys_script = load("res://combat_system.gd").new()
	combat_sys_script.name = "CombatSystemScript"
	$CombatSystem.add_child(combat_sys_script)

	var char_creation = load("res://character_creation.gd").new()
	char_creation.name = "CharacterCreationScript"
	$GameUI.add_child(char_creation)
	
	# Connect UI Signals
	var action_bar = $GameUI/CombatHUD/ActionBar/HBoxActions
	
	# Create Undo Button dynamically between Move and Dash
	var btn_undo = Button.new()
	btn_undo.name = "BtnUndo"
	btn_undo.text = "Undo Move"
	action_bar.add_child(btn_undo)
	action_bar.move_child(btn_undo, 2) # Place it after Move
	
	action_bar.get_node("BtnAttack").pressed.connect(combat_sys_script.cmd_action.bind("Attack"))
	action_bar.get_node("BtnMove").pressed.connect(combat_sys_script.cmd_action.bind("Move"))
	btn_undo.pressed.connect(combat_sys_script.cmd_undo_move)
	action_bar.get_node("BtnDash").pressed.connect(combat_sys_script.cmd_action.bind("Dash"))
	action_bar.get_node("BtnEndTurn").pressed.connect(combat_sys_script.cmd_end_turn)
	
	# Create Cursor visual
	var cursor_mesh = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(1.1, 1.1, 1.1)
	cursor_mesh.mesh = box
	var cursor_mat = StandardMaterial3D.new()
	cursor_mat.albedo_color = Color(1.0, 1.0, 0.0, 0.3)
	cursor_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cursor_mesh.set_surface_override_material(0, cursor_mat)
	add_child(cursor_mesh)
	cursor_mesh.name = "Cursor"
	
	# Wait one frame for everything to settle, then start encounter
	call_deferred("start_game", map_gen_script, char_creation)

func start_game(map_gen, char_creation):
	# Using default character directly for jump-start
	map_gen.generate_encounter(char_creation.hero_data)

func _unhandled_input(event):
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		var camera = $CameraRig/IsometricCamera
		var mouse_pos = get_viewport().get_mouse_position()
		
		# Proyectar rayo
		var from = camera.project_ray_origin(mouse_pos)
		var dir = camera.project_ray_normal(mouse_pos)
		var to = from + dir * 1000.0
		
		var space_state = camera.get_world_3d().direct_space_state
		
		# 1. First priority: Check Entities (Layer 2)
		var query_entities = PhysicsRayQueryParameters3D.create(from, to)
		query_entities.collision_mask = 2 # Only see entities
		var result_entities = space_state.intersect_ray(query_entities)
		
		# 2. Second priority: Check Ground (Layer 1)
		var query_ground = PhysicsRayQueryParameters3D.create(from, to)
		query_ground.collision_mask = 1 # Only see ground
		var result_ground = space_state.intersect_ray(query_ground)
		
		if result_entities:
			var collider = result_entities.collider
			if collider.has_meta("entity_id") and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				var combat_sys = $CombatSystem/CombatSystemScript
				if combat_sys and combat_sys.is_combat_active:
					combat_sys.select_entity(collider.get_meta("entity_id"))
					
		elif result_ground:
			var hit_pos = result_ground.position
			var collider = result_ground.collider
			
			var grid_x = round(hit_pos.x)
			var grid_z = round(hit_pos.z)
			var grid_pos = Vector3i(grid_x, 0, grid_z)
			
			if collider.has_meta("is_ground"):
				var cursor = get_node_or_null("Cursor")
				if cursor:
					cursor.position = Vector3(grid_x, 0.5, grid_z)
					
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					var combat_sys = $CombatSystem/CombatSystemScript
					if combat_sys and combat_sys.is_combat_active:
						combat_sys.process_grid_click(grid_pos)
