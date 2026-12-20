extends RefCounted

# Four maritime palettes, from nautical twilight into dawn.
const SKY := [
	[Color("080f29"),Color("19285a"),Color("454880"),Color("936596"),Color("efa08d")],
	[Color("09152c"),Color("14375a"),Color("346584"),Color("7f87a8"),Color("e59199")],
	[Color("171636"),Color("302b66"),Color("805582"),Color("cb7287"),Color("ffb97f")],
	[Color("245587"),Color("508bb1"),Color("c0a0b4"),Color("ffb286"),Color("ffe2a1")]
]
const SEA := [
	[Color("387fa0"),Color("183f68"),Color("091937")],
	[Color("47a4b1"),Color("174655"),Color("0b213d")],
	[Color("82669b"),Color("303d65"),Color("141c37")],
	[Color("f4b689"),Color("347997"),Color("163a5d")]
]
const HEIGHTS := [0, 56, 107, 139, 155]
const FAR := [Color("4d457b"),Color("345073"),Color("714364"),Color("996b89")]
const MID := [Color("2d3060"),Color("18395b"),Color("472c53"),Color("5d5475")]
const NEAR := [Color("111f41"),Color("0f2644"),Color("201e40"),Color("2e4260")]
const LEN := 640
const H := 154
const BANK := [
	[0,0,101,3], [5,-2,92,2], [9,-4,78,2], [14,-6,63,2],
	[20,-8,23,2], [26,-10,14,2], [29,-11,7,1], [39,-10,17,3],
	[44,-13,9,3], [47,-16,15,8], [50,-18,10,2], [55,-19,4,1],
	[62,-14,4,9], [66,-11,6,7], [72,-8,11,5], [81,-6,8,4],
	[89,-3,9,3], [107,1,12,1], [-9,2,6,1], [9,4,62,1], [36,6,47,1],
]
const CROWNS := [
	[46,-13,2,3], [47,-16,3,4], [50,-18,5,3], [55,-19,4,2],
	[59,-18,2,2], [26,-10,6,2], [29,-11,6,1], [20,-8,6,2],
	[10,-4,10,1], [0,0,12,1], [65,-11,5,1], [72,-8,9,1], [82,-6,5,1]
]
var _stars: Array[Vector3] = []
var _chop: Array[Vector4] = []
var _layers: Array = []
var _halos: Array = []
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	_rng.seed = 74852
	for i in range(146):
		_stars.append(Vector3(_rng.randi_range(1,478), _rng.randi_range(2,114), _rng.randf_range(0,TAU)))
	for i in range(198):
		_chop.append(Vector4(_rng.randi_range(0,479),_rng.randi_range(0,104),_rng.randi_range(1,14),_rng.randf_range(0,TAU)))
	# Cliffs traced once as horizontal runs of columns. Negative heights are open water.
	_layers = [
		_shelf([0,27,26,20,55,23,76,14,98,17,127,7,146,10,205,12,228,7,253,11,281,-4,343,-7,369,4,389,3,404,12,418,9,438,16,476,19,503,10,518,8,537,2,585,-9,610,12,640,27]),
		_shelf([0,23,18,18,31,17,37,10,55,12,64,8,87,7,104,0,120,-4,139,0,166,3,185,14,200,13,205,8,219,9,224,3,248,0,285,-13,374,-4,392,3,413,7,433,8,437,21,457,20,475,24,490,24,508,14,523,12,535,2,584,-9,605,11,640,23]),
		_shelf([0,19,12,16,28,14,36,9,47,8,50,3,72,2,91,-14,178,-10,205,3,218,4,224,3,226,0,239,-8,348,-11,389,-8,411,6,423,6,436,14,452,17,467,15,475,10,502,6,511,-1,545,-12,595,-5,615,14,640,19])
	]
	for r in [64,46,33,25,21,19]:
		var slices: Array[Rect2] = []
		var y: int = -r
		while y <= r:
			var span := int(sqrt(float(r*r-y*y)))
			var h := 2 if r>29 else 1
			slices.append(Rect2(-span, y, span*2+1, h))
			y += h
		_halos.append(slices)

func _shelf(profile: Array) -> Array[Vector3i]:
	var runs: Array[Vector3i] = []
	var block := 0
	var x := 0
	var roughness := 0
	while x < LEN:
		while x >= profile[block+2]:
			block += 2
		var a := inverse_lerp(float(profile[block]),float(profile[block+2]),x)
		var h := lerpf(profile[block+1],profile[block+3],a)
		roughness = clampi(roughness+_rng.randi_range(-2,2),-3,3)
		var w := mini(_rng.randi_range(2,6),LEN-x)
		var height := roundi(h)+roughness
		if height>0:
			runs.append(Vector3i(x,w,height))
		x += w
	return runs

func _bar(c: Node2D, x: int, y: int, w: int, h: int, ink: Color) -> void:
	if x < 480 and x+w > 0:
		c.draw_rect(Rect2(x,y,w,h), ink)

func draw(canvas: Node2D, camera_x: float, t: float, stage: int, victory: bool) -> void:
	var k := 3 if victory else clampi(stage,0,2)
	var moon := Vector2(324-roundi(camera_x*0.005),63-k*3)
	_sky(canvas, k, moon, t)
	_clouds(canvas, k, t, camera_x)
	_water(canvas, k, int(moon.x), t)
	_shores(canvas, k, camera_x,t)
	_cutter(canvas, posmod(355+roundi(t*1.9-camera_x*0.038)+50,580)-50, H+17+roundi(sin(t*2.1)), t, k)
	_gulls(canvas, t, camera_x, k)

func _sky(c: Node2D, k: int, moon: Vector2, t: float) -> void:
	var p: Array = SKY[k]
	for i in 4:
		for y in range(HEIGHTS[i],HEIGHTS[i+1],3):
			var u := inverse_lerp(HEIGHTS[i],HEIGHTS[i+1],y)
			var ink: Color = p[i]
			_bar(c,0,y,480,3,ink.lerp(p[i+1],u))
	if k < 3:
		for i in _stars.size():
			var v := _stars[i]
			var shine := (1.0+sin(t*(1.1+v.z*0.13)+v.z*3.0))*0.5
			var ink := Color(0.92,0.94,1.0,(0.2+0.76*shine)*(1.0-v.y*0.004))
			_bar(c,int(v.x),int(v.y),1,1,ink)
			if i%16==1 and shine>0.68:
				ink.a *= .65
				_bar(c,int(v.x)-1,int(v.y),3,1,ink)
				_bar(c,int(v.x),int(v.y)-2,1,5,ink)
		var age := fposmod(t+0.5,12.0)
		if age < 1.3:
			var u := roundi(138*age)
			var x := 249-u
			var y := 20+int(u/3.0)
			for j in 18:
				_bar(c,x+j*3,y-j,3,1,Color(.83,.95,1.,(1.0-j/18.0)*sin(PI*age/1.3)))
			_bar(c,x-1,y,3,2,Color(1.,1.,1.,sin(PI*age/1.3)))
	var disc := Color("fff4cf") if k<3 else Color("fff8c5")
	var bloom := Color("ffd89f") if k>1 else Color("b8d8ff")
	var alphas := [0.037,0.065,0.09,0.14,0.26,1.0]
	for j in _halos.size():
		var ink := Color(bloom,alphas[j]) if j<5 else disc
		for rect: Rect2 in _halos[j]:
			c.draw_rect(Rect2(moon+rect.position,rect.size),ink)
	if k<3:
		for a in [[-17,2,3,6],[-15,5,3,5],[-13,9,4,4],[-11,12,5,3],[-8,14,6,2],[-5,16,8,2],[-10,-4,5,3],[-7,-6,5,4],[-9,5,3,2],[3,11,5,3],[8,10,3,2],[7,-9,4,3]]:
			_bar(c,int(moon.x)+a[0],int(moon.y)+a[1],a[2],a[3],Color("fce3b8"))
		_bar(c,int(moon.x)-6,int(moon.y)-17,11,1,Color.WHITE)
		_bar(c,int(moon.x)-10,int(moon.y)-15,6,1,Color.WHITE)

func _clouds(c: Node2D,k: int,t: float,cam: float) -> void:
	for g in [[-12,59,1.15],[115,98,1.38],[252,89,0.79],[399,57,1.5],[14,127,1.9],[332,117,1.36],[505,104,1.16]]:
		var z: float = g[2]
		var x := posmod(g[0]-roundi((cam*0.024 + t*1.85)*z)+212,742)-212
		if x>479 or x+int(z*120)<0:
			continue
		var y: int = g[1]
		var flip: bool = y==57 or y==59 or y==98
		var sy := 0.66 if y<65 else (0.81 if y==127 else 1.0)
		var a: Color = SKY[k][1 if y<90 else 2]
		var ink := a.lerp(NEAR[k],0.35)
		if k==3:
			ink=Color("efa9a3")
		var rim := ink.lerp(SKY[k][4],0.35 if y<100 else 0.53)
		for b in BANK:
			var dx: int = 101-b[0]-b[2] if flip else b[0]
			_bar(c,x+floori(dx*z),y+floori(b[1]*sy),ceili(b[2]*z)+1,ceili(b[3]*sy),ink)
		for b in CROWNS:
			var dx: int = 101-b[0]-b[2] if flip else b[0]
			_bar(c,x+floori(dx*z),y+floori(b[1]*sy),ceili(b[2]*z),ceili(b[3]*sy),rim)
		_bar(c,x+roundi(13*z),y+2,roundi(84*z),1,rim)
		_bar(c,x+roundi(35*z),y+5,roundi(44*z),1,Color(rim,0.58))
		_bar(c,x-19,y+4,24,1,rim)
		_bar(c,x-8,y+7,37,1,Color(rim,0.71))
		_bar(c,x+roundi(z*78),y-11,26,1,Color(rim,0.62))
	for i in 13:
		_bar(c,posmod(i*173-roundi(t*2.2+cam*0.02),544)-64,124+(i*29)%21,18+(i*13)%46,1,Color(SKY[k][4],.36))
func _water(c: Node2D,k: int,mx: int,t: float) -> void:
	var p: Array = SEA[k]
	for y in range(H,270,3):
		var fade := (y-H)/116.0
		var i := 0 if fade<.28 else 1
		var ink: Color = p[i]
		_bar(c,0,y,480,3,ink.lerp(p[i+1],fade/.28 if i==0 else (fade-.28)/.72))
	var glow := Color("ffe0b7") if k>1 else Color("a6f2ee")
	_bar(c,0,H,480,1,Color(SKY[k][4],0.85))
	for v in _chop:
		var sw := sin(t*1.6+v.w*4.)
		var x := int(v.x)+roundi(sw*5.)
		var depth := int(v.y)
		var y := depth+H+roundi(sw*v.y*.014)
		var w := int(v.z*(0.55+v.y*.01))
		var ink := Color(glow,.10+.11*sw) if int(v.x)%3!=0 else Color(NEAR[k],.41)
		_bar(c,x,y,w,1 if depth<54 else 2,ink)
	for j in range(0,110,2):
		var pulse := t*2.35+j*1.71
		var spread := 16+j*.27
		var cx := mx+roundi(6*sin(t*1.12+j*0.18))
		var len1 := roundi(spread*(1.2+.65*sin(pulse)))
		var y := H+j
		var bright := (1.-j*.0074)
		_bar(c,cx-len1,y,len1*2,2,Color(glow,bright*.14))
		for m in 2:
			var f := pulse+m*2.7
			var x := cx+roundi(spread*sin(f*1.41))
			var w := roundi(5+(sin(f*.77)+1)*7)
			var col := Color("fff8ce") if m==0 else glow
			_bar(c,x-(w>>1),y,w,1,Color(col,(.6+.37*sin(f))*bright))
			_bar(c,x-w+14,y+2,4,1,Color(glow,bright*.6))

func _shores(c: Node2D,k: int,cam: float,t: float) -> void:
	for layer in 3:
		var tint: Color = [FAR[k],MID[k],NEAR[k]][layer]
		var base := H+layer*layer*3
		var offs := roundi(cam*[.024,.064,.134][layer])
		for r: Vector3i in _layers[layer]:
			var x := posmod(r.x-offs+8,LEN)-8
			if x>479:
				continue
			var y := base-r.z
			_bar(c,x,y,r.y,r.z,tint)
			if layer==2 and r.x%2==0:
				_bar(c,x,base,r.y,int(r.z/3.)+1,Color(tint,.55))
				_bar(c,x,base,r.y+4,1,Color(SEA[k][0],.54))
				if r.z>6:
					var top:=y-5-r.x%8
					_bar(c,x+1,top,1,y-top,tint)
					for h in 3:
						_bar(c,x-h,top+2+h*2,h*2+3,3,tint)
			if layer==1 and r.z>2 and r.x%3==0:
				var light := Color(1.,.75,.43,.84+.14*sin(t*3+r.x))
				_bar(c,x,y-3,5,4,tint)
				_bar(c,x+1,y-4,3,1,tint)
				_bar(c,x+2,y-1,1,1,light)
				_bar(c,x+1,base+2,3,1,Color(light,.33))
				_bar(c,x+2,base+4+roundi(sin(t*3+r.x)),2,1,Color(light,.18))

func _cutter(c: Node2D,x: int,y: int,t: float,k: int) -> void:
	var ink: Color = NEAR[k]
	var canvas_color := Color("cba1ac") if k<3 else Color("fff1ba")
	_bar(c,x-10,y-2,22,1,ink)
	_bar(c,x-8,y-1,18,2,ink)
	_bar(c,x-6,y+1,14,1,ink)
	_bar(c,x-1,y-19,1,18,ink)
	_bar(c,x-6,y-19,5,2,Color("ff9074"))
	_bar(c,x-7,y-18,1,1,Color("ff9074"))
	for i in range(1,14):
		_bar(c,x,y-17+i,1+(i>>1),1,canvas_color)
		if i>4:
			_bar(c,x-3-((i-4)>>1),y-17+i,2+((i-4)>>1),1,canvas_color.darkened(.23))
	_bar(c,x+5,y-3,2,1,Color("ffdc80"))
	for i in 4:
		_bar(c,x-6+roundi(4*sin(i+t*3.)),y+3+i*2,12-2*i,1,Color(ink,.55-.11*i))

func _gulls(c: Node2D,t: float,cam: float,k: int) -> void:
	for i in 4:
		var x := posmod(264-i*12+roundi(t*8-cam*.11),565)-6
		var y := 112+i*3+roundi(sin(1.6*t+i*1.3)*3)
		var delta := roundi(1.2*sin(5.*t+i*.7))
		var ink: Color = MID[k]
		_bar(c,x,y,1,1,ink)
		_bar(c,x+1,y+delta,2,1,ink)
		_bar(c,x-2,y+delta,2,1,ink)
