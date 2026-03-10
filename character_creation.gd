extends Node

var available_points := 27 

var hero_data = {
	"name": "Tav",
	"race": "Human", 
	"class": "Fighter",
	"background": "Farmer", 
	"stats": {"STR": 15, "DEX": 14, "CON": 13, "INT": 12, "WIS": 10, "CHA": 8},
	"level": 1,
	"hp": 25,
	"spell_slots": {1: 0} 
}

func _ready():
	print("Character creation loaded, stats: ", hero_data.stats)
