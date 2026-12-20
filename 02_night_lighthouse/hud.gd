extends RefCounted

const FACE = preload("res://art/text.ttf")
const PAPER := Color("fff6df")
const YELLOW := Color("ffcf66")
const BLUE := Color("8fe8e4")
const DIM := Color("bed0ea")
const NIGHT := Color("0a142d")
const EDGE := Color("41557b")
const RED := Color("ff906a")
var c: Node2D
var sim
var game
var clock := 0.0
var buttons: Dictionary = {}

func box(x:float,y:float,w:float,h:float,col:Color) -> void:
	c.draw_rect(Rect2(x*3,y*3,w*3,h*3),col)

func letters(s:String,x:float,y:float,size:int=24,col:Color=PAPER,align:int=0,shadow:int=3) -> void:
	var width := FACE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var pos:=Vector2(roundf(x*3-width*align/2.0),y*3)
	if shadow>0: c.draw_string_outline(FACE,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,shadow,NIGHT)
	c.draw_string(FACE,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func panel(x:float,y:float,w:float,h:float,border:Color=EDGE,inside:Color=Color("0b1732ec")) -> void:
	for a in [0,1]:
		var col := border if a==0 else inside
		box(x+2+a,y+a,w-4-2*a,h-2*a,col)
		box(x+a,y+2+a,w-2*a,h-4-2*a,col)
		box(x+1+a,y+1+a,w-2-2*a,h-2-2*a,col)

func button(id:String,s:String,x:int,y:int,w:int,primary:bool=true) -> void:
	var r:=Rect2(x*3,y*3,w*3,26*3)
	buttons[id]=r
	var over:=r.has_point(c.get_local_mouse_position())
	panel(x,y+2,w,26,NIGHT,NIGHT)
	if primary:
		panel(x,y,w,26,Color("fff3bd"),Color("ffe8a1") if over else YELLOW)
		box(x+2,y+23,w-4,2,Color("ed9546"))
	else:
		panel(x,y,w,26,BLUE if over else EDGE,Color("203965") if over else NIGHT)
	letters(s,x+w*0.5,y+16,27,NIGHT if primary else PAPER,1,0)

func stamp(sec:float) -> String:
	return "%02d:%02d" % [floori(sec/60),int(sec)%60]

func diamond(x:int,y:int,fill:Color) -> void:
	for i in range(-3,4):
		box(x-3+absi(i),y+i,7-2*absi(i),1,fill)

func title() -> void:
	for x in range(32):
		box(x*10,0,10,172,Color(0.017,0.037,0.115,0.36*clampf((32.0-x)/11,0,1)))
	box(62,40,34,1,YELLOW)
	box(174,40,34,1,YELLOW)
	letters("마지막 뱃길",135,44,32,YELLOW,1,4)
	letters("밤바다 등대",135,91,115,Color("236088"),1,9)
	letters("밤바다 등대",135,88,115,PAPER,1,6)
	letters("세 등대를 밝혀 배를 항구로 이끌어 주세요.",135,111,27,PAPER,1,5)
	button("start","항해 시작     ENTER",65,126,140)
	if game.best_time>0:
		letters("최단 기록  %s     구조  %d / 9" % [stamp(game.best_time),game.best_birds],135,169,22,YELLOW,1,4)
	else:
		letters("높은 길에 남은 아기 갈매기 9마리도 찾아보세요.",135,169,21,PAPER,1,4)
	controls()
	letters("M   소리 "+("켜기" if game.muted else "끄기"),467,17,20,DIM,2,4)

func controls() -> void:
	panel(27,235,426,24,EDGE,Color("0a152efa"))
	for item in [[42,"A D","이동"],[112,"SPACE","점프 / 2단 점프"],[251,"E","점등"],[308,"F","성냥"],[370,"ESC","일시정지"]]:
		var size:float = FACE.get_string_size(item[1],HORIZONTAL_ALIGNMENT_LEFT,-1,21).x/3.0+9
		box(item[0],241,size,12,Color("26456b"))
		letters(item[1],item[0]+size*0.5,250,21,BLUE,1,0)
		letters(item[2],item[0]+size+4,250,22,PAPER,0,0)

func compass() -> void:
	panel(8,8,134,29)
	letters("등불",15,20,23,YELLOW)
	var fuel:float=clampf(sim.fuel,0,100)
	box(35,14,78,6,Color("283955"))
	box(35,14,78*fuel/100,6,YELLOW if fuel>25 else RED)
	for i in range(1,10): box(35+i*7.8,14,0.6,6,NIGHT)
	letters(str(ceili(fuel)),135,20,21,PAPER,2)
	letters("F   성냥  × %d" % sim.sticks,15,32,22,PAPER)
	letters("2단 점프" if sim.air_jump and fuel>12 else "충전 필요" if fuel<=12 else "착지 대기",135,32,20,BLUE if sim.air_jump and fuel>12 else DIM,2)
	panel(150,8,180,29)
	letters("0%d    %s" % [sim.stage+1,sim.LEGS[sim.stage]],160,21,25,PAPER)
	letters(stamp(sim.elapsed),319,21,24,DIM,2)
	box(163,28,154,2,EDGE)
	box(163,28,154*clampf(sim.p.x/sim.tower.x,0,1),2,BLUE)
	diamond(roundi(163+154*sim.camp.x/sim.tower.x),29,YELLOW if sim.camp_on else DIM)
	diamond(317,29,YELLOW)
	box(roundi(162+154*clampf(sim.p.x/sim.tower.x,0,1)),26,3,6,PAPER)
	panel(338,8,134,29)
	letters("갈매기  %d / 3" % sim.rescued_here,346,20,23,PAPER)
	for i in range(3): diamond(435+i*12,17,YELLOW if sim.birds[i].got else EDGE)
	letters("등대에 불 켜기" if sim.camp_on else "화톳불 켜기",346,32,22,BLUE)
	letters("E",461,32,22,YELLOW,2)

func hint(text:String,col:Color=PAPER) -> void:
	var w:=ceilf(FACE.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x/3.0)+26
	panel(roundf((480-w)/2),238,w,23,EDGE,Color("08152df5"))
	letters(text,240,253,25,col,1,0)

func play() -> void:
	compass()
	var target:Vector2=sim.tower if sim.camp_on else sim.camp
	var x:float=target.x-sim.camera
	if x>=12 and x<468:
		var y:=target.y-(40 if sim.camp_on else 48)
		y += sin(clock*4)*1.3
		panel(x-10,y-10,20,16,YELLOW,NIGHT)
		letters("E",x,y+1,26,YELLOW,1,0)
		diamond(roundi(x),roundi(y+8),YELLOW)
	elif x>470:
		letters("▶",470,132,25,YELLOW,2)
	if sim.recover>0:
		hint(sim.message,RED)
	elif not sim.camp_on and sim.near_camp(): hint("E   화톳불 켜기   ·   여기서 다시 시작할 수 있어요.",YELLOW)
	elif sim.camp_on and sim.near_tower(): hint("E   등대 렌즈 맞추기   ·   떠나기 전 갈매기를 확인하세요.",YELLOW)
	elif sim.fuel<24 and sim.sticks>0: hint("등불이 꺼져 가요.   F   성냥 쓰기",RED)
	elif sim.message_t>0: hint(sim.message)
	elif sim.stage==0 and sim.p.x<192: hint("D 로 오른쪽 이동    ·    절벽 끝에서 SPACE 를 길게 누르세요.")
	elif sim.stage==0 and sim.p.x<370 and not sim.birds[0].got: hint("점프 중 SPACE 를 한 번 더 눌러 갈매기를 구하세요.",YELLOW)
	elif sim.stage==0 and sim.p.x<468 and sim.sticks<2: hint("붉은 성냥갑을 모으고  F 로 등불을 채워요.")
	else:
		hint("A D  이동     SPACE  점프 × 2     E  점등     F  성냥     ESC  일시정지",DIM)
	for text in game.words:
		var pos:Vector2 = text[0]
		letters(text[1],clampf(pos.x-sim.camera,31,449),pos.y-8,24,YELLOW,1,5)

func focus() -> void:
	box(0,0,480,270,Color("060e274d"))
	panel(37,73,253,122,Color("7195bb"))
	letters("렌즈 맞추기",56,98,40,PAPER)
	letters("%d / %d" % [sim.locks,sim.stage+1],270,98,30,YELLOW,2)
	letters("빛이 황금색 칸에 들어오면 E를 누르세요.",56,117,26,DIM)
	box(57,132,212,17,Color("273759"))
	var ix:float=57+sim.target()*212
	var rad:float=sim.tolerance()*212
	box(ix-rad,132,2*rad,17,Color("d89937"))
	box(ix-rad,132,2*rad,2,YELLOW)
	box(ix-rad,147,2*rad,2,YELLOW)
	var cx:float=57+sim.cursor()*212
	box(cx-2,129,4,23,PAPER)
	diamond(roundi(cx),125,PAPER)
	if sim.flash<0: letters("조금만 더!    +1초",163,168,25,RED,1)
	elif sim.flash>0: letters("좋아요!",163,168,25,BLUE,1)
	else: letters("E   초점 고정",163,168,25,YELLOW,1)
	letters("A   돌아가기",163,185,20,DIM,1)

func clear_screen() -> void:
	panel(25,49,230,157,Color("6988a1"))
	letters("0%d   /   %s" % [sim.stage+1,sim.LEGS[sim.stage]],140,73,26,BLUE,1)
	letters("등대가 켜졌어요!",140,103,54,YELLOW,1)
	letters("갈매기 구조   %d / 3" % sim.rescued_here,140,126,29,PAPER,1)
	letters("구간 시간  %s    ·    누적  %s" % [stamp(sim.elapsed-sim.leg_start_time),stamp(sim.elapsed)],140,149,23,DIM,1)
	button("next","다음 해안    ENTER" if sim.stage<2 else "항구로    ENTER",65,163,150)

func finish() -> void:
	panel(24,32,238,193,Color("b4a075"))
	letters("세 등대가 모두 빛나는 새벽",143,56,24,BLUE,1)
	letters("무사히 귀항했습니다",143,84,47,YELLOW,1)
	letters("갈매기 %d마리 구조     ·     복귀 %d회" % [sim.rescued,sim.resets],143,106,24,PAPER,1)
	letters("항해 시간   %s" % stamp(sim.elapsed),143,130,36,PAPER,1)
	letters("최단 기록   %s     ·     최다 구조   %d / 9" % [stamp(game.best_time),game.best_birds],143,150,21,DIM,1)
	letters("모든 갈매기를 구했어요!" if sim.rescued==9 else "아직 %d마리가 기다리고 있어요." % (9-sim.rescued),143,168,22,BLUE,1)
	button("start","다시 항해    ENTER",68,181,150)
	panel(86,232,114,21,EDGE)
	letters("ESC   첫 화면으로",143,246,24,PAPER,1,0)

func pause_screen() -> void:
	box(0,0,480,270,Color("04082596"))
	panel(99,24,282,208,EDGE,Color("0a162efb"))
	letters("잠시 정박 중",240,54,44,YELLOW,1)
	letters("화톳불을 켜면 그곳에서 다시 시작합니다.",240,76,24,PAPER,1)
	letters("2단 점프 −12    ·    갈매기 +15    ·    성냥 +52",240,93,22,BLUE,1)
	letters("물에 빠지면 3초가 추가됩니다.",240,109,22,DIM,1)
	button("resume","계속하기     ESC",128,123,224)
	button("retry","저장 지점으로  (+3초)     R",128,158,224,false)
	button("home","처음 화면으로     Q",128,193,224,false)
	letters("M   소리 "+("켜기" if game.muted else "끄기"),240,229,20,PAPER,1)
	controls()

func paint(canvas:Node2D,watch:Node) -> void:
	c=canvas
	game=watch
	sim=game.sim
	clock=game.clock
	buttons.clear()
	match sim.mode:
		"title": title()
		"walk": play()
		"focus": focus()
		"pause": pause_screen()
		"clear": clear_screen()
		"finish": finish()
	if game.notice_t>0:
		panel(198,43,84,19,EDGE)
		letters("소리 꺼짐" if game.muted else "소리 켜짐",240,56,23,PAPER,1)