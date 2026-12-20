extends RefCounted
const BOLD=preload("res://bold.ttf")
const REG=preload("res://regular.ttf")
const INK:=Color("071228")
const SKY:=Color("142943")
const GOLD:=Color("ffd57e")
const BRASS:=Color("ab895a")
const WHITE:=Color("fff7e2")
const MUTED:=Color("b5cbdf")
const MINT:=Color("6df4ef")
const GREEN:=Color("88ffb0")
const RED:=Color("ff8075")
const LILAC:=Color("cbadff")
var c:Control
var m
var s
var buttons:Dictionary={}
var labels:Dictionary={}
var mouse:=Vector2.ZERO

func hit(pt:Vector2) -> String:
	for key in buttons:
		if buttons[key].has_point(pt):return key
	return ""

func al(color:Color,a:float) -> Color:
	return Color(color,clampf(a,0.0,1.0))

func txt(x:float,y:float,value:String,size:int=23,color:Color=WHITE,anchor:float=0.5,bold:bool=true,shadow:bool=false,limit:float=0.0) -> void:
	var font:Font=BOLD if bold else REG
	var w:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if limit>0 and w>limit:
		size=maxi(12,floori(size*limit/w))
		w=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var at:=Vector2(roundf(x-anchor*w),roundf(y+(font.get_ascent(size)-font.get_descent(size))*0.5))
	if shadow:c.draw_string_outline(font,at+Vector2(0,1),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,6,al(INK,color.a*0.87))
	c.draw_string(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func line(a:Vector2,b:Vector2,col:Color,t:float=2.0) -> void:
	c.draw_line(a,b,col,t,true)

func blend(r:Rect2,col:Color,end:Color,horizontal:bool=false) -> void:
	var a:=r.position
	var b:=r.end
	c.draw_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),PackedColorArray([col,end if horizontal else col,end,col if horizontal else end]))

func panel(r:Rect2,fill:Color=INK,border:Color=BRASS,k:float=11.0,t:float=1.5) -> void:
	var a:=r.position
	var b:=r.end
	var pts:=PackedVector2Array([a+Vector2(k,0),Vector2(b.x-k,a.y),Vector2(b.x,a.y+k),b-Vector2(0,k),b-Vector2(k,0),Vector2(a.x+k,b.y),Vector2(a.x,b.y-k),a+Vector2(0,k)])
	if fill.a>0:c.draw_colored_polygon(pts,fill)
	pts.append(pts[0])
	if border.a>0:c.draw_polyline(pts,border,t,true)

func gem(at:Vector2,w:float,h:float,col:Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([at-Vector2(0,h),at+Vector2(w,0),at+Vector2(0,h),at-Vector2(w,0)]),col)

func disk(at:Vector2,r:float,col:Color,width:float=-1) -> void:
	c.draw_circle(at,r,col,width<0,width,true)

func icon(id:String,at:Vector2,r:float,col:Color) -> void:
	var dark:=col.darkened(0.55)
	c.draw_set_transform(at,0,Vector2.ONE*r/24.0)
	match id:
		"sword":
			c.draw_colored_polygon(PackedVector2Array([Vector2(-10,4),Vector2(12,-18),Vector2(23,-22),Vector2(20,-11),Vector2(-3,11)]),col)
			line(Vector2(-7,10),Vector2(18,-15),dark,1.7)
			line(Vector2(-18,-1),Vector2(1,18),col,5)
			line(Vector2(-8,8),Vector2(-19,19),col,5)
			gem(Vector2(-19,19),5,5,col)
		"shield":
			c.draw_colored_polygon(PackedVector2Array([Vector2(0,-23),Vector2(19,-14),Vector2(16,8),Vector2(0,23),Vector2(-16,8),Vector2(-19,-14)]),col)
			c.draw_colored_polygon(PackedVector2Array([Vector2(0,-17),Vector2(14,-11),Vector2(11,5),Vector2(0,16)]),dark)
			gem(Vector2.ZERO,5,10,col)
		"drop","heal":
			disk(Vector2(0,6),16,col)
			c.draw_rect(Rect2(-7,-15,14,15),col)
			line(Vector2(-10,-19),Vector2(10,-19),col,6)
			line(Vector2(-9,6),Vector2(9,6),dark,4)
			line(Vector2(0,-3),Vector2(0,15),dark,4)
		"crown":
			c.draw_colored_polygon(PackedVector2Array([Vector2(-23,-14),Vector2(-10,-4),Vector2(0,-22),Vector2(10,-4),Vector2(23,-14),Vector2(17,10),Vector2(-17,10)]),col)
			line(Vector2(-17,16),Vector2(17,16),col,4)
			gem(Vector2.ZERO,4,7,dark)
		"heart":
			disk(Vector2(-9,-7),12,col)
			disk(Vector2(9,-7),12,col)
			c.draw_colored_polygon(PackedVector2Array([Vector2(-19,0),Vector2(19,0),Vector2(0,21)]),col)
		"wind":
			for i in 3:
				var y:float=(i-1)*12.0
				line(Vector2(-23+i*4,y),Vector2(19-abs(i-1)*7,y),col,5)
				gem(Vector2(19-abs(i-1)*7,y),5,5,col)
		"hour":
			for k in [-1,1]:
				line(Vector2(-17,20*k),Vector2(17,20*k),col,4)
				c.draw_colored_polygon(PackedVector2Array([Vector2(-14,14*k),Vector2(14,14*k),Vector2(0,-3*k)]),col)
		"bolt":
			c.draw_colored_polygon(PackedVector2Array([Vector2(5,-22),Vector2(19,-22),Vector2(4,-4),Vector2(17,-4),Vector2(-12,24),Vector2(-4,4),Vector2(-18,4)]),col)
		"coin":
			disk(Vector2.ZERO,21,col)
			disk(Vector2.ZERO,15,dark,2.5)
			gem(Vector2.ZERO,6,11,dark)
		"star":
			gem(Vector2.ZERO,8,25,col)
			gem(Vector2.ZERO,24,7,col)
			gem(Vector2(-14,-14),3,6,col)
			gem(Vector2(14,14),3,6,col)
		_:
			disk(Vector2.ZERO,12,col,2.5)
			gem(Vector2.ZERO,4,9,col)
			for i in 12:
				var a:=Vector2.from_angle(PI*i/6.0)
				line(a*14,a*(24 if i%3==0 else 19),col,2.3)
	c.draw_set_transform(Vector2.ZERO)

func ornament(x:float,y:float,w:float) -> void:
	for side in [-1,1]:
		line(Vector2(x+side*14,y),Vector2(x+side*w,y),al(GOLD,0.6),1.3)
		gem(Vector2(x+side*w,y),3,3,GOLD)
	gem(Vector2(x,y),6,9,GOLD)

func button(key:String,r:Rect2,label:String,primary:bool=false,size:int=22) -> void:
	buttons[key]=r
	var hover:=r.has_point(mouse)
	var fill:=Color("ffe9a5") if hover else GOLD
	if not primary:fill=Color("24405a") if hover else al(INK,0.88)
	panel(r,fill,WHITE if hover or primary else al(GOLD,0.66),10,1.75)
	if primary:panel(r.grow(-5),Color.TRANSPARENT,al(BRASS,0.88),6,1.0)
	txt(r.get_center().x,r.get_center().y,label,size,INK if primary else WHITE,0.5,true,false,r.size.x-15)

func paint(control:Control,game) -> void:
	c=control
	m=game
	s=m.sim
	mouse=c.get_local_mouse_position()
	buttons.clear()
	labels.clear()
	match s.mode:
		"title":cover()
		"fight":battle()
		"pause","guide":guide()
		"reward":reward()
		"lost","confirm":ending()
		"win":victory()
	if s.mode!="fight":
		button("sound",Rect2(1414,30,150,50),"소리 끔   M" if m.muted else "소리 켬   M",false,19)
	if m.save_error:txt(800,876,"저장 공간을 확인하세요. 진행 기록을 저장하지 못했습니다.",20,RED,0.5,true,true)

func cover() -> void:
	blend(Rect2(0,0,470,900),al(INK,0.99),al(INK,0.94),true)
	blend(Rect2(470,0,590,900),al(INK,0.94),al(INK,0),true)
	blend(Rect2(0,675,1600,225),al(INK,0),al(INK,0.72))
	for i in 28:
		var x:=fmod(71.512*i*i+43.1*i,830)
		var y:=fposmod(134.73*i-m.age*(6.4+i*0.7),920)
		gem(Vector2(x,y),2,4,al(GOLD,0.25+0.19*sin(i+m.age)))
	icon("sun",Vector2(148,177),48,GOLD)
	line(Vector2(214,177),Vector2(278,177),BRASS)
	txt(300,177,"D A W N    K N I G H T",22,GOLD,0)
	txt(102,284,"새벽의 기사",100,WHITE,0)
	txt(110,380,"10층의 해골왕을 쓰러뜨리고 태양을 되찾으세요.",27,GOLD,0,true,false,630)
	txt(110,453,"기사는 적을 찾아가 자동으로 싸웁니다.",24,WHITE,0,false)
	txt(110,495,"당신은 공격할 적을 고르고, 강타를 막고,",24,WHITE,0,false)
	txt(110,537,"전리품으로 기사를 키워 주세요.",24,WHITE,0,false)
	var label:="탑에 오르기    ENTER"
	if not m.saved.is_empty():label="%d층 이어하기    ENTER"%m.saved.floor
	button("enter",Rect2(110,616,365,82),label,true,27)
	button("guide",Rect2(493,616,178,82),"조작법",false,25)
	var start:=110
	if not m.saved.is_empty():
		button("new",Rect2(start,719,168,50),"처음부터",false,20)
		start+=186
	if m.best>0:
		button("hard",Rect2(start,719,168,50),"시련 모드",false,20)
		start+=186
	button("quit",Rect2(start,719,122,50),"끝내기",false,20)
	txt(111,843,"3D 자동 전투 RPG     ·     F11 전체 화면",18,MUTED,0)
	if m.best>0:txt(1537,842,"최단 기록    "+clock(m.best)+("     시련    "+clock(m.hard_best) if m.hard_best>0 else ""),21,GOLD,1,true,true)

func clock(t:float) -> String:
	return "%02d : %02d" % [int(t)/60,int(t)%60]

func guide() -> void:
	var pausing:bool=s.mode=="pause"
	c.draw_rect(Rect2(0,0,1600,900),al(INK,0.77))
	panel(Rect2(268,80,1064,742),al(INK,0.92),BRASS,24,2)
	txt(800,158,"잠시 쉬어 가기" if pausing else "탑을 오르는 법",45,WHITE)
	ornament(800,214,360)
	var rows:=[
		["자동 전투","기사가 가까운 적을 찾아가서 벱니다. 적을 클릭하면 그 적부터 노립니다."],
		["Q    새벽 검기","방 안의 모든 적을 동시에 공격합니다. 적이 많을 때 유리합니다."],
		["Space    반격","붉은 원이 차오를 때 누르세요. 약 1초간 공격을 막고 반격합니다."],
		["E    회복 물약","최대 체력의 42%를 회복합니다. 층이 바뀌면 물약도 다시 채워집니다."],
		["방향키  /  WASD","붉은 원 밖으로 피하세요. 키를 놓으면 자동으로 적을 쫓습니다."],
		["층을 깨면","Z로 검, X로 갑옷을 강화하세요. 축복 하나를 고르면 다음 층이 열립니다."],
		["Tab    속도","1배와 2배를 전환합니다. Esc로 멈추고 F11로 전체 화면을 켭니다."]]
	for i in rows.size():
		var y:int=275+54*i
		txt(328,y,rows[i][0],23,MINT,0)
		txt(557,y,rows[i][1],21,WHITE,0,false,false,716)
	if pausing:
		txt(800,669,"공격력 %d     ·     체력 %d / %d     ·     치명타 %d%%     ·     반격 %d회"%[s.damage(),s.hp,s.maxhp(),s.crit(),s.parries],22,GOLD)
		button("enter",Rect2(452,721,338,63),"계속하기    ESC",true)
		button("title",Rect2(810,721,338,63),"첫 화면으로")
	else:
		txt(800,669,"층에 들어갈 때와 보상을 받을 때 자동으로 저장됩니다.",21,GOLD)
		button("enter",Rect2(626,716,348,64),"돌아가기    ENTER",true)

func ending() -> void:
	c.draw_rect(Rect2(0,0,1600,900),al(INK,0.76))
	panel(Rect2(322,170,956,560),al(INK,0.88),BRASS,20,2)
	icon("sun" if s.mode=="win" else "shield",Vector2(800,265),52,GOLD)
	var heading:="쓰러진 기사"
	var desc:="장비와 축복은 그대로입니다. %d층에서 다시 일어나세요."%s.floor_num
	var info:="이번 층 재도전 보너스     체력 +%d     ·     공격력 +%d"%[32*mini(4,s.failures),7*clampi(s.failures-2,0,6)]
	var action:="%d층 재도전    ENTER"%s.floor_num
	if s.mode=="confirm":
		heading="새로운 여정"
		desc="%d층에 저장한 여정이 사라집니다."%m.saved.floor
		info="처음부터 다시 시작할까요?"
		action="시작하기    ENTER"
	txt(800,375,heading,54,WHITE)
	txt(800,456,desc,26,MUTED)
	txt(800,521,info,24,GOLD)
	button("enter",Rect2(452,596,365,77),action,true,25)
	button("title",Rect2(840,596,307,77),"취소" if s.mode=="confirm" else "첫 화면으로")
func reward() -> void:
	c.draw_rect(Rect2(0,0,1600,900),al(INK,0.80))
	txt(800,65,"%d층   %s   돌파"%[s.floor_num,s.ROOMS[s.floor_num-1]],29,GOLD)
	txt(800,134,"축복을 하나 고르세요",51,WHITE)
	txt(800,201,"원하는 장비를 먼저 강화하세요. 축복을 고르면 %d층으로 이동합니다."%(s.floor_num+1),22,MUTED)
	for i in 3:
		var center:=330+i*470
		var id:String=s.OFFERS[s.floor_num-1][i]
		var item:Array=s.GIFTS[id]
		var tint:Color=[MINT,GOLD,LILAC][i]
		var r:=Rect2(center-215,255,430,339)
		buttons["gift"+str(i)]=r
		var hovered:=r.has_point(mouse)
		if hovered:r.position.y-=8
		var h:=r.position.y
		panel(r,INK.lerp(tint,0.18 if hovered else 0.055),al(tint,1 if hovered else 0.65),20,2.5 if hovered else 1.5)
		panel(r.grow(-8),Color.TRANSPARENT,al(tint,0.33),14,1)
		gem(Vector2(center-175,h+42),19,23,al(tint,0.26))
		txt(center-175,h+42,str(i+1),21,WHITE)
		var pt:=Vector2(center,h+91)
		disk(pt,62,al(tint,0.10))
		disk(pt,57,al(tint,0.63),1.5)
		for j in 4:gem(pt+Vector2.from_angle(j*PI*0.5)*58,4,6,tint)
		icon(item[2],pt,35,tint)
		txt(center,h+190,item[0],32,WHITE)
		txt(center,h+241,item[1],24,tint)
		txt(center,h+290,item[3],19,MUTED,0.5,false,false,388)
	icon("coin",Vector2(214,674),25,GOLD)
	txt(254,674,"%d G"%s.gold,32,GOLD,0)
	txt(192,725,"이번 층  +%d G"%s.floor_gain,20,MUTED,0)
	for i in 2:
		var r:=Rect2(464+i*488,635,460,120)
		var ok:bool=s.gold>=s.price(i)
		var fill:=SKY if ok else al(INK,0.84)
		var color:=GOLD if ok else MUTED
		var button_key:="buy"+str(i)
		buttons[button_key]=r
		if r.has_point(mouse) and ok:fill=Color("30506b")
		var x:=r.position.x
		panel(r,fill,al(color,0.92 if ok else 0.45))
		icon("sword" if i==0 else "shield",Vector2(x+51,695),27,color)
		txt(x+104,674,("Z    검 +%d"%s.blade) if i==0 else ("X    갑옷 +%d"%s.plate),25,WHITE,0)
		txt(x+428,674,"%d G"%s.price(i),24,color,1)
		txt(x+104,718,"강화 시 공격력 +6" if i==0 else "강화 시 체력 +33, 받는 피해 −2",20,MUTED,0)
	var info:="공격력 %d     ·     최대 체력 %d     ·     치명타 %d%%     ·     다음 층에서 체력과 물약 회복"%[s.damage(),s.maxhp(),s.crit()]
	txt(800,821,s.popup if s.info_left>0 else info,22,GOLD if s.info_left>0 else WHITE)

func meter(r:Rect2,ratio:float,col:Color) -> void:
	c.draw_rect(r.grow(3),al(INK,0.96))
	c.draw_rect(r,Color("352f3e"))
	var fill:=Rect2(r.position,Vector2(r.size.x*clampf(ratio,0,1),r.size.y))
	if fill.size.x>0:
		blend(fill,col,col.darkened(0.22))
		line(fill.position,fill.position+Vector2(fill.size.x,0),al(WHITE,0.48),1.8)

func ability(i:int,key:String,keycap:String,name:String,sub:String,symbol:String,tint:Color,cd:float,total:float,urgent:bool) -> void:
	var r:=Rect2(313+i*330,765,314,104)
	buttons[key]=r
	var hover:=r.has_point(mouse)
	var live:=cd<=0
	var effect:=0.26+0.1*sin(m.age*12) if urgent and live else (0.15 if hover else 0.065)
	var color:=tint if live else MUTED
	panel(r,INK.lerp(color,effect),GOLD if hover else al(color,0.92 if live else 0.48),12,3.0 if live and urgent else 1.7)
	var x:=r.position.x
	var at:=Vector2(x+53,817)
	disk(at,35,al(color,0.11))
	disk(at,36,al(color,0.62),1.75)
	if live:
		icon(symbol,at,22,tint)
	elif total>0:
		c.draw_arc(at,35,-PI/2,-PI/2+TAU*(1.0-cd/total),60,color,4,true)
		txt(at.x,at.y,"%.1f"%cd,22,WHITE)
	else:txt(at.x,at.y,"0",28,MUTED)
	txt(x+107,796,name,24,WHITE,0)
	txt(x+107,839,sub,19,color,0)
	var w:=78 if i==1 else 38
	panel(Rect2(x+296-w,781,w,33),color,Color.TRANSPARENT,5)
	txt(x+296-w*0.5,798,keycap,18,INK)

func battle() -> void:
	blend(Rect2(0,0,1600,197),al(INK,0.90),al(INK,0))
	blend(Rect2(0,634,1600,266),al(INK,0),al(INK,0.92))
	if m.flash>0:
		blend(Rect2(0,0,300,900),al(RED,m.flash*1.8),al(RED,0),true)
		blend(Rect2(1300,0,300,900),al(RED,0),al(RED,m.flash*1.8),true)
	var boss:bool=s.floor_num in [5,10]
	panel(Rect2(34,26,378,108),al(INK,0.88),al(BRASS,0.86))
	icon("sun",Vector2(88,79),33,GOLD)
	txt(142,58,"새벽의 기사",22,WHITE,0)
	txt(387,58,"%d / %d"%[s.hp,s.maxhp()],21,WHITE,1)
	meter(Rect2(142,90,244,15),s.hp/s.maxhp(),MINT if s.hp>s.maxhp()*0.35 else RED)
	txt(800,52,("시련   " if s.hard else "")+"%d층   %s"%[s.floor_num,s.ROOMS[s.floor_num-1]],34,WHITE,0.5,true,true)
	if boss:
		var b:Dictionary=s.enemies[0]
		txt(800,97,b.name+("   ·   분노" if s.enraged else "")+"     %d / %d"%[b.hp,b.max],22,GOLD,0.5,true,true)
		meter(Rect2(530,123,540,13),float(b.hp)/b.max,RED)
	else:
		txt(800,101,"무리 %d / %d     ·     남은 적 %d"%[s.wave+1,s.wave_count(),s.alive()],21,GOLD,0.5,true,true)
	panel(Rect2(1176,26,141,55),al(INK,0.9),BRASS)
	icon("coin",Vector2(1206,53),17,GOLD)
	txt(1295,54,str(s.gold+s.floor_gain),22,GOLD,1)
	button("speed",Rect2(1330,26,92,55),"%d배"%s.speed,false,21)
	button("pause",Rect2(1435,26,130,55),"정지  Esc",false,20)
	txt(1553,111,"반격 %d회     ·     %s"%[s.parries,clock(s.time)],20,WHITE,1,true,true)
	for i in 10:
		var place:=Vector2(68+i*34,165)
		if i!=9:line(place,place+Vector2(34,0),GOLD if i<s.floor_num-1 else al(MUTED,0.65),2)
		var tint:=GOLD if i<s.floor_num else MUTED
		var radius:=10 if i==s.floor_num-1 else 7
		if i==4 or i==9:
			disk(place,14,INK)
			icon("crown",place,13,tint)
		else:
			gem(place,radius+2,radius+2,INK)
			gem(place,radius,radius,tint)
			if i>=s.floor_num:gem(place,5,5,INK)
	var tags:Array=[]
	for e in s.enemies:
		if e.hp<=0:continue
		var pos:Vector2=m.screen(e.pos,3.0 if e.boss else (2.59 if e.kind=="mage" else 2.28))
		var active:bool=(s.chosen==e.uid or (s.chosen==-1 and s.target==e.uid))
		var tint:Color=GOLD if active else (MINT if m.focus_id==e.uid else WHITE)
		var bar:=Rect2(pos.x-61,pos.y-25,122,41)
		if e.boss:
			if active:gem(Vector2(pos.x,maxf(169,pos.y)),8,12,GOLD)
			continue
		var placement:=bar
		for offset in [Vector2.ZERO,Vector2(0,-48),Vector2(70,-42),Vector2(-70,-42),Vector2(0,-96),Vector2(130,-30),Vector2(-130,-30),Vector2(140,-80),Vector2(-140,-80)]:
			placement.position=bar.position+offset
			placement.position.y=maxf(142,placement.position.y)
			var good:=true
			for earlier in tags:
				if placement.grow(3).intersects(earlier):good=false
			if good:break
		if placement!=bar:line(placement.get_center(),pos+Vector2(0,22),al(tint,0.66),1.5)
		bar=placement
		pos.x=bar.get_center().x
		tags.append(bar)
		labels[e.uid]=bar
		panel(bar,al(INK,0.85),al(tint,0.88 if active else 0.34),5,1.5)
		txt(pos.x,bar.position.y+14,e.name,17,tint)
		meter(Rect2(pos.x-48,bar.position.y+28,96,6),float(e.hp)/e.max,RED)
		if active:gem(Vector2(pos.x,bar.end.y+7),6,8,GOLD)
	for n in m.notices:
		var at:Vector2=m.screen(n[0],1.73)
		var progress:float=n[4]/0.88
		at+=Vector2(n[5],-70.0*progress-n[6]+30)
		for tag in tags:
			if tag.grow(23).has_point(at):at.y=tag.end.y+24
		txt(at.x,at.y,n[1],n[3],al(n[2],(1-progress)*3),0.5,true,true)
	var danger:Dictionary=s.threat()
	var hint:String=s.TIPS[s.floor_num-1]
	var color:=WHITE
	if s.floor_num==1 and (s.q_cd>0 or s.alive()<2):hint="붉은 원이 나타나면  SPACE를 눌러 반격하세요."
	if s.info_left>0:
		hint=s.popup
		color=GOLD
	elif m.message_left>0:
		hint=m.message
		color=MINT
	elif s.hp<s.maxhp()*0.39 and s.food>0:
		hint="체력이 낮습니다.   E로 물약을 마시세요."
		color=GREEN
	if s.block>0 and m.message_left<=0:
		hint="방패를 들었습니다.   공격이 닿으면 반격합니다."
		color=MINT
	if not danger.is_empty() and s.block<danger.timer:
		if s.block_cd>0:hint="강타!    방향키로 붉은 원 밖으로 피하세요."
		elif m.tempo<1.0:hint="반격 연습    ·    지금 스페이스바를 누르세요!"
		else:hint="강타!    지금  SPACE로 반격하세요!"
		color=Color("ffe0be")
	if s.changing>0:
		hint="다음 무리가 다가옵니다!" if s.wave+1<s.wave_count() else "전투 승리!"
		color=GOLD
	var bg:=Color("922932") if not danger.is_empty() and s.block<danger.timer else al(INK,0.83)
	panel(Rect2(429,674,742,59),bg,al(color,0.53),12)
	txt(800,704,hint,22,color,0.5,true,false,708)
	ability(0,"slash","Q","새벽 검기","모든 적 공격","sword",MINT,s.q_cd,s.q_delay(),false)
	ability(1,"guard","SPACE","반격","약 1초간 방어","shield",GOLD,s.block_cd,s.block_delay(),not danger.is_empty())
	ability(2,"heal","E","물약 ×%d"%s.food,"체력 42% 회복","heal",GREEN,0 if s.food>0 else 1,0,s.hp<=s.maxhp()*0.49)
	txt(50,796,"자동 전투 중" if s.chosen<0 else "우선 공격 중",22,MINT if s.chosen<0 else GOLD,0,true,true)
	txt(50,840,"적 클릭   우선 공격" if s.chosen<0 else "다시 클릭   지정 해제",19,WHITE,0,true,true)
	txt(1548,796,"방향키   이동",20,WHITE,1,true,true)
	txt(1548,840,"M   소리 "+("켜기" if m.muted else "끄기"),19,MUTED,1,true,true)
func victory() -> void:
	blend(Rect2(0,0,570,900),al(INK,1),al(INK,0.92),true)
	blend(Rect2(570,0,460,900),al(INK,0.92),al(INK,0),true)
	for i in 60:
		var x:=fmod(475.4*i+8.11*i*i,1600)
		var y:=fposmod(68.13*i-s.phase_age*(21+i*0.9),920)
		gem(Vector2(x,y),3,6,al(GOLD,0.35+0.34*sin(i+m.age)))
	var sun:=Vector2(206,186)
	for i in 24:
		var d:=Vector2.from_angle(i*PI/12+s.phase_age*0.12)
		line(sun+d*70,sun+d*(95+14*sin(i*2.7+s.phase_age)),al(GOLD,0.4),2)
	icon("sun",sun,67,GOLD)
	txt(112,340,"다시 떠오른 태양",69,WHITE,0)
	txt(115,435,"해골왕이 쓰러지고 탑 너머로 아침이 밝았습니다.",25,GOLD,0)
	txt(115,519,("시련" if s.hard else "일반")+" 모드 완주      "+clock(s.time),27,MINT,0)
	txt(115,575,"적 %d명 처치    ·    반격 %d회    ·    재도전 %d회"%[s.kills,s.parries,s.losses],23,WHITE,0)
	button("enter",Rect2(115,671,305,78),"첫 화면    ENTER",true,25)
	button("hard",Rect2(445,671,285,78),"시련 모드에 도전",false,23)