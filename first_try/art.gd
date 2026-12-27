extends RefCounted

const INK := Color("152d4d")
const BLUE := Color("31517a")
const MILK := Color("fff4d7")
const RED := Color("ed3046")
const RUBY := Color("af1940")
const ROSE := Color("ff6860")
const GOLD := Color("ffb92f")
const SUN := Color("ffe87c")
const SEA := Color("2dbac7")
var _pixel := 1.0
const GLINT := Color("a6fff4")

# Start point, followed by groups of two handles and an end point.
func _curve(a: Array) -> PackedVector2Array:
    var p := PackedVector2Array([Vector2(a[0], a[1])])
    for i in range(2, a.size(), 6):
        var start := p[-1]
        var h1 := Vector2(a[i], a[i + 1])
        var h2 := Vector2(a[i + 2], a[i + 3])
        var end := Vector2(a[i + 4], a[i + 5])
        for j in range(1, 9):
            p.append(start.bezier_interpolate(h1, h2, end, j / 8.0))
    return p

func _screen(p: PackedVector2Array) -> PackedVector2Array:
    if _pixel == 1.0:
        return p
    return Transform2D.IDENTITY.scaled(Vector2.ONE * _pixel) * p

func _stroke(c: Node2D, p: PackedVector2Array, col: Color, w: float) -> void:
    c.draw_polyline(_screen(p),col,w*_pixel,true)

func _shape(c: Node2D, p: PackedVector2Array, fill: Color, w: float = 0.0, edge: Color = INK) -> void:
    if p[-1].is_equal_approx(p[0]):
        p.resize(p.size() - 1)
    c.draw_colored_polygon(_screen(p), fill)
    if w > 0.0:
        p.append(p[0])
        _stroke(c,p, edge, w)

func _oval(c: Node2D, x: float, y: float, rx: float, ry: float, fill: Color, w: float = 0.0, angle: float = 0.0) -> void:
    var p := PackedVector2Array()
    for i in 24:
        p.append(Vector2(x,y) + (Vector2.from_angle(i * TAU / 24.0) * Vector2(rx,ry)).rotated(angle))
    _shape(c,p,fill,w)

func _line(c: Node2D, x: float, y: float, u: float, v: float, col: Color, w: float) -> void:
    c.draw_line(Vector2(x,y)*_pixel, Vector2(u,v)*_pixel, col, w*_pixel, true)

func _scarf(c: Node2D, t: float) -> void:
    var a := 1.8 * sin(t * 8.5)
    var b := 1.2 * sin(t * 8.5 + 1.9)
    _shape(c, _curve([-11,-5, -19,-5,-21,-14+b,-29,-11+a,
        -29,-11+a,-27,-8+a,-28,-6+a, -20,-10+b,-19,-1,-11,-2]), GOLD, 1.3)
    _shape(c, _curve([-12,-5, -19,-5,-20,-15+b,-28,-14+b,
        -32,-13+b,-36,-14+a,-39,-16+a, -39,-15.2+a,-37.7,-14+a,-37,-13+a,
        -38,-12+a,-39,-12+a,-39.5,-11+a,
        -31,-6+b,-26,-13+b,-21,-8, -18,-5,-16,-1,-11,-2]), GOLD, 1.45)
    _stroke(c,_curve([-35,-13+a, -27,-9+b,-25,-18+b,-17,-7]), SUN, 1.2)
    _line(c,-33,-13.4+a,-34,-10.2+a,RED,1.35)
    _line(c,-31,-13.1+a,-32,-10.1+a,RED,0.65)

func _pilot(c: Node2D, t: float) -> void:
    # Pointed ears and one continuous outline around both cheeks.
    _shape(c, _curve([-15.6,-15, -16,-19,-15.9,-25.7,-14.7,-25.5,
        -13,-25.4,-10.9,-23.3,-9.4,-21.6, -7,-22.4,-5,-22.6,-3.4,-22,
        -1.7,-24.4,0.6,-26,1.3,-25.8, 2.2,-25.5,2.7,-20,2.4,-17.1,
        6.4,-10.3,4.2,-4.2,-4,-3.6, -12.4,-2.8,-20.3,-6.2,-15.6,-15]), MILK, 1.65)
    _shape(c,_curve([-14.4,-18, -14.5,-19.5,-14.7,-23.3,-14.1,-23.3,
        -13.3,-23,-11.6,-21.2,-11,-19.9]), Color("ff927f"))
    _shape(c,_curve([-2.2,-20.6, -1.4,-22,0,-23.7,0.5,-23.8,
        0.9,-23.5,1.2,-20.5,1.1,-18.9]), Color("ff927f"))
    _shape(c,_curve([-15,-15, -20,-7,-11,-3,-3.5,-4.4,
        -13,-5,-12,-11,-12,-16]), Color("ffce91"))
    _oval(c,-10.4,-9.6,1.95,1.04,Color("ff9a88"))
    _oval(c,2,-9.9,1.45,0.93,Color("ff9a88"))
    for x in [-7.8, 0.2]:
        if fmod(t + 0.1, 4.7) > 4.57:
            _line(c,x-1.2,-11.1,x+1.3,-11.35,INK,1.1)
        else:
            _oval(c,x,-11.45,1.3,1.79,INK)
            _oval(c,x+0.35,-12.25,0.46,0.5,Color.WHITE)
    _oval(c,-3.6,-10.5,0.95,0.64,INK)
    _stroke(c,_curve([-5.84,-9.4, -5.6,-8.3,-4.05,-8.1,-3.6,-9.8,
        -3.5,-8.4,-2,-8.2,-1.48,-9.4]), INK, 0.85)
    for side in [-1,1]:
        var x := -12.3 if side == -1 else 2.3
        _line(c,x,-9.1,x+side*5,-10.1,INK,0.8)
        _line(c,x,-8,x+side*4.2,-7.0,INK,0.8)
    # Leather strap, brass rims and matching reflections.
    _line(c,-16.3,-14.7,2.7,-18.4,INK,3.8)
    _line(c,-15.8,-14.7,2.4,-18.4,Color("aa5734"),1.62)
    _oval(c,-14.9,-12.1,2.75,3.55,BLUE,1.2,0.15)
    _oval(c,-15.6,-12.05,1.23,1.95,GOLD,0.8,0.15)
    for i in 2:
        var x := -9.38 + 8.64*i
        var y := -17.3 - 1.12*i
        _oval(c,x,y,4.45,3.72,GOLD,1.27,-0.12)
        _oval(c,x,y,3.07,2.45,SEA,0.8,-0.12)
        _line(c,x-2.0,y+1.1,x-0.1,y-1.9,GLINT,1.05)
        _line(c,x-0.3,y+1.45,x+1.42,y-1.3,GLINT,0.52)
    _shape(c,_curve([-14,-5.9, -11,-7,-8,-4,-1.4,-6,
        1.5,-6.8,1.8,-2.8,0,-2.1, -4,-0.3,-11,-0.8,-14.1,-2.5,
        -15.6,-3.4,-15.2,-5.2,-14,-5.9]),GOLD,1.3)
    _line(c,-5,-4,-0.8,-4.7,SUN,1.08)

func _wheel(c: Node2D, x: float, y: float, r: float) -> void:
    _line(c,x-6,10,x,y,INK,2.7)
    _line(c,x+5.6,10,x,y,INK,2.7)
    _oval(c,x,y,r,r,BLUE,1.53)
    _oval(c,x,y,r*0.57,r*0.57,GOLD,1.25)
    _oval(c,x,y,0.85,0.85,INK)

func _hull(c: Node2D) -> void:
    _wheel(c,3.4,20.1,3.9)
    _wheel(c,13.3,21.6,4.8)
    # Fin, rudder flash and horizontal tailplane.
    _shape(c,_curve([-33,3, -35,-1,-36,-9,-31,-8.6,
        -27,-8.1,-25,-3,-22,1]),RED,1.65)
    _line(c,-33.6,-4,-27.6,-4,MILK,1.85)
    _shape(c,_curve([-38.6,0, -36,-1.5,-25,-1.7,-22,0,
        -21,4,-38,4,-38.6,0]),RUBY,1.55)
    # Streamlined fuselage.
    _shape(c,_curve([-33,1.5, -30,-0.7,-20,-0.5,-15,-2.5,
        -11,-0.7,-3,-1,0,-3, 11,-5,22,-5,28,-1,
        33,1.2,33,10,26,13, 19,17,3,16,-7,13,
        -15,10,-25,6,-32,5, -34,4.6,-35,2.6,-33,1.5]),RED,1.85)
    _shape(c,_curve([-28,4.5, -14,7,7,13,24,8,
        24,9,25,11,25,12.4, 10,19,-6,13.8,-15,9,
        -20,6.7,-24,5.7,-28,4.5]),RUBY)
    _shape(c,_curve([-32,2.2, -21,1.1,-4,3,6,2,
        -3,6,-21,4,-32,2.2]),MILK)
    _line(c,-29,3.9,-18,5.7,GOLD,0.85)
    _stroke(c,_curve([-16,-2.25,-10,0.2,-3,-0.3,0.5,-3]),INK,2.35)
    _stroke(c,_curve([-15.9,-2.3,-10,-0.3,-3,-0.6,0,-3]),GOLD,0.93)
    # Envelope insignia.
    _shape(c, PackedVector2Array([Vector2(-13.7,2.1),Vector2(-4,3.3),Vector2(-4.9,9.8),Vector2(-14.6,8.6)]),MILK,1.08)
    _line(c,-13.5,2.55,-9.45,6.4,INK,0.89)
    _line(c,-9.45,6.4,-4.16,3.64,INK,0.89)
    _oval(c,-9.45,6.25,1.0,1.0,RED)
    # Rounded engine cowl and a brass retaining band.
    _shape(c,_curve([23,-3, 35,-2,35,12,24,13.35, 27,9,27,0,23,-3]),RUBY,1.45)
    _shape(c,_curve([22,-3.9, 24,-3.85,26,-3,26.5,-2.5,
        29,1,29.2,9.8,27,12.7, 26,13.6,24,14.1,22.7,14.2,
        25,9,25,0,22,-3.9]),GOLD,1.35)
    _line(c,25.3,-1.95,26.25,0.1,SUN,1.3)
    for i in range(1,3):
        _line(c,17.4+i*2.3,2.25,16.8+i*2.3,5.15,INK,1.2)

func _wings(c: Node2D) -> void:
    for x in [4.8,17.2]:
        _line(c,x,-3,x+1.65,10.9,INK,2.35)
        _line(c,x,-3,x+1.65,10.9,GOLD,0.88)
    _line(c,5.25,-2,18.62,10.5,INK,0.85)
    _line(c,16.95,-2,6.56,10.4,INK,0.85)
    for i in 2:
        var x := 3.9 if i == 0 else -3.8
        var y := -5.3 if i == 0 else 12.35
        _shape(c,_curve([x,y+0.5, x-1.6,y-2.8,x+7,y-3.82,x+17.6,y-3,
            x+23.2,y-2.6,x+24.8,y+0.4,x+21.6,y+1.9,
            x+18.8,y+3.9,x+1.3,y+4.4,x,y+0.5]),RED,1.63)
        _shape(c,_curve([x+1.1,y+0.3, x+7,y+1.7,x+18,y+0.75,x+22.1,y-0.26,
            x+23.8,y+2.9,x+4,y+4.7,x+1.1,y+0.3]),RUBY)
        _stroke(c,_curve([x+2,y-0.6,x+4,y-1.9,x+9,y-2,x+15.2,y-1.8]),ROSE,1.15)
        _line(c,x+16.5,y-2.2,x+17.5,y+2.05,MILK,1.9)
        _line(c,x+14.1,y-2.25,x+15.1,y+2.3,GOLD,0.88)

func _prop(c: Node2D, t: float) -> void:
    var a := t*29.0
    var center := Vector2(34.3,4.5)
    _oval(c,34.3,4.5,4.25,18.4,Color("dbfffb5c"))
    for j in 2:
        var p := PackedVector2Array()
        for i in 14:
            var ang := a + j*PI - i*0.135
            p.append(center + Vector2(4.15*cos(ang),18.3*sin(ang)))
        _stroke(c,p,Color("fffaf1c0"),1.05)
    var axis := Vector2(2.7*cos(a),16.5*sin(a))
    for d in [-1,1]:
        var tip: Vector2 = center + axis*d
        c.draw_line(center*_pixel,tip*_pixel,INK,3.15*_pixel,true)
        c.draw_line(center*_pixel,tip*_pixel,MILK,1.49*_pixel,true)
        c.draw_line(center.lerp(tip,0.8)*_pixel,tip*_pixel,GOLD,1.74*_pixel,true)
    _oval(c,34.3,4.5,3.58,3.75,GOLD,1.45)
    _oval(c,35.22,3.25,1.53,0.96,SUN,0,-0.25)

func plane(c: Node2D, at: Vector2, tilt: float, t: float, size: float = 1.0) -> void:
    # Keep Godot's one-pixel antialiasing fringe narrow on the title screen.
    _pixel = maxf(1.0, size)
    size /= _pixel
    c.draw_set_transform(at, tilt, Vector2.ONE * size)
    _scarf(c,t)
    _pilot(c,t)
    _hull(c)
    _wings(c)
    _prop(c,t)
    c.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
