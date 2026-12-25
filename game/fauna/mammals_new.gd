extends RefCounted
## Selection uses stable catalogue IDs, independent of the encounter tables.
const Sizes := preload("res://fauna/mammals_scale.gd")


static func create(id: String) -> Node3D:
	match id:
		"cephalophus_leucogaster":
			return preload("res://fauna/mammals_duiker.gd").new()
		"genetta_victoriae", "poiana_richardsonii":
			return preload("res://fauna/mammals_spotted.gd").new()
		"phataginus_tricuspis":
			return preload("res://fauna/mammals_scales.gd").new()
		"colobus_guereza", "colobus_angolensis", "cercopithecus_ascanius", "cercopithecus_mitis", "cercopithecus_neglectus", "cercopithecus_hamlyni", "papio_anubis", "lophocebus_albigena", "perodicticus_edwardsi":
			return preload("res://fauna/mammals_primates.gd").new()
		"hypsignathus_monstrosus", "eidolon_helvum", "rousettus_aegyptiacus", "epomops_franqueti":
			return preload("res://fauna/mammals_roost.gd").new()
		_:
			assert(Sizes.DIM.has(id))
			return preload("res://fauna/mammals_litter.gd").new()
