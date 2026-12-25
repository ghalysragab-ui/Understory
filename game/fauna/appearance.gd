extends RefCounted
## Neutral lengths in millimetres. For mammals the landmark is the nose to
## rump extent. For birds it is tail length. See docs/appearance.md for
## measurement sources, older scientific names and provisional choices.
# Game colour morphs affect pigment only. Individual markings and
# the subdued pattern variation on leopard rosettes remain in the shader.
const TINT := [
	Vector4.ZERO, Vector4(.28, .045, -.19, 0.),
	Vector4(-.48, -.40, -.29, 0.), Vector4(.1, .19, .35, .84)
]
enum Coat { AGOUTI, PLUME, RUSSET, SADDLE, VELVET, TABBY, HIDE, APE, ROSETTES }
const PROFILE := {
	"crocidura_olivieri": Vector2(108.11, Coat.AGOUTI),
	"praomys_jacksoni": Vector2(105, Coat.AGOUTI),
	"cricetomys_emini": Vector2(335, Coat.AGOUTI),
	"paraxerus_boehmi": Vector2(125.62, Coat.AGOUTI),
	"agelastes_niger": Vector2(135.8, Coat.PLUME),
	"bostrychia_hagedash": Vector2(162.4, Coat.PLUME),
	"atherurus_africanus": Vector2(430.99, Coat.AGOUTI),
	"bycanistes_subcylindricus": Vector2(253, Coat.PLUME),
	"cephalophus_callipygus": Vector2(1014.28, Coat.RUSSET),
	"potamochoerus_porcus": Vector2(1369.3, Coat.RUSSET),
	"lemniscomys_striatus": Vector2(102.79, Coat.AGOUTI),
	"colomys_goslingi": Vector2(124.62, Coat.AGOUTI),
	"corythaeola_cristata": Vector2(366.8, Coat.PLUME),
	"afropavo_congensis": Vector2(159.8, Coat.PLUME),
	"tigriornis_leucolopha": Vector2(121, Coat.PLUME),
	"cephalophus_silvicultor": Vector2(1324.76, Coat.SADDLE),
	"scotopelia_peli": Vector2(216.6, Coat.PLUME),
	"syncerus_caffer_nanus": Vector2(2190, Coat.RUSSET),
	"tragelaphus_eurycerus": Vector2(2274.99, Coat.SADDLE),
	"okapia_johnstoni": Vector2(2000, Coat.SADDLE),
	"philantomba_monticola": Vector2(692.3, Coat.VELVET),
	"hyemoschus_aquaticus": Vector2(750, Coat.SADDLE),
	"tragelaphus_spekii": Vector2(1520.84, Coat.SADDLE),
	"hylochoerus_meinertzhageni": Vector2(2028.75, Coat.RUSSET),
	"civettictis_civetta": Vector2(790.14, Coat.TABBY),
	"genetta_servalina": Vector2(486.39, Coat.TABBY),
	"atilax_paludinosus": Vector2(499.01, Coat.AGOUTI),
	"caracal_aurata": Vector2(797.61, Coat.TABBY),
	"smutsia_gigantea": Vector2(877, Coat.HIDE),
	"loxodonta_cyclotis": Vector2(3780, Coat.HIDE),
	"guttera_plumifera": Vector2(103.2, Coat.PLUME),
	"bostrychia_olivacea": Vector2(143.5, Coat.PLUME),
	"thryonomys_swinderianus": Vector2(445, Coat.AGOUTI),
	"crossarchus_alexandri": Vector2(448.99, Coat.AGOUTI),
	"cephalophus_nigrifrons": Vector2(944.21, Coat.RUSSET),
	"cephalophus_dorsalis": Vector2(849.99, Coat.RUSSET),
	"ceratogymna_atrata": Vector2(256.3, Coat.PLUME),
	"allochrocebus_lhoesti": Vector2(510, Coat.APE),
	"pan_troglodytes": Vector2(870, Coat.APE),
	"panthera_pardus": Vector2(1377.71, Coat.ROSETTES),
}


# No animal or population draws. Identity alone determines the same
# 74 / 19 / 6 / 1 percent colour roll throughout growth and streaming.
static func morph(individual: int) -> int:
	var roll := hash(individual ^ 0x6ABC) % 100
	if roll < 74:
		return 0
	if roll < 93:
		return 1
	return 2 if roll < 99 else 3


static func stage(rig, id: String) -> Vector4:
	if rig.has_method("stage_traits"):
		return rig.stage_traits(id)
	var profile: Vector2 = PROFILE[id]
	var family := int(profile.y)
	var juvenile: bool = rig.juvenile
	var face: Node3D = rig.get_focus()
	var tail: Node3D = rig.get("_tail")
	if family == Coat.PLUME:
		# Match the AVONET tail measure before applying individual variation.
		var plume: MeshInstance3D = tail
		var original: float = plume.mesh.get_aabb().end.z
		if original > 0.:
			tail.scale.z *= profile.x * .001 / original
	if juvenile:
		# The controller handles whole-body growth. These dimensions change
		# independently about their root joints as the animal matures.
		match family:
			Coat.PLUME:
				face.scale *= Vector3(1.11, 1.077, .849)
				tail.scale.z *= .691
				for hand in rig._hands:
					hand.scale.x *= .866
			Coat.APE:
				# The primate model already has a rounder infant head.
				if tail:
					tail.scale.z *= .778
			Coat.HIDE:
				face.scale *= Vector3(1.083, 1.024, .936)
				if id == "smutsia_gigantea":
					tail.scale.z *= .879
			_:
				face.scale *= Vector3(1.119, 1.053, .89)
				if tail:
					tail.scale *= Vector3(.915, .907, .825)
				for ear in rig._ears:
					ear.scale *= 1.071
	# The shifts apply to markings on top of the fur, never to body shape.
	var shift := 0.
	if family == Coat.SADDLE:
		shift = profile.x * .000003
	elif family == Coat.TABBY:
		shift = profile.x * .0000026
	elif family == Coat.ROSETTES:
		shift = .0017
	elif family == Coat.PLUME:
		shift = .0021
	rig._material.set_shader_parameter("pattern_shift", shift)
	var seed: float = fposmod(
		rig.traits.dot(Vector3(3.73, 1.29, 5.71)) + float(id.hash() % 127) * .237, TAU
	)
	var intensity := .29 if family == Coat.ROSETTES else 1.
	return Vector4(family, intensity, float(juvenile), seed)


# Species groups follow the actual silhouette markings. The last component
# selects the mask in coat.gdshader. Only the living rig requests a swatch.
static func moonlight(kind: int) -> Vector4:
	const H := preload("res://fauna/habitats.gd")
	if kind in [H.HOG, H.GIANT_HOG]:
		return Vector4(.172, .073, .031, 1.)
	if kind in [H.LEOPARD, H.CIVET, H.GENET, H.GIANT_GENET, H.LINSANG]:
		return Vector4(.104, .121, .159, 2.)
	if kind in H.BIRDS:
		return Vector4(.055, .154, .17, 3.)
	if kind in H.REPTILES or kind in H.FROGS or kind in H.FISH:
		return Vector4(.062, .165, .131, 4.)
	if kind in H.PRIMATES:
		return Vector4(.133, .112, .117, 5.)
	if kind in [H.BONGO, H.SITATUNGA, H.OKAPI, H.YELLOW_BACK, H.CHEVROTAIN]:
		return Vector4(.188, .13, .098, 6.)
	return Vector4(.126, .09, .085, 7.)
