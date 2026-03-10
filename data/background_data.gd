class_name BackgroundData
extends Resource

@export var background_name: String = "Commoner"
@export_multiline var description: String = ""

# Las reglas D&D 2024 indican que Backgrounds proveen los Atributos iniciales: +2 / +1 o +1 / +1 / +1
@export_enum("Strength", "Dexterity", "Constitution", "Intelligence", "Wisdom", "Charisma") var primary_ability_boost: String = "Strength"
@export var primary_boost_value: int = 2

@export_enum("Strength", "Dexterity", "Constitution", "Intelligence", "Wisdom", "Charisma") var secondary_ability_boost: String = "Constitution"
@export var secondary_boost_value: int = 1

# Base para "Origin Feats" de D&D 5E 2024 (Tough, Magic Initiate, etc.)
@export var origin_feat: String = ""

# Proficiencies entregadas por el trasfondo (Habilidades, Herramientas)
@export var skill_proficiencies: Array[String] = []
