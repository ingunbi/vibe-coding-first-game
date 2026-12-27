extends RefCounted

# 구름과 마을은 서로 다른 속도로 흐른다. 좌표는 960 × 540 기준이다.
# 변화가 없는 마을과 구름의 그림은 첫 프레임에 한 번 그려 둔다.
class Postcard extends Node2D:
	var render: Callable

	func _draw() -> void:
		render.call(self)


var _sheet: SubViewport
var _stamps_ready := false
var _c: Node2D
var _clouds: Array[PackedVector2Array] = []
var _fills: Array[ArrayMesh] = []
var _sunlight: GradientTexture2D

func paint(c: Node2D, distance: float, t: float) -> void:
	_c = c
	if _clouds.is_empty():
		_prepare()
	if not is_instance_valid(_sheet):
		_stamps_ready = false
		_sheet = SubViewport.new()
		_sheet.size = Vector2i(3200, 1176)
		_sheet.disable_3d = true
		_sheet.transparent_bg = true
		_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
		var art := Postcard.new()
		art.scale = Vector2(2,2)
		art.render = _bake
		_sheet.add_child(art)
		c.add_child.call_deferred(_sheet)
	_sky()
	_weather(distance, t)
	_horizon(distance, t)
	_village(distance, t)
	_surf(distance, t)
	_c.draw_set_transform(Vector2.ZERO)


func _bake(brush: Node2D) -> void:
	var original := _c
	_c = brush
	for i in 4:
		_block(262 + (i%2)*528, 130 + floori(i/2.0)*221, i)
	for i in 12:
		_wood(i*131.0, 512 + sin(i*1.72)*15.0, i)
	# 화면 밖으로 이어지는 언덕도 양쪽 끝에 그린다.
	_wood(1572.0, 512.0, 0)
	_wood(1703.0, 512 + sin(1.72)*15.0, 1)
	_wood(-131.0, 512 + sin(11*1.72)*15.0, 11)
	_c = original
	_stamps_ready = true


func _stamp(source: Rect2, dest: Rect2) -> void:
	var region := Rect2(source.position * 2.0, source.size * 2.0)
	_c.draw_texture_rect_region(_sheet.get_texture(), dest, region)


func _at(x: float, y: float, size := 1.0, angle := 0.0) -> void:
	_c.draw_set_transform(Vector2(x, y), angle, Vector2.ONE * size)


func _dot(x: float, y: float, radius: float, color: Color) -> void:
	_c.draw_circle(Vector2(x, y), radius, color, true, -1.0, true)


func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
	_c.draw_rect(Rect2(x, y, w, h), color)


func _line(x: float, y: float, u: float, v: float, color: Color, width := 1.0) -> void:
	_c.draw_line(Vector2(x, y), Vector2(u, v), color, width, true)


func _shape(points: Array, color: Color, rim := 0.0) -> void:
	var path := PackedVector2Array()
	for i in range(0, points.size(), 2):
		path.append(Vector2(points[i], points[i+1]))
	_c.draw_colored_polygon(path, color)
	if rim > 0:
		path.append(path[0])
		_c.draw_polyline(path, color, rim, true)


func _wash(points: Array, colors: Array) -> void:
	var path := PackedVector2Array()
	for i in range(0, points.size(), 2):
		path.append(Vector2(points[i], points[i+1]))
	_c.draw_polygon(path, PackedColorArray(colors))


func _prepare() -> void:
	var light := Gradient.new()
	light.offsets = PackedFloat32Array([0.0, 0.22, 0.53, 1.0])
	light.colors = PackedColorArray([Color("fff9bdca"), Color("fff2a57e"), Color("fff1af33"), Color("fff1af00")])
	_sunlight = GradientTexture2D.new()
	_sunlight.gradient = light
	_sunlight.fill = GradientTexture2D.FILL_RADIAL
	_sunlight.fill_from = Vector2(0.5, 0.5)
	_sunlight.fill_to = Vector2(0.5, 1)
	_sunlight.width = 256
	_sunlight.height = 256
	# 봉우리의 높이와 구름 밑면에 드리운 그림자를 한 번만 계산한다.
	for n in 4:
		var outline := PackedVector2Array()
		var lobes := [
			Vector3(-90, 12, 7), Vector3(-75, 15, 13), Vector3(-52, 26, 22 + n * 3),
			Vector3(-26 + n*12, 39, 66 - 7*n), Vector3(11, 31, 39 - n*2),
			Vector3(43, 28, 20 + n*3), Vector3(66, 16, 13), Vector3(85, 23, 5)
		]
		for x in range(-102, 109, 2):
			var h := 0.0
			for p: Vector3 in lobes:
				var k := (x - p.x) / p.y
				if absf(k) < 1:
					h = maxf(h, p.z * sqrt(1.0 - k*k))
			outline.append(Vector2(x, -h * 0.8))
		outline.append_array(PackedVector2Array([Vector2(63, 3), Vector2(25, 4), Vector2(7, 8), Vector2(-41, 6), Vector2(-65, 3)]))
		_clouds.append(outline)
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = outline
		data[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(outline)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		_fills.append(mesh)


func _sky() -> void:
	_at(0, 0)
	var a := Color("4db2cf")
	var b := Color("92dcd9")
	var d := Color("ffedc3")
	_wash([0,0,960,0,960,236,0,236], [a,Color("66c6d7"),Color("bce6d7"),b])
	_wash([0,236,960,236,960,465,0,465], [b,Color("bce6d7"),d,Color("f9efca")])
	_box(0, 464, 960, 77, d)
	_c.draw_texture_rect(_sunlight, Rect2(392, -218, 684, 684), false)
	var g := Color("fffad01f")
	var z := Color("ffeb9c00")
	_wash([712,94,748,118,262,462,70,462], [g,g,z,z])
	_wash([713,102,738,126,401,462,341,462], [g,g,z,z])
	_wash([729,118,760,120,702,458,591,458], [g,g,z,z])
	_dot(734,124,67,Color("fff6b338"))
	_dot(734,124,51,Color("fff8ca68"))
	_dot(734,124,43,Color("fffbd6"))
	_c.draw_arc(Vector2(734,124), 57, -2.8, -0.36, 40, Color("fffedc89"), 1.1, true)


func _cloud(x: float, y: float, scale: float, n: int, weight: float) -> void:
	if x < -122 * scale or x > 960 + 122 * scale:
		return
	var outline := _clouds[n]
	var shadow := Color("c6e1dc", weight)
	var body := Color("fffae6", weight)
	var glow := Color("fffddc", weight)
	_at(x-5*scale, y+7*scale, scale)
	_c.draw_mesh(_fills[n], null, Transform2D.IDENTITY, shadow)
	_at(x, y, scale)
	_c.draw_mesh(_fills[n], null, Transform2D.IDENTITY, body)
	_c.draw_polyline(outline.slice(1, 102), glow, 1.6, true)
	_shape([-94,0,-71,-5,-44,-3,-31,-13,-21,-12,-9,-6,22,-4,37,-1,80,0,9,6,-47,4], Color("c4e2df", 0.45*weight))
	_line(-110, 1, -52, 1, glow, 1.5)
	_line(54, -1, 115, -1, body, 1.5)
	_line(-65, 9, -16, 9, body, 1.5)
	_line(35, 7, 68, 7, glow, 1.5)


func _weather(distance: float, t: float) -> void:
	# 구름이 화면 밖으로 나가면 반대편에서 다시 들어온다.
	for i in 14:
		var x := fposmod(317.0*i + 211.0 - distance * 0.034 - t*2, 1140.0)-90
		var y := 32.0 + fposmod(115.0*i, 290.0)
		_at(x,y,1.0,-0.027)
		_shape([-60,1,0,-1,56,0,17,1], Color("fffde442"))
		_line(22,4,42,4,Color("fffde481"))
	for p: Vector4 in [
		Vector4(55,170,1.65,0), Vector4(370,96,0.77,3), Vector4(597,162,0.53,2),
		Vector4(941,182,1.26,1), Vector4(1170,102,1.17,2), Vector4(1425,166,0.75,3)
	]:
		var x := fposmod(p.x - distance*0.075 - 3.2*t + 211, 1630.0)-211
		_cloud(x, p.y, p.z, int(p.w), 0.82)
	for p: Vector4 in [
		Vector4(195,307,0.62,2), Vector4(500,264,0.85,3), Vector4(818,316,1.05,1),
		Vector4(1020,271,1.43,1), Vector4(1210,313,0.93,0)
	]:
		var x := fposmod(p.x - distance*0.115 - t*4.5 + 178, 1345.0)-178
		_cloud(x, p.y, p.z, int(p.w), 0.60)
	_at(0,0)
	for i in 24:
		var x := fposmod(79.0*i - distance*0.09 + 10, 1006.0)-20
		var y := 58.0 + fposmod(i*113.0, 286.0) + 2 * sin(t+i)
		var k := sin(t*1.7+i*3.7) * 0.5 + 0.5
		_dot(x, y, 0.7+k, Color("fffcdc", 0.19+k*0.57))
		if i % 4 == 1:
			_line(x-3*k, y, x+3*k, y, Color("fffedead"), 1.1)
			_line(x, y-4.5*k, x, y+4.5*k, Color("fffedead"), 1.1)


func _horizon(distance: float, t: float) -> void:
	for i in 11:
		var x := fposmod(i*182.0 - 120 - distance*0.055 + 248, 2002.0)-248
		var h := 1.0 + 0.32 * sin(5*i+1.3)
		_at(x, 455, h)
		_shape([-183,11,-130,-18,-115,-26,-89,-37,-81,-47,-66,-46,-46,-67,-32,-70,-9,-93,0,-95,24,-68,37,-62,47,-69,59,-60,77,-38,93,-38,121,-11,150,11],Color("adcdcb"))
		_shape([-107,4,-53,-28,-40,-54,-20,-54,-9,-88,0,-95,24,-68,37,-62,48,-47,53,-50,59,-60,77,-38,93,-38,139,4],Color("d6debf"))
		_shape([-36,-68,-9,-93,0,-95,24,-68,9,-74,6,-71,-4,-82,-15,-74,-13,-81],Color("fff9d9"))
		_shape([36,-61,47,-69,59,-60,64,-53,49,-63,44,-59],Color("fff5d5"))
	for i in 7:
		var x := fposmod(i*207.0 - distance*0.086 + 220, 1449.0)-220
		_cloud(x, 397.0 + 24*sin(i*7.9), 1.27, i%4, 0.82)
	for i in 3:
		var x := fposmod(250.0 + i*542 - distance*0.108 + 125, 1626.0)-125
		var y := 349 + sin(i*3.8+0.4)*16 + 1.5*sin(t*0.7+i)
		var size := [0.72, 0.49, 0.87]
		_islet(x, y, size[i])
		_cloud(x-41, y+32, 0.46, i+1, 0.76)
	# 산기슭의 나무들
	if not _stamps_ready:
		for i in 12:
			var x := fposmod(i*131.0 - distance*0.17 + 260, 1572.0)-260
			_wood(x,456 + sin(i*1.72)*15.0,i)
	else:
		_at(0,0)
		var shift := fposmod(distance*0.17,1572.0)
		for side in 2:
			_stamp(Rect2(0,452,1572,129),Rect2(side * 1572 - shift,396,1572,129))


func _wood(x: float, y: float, i: int) -> void:
	_at(x,y)
	_shape([-185,65,-146,25,-90,-5,-67,-6,-20,-28,2,-29,62,-16,85,-8,163,49,165,73],Color("92c0b0"))
	for n in 12:
		var u := n*13.0 - 81
		var v := absf(u)*0.34 - 27
		var h := 11.0+10.0*sin(n*5+i*11)
		_shape([u-7,v+6,u,v-h,u+7,v+5],Color("92c0b0"))


func _islet(x: float, y: float, size: float) -> void:
	_at(x,y,size)
	_shape([-74,0,-34,-9,3,-6,68,0,59,20,43,25,25,49,13,48,4,59,-21,40,-33,38,-41,22,-58,16], Color("99bdb8"))
	_shape([-19,5,65,2,49,16,35,18,24,33,14,26,4,54,-7,36,-1,22,-15,28],Color("c6ccac"))
	_line(-21,7,-21,56,Color("e8f7dcaf"),3)
	_line(-17,7,-17,67,Color("fffbe3d3"),1.6)
	_shape([-75,1,-60,-5,-23,-9,-13,-14,29,-10,66,-6,69,1,54,4,29,2,-21,7,-62,4],Color("9fc392"))
	for u: float in [-52,-44,-29,36,43]:
		var h := 26 + 9 * sin(u)
		_shape([u-6,-3,u,-h,u+6,-2],Color("75a8a0"))
	_box(-21,-26,32,19,Color("f5edc6"))
	_box(-21,-26,10,19,Color("d9d5b4"))
	_shape([-26,-24,-15,-35,6,-35,16,-24], Color("dd9978"))
	_box(-11,-16,5,9,Color("99ae9f"))
	_box(11,-42,13,35,Color("fff5d8"))
	_box(11,-42,4,35,Color("c8c9ad"))
	_box(15,-35,4,8,Color("88aaa1"))
	_shape([6,-42,17,-63,29,-42],Color("ca8879"))
	_line(17,-60,17,-75,Color("8eb4a6"),1.4)
	_shape([17,-75,36,-71,17,-67],Color("e79d75"))
	for n in 3:
		var u := 78+n*14.0
		var v := -48 - 14*sin(n*4.2)
		_line(u-6,v-3,u,v,Color("75a9a1"),1.8)
		_line(u,v,u+6,v-5,Color("75a9a1"),1.8)


func _village(distance: float, t: float) -> void:
	for i in 4:
		var x := fposmod(96 + 411*i - distance*0.275 + 310.0, 1644.0)-310
		if x > 1220 or x < -255:
			continue
		var y := 478.0 + float([0.0,20.0,-5.0,11.0][i])
		if _stamps_ready:
			_at(0,0)
			_stamp(Rect2((i%2)*528,floori(i/2.0)*221,524,207),Rect2(x-262,y-130,524,207))
		else:
			_block(x,y,i)
		if i == 0:
			_blades(x,y,t)
	_at(0,0)
	_wash([0,305,960,305,960,500,0,500], [Color("fff3ce00"),Color("fff3ce00"),Color("fff3ce12"),Color("fff3ce12")])


func _block(x: float, y: float, i: int) -> void:
	_at(x, y)
	_shape([-306,75,-161,-3,-118,-12,-51,-19,3,-29,61,-20,101,-12,200,18,270,80],Color("77acab"))
	for n in 26:
		var u := n*16.0-188
		var v := absf(u)*0.25-12+6*sin(n*3.2+i)
		_dot(u,v,12+10*absf(sin(7.75*n)),Color("649997"))
	for n in 10:
		var u := n*43.0 - 191
		var v := absf(u)*0.22-3
		_house(x+u, y+v, 0.68 + 0.23*sin(n*2.0+i), n+i)
	_at(x, y)
	_shape([-282,76,-158,14,-83,-12,-20,-20,33,-13,100,-6,180,10,248,75], Color("91b96f"))
	for n in 10:
		var u := n*39.0-163
		var v := absf(u)*0.21+3
		_tree(x+u,y+v,0.9 + 0.26*sin(n*8.12+i))
	if i%2 == 0:
		if i == 2:
			_clock(x,y)
		else:
			_mill(x,y)
	else:
		_house(x,y,1.26,3)
	for n in 7:
		var u := n*61.0 - 184
		if absf(u)<41 and i%2 == 0:
			continue
		var v := absf(u)*0.16+9+5*sin(n*3.9)
		_house(x+u, y+v, 1+0.25*cos(n*8.0+i), n+2*i)
	_at(x,y)
	_shape([-256,72,-127,21,-52,9,-6,4,57,11,141,24,241,66],Color("6d9f78"))
	for n in 17:
		var u := n*23.0 - 185
		var v := absf(u)*0.16+18+6*cos(n*3.5+i)
		_dot(u,v,15,Color("487f77"))
		_dot(u+3,v-3,12,Color("679960"))
		_dot(u+5,v-8,6,Color("95b665"))


func _house(x: float, y: float, s: float, n: int) -> void:
	_at(x,y,s)
	var roof: Color = [Color("d56949"),Color("d97953"),Color("508f96"),Color("ba5445")][n%4]
	_box(-22,-24,44,24,Color("e7bc89"))
	_box(8,-39,5,13,Color("bd805c"))
	_box(7,-40,7,3,Color("ffd7a0"))
	_box(-22,-23,44,4,Color("c59977"))
	_shape([-19,-37,10,-37,25,-22,-27,-22],roof,0.8)
	_line(-19,-37,10,-37,Color("ffce8d"),2)
	_shape([-6,0,-6,-22,8,-35,22,-22,22,0],Color("fff0bc"),0.7)
	_line(-9,-21,8,-37,Color("8d5143"),2.8)
	_line(8,-37,25,-21,Color("975048"),2.8)
	_dot(8,-23,3,Color("748583"))
	_box(4,-13,7,13,Color("8f7761"))
	for u: int in [-18,-11,-3,14]:
		_box(u,-15,4,7,Color("5e8182"))
		_line(u-1,-8,u+5,-8,Color("fff2c9"),1.1)


func _tree(x: float, y: float, size: float) -> void:
	_at(x,y,size)
	_line(0,0,0,-31,Color("805c46"),2.4)
	_shape([-7,-12,-9,-24,-6,-39,-2,-51,1,-54,6,-43,9,-29,8,-20,5,-11,1,-8],Color("3f796a"),1.3)
	_shape([0,-13,-1,-40,1,-54,6,-43,9,-29,8,-20,5,-11],Color("7fa257"),1.0)
	_line(3,-46,6,-32,Color("aed06d"),2.4)


func _clock(x: float, y: float) -> void:
	_at(x,y)
	_box(-19,-68,36,73,Color("fff0c4"))
	_box(-19,-68,10,73,Color("b29375"))
	_box(-19,-68,36,5,Color("cf9a74"))
	_box(-21,-39,41,4,Color("b06a50"))
	_box(-21,-38,41,1,Color("ffd185"))
	_box(-22,-70,43,4,Color("8e5140"))
	_shape([-24,-70,-11,-84,-2,-103,6,-86,22,-70], Color("a24b45"),1)
	_shape([-8,-70,-2,-103,6,-86,22,-70],Color("df6847"))
	_line(-2,-101,-2,-118,Color("684b44"),1.6)
	_shape([-2,-118,7,-117,19,-119,15,-114,21,-111,7,-110,-2,-111],Color("ec6c43"))
	_dot(-2,-102,3,Color("ffd379"))
	_dot(4,-52,10.8,Color("976848"))
	_dot(4,-52,9,Color("fff6ce"))
	_line(4,-58,4,-52,Color("4d6464"),1.8)
	_line(4,-52,9,-49,Color("4d6464"),1.8)
	for u: int in [-4,4,12]:
		_dot(u,-27,2.4,Color("476a69"))
		_box(u-2.4,-27,4.8,8,Color("476a69"))
	_dot(4,-7,7,Color("996349"))
	_box(-3,-7,14,12,Color("996349"))
	for j in [-1,1]:
		for i in 8:
			var u: float = j*(18+i*10)
			var v := -42.0 + 0.5*i + 11.0*sin(PI*i/8)
			var w := -42.0 + 0.5*(i+1) + 11.0*sin(PI*(i+1)/8)
			_line(u,v,u+j*10,w,Color("8c755c"))
			var color: Color = [Color("f2664e"),Color("ffda7a"),Color("fff2d0")][i%3]
			_shape([u,v,u+j*7,lerpf(v,w,0.7),u+j*3.5+1.2*sin(i),v+9],color,0.75)


func _mill(x: float, y: float) -> void:
	_at(x,y)
	_shape([-23,7,-14,-58,14,-58,23,7],Color("c6a782"))
	_shape([-9,7,-4,-58,14,-58,23,7],Color("fff0c4"))
	_dot(5,-11,6,Color("885e44"))
	_box(-1,-11,12,17,Color("885e44"))
	_box(2,-34,6,9,Color("537577"))
	_dot(0,-59,16,Color("cb5846"))
	_box(-20,-60,40,4,Color("994d3d"))
	_box(-20,-56,40,2,Color("ffbb6a"))


func _blades(x: float, y: float, t: float) -> void:
	for i in 4:
		_at(x,y-60,1.0,i*PI*0.5-0.7+t*0.43)
		_shape([7,0,43,0,43,10,18,8],Color("fff7dc"),1)
		for u: int in [18,26,34,42]:
			_line(u,0,u,9,Color("cb936b"),1.3)
		_line(0,0,44,0,Color("875744"),3.3)
		_line(17,8,44,10,Color("ae805d"),1.4)
	_at(x,y)
	_dot(0,-60,5,Color("935444"))
	_dot(0,-60,2.5,Color("f7c673"))


func _surf(distance: float, t: float) -> void:
	_at(0,0)
	_box(0,521,960,25,Color("fff9de"))
	for i in 36:
		var u := fposmod(i*29.0-distance*0.58-t*4,1044.0)-42
		var v := 510.5+3*sin(i*1.9+t*0.73)
		var r := 23+4*cos(i*4.66)
		_dot(u,v+r,r,Color("fff9de"))
		if i % 3 == 0:
			_c.draw_arc(Vector2(u,v+r), r - 3.5, 4.18, 4.98, 10, Color("ffdc96"), 1.25, true)
	for i in 28:
		var u := fposmod(i*38.0-distance*0.82-t*7,1064.0)-51
		var v := 524+5*sin(i*2.09+t*0.98)
		_dot(u,v+27,27,Color("c3e5e0"))
		_dot(u+4,v+30,26,Color("e3efdf"))
