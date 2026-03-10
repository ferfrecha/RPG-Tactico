class_name WeaponData
extends Resource

@export var weapon_name: String = "Longsword"
@export var damage_dice: int = 8 # (1d8)
@export var damage_dice_count: int = 1 # e.g. 2d6 for Greatsword
@export_enum("Slashing", "Piercing", "Bludgeoning") var damage_type: String = "Slashing"

@export_group("Properties (Basic)")
@export var is_finesse: bool = false
@export var is_heavy: bool = false
@export var is_light: bool = false
@export var is_reach: bool = false # Alcance 10ft en D&D
@export var is_two_handed: bool = false
@export var is_ranged: bool = false
@export var range_normal: int = 5 # ft
@export var range_long: int = 5 # ft

@export_group("Properties (SRD 2024 Weapon Mastery)")
# En D&D 2024 las armas ganan propiedades de maestría que se activan si tu clase permite el 'Weapon Mastery' de esa arma en particular
@export_enum("None", "Cleave", "Graze", "Nick", "Push", "Sap", "Slow", "Topple", "Vex") var weapon_mastery: String = "None"
