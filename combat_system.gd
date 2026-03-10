extends Node

var combatants = [] 
var current_turn_index := 0
var is_combat_active := false

var turn_movement_left := 0.0 
var has_action := true
var has_bonus_action := true
var has_reaction := true

func _ready():
	print("Combat System initialized")

func register_combatant(id: String, pos: Vector3i, is_player: bool, stats_data: Dictionary, mesh_instance: Node3D):
	var dex_mod = floor((stats_data.stats.DEX - 10) / 2.0)
	
	# Usando el Autoload o instanciando el DiceRoller internamente para Fase 2
	var dice_roller = load("res://rules/dice_roller.gd").new()
	var init_dict = dice_roller.roll_initiative(dex_mod)
	var initiative = init_dict.total
	
	combatants.append({
		"id": id,
		"pos": pos,
		"is_player": is_player,
		"initiative": initiative,
		"dex_mod": dex_mod, # SRD 5E Tie-Breaker
		"is_npc": not is_player, # SRD 5E 2024 Tie-Breaker
		"hp": stats_data.hp if stats_data.has("hp") else 20,
		"speed": 30.0,
		"mesh": mesh_instance
	})

func _sort_initiative(a, b):
	if a.initiative != b.initiative:
		return a.initiative > b.initiative
		
	# SRD 2024 Tie-Breaker Rules
	# 1. Player goes before NPC
	if a.is_player and not b.is_player: return true
	if b.is_player and not a.is_player: return false
	
	# 2. Both are Player or Both are NPC -> Higher DEX goes first
	if a.dex_mod != b.dex_mod:
		return a.dex_mod > b.dex_mod
		
	# 3. Pure random toss if perfectly mirrored
	return randf() > 0.5

var turn_indicator: MeshInstance3D

func start_combat():
	combatants.sort_custom(_sort_initiative)
	is_combat_active = true
	current_turn_index = 0
	
	if not turn_indicator:
		turn_indicator = MeshInstance3D.new()
		var ring = TorusMesh.new()
		ring.inner_radius = 0.5
		ring.outer_radius = 0.6
		turn_indicator.mesh = ring
		var ring_mat = StandardMaterial3D.new()
		ring_mat.albedo_color = Color(1.0, 1.0, 0.0) # Yellow
		ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		turn_indicator.set_surface_override_material(0, ring_mat)
		add_child(turn_indicator)
	
	# Draw Initialization top bar
	_refresh_initiative_tracker()
	_begin_turn()

func _refresh_initiative_tracker():
	var tracker = get_node_or_null("/root/Main/GameUI/CombatHUD/InitiativeTracker/HBoxOrder")
	if not tracker: return
	
	# Clear previous
	for child in tracker.get_children():
		child.queue_free()
		
	# Add portraits/labels
	for i in range(combatants.size()):
		var c = combatants[i]
		if c.hp <= 0: continue
		
		var lbl = Label.new()
		lbl.text = "[ " + c.id + " ]"
		if i == current_turn_index:
			lbl.text = ">> " + lbl.text + " <<"
			lbl.modulate = Color(1, 1, 0) # Highlight yellow
		tracker.add_child(lbl)

func _update_status_bar():
	var lbl = get_node_or_null("/root/Main/GameUI/CombatHUD/ActionBar/StatusInfo")
	if not lbl: return
	var active = combatants[current_turn_index]
	lbl.text = "HP: %d | Mov: %d ft" % [active.hp, turn_movement_left]
	_update_action_bar_ui() # Sincronizar UI buttons

func _update_action_bar_ui():
	var active = combatants[current_turn_index]
	if not active.is_player: return
	
	var action_bar = get_node_or_null("/root/Main/GameUI/CombatHUD/ActionBar/HBoxActions")
	if not action_bar: return
	
	action_bar.get_node("BtnAttack").disabled = not has_action
	action_bar.get_node("BtnDash").disabled = not has_action
	
	# Si no ha gastado acciones, ni reacciones, y su pos actual es distinta a la del inicio de turno
	var btn_undo = action_bar.get_node_or_null("BtnUndo")
	if btn_undo:
		btn_undo.disabled = has_acted_this_turn or active.pos == turn_start_pos
		
	# Move is logically always available if you have movement, but keeping it visible is fine
	action_bar.get_node("BtnMove").disabled = turn_movement_left <= 0

var turn_start_pos: Vector3i
var has_acted_this_turn: bool = false
var current_state = "IDLE" # IDLE, SELECTING_MOVE, SELECTING_ATTACK
var hovered_grid_pos = Vector3i()
var selected_combatant_id = ""

func _begin_turn():
	if combatants.size() == 0: return
	var active = combatants[current_turn_index]
	
	turn_movement_left = active.speed
	has_action = true
	has_bonus_action = true
	has_reaction = true 
	
	turn_start_pos = active.pos
	has_acted_this_turn = false
	
	current_state = "IDLE"
	_highlight_grid("None")
	
	print("--- Turno de: ", active.id, " ---")
	
	if turn_indicator:
		turn_indicator.visible = true
		turn_indicator.position = Vector3(active.pos.x, active.pos.y + 0.1, active.pos.z)
		
	_refresh_initiative_tracker()
	_update_status_bar()
	
	if active.is_player:
		get_node("/root/Main/GameUI/CombatHUD").show()
		# Auto-Select para que la Action Bar no nazca deshabilitada
		select_entity(active.id)
	else:
		get_node("/root/Main/GameUI/CombatHUD").hide()
		call_deferred("_execute_ai_turn", active)

func cmd_action(action_type: String):
	if not has_action and action_type in ["Attack", "Dash"]: 
		print(">> Historial: Ya usaste tu Acción principal.")
		return
		
	var active = combatants[current_turn_index]
		
	match action_type:
		"Attack":
			print(">> Selecciona un objetivo para Atacar...")
			current_state = "SELECTING_ATTACK"
			_highlight_grid("Attack")
		"Dash":
			print(">> Historial: Usas Acción de Carrera (Dash).")
			turn_movement_left += active.speed
			has_action = false
			has_acted_this_turn = true # Dash es una Acción, bloquea el Undo
			_update_status_bar()
			current_state = "IDLE"
			_highlight_grid("None")
		"Move":
			if turn_movement_left > 0:
				print(">> Historial: Modo Caminar activo...")
				current_state = "SELECTING_MOVE"
				_highlight_grid("Move")
			else:
				print(">> Historial: Te quedaste sin movimiento.")

func cmd_undo_move():
	var active = combatants[current_turn_index]
	if not active.is_player or has_acted_this_turn:
		print(">> Historial: No puedes deshacer el movimiento ya que ejecutaste una Acción.")
		return
		
	if active.pos != turn_start_pos:
		print(">> Historial: Movimiento Deshecho.")
		active.pos = turn_start_pos
		active.mesh.position = Vector3(active.pos.x, active.pos.y + 0.5, active.pos.z)
		turn_movement_left = active.speed
		current_state = "IDLE"
		_highlight_grid("None")
		_update_status_bar()

func select_entity(id: String):
	if combatants[current_turn_index].id == id and combatants[current_turn_index].is_player:
		selected_combatant_id = id
		print("Entidad seleccionada: ", id)
		
		# Visual feedback (Outline shader or scale for prototype)
		for c in combatants:
			if c.id == id:
				c.mesh.scale = Vector3(1.2, 1.2, 1.2)
			else:
				c.mesh.scale = Vector3(1, 1, 1) # Reset others
	elif current_state == "SELECTING_ATTACK":
		# Also handle attack if we clicked an entity directly while in attack mode
		var target = null
		for c in combatants:
			if c.id == id: target = c
		if target: _execute_attack(combatants[current_turn_index], target)

func process_grid_click(grid_pos: Vector3i):
	var active = combatants[current_turn_index]
	if not active.is_player: return
	
	# Implicitly enter move state if we have our player selected and click ground
	if current_state == "IDLE" and selected_combatant_id == active.id and turn_movement_left > 0:
		current_state = "SELECTING_MOVE"
	
	if current_state == "SELECTING_MOVE":
		# Chebyshev distance (5 ft per square)
		var dx = abs(grid_pos.x - active.pos.x)
		var dz = abs(grid_pos.z - active.pos.z)
		var dist_squares = max(dx, dz)
		var cost_feet = dist_squares * 5.0
		
		# Check if occupied
		var occupied = false
		for c in combatants:
			if c.hp > 0 and c.pos.x == grid_pos.x and c.pos.z == grid_pos.z:
				occupied = true
				break
				
		if not occupied and cost_feet <= turn_movement_left:
			# Valid move - implement simple tween or direct jump
			turn_movement_left -= cost_feet
			active.pos = grid_pos
			# Animate (For prototype we jump)
			active.mesh.position = Vector3(grid_pos.x, grid_pos.y + 0.5, grid_pos.z)
			print("Movido a ", grid_pos, " - Movimiento restante: ", turn_movement_left)
			current_state = "IDLE"
			_update_status_bar()
			_highlight_grid("None")
		else:
			print("Movimiento inválido: Muy lejos o casilla ocupada.")
			
	elif current_state == "SELECTING_ATTACK":
		var target = null
		for c in combatants:
			if c.hp > 0 and c.pos.x == grid_pos.x and c.pos.z == grid_pos.z:
				target = c
				break
		if target: _execute_attack(active, target)

func _execute_attack(active, target):
	if target.is_player != active.is_player:
		# SRD 5E To-Hit Calculation
		var str_mod = floor((15 - 10) / 2.0) if active.is_player else 1 # Stub defaults
		var prof_bonus = 2 # At level 1
		
		var dice_roller = load("res://rules/dice_roller.gd").new()
		var attack_result = dice_roller.roll_attack(str_mod + prof_bonus, 15) # target_ac stubbed to 15
		
		print("--- ATAQUE A ", target.id, " ---")
		print(">> Historial: Dado ", attack_result.natural_roll, " | Mods: +", attack_result.modifiers)
		print(">> Historial: Total ", attack_result.total, " vs AC ", attack_result.target_ac)
		
		if attack_result.outcome == "Hit":
			var dmg = dice_roller.roll_damage(1, 8, str_mod, attack_result.is_critical)
			target.hp -= dmg
			var crit_str = "¡Crítico! " if attack_result.is_critical else ""
			print(">> Historial: ", crit_str, "¡Impacto! Daño infligido: ", dmg)
		else:
			var miss_str = "¡Pifia! " if attack_result.is_fumble else ""
			print(">> Historial: ", miss_str, "Fallo.")
			
		print("-------------------------")
			
		has_action = false
		has_acted_this_turn = true # Bloquea el Undo
		_update_status_bar()
		
		current_state = "IDLE"
		_highlight_grid("None")
		_refresh_initiative_tracker() # To show potential death or changes
		
		if target.hp <= 0:
			print(">> Historial: ", target.id, " ha sido derrotado.")
			target.mesh.hide()
			if _check_victory_condition():
				_handle_victory()
	else:
		print("Obetivo inválido.")

func cmd_end_turn():
	print("Termina el turno.")
	current_state = "IDLE"
	_highlight_grid("None")
	
	if _check_victory_condition():
		_handle_victory()
		return
		
	current_turn_index = (current_turn_index + 1) % combatants.size()
	
	while combatants[current_turn_index].hp <= 0:
		combatants[current_turn_index].mesh.hide() 
		current_turn_index = (current_turn_index + 1) % combatants.size()
		if _check_victory_condition():
			_handle_victory()
			return
		
	_begin_turn()

func _execute_ai_turn(active):
	print("AI is thinking...")
	
	# Find closest player
	var target = null
	var min_dist = 9999
	for c in combatants:
		if c.is_player and c.hp > 0:
			var d = max(abs(c.pos.x - active.pos.x), abs(c.pos.z - active.pos.z))
			if d < min_dist:
				min_dist = d
				target = c
				
	if target:
		var dist_feet = min_dist * 5.0
		
		# Solasta-Style distance logic
		if dist_feet <= 5.0:
			# Ya está cuerpo a cuerpo
			_perform_ai_attack(active, target)
		elif dist_feet <= turn_movement_left + 5.0:
			# Puede llegar moviéndose y luego atacar
			turn_movement_left -= (dist_feet - 5.0)
			_move_ai_adjacent_to(active, target)
			_perform_ai_attack(active, target)
		else:
			# Está muy lejos. Hacer Dash (doble movimiento) para acercarse lo máximo posible
			print(active.id, " usa DASH para correr hacia ", target.id)
			turn_movement_left += active.speed
			has_action = false
			_move_ai_towards(active, target, turn_movement_left)
			
	if _check_victory_condition():
		_handle_victory()
		return
		
	# Pequeña pausa simulada antes de terminar turno para dar feedback visual (opcional en prototipo pero bueno)
	await get_tree().create_timer(1.0).timeout
	cmd_end_turn()

func _move_ai_adjacent_to(active, target):
	# Simplificado: se teleporta adyacente para el prototipo en X o Z
	var dx = sign(active.pos.x - target.pos.x) # Posición deseada
	active.pos = Vector3i(target.pos.x + dx, active.pos.y, target.pos.z)
	active.mesh.position = Vector3(active.pos.x, active.pos.y + 0.5, active.pos.z)
	print(active.id, " avanza cuerpo a cuerpo.")

func _move_ai_towards(active, target, max_feet):
	var squares = int(max_feet / 5.0)
	var dx = sign(target.pos.x - active.pos.x) * min(squares, abs(target.pos.x - active.pos.x))
	var dz = sign(target.pos.z - active.pos.z) * min(squares, abs(target.pos.z - active.pos.z))
	active.pos = Vector3i(active.pos.x + dx, active.pos.y, active.pos.z + dz)
	active.mesh.position = Vector3(active.pos.x, active.pos.y + 0.5, active.pos.z)

func _perform_ai_attack(active, target):
	print("--- ATAQUE ENEMIGO A ", target.id, " ---")
	
	var dice_roller = load("res://rules/dice_roller.gd").new()
	var attack_result = dice_roller.roll_attack(3, 15) # Goblin +3 vs Tav AC 15 
	
	print("Dado: ", attack_result.natural_roll, " | Mods: +", attack_result.modifiers)
	print("Total: ", attack_result.total, " vs AC ", attack_result.target_ac)
	
	if attack_result.outcome == "Hit":
		var dmg = dice_roller.roll_damage(1, 6, 1, attack_result.is_critical) # 1d6 + 1 (Shortbow/Scimitar base)
		target.hp -= dmg
		var crit_str = "¡Crítico! " if attack_result.is_critical else ""
		print("Resultado: ", crit_str, "¡Goblin acierta! Daño: ", dmg, " | Tav HP: ", target.hp)
	else:
		print("Resultado: Goblin falla el ataque.")
		
	print("---------------------------------")

func _check_victory_condition() -> bool:
	var enemies_alive = 0
	var players_alive = 0
	for c in combatants:
		if not c.is_player and c.hp > 0: enemies_alive += 1
		if c.is_player and c.hp > 0: players_alive += 1
	return enemies_alive == 0 or players_alive == 0

func _handle_victory():
	print("Guerra terminada!")
	is_combat_active = false
	for c in combatants:
		if c.mesh:
			c.mesh.queue_free()
	combatants.clear()
	
	var map_gen = get_node_or_null("/root/Main/MapGenerator/MapGeneratorScript")
	if map_gen:
		map_gen.call_deferred("generate_encounter", {"name": "Tav", "level": 2})

func _highlight_grid(type: String):
	var map_gen = get_node_or_null("/root/Main/MapGenerator/MapGeneratorScript")
	if not map_gen: return
	
	if type == "None" or combatants.size() == 0:
		map_gen.draw_highlights(Vector3i(), 0, "None")
		return
		
	var active = combatants[current_turn_index]
	var range_ft = turn_movement_left if type == "Move" else 5.0
	map_gen.draw_highlights(active.pos, range_ft, type) 
