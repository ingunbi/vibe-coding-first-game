extends RefCounted

const FONT = preload("res://font.ttf")
const INK = Color("18385a")
const NAVY = Color("244f78")
const RED = Color("df3d46")
const GOLD = Color("ffc549")
const IVORY = Color("fff9e9")
const PAPER = Color("fffefa")
const MINT = Color("1d908b")
const SHADE = Color("10334b48")

func panel(c, x, y, w, h, r, ink, edge = INK, thick = 0):
    var b := StyleBoxFlat.new()
    b.bg_color = ink
    b.set_corner_radius_all(r)
    b.set_border_width_all(thick)
    b.border_color = edge
    b.anti_aliasing = true
    c.draw_style_box(b, Rect2(x,y,w,h))

func label(c, x, y, text, size, color = INK, bold = 0):
    var pos := Vector2(x - round(FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2), y)
    if bold > 0:
        c.draw_string_outline(FONT,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,bold,color)
    c.draw_string(FONT,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func line(c, a, b, col, width):
    c.draw_line(Vector2(a[0],a[1]),Vector2(b[0],b[1]),col,width,true)

func dot(c,x,y,r,col):
    c.draw_circle(Vector2(x,y),r,col,true,-1,true)

func poly(c,points,col):
    c.draw_colored_polygon(PackedVector2Array(points),col)

func star(c,x,y,s,col):
    poly(c,[Vector2(x,y-s),Vector2(x+s*0.25,y-s*0.23),Vector2(x+s*0.8,y),Vector2(x+s*0.25,y+s*0.23),Vector2(x,y+s),Vector2(x-s*0.25,y+s*0.23),Vector2(x-s*0.8,y),Vector2(x-s*0.25,y-s*0.23)],col)

func letter(c,x,y,s,angle):
    c.draw_set_transform(Vector2(x,y),angle,Vector2(s,s))
    panel(c,-21,-12,42,29,5,INK)
    panel(c,-21,-15,42,29,5,IVORY,INK,2)
    line(c,[-19,11],[0,-2],Color("daaf72"),1.5)
    line(c,[0,-2],[19,11],Color("daaf72"),1.5)
    poly(c,[Vector2(-18,-12),Vector2(18,-12),Vector2(0,2)],Color.WHITE)
    line(c,[-19,-12],[0,2],INK,2)
    line(c,[0,2],[19,-12],INK,2)
    dot(c,0,2,5,RED)
    dot(c,-1,1,1.8,IVORY)
    c.draw_set_transform(Vector2.ZERO)

func paper(c,x,y,w,h):
    panel(c,x+5,y+10,w,h,28,SHADE)
    panel(c,x,y,w,h,26,IVORY,INK,4)
    for i in int((w-44)/28):
        var sx = x+23+28*i
        var col = RED if i % 2 == 0 else NAVY
        for yy in [y+11,y+h-20]:
            poly(c,[Vector2(sx,yy+9),Vector2(sx+8,yy),Vector2(sx+22,yy),Vector2(sx+14,yy+9)],col)

func action(c,x,y,text):
    panel(c,x-165,y-28+5,330,58,29,INK)
    panel(c,x-165,y-28,330,58,29,RED,INK,3)
    line(c,[x-135,y-22],[x+135,y-22],Color("ff7163"),2)
    label(c,x,y+9,text,23,PAPER,1)

func cover(c):
    var bob = sin(c.t*2.5)
    paper(c,57,53,491,350)
    line(c,[156,111],[448,111],Color("a7c2c1"),1.8)
    panel(c,198,90,210,38,18,IVORY)
    label(c,303,117,"S K Y    M A I L",21,MINT,1)
    label(c,303,201,"하늘 우편배달",63,Color("e8ce9f"),3)
    label(c,303,196,"하늘 우편배달",63,INK,3)
    label(c,303,244,"관문 사이로 날아 편지를 모아요",22,INK,1)
    label(c,303,280,"관문 하나에 1점   +   편지 한 통에 1점",19,NAVY)
    action(c,302,332,"스페이스바로 출발")
    for i in 14:
        dot(c,572+i*8,242+sin(i*0.33+c.t)*9,2+i*0.33,Color(1,1,1,0.75))
    c.art.plane(c,Vector2(750,242+9*bob),-0.08+bob*0.025,c.t,3.05)
    letter(c,611,143+4*bob,1.03,-0.19)
    letter(c,863,119-7*bob,0.74,0.24)
    star(c,648,168,9,IVORY)
    star(c,812,124,13,PAPER)
    star(c,896,300,12,PAPER)
    panel(c,591,357,312,46,23,INK)
    label(c,747,387,"최고 기록   %d점" % c.best if c.best>0 else "한 번 누를 때마다 위로!",20,PAPER,1)
    panel(c,157,450,646,48,22,Color("153552ef"))
    label(c,480,482,"Esc  일시정지    ·    R  재출발    ·    F11  전체 화면    ·    M  소리 " + ("켜기" if c.muted else "끄기"),18,PAPER)

func post(c, x, edge, sign_y, idx):
    var bottom = sign_y > 0
    c.draw_set_transform(Vector2(x,edge),0,Vector2(1,sign_y))
    var tall = 555 - edge if bottom else edge + 10
    panel(c,-24,9,48,tall,3,IVORY,INK,3)
    var k = 25
    while k < tall+5:
        poly(c,[Vector2(-21,k+17),Vector2(21,k),Vector2(21,k+23),Vector2(-21,k+40)], RED)
        k += 48
    panel(c,10,13,11,tall,1,Color("61234d33"))
    panel(c,-17,13,4,tall,1,Color("ffffff76"))
    panel(c,-28,17,56,14,4,NAVY,INK,3)
    panel(c,-34,0,68,23,7,GOLD,INK,3)
    panel(c,-28,4,56,4,2,Color("fff6a8"))
    for sx in [-23,23]:
        dot(c,sx,13,3,INK)
    c.draw_set_transform(Vector2.ZERO)
    if bottom:
        var badge_y = minf(edge+54, 515)
        dot(c,x,badge_y,20,INK)
        dot(c,x,badge_y,16,IVORY)
        if idx<999:
            label(c,x,badge_y+6,str(idx+1),19 if idx<99 else 14,INK,1)
        else:
            star(c,x,badge_y,11,RED)

func gate(c,x,cy,gap,i,collected):
    post(c,x,cy-gap/2.0,-1,i)
    post(c,x,cy+gap/2.0,1,i)
    if not collected:
        var wave = sin(c.t*5.5+i)
        dot(c,x,cy,31+wave*2,Color("fffac45a"))
        dot(c,x,cy,25,GOLD)
        dot(c,x,cy,22,Color("ffe999"))
        letter(c,x,cy,0.93,wave*0.095)
        star(c,x+21,cy-20,6+3*wave,PAPER)
        star(c,x-27,cy+12,5-3*wave,PAPER)

func wake(c):
    for i in range(0,c.trail.size(),4):
        dot(c,c.X-35-i*2.85,c.trail[i]+4.5*sin(c.t*12+i*0.1),5.2-i*0.092,Color(1,1,1,0.9-i/53.0))
    for a in c.sparks:
        var u = minf(1.0,(c.t-a.z)/0.55)
        for j in 9:
            var p = Vector2(a.x,a.y)+Vector2.from_angle(TAU*j/9)*(26+u*50)
            star(c,p.x,p.y,11*(1-u),GOLD if j%2 == 1 else PAPER)

func hud(c):
    panel(c,19,15,180,47,22,INK)
    label(c,109,46,"관문   %d" % c.passed,22,PAPER,1)
    panel(c,210,15,180,47,22,INK)
    letter(c,243,38,0.6,-0.12)
    label(c,316,46,"편지  %d" % c.mail,21,PAPER,1)
    panel(c,405,15,150,47,22,GOLD,INK,2)
    label(c,480,47,"%d점" % (c.passed + c.mail),24,INK,1)
    if c.t - c.mark_at < 1.35 and c.mode == c.Mode.PLAY:
        panel(c,563,16,151,45,22,IVORY,INK,2)
        label(c,639,45,"%d개 통과!" % c.mark,18,MINT,1)
    panel(c,723,15,218,47,22,INK)
    label(c,832,46,"최고 기록  %d점" % c.best,20,IVORY)
    if c.muted and (c.t - c.mark_at >= 1.35 or c.mode != c.Mode.PLAY):
        panel(c,575,16,130,45,22,IVORY,INK,2)
        label(c,641,46,"소리 끔",18,INK,1)

func result(c):
    c.draw_rect(Rect2(0,0,960,540),Color("0b254b67"))
    paper(c,266,87,520,360)
    var pause = c.mode == c.Mode.PAUSED
    label(c,526,171,"잠시 멈춤" if pause else "비행 종료",42,INK,2)
    label(c,526,217,"Esc를 눌러 계속 날아요" if pause else c.message,23,MINT if pause else RED,1)
    line(c,[319,241],[732,241],Color("dac9a9"),2)
    label(c,526,283,"관문 %d개   +   편지 %d통   =   %d점" % [c.passed,c.mail,c.passed+c.mail],23,INK,1)
    if not pause:
        label(c,526,325,("신기록!    %d점" if c.new_best else "최고 기록    %d점") % c.best,20,RED if c.new_best else NAVY,1)
    else:
        label(c,526,325,"R   처음부터 다시 시작",19,NAVY)
    action(c,526,381,"스페이스바로 계속" if pause else "스페이스바로 재도전")
