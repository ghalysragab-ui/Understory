extends RefCounted
## Millimetres, shoulder (bat hanging extent), half width and head to rump.
## Source types and provisional measurements are in docs/mammals-new.md.
const DIM := {
	"cephalophus_leucogaster": Vector3(492, 135, 939),
	"genetta_victoriae": Vector3(224, 86, 571),
	"poiana_richardsonii": Vector3(139, 53, 379),
	"phataginus_tricuspis": Vector3(157, 72, 365),
	"colobus_guereza": Vector3(429, 103, 625),
	"colobus_angolensis": Vector3(386, 93, 565),
	"cercopithecus_ascanius": Vector3(296, 71, 445),
	"cercopithecus_mitis": Vector3(380, 90, 575),
	"cercopithecus_neglectus": Vector3(349, 82, 510),
	"cercopithecus_hamlyni": Vector3(366, 86, 545),
	"papio_anubis": Vector3(559, 130, 735),
	"lophocebus_albigena": Vector3(355, 87, 522),
	"perodicticus_edwardsi": Vector3(186, 64, 314),
	"hypsignathus_monstrosus": Vector3(226, 44, 226),
	"eidolon_helvum": Vector3(183, 39, 183),
	"rousettus_aegyptiacus": Vector3(167, 33, 167),
	"epomops_franqueti": Vector3(135, 28, 135),
	"protoxerus_stangeri": Vector3(126, 46, 291),
	"heliosciurus_rufobrachium": Vector3(102, 37, 237),
	"anomalurus_derbianus": Vector3(127, 62, 357),
	"crocidura_congobelgica": Vector3(32, 14, 91),
	"crocidura_denti": Vector3(26, 11, 74),
	"crocidura_hildegardeae": Vector3(28, 12, 78),
	"crocidura_latona": Vector3(24, 10, 67),
	"scutisorex_somereni": Vector3(51, 25, 134),
	"dendromus_mystacalis": Vector3(26, 10, 66),
	"deomys_ferrugineus": Vector3(54, 20, 136),
	"funisciurus_anerythrus": Vector3(79, 29, 184),
	"grammomys_kuru": Vector3(45, 18, 114),
	"graphiurus_lorraineus": Vector3(34, 15, 86),
	"hylomyscus_aeta": Vector3(37, 15, 93),
	"hylomyscus_parvus": Vector3(30, 11, 75),
	"hylomyscus_stella": Vector3(33, 13, 84),
	"lophuromys_dudui": Vector3(45, 20, 116),
	"lophuromys_luteogaster": Vector3(42, 18, 108),
	"malacomys_longipes": Vector3(67, 26, 163),
	"mus_minutoides": Vector3(22, 9, 56),
	"oenomys_hypoxanthus": Vector3(56, 23, 141),
	"praomys_misonnei": Vector3(43, 17, 109),
	"praomys_verschureni": Vector3(44, 17, 111),
	"rattus_rattus": Vector3(81, 33, 202),
	"stochomys_longicaudatus": Vector3(58, 24, 145),
}


static func coat(rig, id: String, family: int, intensity := 1.) -> Vector4:
	var phase := fposmod(
		float(id.hash() % 199) * .313 + Vector3(4.12, 1.83, 6.2).dot(rig.traits), TAU
	)
	return Vector4(family, intensity, float(rig.juvenile), phase)
