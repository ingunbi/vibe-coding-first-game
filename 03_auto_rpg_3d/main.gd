extends Node3D
const Fighter=preload("res://fighter.gd")
var save_path:="user://dawn.cfg"
var sim:=preload("res://encounter.gd").new()
var hall:=preload("res://hall.gd").new()
var music:=preload("res://music.gd").new()
var fx:=preload("res://aura.gd").new()
var hud:=preload("res://ui.gd").new()
var cam:=Camera3D.new()
var canvas:=Control.new()
var actors:Dictionary={}
var locked:Dictionary={}
var pending:Dictionary={}
var saved:Dictionary={}
var best:=0.0
var hard_best:=0.0
var muted:=false
var interactive:=true
var shake:=0.0
var flash:=0.0
var notices:Array=[]
var age:=0.0
var message:=""
var message_left:=0.0
var focus_id:=-1
var tempo:=1.0
var victory_staged:=false
var warned:=""
var last_hand:=false
var save_error:=false
var closing:=false

func _ready() -> void:
	if interactive:
		get_tree().auto_accept_quit=false
		read_save()
	else:music.playback_enabled=false
	music.set_muted(muted)
	add_child(music)
	add_child(hall)
	add_child(fx)
	add_child(cam)
	cam.current=true
	var layer:=CanvasLayer.new()
	add_child(layer)
	layer.add_child(canvas)
	canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(func():hud.paint(canvas,self))
	get_window().focus_exited.connect(func():
		if interactive and sim.mode=="fight": set_pause(true))
	title()

func read_save() -> void:
	var cfg:=ConfigFile.new()
	if cfg.load(save_path)!=OK:return
	muted=cfg.get_value("options","mute",false)
	best=cfg.get_value("wins","normal",0.0)
	hard_best=cfg.get_value("wins","hard",0.0)
	var record=cfg.get_value("run","data",{})
	if record is Dictionary and record.has_all(["mode","floor","blade","plate","gold","gifts","time","losses","kills","failures","parries","gain","hard"]):
		saved=record

func write_save() -> void:
	if not interactive:return
	var cfg:=ConfigFile.new()
	cfg.set_value("options","mute",muted)
	cfg.set_value("wins","normal",best)
	cfg.set_value("wins","hard",hard_best)
	cfg.set_value("run","data",saved)
	save_error=cfg.save(save_path)!=OK

func record() -> void:
	if sim.mode=="win":
		if sim.hard:
			if hard_best==0 or sim.time<hard_best: hard_best=sim.time
		elif best==0 or sim.time<best:best=sim.time
		saved={}
	else:saved=sim.snapshot()
	write_save()

func place(pos:Vector2,h:float=0) -> Vector3:
	return Vector3(pos.x,h,pos.y)

func screen(pos:Vector2,h:float=0) -> Vector2:
	return cam.unproject_position(place(pos,h))

func spawn(id:int,kind:String) -> void:
	var f:=Fighter.new()
	add_child(f)
	f.setup(kind)
	actors[id]=f
	if id==0:f.empower(sim.blade)

func clear_stage() -> void:
	fx.reset()
	for f in actors.values(): f.queue_free()
	actors.clear()
	notices.clear()
	pending.clear()
	locked.clear()
	message_left=0
	shake=0
	flash=0
	cam.h_offset=0
	cam.v_offset=0
	focus_id=-1
	tempo=1.0
	hud.buttons.clear()

func title() -> void:
	sim.set_mode("title")
	victory_staged=false
	portrait()
	music.set_quiet(false)
	warned=""

func portrait() -> void:
	clear_stage()
	hall.arrange(1)
	cam.position=Vector3(0,2.35,7.15)
	cam.look_at(Vector3(0,1.18,0))
	cam.fov=32
	spawn(0,"hero")
	actors[0].position=Vector3(1.31,0,1.50)
	actors[0].rotation.y=-0.26
	actors[0].empower(3 if sim.mode=="win" else int(saved.get("blade",0)))
	if sim.mode=="win":
		fx.motes(Vector2(1.31,1.50),fx.GOLD,34,1.1)
		fx.wave(Vector2(1.31,1.50),fx.GOLD,3.7,1.08)

func battle() -> void:
	victory_staged=false
	clear_stage()
	hall.arrange(sim.floor_num)
	cam.position=Vector3(0,6.5,12.0)
	cam.look_at(Vector3(0,0.87,0))
	cam.fov=33.0
	spawn(0,"hero")
	for e in sim.enemies: spawn(e.uid,e.kind)
	music.set_quiet(sim.mode!="fight")
	if sim.mode=="fight":music.cue("boss" if sim.floor_num in [5,10] else "start")
	sync_units()

func pose(id:int,pos:Vector2,dir:Vector2,walking:bool,dead:bool) -> void:
	var f=actors[id]
	f._player.speed_scale=0.0 if sim.mode=="pause" else (tempo*float(sim.speed) if sim.mode=="fight" else 1.0)
	f.position=place(pos)
	if dead:return
	if dir.length_squared()>0.01:f.rotation.y=atan2(dir.x,dir.y)
	if pending.has(id) and sim.active>=pending[id]:
		pending.erase(id)
		f.animate("Attack")
		locked[id]=sim.active+0.5
	if sim.active>=locked.get(id,0.0):
		f.animate("Run" if walking else "Idle")

func sync_units() -> void:
	if sim.mode in ["title","guide","confirm"] or victory_staged:return
	pose(0,sim.hero,sim.facing,sim.running,sim.hp<=0)
	for e in sim.enemies:
		pose(e.uid,e.pos,e.dir,e.walking,e.hp<=0)
		if e.hp<=0:
			actors[e.uid].position.y=-maxf(0,e.gone-0.65)*2.5
			actors[e.uid].visible=e.gone<1.65
	fx.show_state(sim)

func callout(value:String) -> void:
	message=value
	message_left=1.22

func float_text(at:Vector2,txt:String,color:Color,size:int=31) -> void:
	var count:=0
	for n in notices:
		if n[4]<0.38 and n[0].distance_to(at)<0.9:count+=1
	notices.append([at,txt,color,size,0.0,((count+1)/2)*(-53 if count%2==1 else 53),count*18])

func flush() -> void:
	for e in sim.events:
		var id:int=e[1]
		var val:=str(e[4])
		fx.handle(e)
		match e[0]:
			"begin","wave":battle()
			"save":record()
			"click","loot","heal","guard","warning":music.cue(e[0])
			"swing":
				var who:=sim.unit(id)
				if id>0 and not who.is_empty() and who.span>0.41:
					pending[id]=sim.active+float(who.span)-0.285
					actors[id].animate("Idle")
				else:
					actors[id].animate("Attack")
					locked[id]=sim.active+0.48
				if id==0:music.cue("swing")
			"strike":
				var crit:bool=e[5]=="crit" or e[5]=="reflect"
				actors[id].hurt()
				music.cue("crit" if crit else "hit")
				shake=maxf(shake,0.078 if crit else 0.023)
				var tint:=hud.GOLD if crit else (hud.MINT if e[5] in ["magic","spark"] else Color.WHITE)
				float_text(e[3],val+("!" if crit else ""),tint,43 if crit else 33)
			"green":float_text(e[2],"+"+val,hud.GREEN,27)
			"wound":
				actors[0].hurt()
				float_text(e[2],"−"+val,hud.RED,34)
				flash=0.32 if e[5]=="heavy" else 0.13
				shake=0.145 if e[5]=="heavy" else 0.055
				music.cue("hit")
			"fall":
				actors[id].animate("Death")
				music.cue("death")
			"blast":
				music.cue("skill")
				shake=0.092
			"parry":
				music.cue("parry")
				shake=0.117
				callout("반격 성공!   검기 대기 시간 −1초")
			"dodge":callout("강타 회피!")
			"rage":music.cue("boss")
			"win","defeat","reward":
				if e[0]=="win":
					victory_staged=true
					portrait()
				if e[0]=="defeat":actors[0].animate("Death")
				music.set_quiet(true)
				music.cue("clear" if e[0]=="reward" else e[0])
				hud.buttons.clear()
	sim.events.clear()

func advance(dt:float,move:=Vector2.ZERO) -> void:
	if sim.mode=="pause":return
	var speed:=sim.speed if sim.mode=="fight" else 1
	for k in speed:
		sim.step(dt,move)
		flush()
		fx.advance(dt)
		shake=move_toward(shake,0,dt*0.68)
		flash=move_toward(flash,0,dt*1.1)
		message_left-=dt
		for i in range(notices.size()-1,-1,-1):
			notices[i][4]+=dt
			if notices[i][4]>0.88:notices.remove_at(i)
		if sim.mode!="fight":break
	sync_units()

func _physics_process(dt:float) -> void:
	if not interactive:return
	var v:=Vector2.ZERO
	if sim.mode=="fight":
		if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):v.x-=1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):v.x+=1
		if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):v.y-=1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):v.y+=1
	tempo=1.0
	if sim.mode=="fight" and sim.floor_num==1 and sim.active<4.0 and not sim.hard and sim.parries==0 and sim.block_cd<=0:
		if not sim.threat().is_empty():tempo=0.30
	advance(dt*tempo,v)

func _process(dt:float) -> void:
	age+=dt
	if sim.mode in ["title","guide","confirm","win"]:
		actors[0].rotation.y=-0.24+0.11*sin(age*0.76)
		cam.h_offset=sin(age*0.38)*0.047
	elif sim.mode!="pause":
		cam.h_offset=shake*sin(age*125.0)
		cam.v_offset=shake*cos(age*139.0)*0.68
	var pointer:=canvas.get_local_mouse_position()
	focus_id=-1
	if sim.mode=="fight": focus_id=pick(pointer)
	var hand:bool=focus_id!=-1 or hud.hit(pointer)!=""
	if hand!=last_hand and interactive:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)
		last_hand=hand
	canvas.queue_redraw()

func pick(pos:Vector2) -> int:
	for uid in hud.labels:
		if hud.labels[uid].has_point(pos) and not sim.unit(uid).is_empty():return uid
	var nearest:=1.0
	var id:=-1
	for e in sim.enemies:
		if e.hp<=0: continue
		var dif:=pos-screen(e.pos,1.35 if e.boss else 1.0)
		var d:float=Vector2(dif.x/85.0,dif.y/134.0).length()/(1.25 if e.boss else 1.0)
		if d<nearest:
			id=e.uid
			nearest=d
	return id

func set_pause(on:bool) -> void:
	sim.set_mode("pause" if on else "fight")
	sync_units()
	music.set_quiet(on)
	hud.buttons.clear()

func perform(action:String) -> void:
	if action=="":return
	if action=="sound":
		muted=not muted
		music.set_muted(muted)
		music.cue("click")
		write_save()
		return
	if action=="quit":
		close_game()
		return
	if action=="title":
		title()
	elif action=="guide":sim.set_mode("guide")
	elif action=="enter":
		match sim.mode:
			"title":
				sim.speed=1
				if saved.is_empty():sim.fresh()
				else:sim.restore(saved)
			"pause":set_pause(false)
			"lost":sim.retry()
			"confirm":sim.fresh(warned=="hard")
			"win","guide":title()
	elif action=="new" or action=="hard":
		if saved.is_empty():sim.fresh(action=="hard")
		else:
			warned=action
			sim.set_mode("confirm")
	elif action=="pause" and sim.mode in ["fight","pause"]:set_pause(sim.mode=="fight")
	elif sim.mode=="fight":
		if action=="speed":sim.speed=3-sim.speed
		elif action in ["slash","guard","heal"]:sim.skill(action)
	elif sim.mode=="reward":
		if action.begins_with("gift"):sim.choose(int(action.right(1)))
		if action.begins_with("buy"):sim.shop(int(action.right(1)))
	if action not in ["slash","guard","heal"]: music.cue("click")
	flush()
	sync_units()
	canvas.queue_redraw()

func _unhandled_input(event:InputEvent) -> void:
	if not interactive:return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var pos:=canvas.get_local_mouse_position()
		var action:=hud.hit(pos)
		if action!="":perform(action)
		elif sim.mode=="fight":
			var id:=pick(pos)
			if id>=0:
				sim.select(id)
				callout("가까운 적부터 자동 공격" if sim.chosen<0 else "우선 공격   ·   "+str(sim.unit(id).name))
			flush()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				if sim.mode in ["fight","pause"]:perform("pause")
				elif sim.mode!="title":perform("title")
			KEY_ENTER,KEY_KP_ENTER:perform("enter")
			KEY_M:perform("sound")
			KEY_TAB:perform("speed")
			KEY_SPACE:perform("guard")
			KEY_Q:perform("slash")
			KEY_E:perform("heal")
			KEY_Z:perform("buy0")
			KEY_X:perform("buy1")
			KEY_1,KEY_KP_1:perform("gift0")
			KEY_2,KEY_KP_2:perform("gift1")
			KEY_3,KEY_KP_3:perform("gift2")
			KEY_F11:
				var full:=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
func _notification(what:int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and interactive and is_inside_tree():close_game()

func wind_down() -> void:
	closing=true
	set_physics_process(false)
	set_process_unhandled_input(false)
	music.finish()
	# Let pending mixer buffers drain before freeing the audio resources.
	await get_tree().create_timer(0.19).timeout

func close_game() -> void:
	if closing:return
	await wind_down()
	get_tree().quit()