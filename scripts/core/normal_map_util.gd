class_name NormalMapUtil
extends RefCounted
## Utility for Project Spellbreaker v2.1 Real-Time 2D Normal-Map Lighting Pipeline.
## Wraps painterly diffuse textures + baked Tangent-Space Normal Maps into cached CanvasTextures
## and provides a smooth cubic-falloff radial texture for PointLight2D nodes.

static var _lit_cache: Dictionary = {}
static var _radial_light_tex: Texture2D = null


static func wrap_lit_texture(diffuse: Texture2D, normal_path: String, shininess: float = 0.48) -> Texture2D:
	if diffuse == null:
		return null
	if _lit_cache.has(normal_path):
		return _lit_cache[normal_path] as Texture2D
	if normal_path.is_empty() or not ResourceLoader.exists(normal_path):
		return diffuse
	var n_tex := load(normal_path) as Texture2D
	if n_tex == null:
		return diffuse
	var ct := CanvasTexture.new()
	ct.diffuse_texture = diffuse
	ct.normal_texture = n_tex
	ct.specular_color = Color(0.86, 0.93, 1.0, 1.0)
	ct.specular_shininess = shininess
	_lit_cache[normal_path] = ct
	return ct


static func wrap_from_sprite_path(diffuse: Texture2D, asset_path: String, shininess: float = 0.48) -> Texture2D:
	if diffuse == null or asset_path.is_empty():
		return diffuse
	var base := asset_path.get_file().get_basename()
	var n_path := "res://assets/normals/%s_n.png" % base
	return wrap_lit_texture(diffuse, n_path, shininess)


static func get_radial_light_texture() -> Texture2D:
	if _radial_light_tex != null:
		return _radial_light_tex
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		var dy := (float(y) + 0.5 - half) / half
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var d := sqrt(dx * dx + dy * dy)
			var falloff := clampf(1.0 - d, 0.0, 1.0)
			# Smooth quadratic-cubic falloff for cinema-grade PointLight2D bloom
			var v := falloff * falloff * (3.0 - 2.0 * falloff)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, v))
	_radial_light_tex = ImageTexture.create_from_image(img)
	return _radial_light_tex
