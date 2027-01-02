extends RefCounted
## Only the expedition resolves contact. The bar, warnings and recovery share
## this clock so opening a menu cannot heal the player during a confrontation.
const MAX_HP := 100
const CAMP_HP := 50
const REST := 12.
const GRACE := 1.6
const IMPACT := .62
const STUN := 5.
var points := MAX_HP
var stun := 0.
var delay := 0.
var protection := 0.
var last_hit := 0
var message := ""
var remaining := 0.
var rescued := false
var _partial := 0.


func restore(value: int, stun_left := 0.) -> void:
	points = value
	stun = clampf(stun_left, 0., STUN)
	delay = REST if points < MAX_HP else 0.
	protection = 0.
	last_hit = 0
	message = ""
	remaining = 0.
	rescued = false
	_partial = 0.


func warn(animal: String) -> void:
	delay = REST
	if protection > 0.:
		return
	message = animal + "   ·   Give it space"
	remaining = 2.1
	last_hit = 0
	rescued = false


func hurt(animal: String, damage: int) -> bool:
	if damage <= 0 or protection > 0. or points == 0:
		return false
	last_hit = mini(points, damage)
	points -= last_hit
	# This is reached only after a successful, unblocked contact. Further
	# contacts during grace cannot extend the stagger or restart the roll.
	stun = STUN if points > 0 else 0.
	protection = GRACE
	delay = REST
	_partial = 0.
	remaining = 2.4
	message = "%s   ·   −%d health" % [animal, last_hit]
	rescued = false
	return true


# Arcade pulses share the player's health pool, without applying the
# stagger and recovery window that belong to wildlife contact.
func pulse(points_lost: int) -> bool:
	if points_lost <= 0 or points <= 0:
		return false
	last_hit = mini(points, points_lost)
	points -= last_hit
	delay = REST
	_partial = 0.
	remaining = 1.55
	message = "Ranger pulse   ·   −%d health" % last_hit
	rescued = false
	return true


func rescue() -> void:
	restore(CAMP_HP)
	rescued = true
	remaining = 4.
	message = "Back at camp   ·   Recovering"


func advance(dt: float, camp: bool, real_seconds := -1.) -> void:
	if stun > 0.:
		# The walking restriction lasts five actual seconds even in slow motion.
		stun = maxf(0., stun - (dt if real_seconds < 0. else real_seconds))
		if is_zero_approx(stun):
			stun = 0.
	protection = maxf(0., protection - dt)
	remaining = maxf(0., remaining - dt)
	if not rescued and camp:
		remaining = 0.
	if points == MAX_HP or points == 0:
		return
	var healing := dt if camp else maxf(0., dt - delay)
	delay = 0. if camp else maxf(0., delay - dt)
	_partial += healing * (10. if camp else 2.)
	var gained := floori(_partial)
	points = mini(MAX_HP, points + gained)
	_partial -= gained


func impact() -> float:
	return smoothstep(GRACE - IMPACT, GRACE, protection)
