extends Node2D

const VIEW_W := 320
const VIEW_H := 180

var state := LighthouseState.new()
var palette: Dictionary = {}
var tex_keeper: Texture2D
var tex_lighthouse: Texture2D
var tex_props: Texture2D
var tex_moon_waves: Texture2D

var sfx_player := AudioStreamPlayer.new()
var sfx_streams: Dictionary = {}

var anim_time: float = 0.0
var step_sfx_timer: float = 0.0

func _ready() -> void:
	palette = ResourceCatalog.load_palette()
	tex_keeper = load(ResourceCatalog.SPRITES["keeper"]["path"])
	tex_lighthouse = load(ResourceCatalog.SPRITES["lighthouse"]["path"])
	tex_props = load(ResourceCatalog.SPRITES["props"]["path"])
	tex_moon_waves = load(ResourceCatalog.SPRITES["moon_waves"]["path"])

	add_child(sfx_player)
	for key in ResourceCatalog.AUDIO:
		sfx_streams[key] = load(ResourceCatalog.AUDIO[key])
	queue_redraw()

func _play_sfx(key: String) -> void:
	if sfx_streams.has(key) and sfx_streams[key] != null:
		sfx_player.stream = sfx_streams[key]
		sfx_player.play()

func _process(delta: float) -> void:
	anim_time += delta
	var dir := 0.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		dir += 1.0
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		dir -= 1.0

	var ev := state.step(dir, delta)
	if ev["picked_match"]:
		_play_sfx("match")
	if state.is_moving:
		step_sfx_timer -= delta
		if step_sfx_timer <= 0.0:
			_play_sfx("step")
			step_sfx_timer = 0.34
	else:
		step_sfx_timer = 0.0
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F:
				if state.use_match():
					_play_sfx("match")
			KEY_E, KEY_SPACE:
				var res := state.interact()
				if res == "note":
					_play_sfx("note")
				elif res == "beacon_lit":
					_play_sfx("beacon_lit")
			KEY_R:
				state.reset()

func _dist_to_screen(dist: float) -> Vector2:
	# 0..100m maps smoothly from left pier (x=28, y=132) up the cliff stairs to lighthouse (x=268, y=96)
	var t := clampf(dist / LighthouseState.MAX_DIST, 0.0, 1.0)
	var x := lerpf(24.0, 266.0, t)
	var y := lerpf(134.0, 96.0, t)
	return Vector2(roundf(x), roundf(y))

func _draw() -> void:
	var c_deep: Color = palette.get("night_deep", Color("#0b132b"))
	var c_sea: Color = palette.get("sea_mid", Color("#1c2541"))
	var c_slate: Color = palette.get("stone_slate", Color("#5b6e8c"))
	var c_moon: Color = palette.get("moon_light", Color("#dce6f2"))
	var c_warm: Color = palette.get("lantern_warm", Color("#f4c95d"))

	# 1. Night sky & subtle stars
	draw_rect(Rect2(0, 0, VIEW_W, 118), c_deep)
	for star in [Vector2(26, 22), Vector2(74, 34), Vector2(118, 18), Vector2(162, 42), Vector2(204, 24), Vector2(292, 30), Vector2(142, 62)]:
		draw_rect(Rect2(star, Vector2(1, 1)), c_moon)

	# 2. Crescent moon
	if tex_moon_waves:
		draw_texture_rect_region(tex_moon_waves, Rect2(38, 18, 16, 16), Rect2(0, 0, 16, 16))

	# 3. Night sea + animated moonlight reflection waves
	draw_rect(Rect2(0, 118, VIEW_W, VIEW_H - 118), c_sea)
	draw_line(Vector2(0, 118), Vector2(VIEW_W, 118), c_slate, 1.0)
	if tex_moon_waves:
		var wave_frame := int(anim_time * 2.5) % 3
		for i in range(5):
			var wy := 124 + i * 9
			var wx := 34 + ((i * 7 + wave_frame * 3) % 14)
			draw_texture_rect_region(tex_moon_waves, Rect2(wx, wy, 16, 4), Rect2(wave_frame * 16, 19, 16, 4))

	# 4. Cliff body + ascending stone stairs + railings
	var cliff_pts := PackedVector2Array([
		Vector2(0, 144), Vector2(24, 134), Vector2(266, 96), Vector2(320, 96),
		Vector2(320, 180), Vector2(0, 180),
	])
	draw_colored_polygon(cliff_pts, c_deep)
	if tex_props:
		for step_i in range(0, 18):
			var d := step_i * 5.8
			var pt := _dist_to_screen(d)
			draw_texture_rect_region(tex_props, Rect2(pt.x - 8, pt.y, 16, 16), Rect2(32, 0, 16, 16))
			if step_i % 2 == 0 and step_i < 15:
				draw_texture_rect_region(tex_props, Rect2(pt.x - 8, pt.y - 14, 16, 16), Rect2(48, 0, 16, 16))

	# 5. Lighthouse (unlit frame 0 or lit frame 1) + sweeping beacon beam
	if state.beacon_lit:
		var beam_pts := PackedVector2Array([
			Vector2(276, 30), Vector2(0, 4), Vector2(0, 74),
		])
		draw_colored_polygon(beam_pts, Color(c_warm.r, c_warm.g, c_warm.b, 0.22))
	if tex_lighthouse:
		var lh_frame := 1 if state.beacon_lit else 0
		draw_texture_rect_region(tex_lighthouse, Rect2(252, 8, 48, 96), Rect2(lh_frame * 48, 0, 48, 96))

	# 6. Props on path (notes & matches)
	if tex_props:
		for n in state.notes:
			var np := _dist_to_screen(n["dist"])
			draw_texture_rect_region(tex_props, Rect2(np.x - 8, np.y - 16, 16, 16), Rect2(16, 0, 16, 16))
		for m in state.match_pickups:
			if not m["taken"]:
				var mp := _dist_to_screen(m["dist"])
				draw_texture_rect_region(tex_props, Rect2(mp.x - 8, mp.y - 15, 16, 16), Rect2(0, 0, 16, 16))

	# 7. Keeper sprite + warm lantern glow (with subtle flicker)
	var kp := _dist_to_screen(state.player_dist)
	var flicker := sin(anim_time * 7.5) * 1.2
	var glow_r := 10.0 + (state.fuel / 100.0) * 26.0 + flicker
	draw_circle(kp + Vector2(state.facing * 5, -13), glow_r, Color(c_warm.r, c_warm.g, c_warm.b, 0.14))
	draw_circle(kp + Vector2(state.facing * 5, -13), glow_r * 0.5, Color(c_warm.r, c_warm.g, c_warm.b, 0.20))

	if tex_keeper:
		var frame := (2 + (int(anim_time * 6.0) % 2)) if state.is_moving else (int(anim_time * 2.5) % 2)
		var dst := Rect2(kp.x - 8, kp.y - 22, 16, 24)
		if state.facing < 0:
			dst = Rect2(kp.x + 8, kp.y - 22, -16, 24)
		draw_texture_rect_region(tex_keeper, dst, Rect2(frame * 16, 0, 16, 24))

	# 8. HUD (top-left lantern fuel bars, center distance, top-right match count, bottom dialogue box)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(8, 14), "LANTERN", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c_moon)
	var bars := int(ceil((state.fuel / 100.0) * 8.0))
	for b in range(8):
		var col := c_warm if b < bars else c_sea
		draw_rect(Rect2(50 + b * 6, 7, 4, 7), col)
	draw_string(font, Vector2(124, 14), "%dm/100m" % int(roundf(state.player_dist)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c_slate)
	draw_string(font, Vector2(198, 14), "MATCH: %d" % state.matches, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c_moon)

	# Bottom dialogue / status box
	draw_rect(Rect2(8, 148, VIEW_W - 16, 26), Color(c_deep.r, c_deep.g, c_deep.b, 0.92))
	draw_rect(Rect2(8, 148, VIEW_W - 16, 26), c_moon, false, 1.0)
	draw_string(font, Vector2(14, 160), state.active_message, HORIZONTAL_ALIGNMENT_LEFT, VIEW_W - 28, 7, c_moon)
	draw_string(font, Vector2(14, 170), "[A/D] Move   [E] Read/Light   [F] Match   [R] Reset", HORIZONTAL_ALIGNMENT_LEFT, VIEW_W - 28, 6, c_slate)
