extends RefCounted

var shore := preload("res://shore.gd").new()
var coast := preload("res://coast.gd").new()
var c: Node2D
var time := 0.0
var scroll := 0
const INK := Color("0c1430")
const SKY := Color("c4faff")
const GOLD := Color("ffcb59")
const WHITE := Color("fff8d8")
const CAP := Color("fb6340")
const MINT := Color("4ddcd0")

func px(x: float,y: float,w: float,h: float,col: Color) -> void:
	c.draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),col)

func glow(pos: Vector2,r: int,clr: Color,alpha: float = 1.0) -> void:
	for i in range(1,7):
		c.draw_circle(pos, r*(1.12-i*0.15),Color(clr,(0.028+0.004*i*i)*alpha))

func spark(x:int,y:int,col:Color,sz:int=2) -> void:
	px(x-sz,y,2*sz+1,1,col)
	px(x,y-sz,1,2*sz+1,col)

func lamp(x:int,y:int,scale_glow:float) -> void:
	glow(Vector2(x,y),roundi(23*scale_glow),GOLD,scale_glow)
	px(x-3,y-4,7,9,INK)
	px(x-2,y-3,5,7,Color("d95921"))
	px(x-2,y-2,5,5,GOLD)
	px(x-1,y-2,3,4,WHITE)
	px(x-3,y+3,7,1,Color("7b3441"))
	px(x-1,y-6,3,2,INK)

func keeper(pos:Vector2, face:int, moving:bool, flight:bool, fuel:float) -> void:
	c.draw_set_transform(pos.round(),0,Vector2(face,1))
	var s := sin(time*18.0)
	var stride := (3 if s>0 else -2) if moving else 0
	if flight: stride = 3
	var bob := -1 if (moving and absf(s)>0.7) or flight else 0
	# Oilskin jacket, raised hood, striped scarf, boots and a swinging oil lamp.
	for side in [-1,1]:
		var foot:int = side*(3+stride)
		var up:int = 2 if (moving and s*side<-0.2) or (flight and side<0) else 0
		px(foot-2,-8-up,5,8,INK)
		px(foot-1,-7-up,3,4,Color("30516a"))
		px(foot-2,-3-up,6,3,INK)
		px(foot-1,-3-up,4,1,Color("903f44"))
	for n in range(12):
		var fy := -14+bob+roundi(sin(time*7-n*0.53)*1.25)
		px(-5-n,fy,1,3,Color("a52c45"))
		px(-5-n,fy,1,1,CAP)
	px(-6,-14+bob,12,10,INK)
	px(-7,-9+bob,14,5,INK)
	px(-5,-13+bob,10,8,Color("c25c24"))
	px(-3,-13+bob,8,7,Color("ffae35"))
	px(2,-13+bob,2,7,GOLD)
	px(-5,-9+bob,3,2,Color("713243"))
	px(3,-10+bob,1,1,INK)
	px(-6,-16+bob,12,3,Color("bb3344"))
	px(-6,-16+bob,12,1,CAP)
	# Hood and hair
	px(-6,-23+bob,13,8,INK)
	px(-7,-22+bob,14,6,INK)
	px(-4,-25+bob,9,3,INK)
	px(-5,-23+bob,11,7,Color("ca601e"))
	px(-3,-24+bob,7,3,GOLD)
	px(-4,-23+bob,10,3,Color("ffb32f"))
	px(-2,-21+bob,9,6,INK)
	px(0,-20+bob,6,4,Color("f8aa72"))
	px(1,-20+bob,5,3,Color("ffd097"))
	px(3,-20+bob,1,2,INK)
	px(-6,-22+bob,1,4,GOLD)
	px(-3,-24+bob,6,1,WHITE)
	px(1,-22+bob,6,2,GOLD)
	px(6,-21+bob,2,1,WHITE)
	px(4,-12+bob,8,4,INK)
	px(4,-12+bob,5,3,GOLD)
	px(8,-12+bob,3,2,Color("ffe6b4"))
	var ly := -8+bob+roundi(sin(time*4)*0.7)
	px(10,ly-5,4,1,INK)
	lamp(13,ly,0.55+fuel*0.006+sin(time*8)*0.05)
	c.draw_set_transform(Vector2.ZERO)

func fledgling(x:int,y:int,wing:bool) -> void:
	var bump := roundi(sin(time*4+x*0.02))
	y+=bump
	if not wing:
		glow(Vector2(x,y),17,GOLD,0.52)
		px(x-8,y+5,16,3,Color("763c37"))
		px(x-8,y+5,16,1,GOLD)
		if sin(time*4)>-0.1: spark(x+8,y-10,WHITE,1)
	px(x-6,y-2,12,7,INK)
	px(x-1,y-6,7,6,INK)
	px(x-5,y-1,10,5,WHITE)
	px(x,y-5,5,6,WHITE)
	px(x+3,y-4,1,2,INK)
	px(x+5,y-2,3,2,GOLD)
	px(x-7,y-1,7,3,Color("96bcdd"))
	px(x-7,y-2,6,1,WHITE)
	if wing:
		var a:=roundi(sin(time*12)*4.0)
		px(x-6,y+a,4,3,WHITE)
		px(x-8,y+a*1.3,3,2,WHITE)

func box(x:int,y:int) -> void:
	y+=roundi(sin(time*3)*1.8)
	glow(Vector2(x,y),10,CAP,0.6)
	px(x-6,y-5,13,10,INK)
	px(x-5,y-4,11,8,CAP)
	px(x-5,y-4,11,1,Color("ffd890"))
	px(x-4,y-1,8,3,Color("933141"))
	px(x-3,y,6,1,WHITE)
	px(x+2,y-1,2,2,GOLD)
	spark(x-5,y-9,GOLD,1)

func brazier(x:int,y:int,lit:bool) -> void:
	px(x-8,y-3,16,3,INK)
	px(x-5,y-11,10,9,Color("142442"))
	px(x-4,y-10,2,8,Color("536584"))
	px(x-7,y-12,14,5,Color("9f6551"))
	px(x-9,y-14,18,4,INK)
	px(x-8,y-14,16,2,GOLD)
	px(x-6,y-16,12,2,Color("653c41"))
	if lit:
		glow(Vector2(x,y-19),32,GOLD)
		for k in range(-6,7):
			var h := 13-absi(k)+roundi(sin(time*9+k*1.4)*2)
			px(x+k,y-14-h,1,h,CAP)
			px(x+k,y-9-h,1,h-4,GOLD)
			if absi(k)<4: px(x+k,y-14-(6-absi(k)),1,6-absi(k),WHITE)
		for i in range(8):
			px(x+sin(time*3+i)*5,y-22-fposmod(i*5+time*16,21),1,1,GOLD)
	else:
		# A magical seal marks the path until the brazier is lit.
		for k in range(22):
			px(x+33+sin(time*3+k*0.3),y-1-fposmod(k*3+time*8,66),2,1,Color(GOLD,0.72))
		spark(x,y-29+roundi(sin(time*4)*2),GOLD,3)

func waves() -> void:
	for x in range(0,480,3):
		var h := roundi(2*sin(time*3+x*0.08)+1.5*sin(x*0.19-time*4))
		px(x,244+h,3,32,Color("103257"))
		px(x,244+h,3,4,Color("247c9b"))
		px(x,243+h,3,2,Color("60dcd2"))
		if h<0: px(x,242+h,3,2,SKY)
		px(x,253-h,3,18,Color("0c203f"))
	for n in range(40):
		px(fposmod(213*n+time*(8+n%12),480),251+(n*7)%18,4+n%8,1,Color("20507a"))

func jet(x:int,top:int,power:float) -> void:
	if power<0.0:
		for i in range(14):
			px(x+sin(5*i+time*4)*12,239-fposmod(i*17+time*17,25),2,2,SKY)
		var by := 179+roundi(sin(time*13)*1.5)
		for k in range(-8,9): px(x-9+absi(k),by+k,19-2*absi(k),1,CAP)
		px(x-1,by-5,3,7,WHITE)
		px(x-1,by+3,3,2,WHITE)
	elif power>0:
		var y := roundi(243-power*(243-top))
		for k in range(-12,13,2):
			var a:=y+absi(k)+roundi(4*sin(time*13+k*0.5))
			px(x+k,a,2,250-a,Color("1896ba") if absi(k)<9 else Color("5ce3e9"))
			px(x+k,a,2,8,Color("bafffc"))
			px(x+k,a+7,2,8,Color("50e4e0"))
			px(x+k,a+fposmod(7*k-time*65,42),2,6,Color("effcf3"))
		for i in range(22):
			px(x+cos(i*4+time*3)*17,y-5+sin(i+time*4)*7,2,2,SKY)

func tower(x:int,y:int,lit:bool) -> void:
	if lit:
		var by := roundi(y-86+34*sin(time*0.95))
		for a in range(4):
			var w:=12+a*8
			c.draw_colored_polygon(PackedVector2Array([Vector2(x,y-94),Vector2(0,by-w),Vector2(0,by+w),Vector2(x,y-90)]),Color(GOLD,0.08))
	shore.tower(c,x,y,lit,time)

func paint(canvas:Node2D,sim:RefCounted,clock:float,particles:Array) -> void:
	c = canvas
	time = clock
	scroll = roundi(sim.camera)
	var cover:bool = sim.mode=="title" or sim.mode=="finish"
	var victory:bool = sim.mode=="finish" or (sim.mode=="clear" and sim.stage==2)
	coast.draw(c,0.0 if cover else float(scroll),time,0 if cover else sim.stage,victory)
	if cover:
		tower(404,187,true)
		shore.platform(c,343,187,144,"rock",87,time)
		shore.platform(c,-5,202,181,"pier",24,time)
		keeper(Vector2(129,202),1,false,false,96)
		fledgling(153,193,false)
		if victory:
			for k in range(sim.rescued):
				fledgling(278+(k%5)*22,102+(k/5)*24+roundi(sin(k+time*1.4)*7),true)
		waves()
		return
	tower(roundi(sim.tower.x)-scroll,roundi(sim.tower.y),sim.mode=="clear")
	for i in range(sim.blocks.size()):
		var b: Dictionary = sim.blocks[i]
		shore.platform(c,roundi(b.pos.x)-scroll,roundi(b.pos.y),b.w,b.type,sim.stage*50+i,time)
	brazier(roundi(sim.camp.x)-scroll,roundi(sim.camp.y),sim.camp_on)
	for b in sim.birds:
		if not b.got: fledgling(roundi(b.p.x)-scroll,roundi(b.p.y),false)
	for b in sim.matches_left:
		if not b.got: box(roundi(b.p.x)-scroll,roundi(b.p.y))
	for j in sim.jets:
		if sim.mode!="clear" and absf(j[0]-scroll-240)<265: jet(j[0]-scroll,j[3],sim.spout(j))
	var hero: Vector2 = sim.p-Vector2(scroll,0)
	if sim.recover<=0:
		if sim.floor_id>=0: px(hero.x-8,hero.y,16,2,Color(INK,0.58))
		keeper(hero,sim.face,absf(sim.v.x)>25 and sim.floor_id>=0,sim.floor_id<0,sim.fuel)
		if sim.floor_id<0 and sim.air_jump and sim.fuel>12: spark(roundi(hero.x),roundi(hero.y)+5,SKY,1)
	for part in particles:
		var q: Vector2 = part[0]
		px(q.x-scroll,q.y,part[4],part[4],part[3])
	if sim.mode=="clear":
		for k in range(sim.rescued_here):
			fledgling(260+k*24,100+roundi(sin(k+time*1.8)*10),true)
	waves()