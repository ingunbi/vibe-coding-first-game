extends SceneTree
# Run inside 03_auto_rpg_3d after import.
# Godot --headless --path . --script res://tests/run.gd
const Encounter = preload("res://encounter.gd")
const DT := 1.0/60
var failures := 0

func check(ok:bool, detail:String) -> void:
	if not ok:
		printerr("FAIL ",detail)
		failures+=1

# Fixed, reproducible decisions. Idle players still choose rewards between floors.
# Casual uses Q + potions. Learner also blocks two warnings in three.
# Expert blocks every warning and targets casters before other enemies.
func simulate(style:String, hard:bool, dt:float=DT, shop:bool=true) -> void:
	var game = Encounter.new()
	game.fresh(hard)
	var report := []
	var picks = [0,0,0,0,0,0,0,0,0] if style not in ["casual","learner"] else [1,0,1,1,1,0,0,1,0]
	if not shop:
		# A particularly weak endgame route found in a seeded sweep.
		picks = [1,0,0,2,0,0,2,2,0]
	var timings = []
	var attempts := 0
	var first_clear := 0.0
	var waves := 0
	var bosses := 0
	var saw_rage := false
	var rage_counters := 0
	var warned := 0
	var reacted := false
	var saw_chain := false
	var next_action := 0.0
	while game.mode=="fight":
		if game.floor_num==10:
			rage_counters=0
			saw_rage=false
		var floor_id = game.floor_num
		var entry_gold = game.gold
		var entry_kills = game.kills
		var wave_at_start = waves
		var expected_kills := 0
		for wave in Encounter.ENCOUNTERS[floor_id-1]:
			expected_kills+=wave.size()
		next_action = 0.0
		while game.mode=="fight" and game.active<180:
			if style=="learner":
				var warning=game.threat()
				if not warning.is_empty() and warning.timer<=0.65 and not reacted:
					if warned%3!=2: game.skill("guard")
					warned+=1
					reacted=true
				elif warning.is_empty():
					reacted=false
			if style!="idle" and game.active>=next_action and game.changing<=0:
				if style=="expert":
					var threat = game.threat()
					if not threat.is_empty() and threat.timer<=0.42:
						game.skill("guard")
					if game.chosen==-1:
						for enemy in game.enemies:
							if enemy.kind=="mage" and enemy.hp>0:
								game.select(enemy.uid)
								break
				if game.hp<game.maxhp()*0.55 and game.food>0:
					game.skill("heal")
				if game.q_cd<=0:
					game.skill("slash")
				next_action=game.active+(1.8 if style in ["casual","learner"] else 0.10)
			game.step(dt)
			for event in game.events:
				match event[0]:
					"wave": waves+=1
					"rage": saw_rage=true
					"parry":
						if saw_rage: rage_counters+=1
					"strike":
						if event[5]=="spark": saw_chain=true
			game.events.clear()
		if floor_id==1: first_clear=game.active
		if game.mode=="lost":
			check(game.gold==entry_gold,"defeat shouldn't duplicate gold")
		if game.mode=="lost" and game.failures<(3 if style=="idle" else 9):
			attempts+=1
			game.retry()
			continue
		check(game.mode!="fight","timeout on floor %d" % floor_id)
		report.append("%d:%d%s" % [floor_id,game.hp,"(-%d)" % attempts if attempts else ""])
		timings.append(roundi(game.active))
		attempts=0
		if game.mode in ["reward","win"]:
			check(game.kills-entry_kills==expected_kills,"all enemies defeated")
			check(waves-wave_at_start==game.wave_count()-1,"every wave played")
			check(game.gold==entry_gold+game.floor_gain,"one payout per floor")
			if floor_id in [5,10]: bosses+=1
		if game.mode=="reward":
			var purchase = 1 if style in ["casual","learner"] and game.blade>game.plate else 0
			if shop and game.gold>=game.price(purchase):
				game.shop(purchase)
			game.choose(picks[floor_id-1])
	if style=="idle":
		check(game.mode=="lost" and game.losses>0,"idle combat has a limit")
	if not hard and style in ["casual","learner"]:
		check(game.mode=="win" and game.time>=180 and game.time<=300,"normal pacing")
		check(roundi(first_clear)>=7 and roundi(first_clear)<=10,"first floor pacing")
	if style=="expert":
		check(game.mode=="win" and bosses==2 and saw_rage,"boss progression")
		check(rage_counters>=3,"enraged boss allows three counters")
		check(game.parries>0 and saw_chain,"counter and chain lightning")
	if game.mode=="win":
		var wallet = game.gold
		game.step(1.0)
		game.choose(0)
		game.retry()
		check(game.mode=="win" and game.gold==wallet and game.floor_num==10,"win is terminal")
	print("hard=",hard," shop=",shop," ",style," ",roundi(1.0/dt),"Hz ",game.mode," seconds=",roundi(game.time)," losses=",game.losses," parries=",game.parries," rage=",rage_counters," HP=",report," durations=",timings)

func emitted(game, tag:String) -> bool:
	for event in game.events:
		if event[0]==tag:
			return true
	return false

func checkpoint(game):
	var loaded = Encounter.new()
	loaded.restore(JSON.parse_string(JSON.stringify(game.snapshot())))
	check(loaded.floor_num==game.floor_num and loaded.hard==game.hard,"restore floor + difficulty")
	check(loaded.blade==game.blade and loaded.plate==game.plate and loaded.gold==game.gold,"restore wallet")
	check(loaded.kills==game.kills and loaded.losses==game.losses and loaded.parries==game.parries,"restore totals")
	check(loaded.failures==game.failures and absf(loaded.time-game.time)<0.01,"restore retries + clock")
	for key in game.gifts:
		check(loaded.gift(key)==game.gift(key),"restore gift "+key)
	return loaded

func test_inputs() -> void:
	var game = Encounter.new()
	game.fresh()
	var a = game.enemies[0]
	var b = game.enemies[1]
	game.select(b.uid)
	game.step(DT)
	check(game.target==b.uid and game.chosen==b.uid,"manual target")
	game.select(-42)
	check(game.chosen==b.uid,"ignore invalid target")
	game.select(b.uid)
	game.step(DT)
	check(game.chosen==-1 and game.target==a.uid,"toggle target")
	game.skill("heal")
	check(game.food==1,"no potion wasted at full HP")
	game.skill("slash")
	var after = a.hp
	check(emitted(game,"blast") and after<a.max and b.hp<b.max,"slash hits entire wave")
	game.skill("slash")
	check(a.hp==after and game.q_cd>0,"slash cooldown")
	game.hp=20
	game.skill("heal")
	var healed = game.hp
	check(healed==20+roundi(game.health_step()) and game.food==0,"potion size")
	game.skill("heal")
	check(game.hp==healed and game.food==0,"potion limit")
	for method in ["block","recover","dodge","stand"]:
		game.fresh()
		game.floor_num=5
		game.enter()
		for i in 600:
			if not game.threat().is_empty() and game.threat().timer<0.7:
				break
			game.step(DT)
		check(emitted(game,"warning") and not game.threat().is_empty(),"boss telegraph")
		var hp = game.hp
		var move = Vector2.ZERO
		if method in ["block","recover"]:
			if method=="recover":
				game.gifts["fresh"]=1
			game.skill("guard")
			game.step(DT)
			var block_left = game.block_cd
			game.skill("guard")
			check(game.block_cd==block_left,"guard cooldown")
		elif method=="dodge":
			move=Vector2.RIGHT if game.hero.x<0 else Vector2.LEFT
		for i in 60:
			game.step(DT,move)
		if method=="block":
			check(hp==game.hp and emitted(game,"parry") and game.parries==1,"parry")
		elif method=="recover":
			check(game.hp==hp+ceili(game.maxhp()*0.03),"hourglass heal")
		elif method=="dodge":
			check(hp==game.hp and emitted(game,"dodge"),"walk out of warning")
		else:
			check(hp>game.hp and emitted(game,"wound"),"heavy hit lands")

func test_progress() -> void:
	var game = Encounter.new()
	game.fresh()
	game.choose(0)
	check(game.floor_num==1,"choice locked in combat")
	game.skill("slash")
	for i in 1800:
		game.step(DT)
		if game.mode!="fight": break
	check(game.mode=="reward" and game.gold==game.floor_gain and game.gold>0,"reward banked")
	var balance = game.gold
	game.step(3.0)
	game.choose(-1)
	game.choose(3)
	check(game.gold==balance and game.mode=="reward","no duplicate reward")
	game=checkpoint(game)
	check(game.mode=="reward" and game.floor_gain==balance and game.enemies.is_empty(),"restore reward")
	var cost = game.price(0)
	game.shop(-1)
	game.shop(2)
	check(game.gold==balance and game.plate==0,"invalid purchase")
	game.shop(0)
	check(game.blade==1 and game.gold==balance-cost,"blade purchased")
	game.shop(1)
	check(game.plate==0 and game.gold==balance-cost,"no overdraft")
	game=checkpoint(game)
	game.choose(0)
	check(game.floor_num==2 and game.gift("edge")==1 and game.hp==game.maxhp(),"gift selection")
	game.step(DT)
	game=checkpoint(game)
	check(game.mode=="fight" and game.active==0 and game.alive()==3,"restart current floor")
	game.hard=true
	game.floor_num=10
	game.enter()
	game.hp=1
	for i in 600:
		game.step(DT)
		if game.mode=="lost": break
	check(game.mode=="lost" and game.losses==1 and game.failures==1 and emitted(game,"defeat"),"death")
	var recovered = checkpoint(game)
	check(recovered.mode=="fight" and recovered.hp==recovered.maxhp(),"continue after defeat")
	game.retry()
	check(game.mode=="fight" and game.floor_num==10 and game.hp==game.maxhp() and game.failures==1,"retry")
	check(game.gold==balance-cost and game.blade==1 and game.gift("edge")==1,"keep build on retry")
	var base = game.damage()
	game.failures=3
	check(game.damage()==base+7,"third retry increases damage")
	game.failures=10
	check(game.damage()==base+42,"retry cap")
	game.gifts["oath"]=1
	game.enter()
	game.hp=1
	for i in 600:
		game.step(DT)
		if game.invuln>0: break
	check(game.mode=="fight" and game.hp>0 and game.invuln>0 and not game.resurrect,"resurrection")
	game.fresh()
	check(game.gifts.is_empty() and game.losses==0 and game.gold==0 and game.blade==0 and not game.hard,"clean new run")

func _initialize() -> void:
	test_inputs()
	test_progress()
	for challenge in [false,true]:
		for style in ["idle","casual","learner","expert"]:
			simulate(style,challenge)
	for hz in [30,120]:
		simulate("expert",true,1.0/hz)
		simulate("expert",false,1.0/hz)
	simulate("expert",true,DT,false)
	print("checks failed: ",failures)
	quit(1 if failures else 0)