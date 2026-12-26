extends SceneTree
## Pure profile coverage, separate from the population and saved family tests.
const Breeding := preload("res://fauna/breeding.gd")
const H := Breeding.H
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _initialize() -> void:
	var eggs := 0
	var seasons := [0, 0, 0]
	var kinds := {}
	check(H.IDS.size() == 123 and Breeding.Life.DAYS.size() == H.IDS.size(), "Full roster")
	for i in H.IDS.size():
		var p := Breeding.profile(i)
		var id: String = H.IDS[i]
		if p.is_empty():
			check(false, id + " missing breeding profile")
			continue
		check(p.gestation is float and p.gestation > 0. and is_finite(p.gestation), id + " birth or hatch delay")
		check(p.rest is float and p.rest > 0. and is_finite(p.rest), id + " minimum rest")
		check(p.chance is float and p.chance > 0. and p.chance < 1., id + " chance")
		check(p.min_young is int and p.max_young is int and p.min_young >= 1
			and p.max_young <= 3 and p.min_young <= p.max_young, id + " recruits")
		check(p.season is int and p.season in [0, 1, 2], id + " seasonal bias")
		seasons[p.season] += 1
		var expected: bool = i in H.BIRDS or i in H.FISH or i in H.FROGS or (
			i in H.REPTILES and i not in [H.VIPER, H.SKINK])
		check(p.eggs is bool and p.eggs == expected, id + " birth mode")
		if p.eggs:
			eggs += 1
		kinds[str(p)] = true
		check(p == Breeding.profile(i), id + " stable profile")
		p.rest = -1.
		check(Breeding.profile(i).rest > 0., id + " independent result")
	check(eggs == 48 and 0 not in seasons and kinds.size() >= 40, "Profile diversity")
	var mouse := Breeding.profile(H.MOUSE)
	for slow in [H.ELEPHANT, H.CHIMP, H.GORILLA]:
		var p := Breeding.profile(slow)
		check(p.max_young == 1 and p.chance < mouse.chance and p.gestation > mouse.gestation
			and p.rest > mouse.rest, "Slow recruitment for " + H.IDS[slow])
	check(Breeding.profile(H.OKAPI).gestation > Breeding.profile(H.BONGO).gestation, "Okapi gestation")
	check(Breeding.profile(H.HOG).max_young > Breeding.profile(H.BONGO).max_young, "Piglets and calves")
	check(Breeding.profile(H.CROWNED).max_young < Breeding.profile(H.PLUMED).max_young, "Chick numbers")
	if not failures:
		print("PASS ", H.IDS.size(), " breeding profiles, ", kinds.size(), " combinations, ",
			eggs, " egg layers, year-round/wet/dry counts ", seasons)
	quit(1 if failures else 0)
