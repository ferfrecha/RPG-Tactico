class_name CharacterData
extends Resource

@export var character_name: String = "Hero"
@export var level: int = 1

@export_group("Background Options")
@export var background: BackgroundData

@export_group("Base Attributes (Point Buy / Standard)")
@export_range(8, 20) var strength: int = 8
@export_range(8, 20) var dexterity: int = 8
@export_range(8, 20) var constitution: int = 8
@export_range(8, 20) var intelligence: int = 8
@export_range(8, 20) var wisdom: int = 8
@export_range(8, 20) var charisma: int = 8

@export_group("Combat Stats")
@export var hit_points_max: int = 10
@export var hit_points_current: int = 10
@export var hit_dice_type: int = 10 # 1d10 e.g Fighter

@export_group("Equipment")
@export var equipped_weapon: WeaponData

# Helper functions to respect SRD Rules

# El Proficiency Bonus en D&D 5E es universal y sube cada 4 niveles.
func get_proficiency_bonus() -> int:
	return ceili(level / 4.0) + 1

# Calcula un atributo sumando los bonos del Background (SRD 2024 rule)
func get_total_ability_score(ability_name: String) -> int:
	var total = get(ability_name.to_lower())
	if background:
		if background.primary_ability_boost == ability_name:
			total += background.primary_boost_value
		elif background.secondary_ability_boost == ability_name:
			total += background.secondary_boost_value
	return clampi(total, 1, 20)

func get_ability_modifier(ability_name: String) -> int:
	var score = get_total_ability_score(ability_name)
	return floor((score - 10) / 2.0)
