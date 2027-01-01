extends SceneTree
## Render the shared paint function on a flat sample. Compare the actual
## pixel hue to the CPU pigment ID, away from antialiased borders.
const Patches := preload("res://fauna/patches.gd")
const SIZE := 256


func _initialize() -> void:
	run.call_deferred()


func sample(x: int, y: int, pattern: Vector4) -> int:
	var uv := (Vector2(x, y) + Vector2(.5, .5)) / SIZE
	return Patches.at(Vector3(uv.x * .57, uv.y, uv.x - .5), pattern)


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run the palette test with a display for framebuffer checks")
		quit(1)
		return
	var canvas := SubViewport.new()
	canvas.size = Vector2i(SIZE, SIZE)
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	var swatch := ColorRect.new()
	swatch.size = canvas.size
	var ink := ShaderMaterial.new()
	ink.shader = Shader.new()
	ink.shader.code = """
shader_type canvas_item;
#include "res://fauna/patches.gdshaderinc"
uniform vec4 print_data;
void fragment() {
	vec3 point = vec3(UV.x*.57, UV.y, UV.x-.5);
	COLOR = vec4(patch_paint(vec3(.07), point, print_data), 1.);
}
"""
	swatch.material = ink
	canvas.add_child(swatch)
	var counts := [0, 0, 0, 0, 0]
	var errors := 0
	for identity in [21, 963, 1172]:
		var pattern := Patches.layout(identity, 1.)
		ink.set_shader_parameter("print_data", pattern)
		await process_frame
		await RenderingServer.frame_post_draw
		var image := canvas.get_texture().get_image()
		for y in range(2, SIZE, 3):
			for x in range(2, SIZE, 3):
				var id := sample(x, y, pattern)
				# Ignore only the one-pixel transition where adjacent samples
				# disagree. Both pigments contribute to an antialiased pixel.
				if (sample(x - 1, y, pattern) != id or sample(x + 1, y, pattern) != id or
					sample(x, y - 1, pattern) != id or sample(x, y + 1, pattern) != id):
					continue
				var pixel := image.get_pixel(x, y)
				var hue := -1
				if pixel.v >= .22:
					if pixel.r > pixel.b and pixel.r > pixel.g:
						hue = 0 if pixel.b > pixel.g else 2
					else:
						hue = 1 if pixel.b > pixel.g else 3
				counts[id + 1] += 1
				if hue != id:
					errors += 1
	print("Plain, pink, blue, coral, mint ", counts, " disagreements ", errors)
	if counts.min() < 300 or errors > 0:
		quit(1)
		return
	print("PASS rendered palette matches game colors")
	quit()
