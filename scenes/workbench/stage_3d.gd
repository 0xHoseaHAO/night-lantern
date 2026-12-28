class_name Stage3D
extends Node3D
## A 3D room dressed with the chapter's pixel art. Built from the level's "stage" data.

const TEX := "res://assets/art/stage3d/"
const WALL_W := 9.6
const WALL_H := 3.0
const DESK_TOP := 0.9
const CHAR_PIXEL := 0.06
const PROP_PIXEL := 0.016

var camera: Camera3D
var characters: Dictionary = {}
var props: Dictionary = {}
var shots: Dictionary = {}
var _target_pos := Vector3.ZERO
var _target_look := Vector3.ZERO
var _look := Vector3.ZERO
var _sway := Vector2.ZERO
var motion: float = 1.0
var _motion_now: float = 1.0
var _clock: float = 0.0
var _base_pos := Vector3.ZERO
var _base_look := Vector3.ZERO
var _focus := Vector3.ZERO
var _focus_now := Vector3.ZERO
var _kick: float = 0.0
var _base_fov: float = 45.0
var _push: float = 0.0


## Adds one of the shared stages in data/stages.json behind a menu.
static func attach(parent: Node, id: String) -> Stage3D:
	var stage := Stage3D.new()
	parent.add_child(stage)
	parent.move_child(stage, 0)
	stage.build(LevelData.load_level("res://data/stages.json")[id])
	return stage


func build(data: Dictionary) -> void:
	_build_environment(data)
	var kind := str(data.get("kind", "room"))
	match kind:
		"table":
			_blocks(data)
		"outdoor", "tent":
			_build_outdoor(data, kind == "tent")
		"vista":
			_build_vista(data)
		_:
			_build_room(data)
	if data.has("desk") or kind in ["room", "outdoor", "tent"]:
		_build_desk(data)
	for c: Dictionary in data.get("characters", []):
		characters[c.id] = _sprite(c, CHAR_PIXEL, true)
	for p: Dictionary in data.get("props", []):
		props[p.id] = _prop(p)
	shots = data.get("shots", {})
	camera = Camera3D.new()
	camera.fov = float(data.get("fov", 45.0))
	_base_fov = camera.fov
	motion = float(data.get("motion", 1.0))
	_motion_now = motion
	camera.current = true
	add_child(camera)
	set_shot("wide", true)


func _build_environment(data: Dictionary) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(str(data.get("sky", "#16141a")))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(str(data.get("ambient", "#aeb8c0")))
	env.ambient_light_energy = float(data.get("ambient_energy", 0.75))
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, -25, 0)
	key.light_color = Color("f2e6c4")
	key.light_energy = float(data.get("sun", 0.55))
	add_child(key)


func _backdrop(path: String, width: float, pos: Vector3, crop: int = 150) -> void:
	var wall_tex: Texture2D = load(path)
	var img := wall_tex.get_image()
	if img.is_compressed():
		img.decompress()
	var atlas := ImageTexture.create_from_image(img.get_region(Rect2i(0, 0, 480, crop)))
	var back := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, width * crop / 480.0)
	back.mesh = quad
	var mat := _material(atlas)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back.material_override = mat
	back.position = pos + Vector3(0, quad.size.y / 2.0, 0)
	add_child(back)


func _build_room(data: Dictionary) -> void:
	var wall := str(data.get("wall", "plaster"))
	var trim := str(data.get("trim", "brick"))
	var beam := str(data.get("beam", "wood_dark"))
	_backdrop(str(data.background), WALL_W, Vector3(0, 0.4, -2.0))
	# Fill below and around the painted wall.
	_box(Vector3(WALL_W, 0.4, 0.2), Vector3(0, 0.2, -2.1), trim)
	_box(Vector3(WALL_W + 0.4, 0.2, 8.0), Vector3(0, -0.1, 2.0), str(data.get("floor", "floor")))
	_box(Vector3(WALL_W + 0.4, 0.2, 8.0), Vector3(0, WALL_H + 0.5, 2.0), beam)
	for side in [-1.0, 1.0]:
		var x: float = side * (WALL_W / 2.0 + 0.1)
		_box(Vector3(0.2, WALL_H + 0.4, 8.0), Vector3(x, (WALL_H + 0.4) / 2.0, 2.0), wall)
		_box(Vector3(0.24, 0.8, 8.0), Vector3(x, 0.4, 2.0), trim)
		for z in [-1.0, 1.5, 4.0]:
			_box(Vector3(0.3, WALL_H + 0.4, 0.3), Vector3(x - side * 0.1, (WALL_H + 0.4) / 2.0, z), beam)
	for z in [-0.5, 2.0]:
		_box(Vector3(WALL_W, 0.25, 0.3), Vector3(0, WALL_H + 0.3, z), beam)
	_blocks(data)


func _build_outdoor(data: Dictionary, tent: bool) -> void:
	_backdrop(str(data.background), 22.0, Vector3(0, -0.6, -8.0))
	_box(Vector3(30, 0.2, 20), Vector3(0, -0.1, 0), str(data.get("floor", "grass")))
	_box(Vector3(30, 0.02, 1.2), Vector3(0, 0.01, -2.6), str(data.get("path", "earth")))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(data.get("seed", 4))
	for i in int(data.get("trees", 12)):
		var x := rng.randf_range(-9.0, 9.0)
		var z := rng.randf_range(-6.5, -3.6)
		if i % 3 == 0:
			var s := rng.randf_range(0.4, 0.9)
			_box(Vector3(s * 1.4, s, s), Vector3(x, s / 2.0, z), "stone")
		else:
			_tree(Vector3(x, 0, z), rng.randf_range(0.8, 1.4))
	if tent:
		for side in [-1.0, 1.0]:
			var flap := _box(Vector3(0.1, 5.0, 7.0), Vector3(side * 4.4, 2.2, 2.0), "canvas")
			flap.rotation_degrees.z = side * 30.0
			_box(Vector3(0.12, 4.2, 0.12), Vector3(side * 3.2, 2.1, -1.4), "wood_dark")
		_box(Vector3(6.6, 0.12, 0.12), Vector3(0, 4.2, -1.4), "wood_dark")
		_box(Vector3(6.6, 0.1, 7.0), Vector3(0, 4.3, 2.0), "canvas")
	_blocks(data)


func _build_vista(data: Dictionary) -> void:
	var crop := int(data.get("crop", 270))
	_backdrop(str(data.background), float(data.get("width", 16.0)), Vector3(0, float(data.get("base", -0.5)), float(data.get("depth", -6.0))), crop)
	var floor_depth := float(data.get("floor_depth", 30.0))
	_box(Vector3(40, 0.2, floor_depth), Vector3(0, -0.1, float(data.get("floor_z", 0.0))), str(data.get("floor", "night")))
	_blocks(data)


func _tree(pos: Vector3, s: float) -> void:
	_box(Vector3(0.2, 0.8, 0.2) * s, pos + Vector3(0, 0.4 * s, 0), "wood_dark")
	for i in 3:
		var w := (1.2 - i * 0.35) * s
		_box(Vector3(w, 0.6 * s, w), pos + Vector3(0, (1.0 + i * 0.5) * s, 0), "grass_dark")


func _blocks(data: Dictionary) -> void:
	for b: Dictionary in data.get("blocks", []):
		var box := _box(_v3(b.size), _v3(b.pos), str(b.get("texture", "wood")))
		box.rotation_degrees.y = float(b.get("rot", 0.0))


func _build_desk(data: Dictionary) -> void:
	var desk: Dictionary = data.get("desk", {})
	var w := float(desk.get("width", 5.0))
	var x := float(desk.get("x", -1.2))
	var z := float(desk.get("z", 0.6))
	_box(Vector3(w, 0.12, 1.3), Vector3(x, DESK_TOP - 0.06, z), "wood")
	_box(Vector3(w - 0.2, 0.7, 0.1), Vector3(x, 0.45, z + 0.55), "wood_dark")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(Vector3(0.14, DESK_TOP, 0.14), Vector3(x + sx * (w / 2.0 - 0.1), DESK_TOP / 2.0, z + sz * 0.55), "wood_dark")
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("f6c453")
	lamp.light_energy = float(data.get("lamp", 1.4))
	lamp.omni_range = 5.0
	lamp.position = Vector3(x - 0.6, DESK_TOP + 0.9, z + 0.6)
	add_child(lamp)


func _sprite(c: Dictionary, pixel: float, billboard: bool) -> AnimatedSprite3D:
	var s := AnimatedSprite3D.new()
	s.sprite_frames = load(str(c.frames))
	s.pixel_size = float(c.get("pixel", pixel))
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = false
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	var anim := str(c.get("anim", s.sprite_frames.get_animation_names()[0]))
	var h := s.sprite_frames.get_frame_texture(anim, 0).get_height()
	s.offset = Vector2(0, h / 2.0)
	s.position = _v3(c.pos)
	s.flip_h = bool(c.get("flip", false))
	add_child(s)
	s.play(anim)
	return s


func _prop(p: Dictionary) -> Node3D:
	var node: Node3D
	var pixel := float(p.get("pixel", PROP_PIXEL))
	var pos := _v3(p.pos)
	if not p.get("ground", false):
		pos.y += DESK_TOP
	var tex: Texture2D
	if p.has("frames"):
		var s := _sprite(p, pixel, false)
		s.position = pos
		tex = s.sprite_frames.get_frame_texture(s.animation, 0)
		node = s
	else:
		var s2 := Sprite3D.new()
		tex = load(str(p.texture))
		s2.texture = tex
		s2.pixel_size = pixel
		s2.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s2.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s2.offset = Vector2(0, tex.get_height() / 2.0)
		s2.position = pos
		add_child(s2)
		node = s2
	var depth := float(p.get("depth", 0.0))
	if depth > 0.0:
		var w := tex.get_width() * pixel * 0.86
		var h := tex.get_height() * pixel * 0.82
		var body := _box(Vector3(w, h, depth), pos + Vector3(0, h / 2.0, -depth / 2.0 - 0.01), "wood")
		var mat := body.material_override as StandardMaterial3D
		mat.albedo_texture = null
		mat.albedo_color = Color(str(p.get("body", "#a87a48")))
	return node


func set_prop(id: String, anim: String) -> void:
	var node: Node = props.get(id)
	if node is AnimatedSprite3D:
		var s := node as AnimatedSprite3D
		if s.sprite_frames.has_animation(anim) and s.animation != anim:
			s.play(anim)


func set_character(id: String, anim: String) -> void:
	var s: AnimatedSprite3D = characters.get(id)
	if s != null and s.sprite_frames.has_animation(anim) and s.animation != anim:
		s.play(anim)


func set_shot(name: String, instant: bool = false) -> void:
	var shot: Dictionary = shots.get(name, shots.get("wide", {}))
	_target_pos = _v3(shot.get("pos", [0.0, 2.0, 6.0]))
	_target_look = _v3(shot.get("look", [0.0, 1.4, 0.0]))
	_focus = Vector3.ZERO
	if instant:
		_base_pos = _target_pos
		_base_look = _target_look
		_look = _target_look
		camera.position = _target_pos
		camera.look_at(_look)
	else:
		_push = 1.0


## Turns the camera a little toward a character on stage.
func focus_on(id: String) -> void:
	var s: Node3D = characters.get(id)
	_focus = Vector3(clampf((s.position.x - _target_look.x) * 0.3, -0.8, 0.8), 0, 0) if s != null else Vector3.ZERO


func kick(amount: float = 1.0) -> void:
	_kick = amount


func _process(delta: float) -> void:
	if camera == null:
		return
	_clock += delta
	var vp := get_viewport()
	var m := vp.get_mouse_position() / vp.get_visible_rect().size - Vector2(0.5, 0.5)
	m = m.clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	_sway = _sway.lerp(m, minf(1.0, delta * 3.0))
	var k := 1.0 - exp(-delta * 2.6)
	_base_pos = _base_pos.lerp(_target_pos, k)
	_base_look = _base_look.lerp(_target_look, k)
	_focus_now = _focus_now.lerp(_focus, 1.0 - exp(-delta * 1.8))
	_motion_now = lerpf(_motion_now, motion, 1.0 - exp(-delta * 2.0))
	_push = maxf(0.0, _push - delta * 1.2)
	_kick = maxf(0.0, _kick - delta * 3.0)

	# Orbit around the look point so the scene shows parallax.
	var arm := _base_pos - _base_look
	var yaw := sin(_clock * 0.45) * 0.16 * _motion_now + _sway.x * 0.12 * _motion_now
	var lift := sin(_clock * 0.31 + 1.0) * 0.18 * _motion_now - _sway.y * 0.2 * _motion_now
	var dolly := 1.0 + sin(_clock * 0.23) * 0.06 * _motion_now + _push * _push * 0.12
	arm = arm.rotated(Vector3.UP, yaw) * dolly + Vector3(0, lift, 0)
	_look = _base_look + _focus_now
	var shake := Vector3(sin(_clock * 60.0), cos(_clock * 47.0), 0) * 0.04 * _kick
	camera.position = _base_look + arm + _focus_now * 0.5 + shake
	camera.fov = _base_fov - _kick * 2.0
	camera.look_at(_look)


func _box(size: Vector3, pos: Vector3, texture: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := _material(load(TEX + texture + ".png"))
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.8, 0.8, 0.8)
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _material(tex: Texture2D) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	return mat


static func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
