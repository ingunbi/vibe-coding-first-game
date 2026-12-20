extends RefCounted
# Deterministic, display-independent combat. Positions are (world X, world Z).
const ROOMS = ["잠든 성문","수정 회랑","깨진 맹세","용광로 교각","불꽃의 관문",
	"잿더미 병영","별빛 서고","그림자 제단","왕의 근위대","가려진 태양"]
const ENCOUNTERS = [
	[["minion","minion"]], [["minion","rogue","minion"]], [["warrior","mage","minion"]],
	[["rogue","rogue"],["minion","mage","warrior"]], [["captain"]],
	[["warrior","mage","rogue","minion"]], [["mage","mage"],["warrior","minion","rogue"]],
	[["warrior","rogue","mage","warrior"]], [["rogue","mage","warrior"],["mage","warrior","mage"]],
	[["boss"]]]
# Separate floor scaling for the number of enemies, waves and available upgrades.
const HP_SCALE = [1,1.21,1.48,1.73,1,3.61,3.65,5.12,4.66,1]
const ATTACK_SCALE = [1,1.13,1.27,1.3,1,1.87,2.02,2.19,2.24,1]
# label, hp, damage, interval, range, movement
const STATS = {
	"minion":["해골 병사",124,8,2.35,1.5,1.42],
	"rogue":["그림자 도적",112,10,1.74,1.44,2.42],
	"warrior":["철갑 근위병",178,15,2.85,1.68,1.24],
	"mage":["망령 술사",114,14,2.95,5.6,1.35],
	"captain":["화염 기사장",2220,27,2.48,1.95,1.7],
	"boss":["해골왕 모르칸",8680,40,2.14,2.02,1.82]}
const GIFTS = {
	"edge":["칼날의 맹세","공격력 +5","sword","기본 공격과 검기 피해가 함께 증가합니다."],
	"rush":["질풍의 깃털","공격 속도 +12%","wind","더 빠르게 베어 적의 수를 줄입니다."],
	"fang":["늑대의 송곳니","치명타 확률 +12%p","star","치명타가 터지면 두 배의 피해를 줍니다."],
	"heart":["거인의 심장","최대 체력 +55","heart","체력이 늘면 물약 한 병의 회복량도 늘어납니다."],
	"leech":["붉은 달","기본 공격 흡혈 +6%","drop","검으로 베어 입힌 피해의 일부를 회복합니다."],
	"fort":["강철의 문장","받는 피해 −12%","shield","여러 적에게 둘러싸여도 더 오래 버팁니다."],
	"flare":["태양의 불꽃","검기에 추가 피해","sun","모든 적에게 공격력의 80%만큼 더 줍니다."],
	"echo":["메아리 부적","검기 대기 시간 −1초","hour","한 전투에서 검기를 더 자주 쓸 수 있습니다."],
	"counter":["거울 방패","반격에 추가 피해","shield","반격할 때 공격력만큼 피해를 더 줍니다."],
	"spring":["정화의 샘","물약 사용 +1회","drop","각 층에서 물약을 한 번 더 쓸 수 있습니다."],
	"storm":["연쇄 번개","일반 공격 3회마다 번개","bolt","모든 적에게 공격력의 40%만큼 피해를 줍니다."],
	"oath":["마지막 서약","층마다 한 번 부활","heart","쓰러지면 최대 체력의 35%로 다시 일어납니다."],
	"hunt":["왕을 쫓는 자","보스에게 피해 +20%","crown","기사장과 해골왕을 상대로 더 강해집니다."],
	"fresh":["푸른 모래시계","반격 대기 시간 −0.7초","hour","반격에 성공하면 최대 체력의 3%도 회복합니다."]}
const OFFERS = [
	["edge","heart","flare"],["rush","fort","echo"],["fang","leech","counter"],
	["hunt","spring","fresh"],["storm","oath","flare"],["edge","leech","echo"],
	["rush","heart","fresh"],["fang","fort","counter"],["hunt","spring","edge"]]
const TIPS = [
	"기사가 자동으로 싸웁니다.  Q를 눌러 두 적을 함께 베세요.",
	"공격할 적을 클릭하세요.  방향키로 직접 피할 수도 있어요.",
	"뒤에 선 술사를 먼저 처치하면 원거리 공격이 멈춥니다.",
	"두 무리가 연이어 옵니다.  물약은 다음 무리를 위해 아껴 두세요.",
	"기사장이 검을 들면 붉은 원 밖으로 피하거나 반격하세요.",
	"적이 몰리면 Q로 모두 베세요.  체력이 낮을 때는 E로 회복하세요.",
	"쌍둥이 술사의 마법은 이동해서 피할 수 있어요.",
	"앞쪽 근위병이 길을 막아도 술사를 직접 지정할 수 있습니다.",
	"왕의 방까지 한 층.  두 번째 무리의 술사들을 조심하세요.",
	"해골왕은 체력이 절반이 되면 더 빠르고 강해집니다."]
var mode := "title"
var floor_num := 1
var wave := 0
var active := 0.0
var time := 0.0
var kills := 0
var losses := 0
var failures := 0
var parries := 0
var gold := 0
var blade := 0
var plate := 0
var gifts: Dictionary = {}
var enemies: Array = []
var events: Array = []
var next_id := 0
var hero := Vector2(-3.05,0.32)
var facing := Vector2.RIGHT
var running := false
var hp := 180.0
var food := 1
var q_cd := 0.0
var block_cd := 0.0
var block := 0.0
var invuln := 0.0
var resurrect := false
var attacks := 0
var atk_wait := 0.0
var wind := 0.0
var wind_id := -1
var chosen := -1
var target := -1
var changing := 0.0
var next_heavy := 0.0
var enraged := false
var floor_gain := 0
var stage_seed := 0
var rng := RandomNumberGenerator.new()
var speed := 1
var hard := false
var popup := ""
var info_left := 0.0
var phase_age := 0.0

func gift(k:String) -> int:
	return gifts.get(k,0)

# Retry bonuses only last until the next floor. Extra damage helps weak builds.
func damage() -> int:
	return 21 + (floor_num-1)*2 + blade*6 + 5*gift("edge") + clampi(failures-2,0,6)*7

func maxhp() -> int:
	return 180 + 12*(floor_num-1) + plate*33 + 55*gift("heart") + mini(4,failures)*32

func crit() -> int: return 10 + 12*gift("fang")
func atk_rate() -> float: return 1.18*pow(1.12,gift("rush"))
func q_delay() -> float: return 6.4-gift("echo")
func block_delay() -> float: return 3.7-0.7*gift("fresh")
func price(index:int) -> int: return 32 + 19*(blade if index==0 else plate)
func wave_count() -> int: return ENCOUNTERS[floor_num-1].size()
func health_step() -> float: return maxhp()*0.42

func set_mode(to:String) -> void:
	mode=to
	phase_age=0
	info_left=0

func say(text:String,duration:float=1.5) -> void:
	popup=text
	info_left=duration

func emit(id:String,uid:int=-1,origin:Vector2=Vector2.ZERO,end:Vector2=Vector2.ZERO,value:int=0,detail:String="") -> void:
	events.append([id,uid,origin,end,value,detail])

func fresh(challenge:bool=false) -> void:
	floor_num=1
	wave=0
	time=0
	kills=0
	losses=0
	failures=0
	parries=0
	gold=0
	blade=0
	plate=0
	hard=challenge
	speed=1
	gifts.clear()
	enter()

func enter() -> void:
	events.clear()
	set_mode("fight")
	wave=0
	active=0.0
	hp=maxhp()
	food=1+gift("spring")
	resurrect=gift("oath")>0
	block=0
	invuln=0
	block_cd=0
	q_cd=0
	attacks=0
	floor_gain=0
	enraged=false
	rng.seed=375+311*floor_num
	send_wave()
	emit("begin")
	emit("save")

func send_wave() -> void:
	changing=0
	chosen=-1
	target=-1
	wind=0
	wind_id=-1
	running=false
	hero=Vector2(-3.05,0.32)
	facing=Vector2.RIGHT
	atk_wait=0.25
	next_heavy=active+1.62
	enemies.clear()
	var crew:Array=ENCOUNTERS[floor_num-1][wave]
	var locs:Array=[]
	match crew.size():
		1: locs=[Vector2(2.45,0)]
		2: locs=[Vector2(0.8,0.9),Vector2(2.82,-0.94)]
		3: locs=[Vector2(0.73,1.14),Vector2(3.43,0.08),Vector2(1.3,-1.55)]
		4: locs=[Vector2(0.45,0.72),Vector2(2.78,-1.55),Vector2(3.12,1.17),Vector2(0.64,-1.46)]
	for i in crew.size():
		var kind:String=crew[i]
		var boss:=kind in ["captain","boss"]
		var stats:Array=STATS[kind]
		var life:=roundi(stats[1]*HP_SCALE[floor_num-1]*(1.43 if hard else 1.0))
		var hit:=roundi(stats[2]*ATTACK_SCALE[floor_num-1]*(1.45 if hard else 1.0))
		next_id+=1
		enemies.append({"uid":next_id,"kind":kind,"pos":locs[i],"dir":Vector2.LEFT,"name":stats[0],
			"hp":life,"max":life,"atk":hit,"rate":stats[3],"range":stats[4],"speed":stats[5],
			"cd":1.45+i*0.43,"timer":0.0,"span":0.0,"aim":hero,"heavy":false,"boss":boss,
			"radius":0.0,"walking":false,"stun":0.0,"lock":0.0,"gone":0.0})
	if wave>0: emit("wave")

func alive() -> int:
	var n:=0
	for e in enemies:
		if e.hp>0: n+=1
	return n

func unit(id:int) -> Dictionary:
	for e in enemies:
		if e.uid==id and e.hp>0: return e
	return {}

func priority() -> Dictionary:
	var fixed:=unit(chosen)
	if not fixed.is_empty(): return fixed
	chosen=-1
	var closest:Dictionary={}
	var least:=1.0e5
	for e in enemies:
		if e.hp<=0: continue
		var gap:=hero.distance_to(e.pos)-(0.25 if target==e.uid else 0.0)
		if gap<least:
			least=gap
			closest=e
	return closest

func select(id:int) -> void:
	if mode!="fight" or unit(id).is_empty(): return
	chosen=-1 if chosen==id else id
	emit("click")

func threat() -> Dictionary:
	for e in enemies:
		if e.hp>0 and e.timer>0 and e.heavy: return e
	return {}

func heal(value:int) -> void:
	var before:=hp
	hp=minf(maxhp(),hp+value)
	if hp>before: emit("green",0,hero,hero,roundi(hp-before))

func strike(e:Dictionary,power:float,style:String) -> void:
	if e.hp<=0:return
	if e.boss: power*=1.0+0.20*gift("hunt")
	var amount:=roundi(power)
	e.hp=maxi(e.hp-amount,0)
	emit("strike",e.uid,hero,e.pos,amount,style)
	if e.hp==0:
		kills+=1
		var coins:= 47 if e.boss else (10+floor_num)
		floor_gain+=coins
		emit("fall",e.uid,e.pos,e.pos,coins)
	elif e.kind=="boss" and e.hp*2<=e.max and not enraged:
		enraged=true
		e.rate=1.72
		e.atk+=8
		e.speed=2.3
		emit("rage",e.uid,e.pos)
		say("해골왕이 분노합니다!  반격 뒤 검기를 쓰세요.",2.4)

func skill(key:String) -> void:
	if mode!="fight" or changing>0 or hp<=0:return
	if key=="heal":
		if food<=0:
			say("이번 층의 물약을 모두 썼습니다.")
		elif hp>=maxhp()-1:
			say("체력이 가득 차 있습니다.")
		else:
			food-=1
			heal(roundi(health_step()))
			emit("heal",0,hero)
		return
	if key=="guard" and block_cd<=0:
		block_cd=block_delay()
		block=1.05
		var preparing:=threat()
		if not preparing.is_empty():block=maxf(block,preparing.timer+0.012)
		emit("guard",0,hero)
	elif key=="slash" and q_cd<=0 and alive()>0:
		q_cd=q_delay()
		emit("blast",0,hero)
		for e in enemies:
			if e.hp>0: strike(e,damage()*(1.82+0.8*gift("flare")),"magic")

func _hit_hero(e:Dictionary) -> void:
	var spell:bool=e.kind=="mage" or e.heavy
	var gap:=hero.distance_to(e.aim if spell else e.pos)
	var reach:float=e.radius if spell else e.range+0.64
	emit("impact",e.uid,e.pos,e.aim,0,"heavy" if e.heavy else e.kind)
	if gap>reach:
		if e.heavy: emit("dodge",0,hero)
		return
	if block>0:
		parries+=1
		emit("parry",e.uid,hero,e.pos)
		strike(e,damage()*(1.75+gift("counter")),"reflect")
		e.stun=0.64
		q_cd=maxf(0,q_cd-1.0)
		if gift("fresh")>0: heal(ceili(maxhp()*0.03*gift("fresh")))
		return
	if invuln>0: return
	var cost:=maxi(1,roundi(e.atk*(2.12 if e.heavy else 1.0)*(1.0-gift("fort")*0.12))-2*plate)
	hp=maxf(0,hp-cost)
	emit("wound",0,hero,e.pos,cost,"heavy" if e.heavy else "")
	if hp<=0 and resurrect:
		resurrect=false
		heal(ceili(maxhp()*0.35))
		invuln=1.5
		emit("heal",0,hero)
		say("마지막 서약으로 되살아났습니다!")

func _hero(dt:float,move:Vector2) -> void:
	atk_wait-=dt
	running=false
	if wind>0:
		wind-=dt
		if wind<=0:
			var foe:=unit(wind_id)
			if not foe.is_empty() and hero.distance_to(foe.pos)<=2.65:
				var critical:=rng.randi_range(1,100)<=crit()
				var amt:=damage()*(2 if critical else 1)
				strike(foe,amt,"crit" if critical else "normal")
				if gift("leech")>0: heal(maxi(1,roundi(gift("leech")*0.06*amt)))
				attacks+=1
				if gift("storm")>0 and attacks%3==0:
					for f in enemies:
						if f.hp>0: strike(f,damage()*0.4,"spark")
	var foe:=priority()
	if foe.is_empty():return
	target=foe.uid
	var diff:Vector2=foe.pos-hero
	var reach:=2.0 if foe.boss else 1.62
	if move.length()>0.01:
		hero+=move.limit_length()*dt*4.45
		running=true
		facing=move.normalized()
	elif diff.length()>reach and wind<=0:
		facing=diff.normalized()
		hero+=facing*dt*3.25
		running=true
	if diff.length()<=reach+0.07 and atk_wait<=0 and wind<=0:
		wind=0.238
		atk_wait=1.0/atk_rate()
		wind_id=foe.uid
		facing=diff.normalized()
		emit("swing",0,hero,foe.pos)
	if not running and diff.length()>0.02: facing=diff.normalized()
	hero=hero.clamp(Vector2(-4.4,-1.8),Vector2(4.4,1.84))

func _enemy(e:Dictionary,dt:float) -> void:
	e.walking=false
	if e.hp<=0:
		e.gone+=dt
		return
	e.cd-=dt
	e.stun=maxf(e.stun-dt,0)
	e.lock=maxf(e.lock-dt,0)
	if e.stun>0:return
	if e.timer>0:
		e.timer-=dt
		if e.timer<=0:
			_hit_hero(e)
			e.lock=0.29
			e.cd=e.rate*(0.76 if e.heavy else 0.92)
			e.heavy=false
		return
	if e.lock>0:return
	var diff:Vector2=hero-e.pos
	if diff.length()>0.005: e.dir=diff.normalized()
	if diff.length()>e.range:
		e.pos+=e.dir*dt*float(e.speed)
		e.walking=true
	# Boss warnings keep their rhythm even when a normal strike is on cooldown.
	elif e.cd<=0 or (e.boss and active>=next_heavy):
		var heavy:bool=active>=next_heavy
		e.heavy=heavy
		var wait:=1.15 if heavy else (0.67 if e.kind=="mage" else 0.37)
		if heavy:
			if enraged: wait=0.94
			next_heavy=active+(3.65 if not e.boss else (3.95 if enraged else 4.3))
			emit("warning",e.uid,e.pos,hero)
		e.timer=wait
		e.span=wait
		e.radius=(2.12 if e.boss else 1.55) if heavy else 0.92
		e.aim=hero
		emit("swing",e.uid,e.pos,hero,0,"heavy" if heavy else e.kind)

func separate(dt:float) -> void:
	for e in enemies:
		if e.hp<=0: continue
		var travel:=Vector2.ZERO
		var d:Vector2=e.pos-hero
		var minimum:=1.48 if e.boss else 1.12
		if d.length()<minimum:
			travel+=(d.normalized() if d.length()>0.01 else Vector2.RIGHT)*(minimum-d.length())*9
		for q in enemies:
			if e.uid==q.uid or q.hp<=0:continue
			d=e.pos-q.pos
			if d.length()<1.52: travel+=d.normalized()*(1.52-d.length())*6.5
		e.pos=(e.pos+travel*dt).clamp(Vector2(-4.6,-1.86),Vector2(4.6,1.86))

func shop(index:int) -> void:
	if mode!="reward" or index not in [0,1]:return
	if gold<price(index):
		say("골드가 부족합니다. 다음 층까지 모아 두세요.")
		return
	gold-=price(index)
	if index==0:blade+=1
	else:plate+=1
	emit("loot")
	emit("save")

func choose(i:int) -> void:
	if mode!="reward" or i<0 or i>2:return
	var id:String=OFFERS[floor_num-1][i]
	gifts[id]=gift(id)+1
	floor_num+=1
	failures=0
	enter()
	say(GIFTS[id][0]+"  ·  "+GIFTS[id][1],1.6)

func retry() -> void:
	if mode=="lost": enter()

func step(dt:float,move:Vector2=Vector2.ZERO) -> void:
	info_left-=dt
	phase_age+=dt
	if mode!="fight":return
	active+=dt
	time+=dt
	q_cd=maxf(0,q_cd-dt)
	block_cd=maxf(0,block_cd-dt)
	block=maxf(0,block-dt)
	invuln=maxf(0,invuln-dt)
	if changing>0:
		changing-=dt
		if changing<=0:
			if wave+1<wave_count():
				wave+=1
				send_wave()
			else:
				floor_gain+=18
				gold+=floor_gain
				set_mode("win" if floor_num==10 else "reward")
				emit(mode)
				emit("save")
		return
	_hero(dt,move)
	for e in enemies:
		_enemy(e,dt)
		if hp<=0:
			running=false
			set_mode("lost")
			losses+=1
			failures+=1
			emit("defeat",0,hero)
			emit("save")
			return
	separate(dt)
	if alive()==0:
		changing=1.12
		running=false

func snapshot() -> Dictionary:
	return {"floor":floor_num,"mode":"reward" if mode=="reward" else "fight",
		"blade":blade,"plate":plate,"gold":gold,"gifts":gifts.duplicate(),"hard":hard,
		"time":time,"losses":losses,"kills":kills,"failures":failures,"parries":parries,"gain":floor_gain}

func restore(data:Dictionary) -> void:
	floor_num=clampi(int(data.floor),1,10)
	blade=int(data.blade)
	plate=int(data.plate)
	gold=int(data.gold)
	time=float(data.time)
	losses=int(data.losses)
	failures=int(data.failures)
	kills=int(data.kills)
	parries=int(data.parries)
	gifts=data.gifts.duplicate()
	hard=data.hard
	enter()
	if data.mode=="reward" and floor_num<10:
		enemies.clear()
		floor_gain=data.gain
		set_mode("reward")
