extends Node

var sim := preload("res://voyage.gd").new()
var stage := preload("res://stage.gd").new()
var hud := preload("res://hud.gd").new()
var audio := preload("res://sound.gd").new()
var clock := 0.0
var particles: Array = []
var words: Array = []
var muted := false
var notice_t := 0.0
var best_time := 0.0
var best_birds := 0
var world := Node2D.new()
var ui := Node2D.new()
var surface := SubViewport.new()
var rng := RandomNumberGenerator.new()
var scene_age := 0.0
var last_mode := ""
var use_input := true

func _ready() -> void:
	Engine.max_fps=60
	rng.randomize()
	var cfg:=ConfigFile.new()
	if use_input and cfg.load("user://record.cfg")==OK:
		best_time = float(cfg.get_value("route","best",0.0))
		best_birds = int(cfg.get_value("route","birds",0))
		muted = bool(cfg.get_value("audio","muted",false))
	audio.set_muted(muted)
	add_child(audio)
	surface.size=Vector2i(480,270)
	surface.disable_3d = true
	surface.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	surface.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(surface)
	surface.add_child(world)
	world.draw.connect(_world)
	var screen:=TextureRect.new()
	screen.texture = surface.get_texture()
	screen.size=Vector2(1440,810)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(screen)
	add_child(ui)
	ui.draw.connect(_ui)
	get_window().focus_exited.connect(_lost_focus)

func _world() -> void:
	stage.paint(world,sim,clock,particles)

func _ui() -> void:
	hud.paint(ui,self)

func _save() -> void:
	if not use_input:return
	var cfg:=ConfigFile.new()
	cfg.set_value("route","best",best_time)
	cfg.set_value("route","birds",best_birds)
	cfg.set_value("audio","muted",muted)
	cfg.save("user://record.cfg")

func _lost_focus() -> void:
	if use_input and sim.mode in ["walk","focus"]: sim.pause_toggle()

func action(id:String) -> void:
	words.clear()
	particles.clear()
	match id:
		"home": sim.mode="title"
		"start": sim.start()
		"resume": sim.pause_toggle()
		"retry":
			sim.mode="walk"
			sim.recover=0
			sim.fail("저장 지점으로 돌아갑니다.")
		"next":
			if sim.stage<2: sim.build(sim.stage+1)
			else: sim.mode="finish"
	scene_age=0
	audio.cue("click")

func turn_key(k:int) -> void:
	if k==KEY_M:
		muted=not muted
		audio.set_muted(muted)
		notice_t=1
		_save()
		return
	var enter:= k==KEY_ENTER or k==KEY_KP_ENTER or k==KEY_SPACE
	match sim.mode:
		"title":
			if enter or k==KEY_E: action("start")
		"finish":
			if k==KEY_ESCAPE: action("home")
			elif enter or k==KEY_R: action("start")
		"pause":
			if k==KEY_ESCAPE or enter: action("resume")
			elif k==KEY_R: action("retry")
			elif k==KEY_Q: action("home")
		"clear":
			if scene_age>0.38 and (enter or k==KEY_E): action("next")
		"walk":
			if k in [KEY_UP,KEY_W,KEY_SPACE]: sim.jump()
			elif k==KEY_F: sim.match_light()
			elif k in [KEY_E,KEY_ENTER]: sim.interact()
			elif k==KEY_ESCAPE: sim.pause_toggle()
			elif k==KEY_R and sim.recover<=0: action("retry")
		"focus":
			if k==KEY_ESCAPE: sim.pause_toggle()
			elif k==KEY_A or k==KEY_LEFT: sim.mode="walk"
			elif k==KEY_E or enter: sim.interact()

func _unhandled_input(e:InputEvent) -> void:
	if not use_input: return
	if e is InputEventKey and e.pressed and not e.echo:
		turn_key(e.physical_keycode if e.physical_keycode!=0 else e.keycode)
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		for id in hud.buttons:
			if hud.buttons[id].has_point(e.position):
				action(id)
				return
		if sim.mode=="focus": sim.interact()

func _physics_process(dt:float) -> void:
	if not use_input: return
	var axis:=0.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): axis+=1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): axis-=1.0
	sim.tick(dt,axis,Input.is_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))

func _burst(ev:Array) -> void:
	var id:String=ev[0]
	audio.cue(id)
	if ev[2]!="": words.append([ev[1],ev[2],0.83])
	if id in ["step","click","miss"]: return
	var bright:=id in ["bird","match","light","gate","win"]
	var n:=26 if bright or id=="splash" else 7
	for k in range(n):
		var speed:=Vector2(rng.randf_range(-52,52),rng.randf_range(-100,-22))
		var col:Color = [Color("ffc047"),Color("fff6d4"),Color("ff8544")][k%3] if bright else [Color("68bfd7"),Color("c0fffa")][k%2]
		var life:=rng.randf_range(0.32,0.82)
		if id in ["jump","land"]:
			speed *= 0.43
			life *= 0.37
		particles.append([ev[1],speed,life,col,1+k%2])

func _process(dt:float) -> void:
	if last_mode!=sim.mode:
		last_mode=sim.mode
		scene_age=0
		audio.set_quiet(sim.mode=="pause")
		if sim.mode=="clear" and sim.stage==2 and use_input:
			best_time=sim.elapsed if best_time<=0 else minf(sim.elapsed,best_time)
			best_birds=maxi(best_birds,sim.rescued)
			_save()
	scene_age+=dt
	notice_t-=dt
	if sim.mode!="pause":
		clock+=dt
		for ev in sim.events: _burst(ev)
		sim.events.clear()
		for k in range(particles.size()-1,-1,-1):
			var a:Array=particles[k]
			a[0]+=a[1]*dt
			a[1].y+=192.0*dt
			a[2]-=dt
			if a[2]<=0: particles.remove_at(k)
		for k in range(words.size()-1,-1,-1):
			words[k][0].y-=24*dt
			words[k][2]-=dt
			if words[k][2]<=0: words.remove_at(k)
	world.queue_redraw()
	ui.queue_redraw()