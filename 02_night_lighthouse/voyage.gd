extends RefCounted

# All distances are in native 480 x 270 world pixels. Position is the keeper's feet.
const LEGS = ["달빛 부두", "숨 쉬는 암초", "폭풍의 곶"]
const INTRO = ["부두 끝에서 점프!  공중에서 한 번 더 뛰면 연료를 써요.", "느낌표가 보이면 멈추고, 물기둥이 가라앉을 때 건너세요.", "움직이는 발판을 타고 마지막 등대를 향하세요."]
const SPEED := 124.0
const HOP := 237.0
const GRAVITY := 580.0
const BOOST := 12.0
const SAFE_TIME := 0.095
const BASE := 243.0
var stage := 0
var mode := "title"
var before_pause := "walk"
var blocks: Array = []
var birds: Array = []
var matches_left: Array = []
var jets: Array = []
var camp := Vector2.ZERO
var tower := Vector2.ZERO
var camp_on := false
var limit := 1100.0
var t := 0.0
var elapsed := 0.0
var resets := 0
var rescued := 0
var rescued_here := 0
var p := Vector2.ZERO
var v := Vector2.ZERO
var face := 1
var floor_id := 0
var coyote := 0.0
var buffered := 0.0
var air_jump := true
var fuel := 100.0
var sticks := 1
var recover := 0.0
var message := ""
var message_t := 0.0
var dial := 0.0
var locks := 0
var lock_cooldown := 0.0
var flash := 0.0
var foot := 0.0
var camera := 0.0
var events: Array = []
var waiting := false
var leg_start_time := 0.0


func _init() -> void:
	build(0)
	mode = "title"
	events.clear()

func emit(what: String, pos: Vector2, value: String = "") -> void:
	events.append([what, pos, value])

func tell(text: String, duration: float = 2.0) -> void:
	message = text
	message_t = duration

func start() -> void:
	rescued = 0
	elapsed = 0
	resets = 0
	events.clear()
	build(0)

func build(index: int) -> void:
	stage = index
	t = 0.0
	leg_start_time = elapsed
	mode = "walk"
	camp_on = false
	rescued_here = 0
	locks = 0
	camera = 0
	flash = 0.0
	blocks.clear()
	jets.clear()
	birds.clear()
	matches_left.clear()
	# x, surface y, width, kind, horizontal travel, vertical travel, angular speed, phase
	var map: Array
	var nests: Array
	var packs: Array
	if stage == 0:
		map = [
			[0,197,192,"pier"],[231,187,104,"rock"],[378,165,73,"pier"],
			[494,183,165,"rock"],[711,164,78,"rock"],[837,193,85,"pier"],
			[974,174,93,"rock"],[1112,184,206,"rock"],
			[279,128,46,"bridge"],[682,112,50,"bridge"],[906,121,55,"bridge"]]
		nests = [[302,128],[706,112],[935,121]]
		packs = [[418,165],[860,193]]
		camp = Vector2(576,183)
		tower = Vector2(1230,184)
	elif stage == 1:
		map = [
			[0,181,153,"rock"],[200,202,109,"pier"],[355,180,68,"rock"],
			[471,176,72,"lift",16,13,1.6,0.0],[591,186,157,"rock"],
			[795,165,89,"pier"],[941,195,103,"rock"],[1105,176,67,"lift",15,13,1.7,1.6],
			[1221,159,65,"rock"],[1342,175,191,"rock"],
			[175,136,57,"bridge"],[500,103,48,"bridge"],[1008,128,57,"bridge"]]
		nests = [[202,136],[525,103],[1036,128]]
		packs = [[382,180],[975,195]]
		camp = Vector2(671,186)
		tower = Vector2(1449,175)
		jets = [[331,3.9,0.1,101],[902,3.6,1.6,90],[1314,4.2,2.3,86]]
	else:
		map = [
			[0,194,140,"pier"],[195,175,61,"rock"],[323,168,63,"lift",23,9,1.9,0.0],
			[450,182,77,"rock"],[578,165,55,"lift",10,21,1.4,1.6],
			[693,181,145,"rock"],[898,196,60,"lift",19,10,2.0,0.3],
			[1028,164,75,"rock"],[1167,185,68,"lift",24,15,1.5,1.2],
			[1293,173,59,"rock"],[1404,159,56,"lift",18,14,1.6,0.5],
			[1522,175,195,"rock"],[248,116,48,"bridge"],[480,116,49,"bridge"],
			[1116,103,48,"bridge"]]
		nests = [[271,116],[506,116],[1141,103]]
		packs = [[483,182],[1060,164],[1324,173]]
		camp = Vector2(763,181)
		tower = Vector2(1633,175)
		jets = [[164,3.9,1.2,100],[548,3.6,1.3,82],[866,4.1,2.4,92],[1264,3.5,0.5,75],[1487,3.8,2.0,83]]
	limit = 0.0
	for entry in map:
		var a := Vector2(entry[0],entry[1])
		var travel := Vector2.ZERO
		if entry.size()>4:
			travel = Vector2(entry[4],entry[5])
		var b := {"a":a, "pos":a, "w":entry[2], "type":entry[3], "travel":travel,
			"speed":entry[6] if entry.size()>4 else 0.0, "phase":entry[7] if entry.size()>4 else 0.0}
		blocks.append(b)
		limit = maxf(limit, a.x + float(entry[2]))
	for pair in nests:
		birds.append({"p":Vector2(pair[0],pair[1]-9), "got":false})
	for pair in packs:
		matches_left.append({"p":Vector2(pair[0],pair[1]-8), "got":false})
	spawn()
	waiting = true
	tell(INTRO[stage], 3.7)

func spawn() -> void:
	p = camp + Vector2(12,0) if camp_on else Vector2(48,blocks[0].a.y)
	floor_id = 0
	if camp_on:
		for i in range(blocks.size()):
			var b: Dictionary = blocks[i]
			if b.a.x <= p.x and b.a.x+b.w >= p.x and b.a.y == p.y:
				floor_id = i
				break
	v = Vector2.ZERO
	fuel = 100
	sticks = 1
	air_jump = true
	coyote = SAFE_TIME
	buffered = 0
	foot = 0
	face = 1
	recover = 0.0
	camera = clampf(p.x-152,0,limit-480)

func pause_toggle() -> void:
	if mode=="pause":
		mode = before_pause
		buffered = 0.0
	elif mode in ["walk","focus"]:
		before_pause = mode
		mode = "pause"

func fail(reason: String) -> void:
	if recover>0: return
	recover = 0.6
	resets += 1
	elapsed += 3.0
	emit("splash",p)
	tell(reason + "    +3초", 1.6)

func near_camp() -> bool:
	return absf(p.x-camp.x) <= 36.0 and absf(p.y-camp.y) <= 16 and floor_id>=0

func near_tower() -> bool:
	return absf(p.x-tower.x) <= 32.0 and floor_id>=0 and absf(p.y-tower.y)<8

func interact() -> void:
	if recover>0: return
	if mode=="focus":
		align_light()
		return
	if mode!="walk": return
	if not camp_on and near_camp():
		camp_on = true
		fuel = 100
		sticks = maxi(sticks, 1)
		emit("gate",camp+Vector2(0,-20),"저장 지점")
		tell("화톳불이 켜졌어요.  이제 등대로 가세요!")
	elif near_tower() and camp_on:
		dial = 0
		locks = 0
		lock_cooldown = 0.22
		flash = 0
		v = Vector2.ZERO
		mode = "focus"
		message_t = 0.0
		emit("click",p)
	else:
		if camp_on:
			tell("오른쪽 등대 문 앞에서 E를 누르세요.",1.4)
		else:
			tell("화톳불 옆에 서서 E를 누르세요.",1.4)

func match_light() -> void:
	if mode!="walk" or recover>0: return
	if sticks<1:
		tell("성냥이 없어요.  붉은 성냥갑을 찾아보세요.",1.7)
	elif fuel>91:
		tell("아직 등불이 밝아요.  성냥을 아껴 두세요.",1.5)
	else:
		sticks -= 1
		fuel = minf(100,fuel+52)
		emit("match",p+Vector2(0,-20),"등불 충전")

func cursor() -> float:
	return 1.0-absf(fmod(dial,2.0)-1.0)

func target() -> float:
	return [0.56,0.74,0.31,0.65,0.35,0.71][stage*(stage+1)/2+mini(locks,stage)]

func tolerance() -> float:
	return [0.158,0.13,0.112][stage]

func align_light() -> void:
	if lock_cooldown>0: return
	if absf(cursor()-target())<=tolerance():
		locks += 1
		emit("ring",tower-Vector2(0,92))
		lock_cooldown = 0.29
		flash = 0.3
		if locks>stage:
			mode = "clear"
			emit("win" if stage==2 else "light",tower-Vector2(0,92))
			message_t = 0
	else:
		flash = -0.3
		lock_cooldown = 0.24
		elapsed += 1
		emit("miss",p)

func spout(j: Array) -> float:
	# Last second of each cycle is marked by foam, then the jet rises.
	var a := fposmod(t+float(j[2]),float(j[1]))
	if a < 0.20: return a/0.20
	if a < 0.62: return 1.0
	if a < 1.04: return (1.04-a)/0.42
	if float(j[1])-a<1.05: return -1.0
	return 0.0

func jump() -> void:
	if mode=="walk" and recover<=0:
		buffered = 0.125
		waiting = false

func tick(dt: float, axis: float, held: bool) -> void:
	if mode in ["pause","title","finish"]: return
	if mode=="clear":
		t+=dt
		return
	if mode=="focus":
		dial += dt * [0.61,0.76,0.89][stage]
		elapsed += dt
		lock_cooldown = maxf(0.0,lock_cooldown-dt)
		flash = move_toward(flash,0,dt)
		return
	if axis != 0: waiting = false
	t+=dt
	message_t = maxf(0,message_t-dt)
	if recover>0:
		recover -= dt
		if recover<=0:
			spawn()
			waiting = true
		return
	if not waiting: elapsed += dt
	for i in range(blocks.size()):
		var b: Dictionary = blocks[i]
		if b.type != "lift": continue
		var prev: Vector2 = b.pos
		b.pos = b.a + b.travel*sin(b.speed*t+b.phase)
		if floor_id==i: p+=b.pos-prev
	if floor_id>=0: coyote = SAFE_TIME
	else: coyote = maxf(0,coyote-dt)
	if buffered>0:
		if coyote>0 or (air_jump and fuel>BOOST+0.01):
			var high := coyote<=0
			if high:
				fuel -= BOOST
				air_jump = false
				emit("ring",p,"−12")
			emit("jump",p)
			v.y = -215.0 if high else -HOP
			coyote = 0
			floor_id = -1
			buffered = 0
		buffered = maxf(0,buffered-dt)
	if axis!=0: face = 1 if axis>0 else -1
	v.x = move_toward(v.x,axis*SPEED,dt*(1180.0 if floor_id>=0 else 810.0))
	v.y = minf(v.y+GRAVITY*dt*(1.87 if not held and v.y < -72 else 1.0),330.0)
	var old_y := p.y
	p += v*dt
	p.x = clampf(p.x,10.0,limit-12)
	if not camp_on and p.x>camp.x+28:
		p.x = camp.x+28
		v.x = 0
	var prev_floor := floor_id
	floor_id = -1
	if v.y>=0:
		for i in range(blocks.size()):
			var b: Dictionary = blocks[i]
			var pos: Vector2 = b.pos
			if p.x < pos.x-4 or p.x>pos.x+b.w+4: continue
			if old_y<=pos.y+0.85 and p.y>=pos.y:
				p.y = pos.y
				floor_id = i
	if floor_id>=0:
		if prev_floor<0 and v.y>65: emit("land",p)
		v.y=0
		air_jump = true
		foot -= dt
		if absf(v.x)>50 and foot<=0:
			emit("step",p)
			foot=0.24
	for jet in jets:
		var power := spout(jet)
		if power>0 and absf(p.x-jet[0])<12 and p.y>BASE-power*(BASE-float(jet[3]))+4:
			fail("물기둥에 휩쓸렸어요.")
			return
	if p.y>=BASE:
		fail("바다에 빠졌어요.")
		return
	if not waiting:
		fuel -= dt*(1.65+absf(v.x)*0.006)
	for b in birds:
		if not b.got and (p-Vector2(0,10)).distance_to(b.p)<16:
			b.got = true
			rescued += 1
			rescued_here += 1
			fuel = minf(100,fuel+15)
			emit("bird",b.p,"구조 +15")
	for b in matches_left:
		if not b.got and (p-Vector2(0,10)).distance_to(b.p)<15:
			b.got=true
			sticks+=1
			emit("match",b.p,"성냥 +1")
	if fuel<=0:
		fail("등불이 꺼졌어요.")
		return
	camera = lerpf(camera,clampf(p.x-155+v.x*0.105,0,limit-480),1.0-exp(-dt*7.0))