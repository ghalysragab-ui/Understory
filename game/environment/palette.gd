extends Node3D

# horizon, upper sky, fill, haze, reflection, sun, energy, azimuth, elevation, mist, lamp
const KEYS := {
	0.0: ["48537d", "121539", "526aa0", "133959", "126278", "6d99ed", 0.28, 145, 47, 0.08, 1.22],
	5.0: ["c87c9a", "533d83", "ae9ce9", "515487", "2f879b", "fda08b", 0.35, 198, 8, 0.47, 1.07],
	6.25: ["ffbd62", "e67570", "dad4ff", "4e9ea1", "52cab8", "ff9b38", 1.46, 240, 15, 0.26, 0.54],
	9.0: ["ffe7ba", "58cee3", "f7fff5", "59b8b4", "5ae5c6", "ffeda5", 1.15, 275, 42, 0.05, 0.18],
	12.5: ["ffefd0", "49d2e8", "ffffff", "65c5bf", "67ede3", "fff2cd", 1.04, 336, 74, 0.0, 0.09],
	15.5: ["ffdb9e", "6bc9da", "fffdea", "429fa4", "51dcca", "ffcd76", 1.14, 372, 43, 0.01, 0.14],
	17.75: ["ff9954", "fc637a", "fff7ff", "1c8d9f", "45d2c0", "ff9149", 1.13, 389, 21, 0.04, 0.58],
	18.25: ["ff995c", "ed6480", "ffffff", "02879f", "43d9cf", "ff4567", 0.91, 397, 14, 0.035, 1.02],
	19.0: ["ff6485", "473b88", "a5b1e2", "115377", "1b95ae", "eb467c", 0.43, 413, 6, 0.04, 1.16],
	22.0: ["364773", "10142f", "6c81ba", "0f4366", "2294a8", "659cf6", 0.52, 474, 39, 0.07, 1.21]
}
var sun := DirectionalLight3D.new()
var high := true
var level := 0.0
var _gust := Vector4.ZERO
var _eye := Vector3.ZERO


func _ready():
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://environment/sky.gdshader")
	shader.set_shader_parameter("ink", preload("res://forest/ink.png"))
	env.sky.sky_material = shader
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	world.environment = env
	add_child(world)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.045
	sun.shadow_normal_bias = 0.65
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	quality(true)


func quality(h: bool):
	high = h
	# Smooth foliage and silhouettes at native resolution. Leave the map,
	# menus and lettering out of the multisample pass.
	get_viewport().msaa_3d = Viewport.MSAA_4X if h else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 1.0 if h else 0.67
	get_viewport().mesh_lod_threshold = 1.0 if h else 1.8
	sun.directional_shadow_max_distance = 32 if h else 16
	RenderingServer.global_shader_parameter_set("detail", 1.0 if h else 0.0)


# Read the wind sample that was actually sent to the renderer. The next
# weather update can change it before a drop leaves a perched animal.
func branch_sway(support: Vector4) -> Vector3:
	var at := Vector3(support.x, support.y, support.z)
	var direction := Vector3(_gust.x, 0., _gust.y)
	var t := _gust.w
	var wave := at.dot(direction) * .33 - 1.84 * t + .11 * at.y
	var gust := _gust.z * (.67 + .24 * sin(wave) + .09 * sin(1.7 * wave + .42 * t))
	var effort := 1. if high else 1. - smoothstep(9., 36., at.distance_to(_eye))
	return direction * (gust * effort * .32 * support.w)


func apply(clock, eye: Vector3, weather):
	var interval: Dictionary = clock.lighting_interval()
	var a: Array = KEYS[interval.from_hour]
	var b: Array = KEYS[interval.to_hour]
	var t: float = interval.weight
	var cover: float = weather.cover if weather else 0
	var flash: float = weather.flash if weather else 0
	var wind: float = weather.breeze.strength if weather else 0.0
	var direction: Vector2 = weather.breeze.direction if weather else Vector2.RIGHT
	_eye = eye
	_gust = Vector4(direction.x, direction.y, wind, weather.breeze.wave_phase if weather else 0.)
	var mist: float = weather.mist if weather else 0
	var rain: float = weather.rain if weather else 0
	var params := {}
	for i in 6:
		var color := Color(a[i]).lerp(Color(b[i]), t)
		var cloudy := Color(0.62, 0.70, 0.83) * color.v
		if i == 2:
			cloudy = Color(0.76, 0.87, 0.97) * color.v
		color = color.lerp(cloudy, cover * 0.74).darkened(rain * 0.27)
		color = color.lightened(0.33 * flash)
		if i == 5:
			sun.light_color = color
		else:
			params[["horizon", "zenith", "sky_tint", "haze_color", "current_color"][i]] = Vector3(
				color.r, color.g, color.b
			)
	var az := lerp_angle(deg_to_rad(a[7]), deg_to_rad(b[7]), t)
	var el := deg_to_rad(lerpf(a[8], b[8], t))
	var source := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	sun.look_at(-source)
	level = lerpf(a[6], b[6], t) * (1.0 - 0.87 * cover)
	sun.light_energy = level + flash
	params.merge(
		{
			"solar": source,
			"walker": eye,
			"daylight": level,
			"clouds": cover,
			"gust_strength": wind,
			"gust_phase": _gust.w,
			"gust_direction": direction,
			"season_moisture": weather.moisture if weather else 0.2,
			"wetness": weather.wetness if weather else 0.0,
			"visibility": 0.83 + mist * 0.39 + rain * 0.67,
			"mist_amount": minf(1, lerpf(a[9], b[9], t) + mist),
			"lantern": lerpf(a[10], b[10], t)
		}
	)
	for key in params:
		RenderingServer.global_shader_parameter_set(key, params[key])
