extends RefCounted
## One short, ballistic jump on an otherwise grounded route. Only an obstacle
## triggers the search. The player, terrain and the other residents stay put.
const H := preload("res://fauna/habitats.gd")
const GRAVITY := 9.81
# Maximum vertical rise of the feet in metres, in catalogue order. Perching
# species use their own branch flights and leaps. Elephant and giant pangolin
# stay grounded. Scale all other heights by the individual.
const RISE := [
	0.059, 0.105, 0.18, 0., 0.38, 0.44, 0.20, 0., 0.69, 0.51,
	0.092, 0.084, 0., 0.39, 0.43, 0.74, 0., 0.54, 0.81, 0.76,
	0.53, 0.43, 0.72, 0.41, 0.44, 0.52, 0.32, 0.86, 0., 0.,
	.42, .37, .22, .33, .65, .61, 0., .78, .60, 1.06,
	0.6561, 0.3238, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.4998,
	0.7392, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
	0.0857, 0.0782, 0.0807, 0.0758, 0.1092, 0.0782, 0.113, 0.0, 0.0, 0.0,
	0.0, 0.0, 0.0, 0.1018, 0.0981, 0.1291, 0.0733, 0.1154, 0.0993, 0.1006,
	0.1464, 0.1179, 0.0, 0.0, 0.0, 0.0, 0.0, 0.48, 0.48, 0.48,
	0.48, 0.48, 0.48, 0.0, 0.0, 0.0, 0.0, 0.0, 0.134, 0.3473,
	0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0932, 0.0758,
	0.0822, 0.0727, 0.0861, 0.0885, 0.0798, 0.1145, 0.1367, 0.0995, 0.0, 0.0,
	0.0, 0.0, .49
]
var start: Vector3
var end: Vector3
var height := 0.
var duration := 0.
var phase := -1.


func point(t: float) -> Vector3:
	return start.lerp(end, t) + Vector3.UP * (4. * height * t * (1. - t))


# Inspect the crest from above and leave room for the trailing feet at
# takeoff and the front feet at touchdown. The upper limit depends on both
# leg power and horizontal speed. Never land in deep water or on a trunk.
static func find(animal, clear: Vector3, line: Vector3, increment: float):
	var k: int = animal.kind
	var cap: float = RISE[k] * animal.natural_size
	if cap <= 0.:
		return null
	var radius: float = H.WIDTH[k] * animal.size
	var speed: float = H.BURST[k] * animal.natural_size
	var max_span := speed * sqrt(8. * cap / GRAVITY) * 0.91
	var margin := maxf(0.028, radius * 1.18)
	var run: float = minf(margin, clear.distance_to(animal.position))
	var takeoff: Vector3 = animal._floor(clear - line * run)
	var space: PhysicsDirectSpaceState3D = animal.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	ray.hit_from_inside = true
	var stride := clampf(radius * 0.54, 0.018, 0.078)
	var pad := maxf(0.006, radius * 0.14)
	var last_edge := -INF
	var profile := PackedVector2Array()
	var distance := 0.
	while distance < max_span:
		distance += stride
		var ground: Vector3 = animal._floor(takeoff + line * distance)
		if not animal._acceptable(ground) or absf(ground.y - takeoff.y) > cap * 0.56:
			return null
		ray.from = Vector3(ground.x, takeoff.y + cap + pad, ground.z)
		ray.to = ground + Vector3.UP * pad * 0.55
		var hit := space.intersect_ray(ray)
		if hit:
			if hit.normal.y < 0.02 or hit.position.y + pad > takeoff.y + cap:
				return null
			last_edge = distance
			profile.append(Vector2(distance, hit.position.y + pad))
		elif last_edge == -INF:
			# Failed on a slope, another animal or a wall beyond reach.
			if distance > run + increment + radius + stride:
				return null
		elif distance - last_edge >= margin + radius and not animal._blocked(ground):
			var jump := new()
			jump.start = takeoff
			jump.end = ground
			jump.height = maxf(cap * 0.25, GRAVITY * pow(distance / speed, 2) / 8.)
			for sample in profile:
				var t := sample.x / distance
				var base := lerpf(takeoff.y, ground.y, t)
				jump.height = maxf(jump.height, (sample.y - base) / (4. * t * (1. - t)))
			# A little extra clearance at the apex keeps hooves off bark.
			if jump.height > cap:
				if profile[0].x < distance * 0.3:
					return null
				continue
			jump.height = minf(cap, jump.height + pad)
			jump.duration = sqrt(8. * jump.height / GRAVITY)
			if jump._safe(animal, line, radius, pad):
				return jump
	return null


func _safe(animal, line: Vector3, radius: float, pad: float) -> bool:
	var samples := maxi(9, ceili(start.distance_to(end) / maxf(radius, 0.06)))
	var at := start
	var head: Vector3 = Vector3.UP * H.HEIGHT[animal.kind] * animal.size
	var side := line.cross(Vector3.UP) * radius * 0.64
	var ankle := Vector3.UP * pad
	for i in samples:
		var next := point(float(i + 1) / samples)
		# Sweep between samples too. A thin crossbar can sit entirely
		# between two otherwise clear body positions on the arc.
		if animal._blocked(next, at) or animal._occluded(at + head, next + head):
			return false
		for offset in [ankle, ankle + side, ankle - side]:
			if animal._occluded(at + offset, next + offset):
				return false
		at = next
	return true
