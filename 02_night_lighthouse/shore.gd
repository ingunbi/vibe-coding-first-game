extends RefCounted
## Pixel scenery. Geometry is painted once per island in local coordinates.
## Traversable edges are always on y = 0, including the moving landing.
const INK := Color("0b132c")
const SLATE := Color("192341")
const SEA := Color("16465b")
const EDGE := Color("68e2d1")
const ROPE := Color("c48657")
const PINE := Color("5d3850")
const GOLD := Color("ffcf76")
const LIGHT := Color("fff7cc")
const CORAL := Color("f9514b")

var _tiles := {}
var _img: Image
var _offset := Vector2i.ZERO
var _rand := RandomNumberGenerator.new()


func _p(x: int, y: int, w: int, h: int, color: Color) -> void:
	if w > 0 and h > 0:
		_img.fill_rect(Rect2i(x + _offset.x, y + _offset.y, w, h), color)


func _roll(a: int, b: int) -> int:
	return _rand.randi_range(a, b)


func platform(c: Node2D, x: int, y: int, w: int, kind: String, seed_id: int, t: float) -> void:
	if x + w < -4 or x > 484 or w < 1:
		return
	# Lifts move in both axes, so their texture key must not depend on position.
	var h := 252 - y if kind == "rock" or kind == "pier" else 15
	var key := "%s/%d/%d/%d" % [kind, seed_id, w, h]
	if not _tiles.has(key):
		_offset = Vector2i(0, 20)
		_img = Image.create(w, h + _offset.y, false, Image.FORMAT_RGBA8)
		_img.fill(Color.TRANSPARENT)
		_rand.seed = absi(seed_id * 7717 + 6719 + w * 29)
		if kind == "rock":
			_cliff(w, h)
		else:
			_jetty(w, h, kind)
		_tiles[key] = ImageTexture.create_from_image(_img)
	c.draw_texture(_tiles[key], Vector2(x, y - 20))
	if kind == "lift":
		var light := LIGHT if sin(t * 4.2) > -0.4 else CORAL
		for px in [x + 3, x + w - 5]:
			c.draw_rect(Rect2(px, y + 4, 2, 2), light)


func _cliff(w: int, h: int) -> void:
	# Broken basalt faces. Below the lip, the cliff shades into dark water.
	var depth := 3
	var left := 2
	var right := w - 1
	while depth < h:
		var band := _roll(12, 21)
		left = clampi(left + _roll(-3, 4), 0, mini(7, w / 6))
		right = clampi(right + _roll(-4, 3), w - mini(8, w / 6), w)
		_p(left, depth, right - left, band + 2, INK)
		var bx := left + 1
		var last := right - 1
		while bx < last - 3:
			var width := mini(_roll(12, 29), last - bx)
			if last - bx - width < 7:
				width = last - bx
			var high := band - _roll(0, 3)
			var by := depth + _roll(0, 2)
			var digit := _roll(0, 2)
			var body: Color = [Color("1e2b4b"), Color("192241"), Color("253354")][digit]
			var face: Color = [Color("34486c"), Color("2a3b5f"), Color("344565")][digit]
			var rim := Color("406982")
			if depth > 26:
				body = [Color("101b36"), Color("101932"), Color("151e3d")][digit]
				face = [Color("1b2949"), Color("1d2a48"), Color("1e3051")][digit]
				rim = Color("2a405f")
			var x0 := bx + _roll(0, 2)
			var ww := width - (x0 - bx) - 1
			var ledge := _roll(2, 4)
			_p(x0 + 2, by, ww - 4, high, body)
			_p(x0, by + ledge, ww, high - ledge - 3, body)
			_p(x0 + 1, by + 1, ww - 4, 3, face)
			_p(x0 + 2, by, maxi(2, ww - 8), 1, rim)
			_p(x0, by + ledge, 3, high - ledge - 5, face)
			_p(x0 + 3, by + 4, ww / 3, 2, face)
			_p(x0 + ww - 4, by + high - 5, 4, 3, INK)
			_p(x0 + ww - 3, by + 3, 3, high / 2, SLATE)
			if _roll(0, 1) == 0:
				_p(x0 + 4, by + 7, 2, 1, face)
				_p(x0 + 7, by + 6, 1, 1, face)
			bx += width
		depth += band
	for i in range(w / 11):
		var xx := _roll(4, w - 6)
		var yy := _roll(10, h - 3)
		_p(xx, yy, _roll(1, 5), 1, INK)
		if yy > 48:
			_p(xx - 1, yy + 1, 2, 1, SEA)
	# Overhang with a continuous moonlit top, sparse moss and tufts of grass.
	_p(0, 0, w, 8, INK)
	var u := 0
	while u < w:
		var length := mini(w - u, _roll(7, 18))
		var dh := _roll(4, 7)
		_p(u, 1, length - 1, dh, Color("296574"))
		_p(u + 1, 2, length - 3, 2, Color("438789"))
		_p(u + 1, dh - 1, length - 2, 2, Color("1f3958"))
		_p(u, 1, length - 2, 1, Color("69c3b3"))
		_p(u + 2, 2, 3, 1, Color("58a99c"))
		if length >= 11 and _roll(0, 2) != 0:
			_p(u + 3, dh, 2, _roll(3, 7), Color("1c535f"))
			_p(u + 5, dh, 1, 3, Color("2c786e"))
			_p(u + 9, dh, 1, _roll(1, 4), Color("1b5361"))
		u += length
	_p(0, 0, w, 1, Color("a8ebd6"))
	_p(0, 1, 1, 2, EDGE)
	_p(w - 1, 1, 1, 2, EDGE)
	for i in range(maxi(w / 26, 1)):
		var pos := _roll(3, w - 5)
		_p(pos - 1, -1, 5, 1, Color("397b77"))
		_p(pos, -3, 1, 2, Color("599d82"))
		_p(pos - 1, -4, 1, 2, Color("397b77"))
		_p(pos + 2, -2, 1, 2, EDGE)
		_p(pos + 3, -3, 1, 1, EDGE)
		if _roll(0, 3) == 1:
			_p(pos, -4, 2, 1, GOLD)
			_p(pos + 1, -5, 1, 1, LIGHT)


func _jetty(w: int, h: int, kind: String) -> void:
	if kind == "pier":
		var count := maxi(1, roundi((w - 15) / 39.0))
		var prev := -1
		for j in range(count + 1):
			var q := 7 + roundi((w - 15) * float(j) / count)
			if prev >= 0:
				# Hanging rope and diagonal braces.
				for i in range(q - prev):
					var d := i * 1.0 / (q - prev)
					var k := -10 + roundi(21.0 * d * (1.0 - d))
					_p(prev + i, k, 1, 2, INK)
					_p(prev + i, k, 1, 1, Color("916251"))
					var ty := 7 + roundi(17.0 * d)
					_p(prev + i, ty, 1, 6, INK)
					_p(prev + i, ty, 1, 3, Color("4c3348"))
					_p(prev + i, ty, 1, 1, Color("754657"))
			prev = q
			_p(q - 3, -13, 7, h + 13, INK)
			_p(q - 2, -13, 5, h + 13, Color("3b2c45"))
			_p(q - 2, -12, 2, h + 12, Color("764252"))
			_p(q - 2, 9, 4, 3, Color("301e36"))
			_p(q - 3, -14, 6, 1, GOLD)
			_p(q - 3, -13, 6, 1, ROPE)
			for ty in [-11, -9, 16, 18, 20]:
				_p(q - 4, ty, 9, 2, INK)
				_p(q - 3, ty, 7, 1, ROPE if ty < 0 else PINE)
				_p(q - 3, ty, 3, 1, GOLD if ty < 0 else ROPE)
			for i in range(6):
				_p(q + _roll(-2, 1), _roll(22, h), 1, _roll(1, 9), SLATE)
			_p(q - 3, h - 17, 7, 17, INK)
			_p(q - 3, h - 16, 1, 16, SEA)
	_p(0, 0, w, 8, INK)
	_p(0, 1, w, 2, ROPE)
	_p(1, 3, w - 2, 3, Color("835057"))
	_p(0, 0, w, 1, GOLD)
	var u := 0
	while u < w:
		var span := mini(w - u, _roll(9, 16))
		_p(u, 0, 1, 5, PINE)
		_p(u + 1, 0, span - 2, 1, LIGHT)
		_p(u + 2, 1, 1, 1, PINE)
		_p(u + 3, 2, span / 2, 1, Color("a7614b"))
		_p(u + 4, 4, span - 5, 1, PINE)
		u += span
	if kind == "lift":
		_p(3, 7, w - 6, 5, INK)
		_p(5, 8, w - 10, 2, CORAL)
		_p(7, 10, w - 14, 1, PINE)
		for k in range(8, w - 8, 10):
			_p(k, 8, 4, 2, LIGHT)
		for px in [1, w - 7]:
			_p(px, 2, 6, 6, INK)
			_p(px + 1, 3, 4, 4, CORAL)
	else:
		for px in range(5, w - 3, 17):
			_p(px, 4, 3, 5, INK)
			_p(px, 4, 2, 3, PINE)
			_p(px, 4, 1, 1, ROPE)

func tower(c: Node2D, x: int, y: int, lit: bool, t: float) -> void:
	if x < -70 or x > 550:
		return
	var key := "tower_%s" % lit
	if not _tiles.has(key):
		_offset = Vector2i(39, 128)
		_img = Image.create(78, 130, false, Image.FORMAT_RGBA8)
		_img.fill(Color.TRANSPARENT)
		_beacon(lit)
		_tiles[key] = ImageTexture.create_from_image(_img)
	c.draw_texture(_tiles[key], Vector2(x - 39, y - 128))
	if lit:
		for i in range(4):
			c.draw_circle(Vector2(x, y - 92), 10 + 6 * i + roundf(sin(t * 3.6)), Color(1.0, 0.75, 0.27, 0.09))
		c.draw_rect(Rect2(x - 2, y - 96, 5, 8), LIGHT)
	else:
		c.draw_rect(Rect2(x - 1, y - 93, 3, 2), Color("a5c5cd") if sin(t * 3.0) > 0.75 else Color("52769a"))


func _beacon(lit: bool) -> void:
	# Circular masonry, stepped taper and two red belts.
	var snow := [Color("fffae2"), Color("e1e2d7"), Color("a2b4ca"), Color("626687"), Color("3b4068")]
	var red := [Color("ffad78"), Color("eb5e48"), Color("b23746"), Color("762c46"), Color("4e2440")]
	for i in range(80):
		var yy := i - 80
		var r := 14 + i / 8
		var stripe := (i >= 14 and i <= 26) or (i >= 47 and i <= 60)
		var col := red if stripe else snow
		_p(-r - 2, yy, r * 2 + 5, 1, INK)
		_p(-r, yy, r * 2 + 1, 1, col[4])
		_p(-r, yy, r * 2 - 3, 1, col[3])
		_p(-r, yy, r + r / 2, 1, col[2])
		_p(-r, yy, r + 1, 1, col[1])
		_p(-r, yy, 3, 1, col[0])
		if i == 14 or i == 47 or i == 27 or i == 61:
			_p(-r, yy, 2 * r, 1, Color("64364b"))
	for v in [Vector2i(-15, -41), Vector2i(-11, -38), Vector2i(8, -70), Vector2i(-20, -13), Vector2i(-15, -11), Vector2i(12, -16), Vector2i(14, -5)]:
		_p(v.x, v.y, 4, 2, Color("93a5bd") if v.x < 0 else Color("474c71"))
	# Recessed windows and cast-iron lintels.
	for v in [Vector2i(-4,-61), Vector2i(3,-48), Vector2i(-9,-31)]:
		_p(v.x - 3, v.y - 1, 7, 9, Color("382746"))
		_p(v.x - 2, v.y, 5, 7, INK)
		_p(v.x - 1, v.y + 1, 3, 5, GOLD if lit else Color("5594ac"))
		_p(v.x - 1, v.y + 1, 1, 3, LIGHT if lit else Color("9ce7db"))
		_p(v.x - 3, v.y + 3, 7, 1, SLATE)
		_p(v.x - 4, v.y + 7, 9, 2, INK)
		_p(v.x - 4, v.y + 7, 4, 1, Color("5e647c"))
	# Plinth, door and brass porthole.
	_p(-27, -6, 55, 6, INK)
	_p(-26, -5, 53, 4, SLATE)
	_p(-26, -5, 25, 1, Color("667b92"))
	for d in [-22, -13, 12, 21]:
		_p(d, -5, 1, 4, INK)
	_p(-8, -16, 17, 16, INK)
	_p(-6, -19, 13, 3, INK)
	_p(-4, -20, 9, 1, INK)
	_p(-6, -15, 13, 13, SEA)
	_p(-4, -17, 9, 3, SEA)
	_p(-5, -14, 1, 12, Color("3e8592"))
	_p(-4, -14, 9, 1, Color("6995a2"))
	_p(-2, -13, 5, 5, INK)
	_p(-1, -12, 3, 3, GOLD)
	_p(3, -7, 2, 2, GOLD)
	_p(-10, -2, 21, 2, Color("62768c"))
	_p(-10, -2, 13, 1, snow[1])
	# Brackets, gallery and lantern housing.
	for k in range(5):
		var r := 20 - k
		_p(-r, -79 + k, 2 * r + 1, 1, INK)
		_p(-r + 1, -79 + k, r + 4, 1, Color("324260"))
	_p(-22, -83, 45, 4, INK)
	_p(-22, -83, 44, 1, Color("7193a2"))
	_p(-20, -81, 26, 1, SEA)
	_p(-13, -102, 27, 19, INK)
	_p(-11, -100, 23, 16, Color("bd563f") if lit else Color("24547c"))
	_p(-6, -100, 13, 16, GOLD if lit else Color("30678b"))
	_p(-10, -99, 1, 11, LIGHT if lit else Color("65a4ba"))
	_p(-8, -98, 1, 4, snow[0] if lit else Color("619abb"))
	_p(-4, -96, 9, 9, LIGHT if lit else SLATE)
	_p(-3, -98, 7, 13, LIGHT if lit else SLATE)
	_p(-5, -85, 11, 2, INK)
	for xx in [-6, 6]:
		_p(xx, -100, 1, 16, Color("2e2843"))
	for xx in [-20, -15, -10, 10, 15, 20]:
		_p(xx, -88, 1, 5, INK)
	_p(-21, -88, 43, 1, INK)
	_p(-21, -89, 15, 1, Color("7692a2"))
	# Faceted scarlet roof and lightning rod.
	_p(-17, -103, 35, 3, INK)
	for j in range(6):
		var radius := 3 + 2 * j
		_p(-radius - 2, -115 + 2 * j, 2 * radius + 5, 3, INK)
		_p(-radius + 2, -115 + 2 * j, 2 * radius - 3, 1, red[3])
		_p(-radius + 2, -115 + 2 * j, radius - 2, 1, red[2])
		_p(-radius, -114 + 2 * j, 2 * radius + 1, 2, red[3])
		_p(-radius, -114 + 2 * j, radius + j, 2, red[2])
		_p(-radius, -114 + 2 * j, radius, 2, red[1])
		_p(-radius, -114 + 2 * j, 3, 2, red[0])
	_p(-16, -103, 32, 1, red[2])
	_p(-16, -103, 15, 1, red[0])
	_p(-1, -125, 3, 11, INK)
	_p(-1, -124, 1, 8, ROPE)
	_p(-2, -117, 5, 3, INK)
	_p(-1, -117, 2, 2, GOLD)
	_p(-1, -126, 3, 2, GOLD)
	_p(-10, -123, 9, 4, CORAL)
	_p(-14, -122, 8, 4, red[2])
	_p(-16, -122, 3, 1, red[2])
	_p(-16, -119, 3, 1, red[2])
