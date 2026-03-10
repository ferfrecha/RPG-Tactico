class_name DiceRoller
extends Node

enum AdvantageType { NONE, ADVANTAGE, DISADVANTAGE }

# Implementación base de tiradas de d20 
func roll_d20(advantage: AdvantageType = AdvantageType.NONE) -> int:
	var roll1 = randi_range(1, 20)
	if advantage == AdvantageType.NONE:
		return roll1
		
	var roll2 = randi_range(1, 20)
	if advantage == AdvantageType.ADVANTAGE:
		return max(roll1, roll2)
	else:
		return min(roll1, roll2)

# Lógica estricta de To-Hit (Devolviendo el desglosado esperado por el HUD)
func roll_attack(modifiers: int, target_ac: int, advantage: AdvantageType = AdvantageType.NONE) -> Dictionary:
	var natural_roll = roll_d20(advantage)
	var total = natural_roll + modifiers
	var is_critical_hit = (natural_roll == 20)
	var is_critical_miss = (natural_roll == 1) # Auto Miss in 2024
	
	var outcome = "Miss"
	if is_critical_hit or (total >= target_ac and not is_critical_miss):
		outcome = "Hit"
		
	return {
		"natural_roll": natural_roll,
		"modifiers": modifiers,
		"total": total,
		"is_critical": is_critical_hit,
		"is_fumble": is_critical_miss,
		"outcome": outcome,
		"target_ac": target_ac
	}

# Lógica de cálculo de Daño
func roll_damage(dice_count: int, dice_sides: int, modifier: int, is_critical: bool) -> int:
	var total_dice = dice_count * 2 if is_critical else dice_count
	var total_damage = 0
	
	for i in range(total_dice):
		total_damage += randi_range(1, dice_sides)
		
	return total_damage + modifier

# Tirada de Iniciativa adaptada a SRD 2024 con Tie Braking values a futuro
func roll_initiative(dex_modifier: int, advantage: AdvantageType = AdvantageType.NONE) -> Dictionary:
	var natural_roll = roll_d20(advantage)
	return {
		"natural_roll": natural_roll,
		"dex_modifier": dex_modifier,
		"total": natural_roll + dex_modifier
	}
