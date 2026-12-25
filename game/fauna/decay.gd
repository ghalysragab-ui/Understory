extends RefCounted
## Elapsed forest days are independent of lighting presets and calendar edits.
## The timestamp travels with the individual. Transfers never restart its clock.
const GRACE := 1.
const LIFETIME := 5.
const MAX_LOSS := .85


static func stamp(item: Dictionary, elapsed_days: float) -> void:
	if not item.has("fresh_at"):
		item.fresh_at = elapsed_days
		item.age_days = 0.


static func expired(item: Dictionary, elapsed_days: float) -> bool:
	# A save from before spoilage starts with the full five days remaining.
	stamp(item, elapsed_days)
	item.age_days = maxf(item.age_days, elapsed_days - item.fresh_at)
	return item.age_days >= LIFETIME or elapsed_days >= item.fresh_at + LIFETIME


static func valid(item: Dictionary) -> bool:
	if not item.has("fresh_at") and not item.has("age_days"):
		return true
	for key in ["fresh_at", "age_days"]:
		if not item.get(key) is float or not is_finite(item[key]) or item[key] < 0.:
			return false
	return item.age_days < LIFETIME


static func progress(item: Dictionary) -> float:
	return clampf((item.get("age_days", 0.) - GRACE) / (LIFETIME - GRACE), 0., 1.)


static func multiplier(item: Dictionary) -> float:
	return 1. - MAX_LOSS * progress(item)


static func status(item: Dictionary) -> String:
	if progress(item) == 0.:
		return "Fresh"
	var loss := roundi(100. * (1. - multiplier(item)))
	return "Aging" if loss == 0 else "−%d%% value" % loss


static func remaining(item: Dictionary) -> String:
	var hours := floori((LIFETIME - item.get("age_days", 0.)) * 24.)
	if hours < 1:
		return "<1h"
	if hours < 24:
		return "%dh" % hours
	var days := "%dd" % floori(hours / 24.)
	return days if hours % 24 == 0 else "%s %dh" % [days, hours % 24]
