extends RefCounted
## Model registry uses permanent catalogue IDs. The caller assigns individual
## traits and age before preparing a new rig.
const BIRDS := preload("res://fauna/river_new_birds.gd")
const SNAKES := preload("res://fauna/river_new_serpents.gd")
const CRAWLERS := preload("res://fauna/river_new_crawlers.gd")
const FROGS := preload("res://fauna/river_new_frogs.gd")
const FISH := preload("res://fauna/river_new_fish.gd")
const RIGS := [BIRDS, SNAKES, CRAWLERS, FROGS, FISH]


static func create(id: String) -> Node3D:
	for rig in RIGS:
		if rig.SPEC.has(id):
			return rig.new()
	push_error("Unknown river species " + id)
	return null
