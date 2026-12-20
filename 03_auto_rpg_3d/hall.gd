extends Node3D
## The Dawn Hall. One mesh per finish, with a separate surface for the moving veil.
const MID := Color("40506a")
const LIT := Color("65788d")
const DEEP := Color("172238")
const EDGE := Color("343e57")
const BRASS := Color("b37b43")
const GOLD := Color("edbc67")
const AMBER := Color("ff9c33")
const CREAM := Color("fff19f")
const BACK := -6.1
const TOP := 2.36
var _rng := RandomNumberGenerator.new()
var _sets: Array = []
var _hall: Node3D
var _family := -1
var _tone: Color
var _pale: Color
var _cloth: Color
var _haze: Color
var _ember: Color
var _flames: Array = []
var _time := 0.0
var _wisps: MultiMesh
var _seeds: Array = []

const VEIL = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 dye : source_color;
float hash(vec2 p) {return fract(sin(dot(mod(p,231.), vec2(41.93,63.11))) * 4375.46);}
void fragment(){
	vec2 p=(UV-vec2(.5,.36))*vec2(2.,2.82);
	float r=length(vec2(p.x,min(0.,p.y)));
	if (r>1.) discard;
	float t=TIME*.8;
	vec3 col=vec3(.003,.006,.021);
	float curtains=sin(p.x*7.0+sin(p.y*3.0+t)*.7+t);
	float vein=sin(p.x*22.0+p.y*3.0+curtains*2.5-t);
	float f=.13+.38*pow(r,3.)+.14*curtains+.018*vein;
	vec2 id=floor(vec2(p.x*29.,p.y*10.+TIME*.45));
	vec2 q=fract(vec2(p.x*29.,p.y*10.+TIME*.45))-.5;
	float sparkles=step(.94,hash(id))*(1.0-smoothstep(.0,.075,length(q)))*.65;
	col+=dye.rgb*(max(.04,f)+1.0*pow(r,14.)+pow(UV.y,8.)+.3*smoothstep(.3,1.,UV.y))*vec3(.71,.73,.78);
	ALBEDO=col+sparkles;
}
"""
const SKY = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 dye : source_color;
float hash(vec2 p) {return fract(sin(dot(p, vec2(43.93,63.11))) * 4375.46);}
void fragment(){
	vec2 u=UV*vec2(46.,19.);
	float a=sin(u.x*1.1+sin(u.y*.35)+TIME*.04);
	float clouds=sin(u.y*3.+sin(u.x*.41+TIME*.14)*1.5+a*.48);
	float v=exp(-.72*abs(u.y-10.5));
	vec2 f=fract(u*7.)-.5;
	float h=hash(floor(u*7.));
	float stars=step(.97,h)*(1.-smoothstep(.01,.08,length(f)))*(.5+sin(h*300.+TIME)*.3);
	ALBEDO = vec3(.017,.033,.096) + dye.rgb*max(0.,.07+.27*v+.04*clouds+.04*a)+stars;
}
"""

func arrange(floor_num:int) -> void:
	var k:= 0 if floor_num<=3 else (1 if floor_num<=6 else (2 if floor_num<=9 else 3))
	if _family == k: return
	_family=k
	if _hall:
		remove_child(_hall)
		_hall.queue_free()
	_flames.clear()
	_seeds.clear()
	_sets.clear()
	_hall=Node3D.new()
	add_child(_hall)
	_rng.seed=8133+33*k
	_tone=[Color("38e4f2"),Color("ff932c"),Color("ba74ff"),Color("ff314c")][k]
	_pale=_tone.lerp(Color.WHITE,.55)
	_cloth=[Color("107282"),Color("a73f30"),Color("71338d"),Color("a62336")][k]
	_haze=[Color("233156"),Color("492333"),Color("291649"),Color("45132e")][k]
	_ember=[Color("ffb03a"),Color("ffcb39"),Color("59e5fe"),Color("f7541b")][k]
	for i in 4:
		var s:=SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sets.append(s)
	_lighting()
	_floor()
	_portal()
	_decor()
	_relics()
	_scenery()
	_particles()
	for i in 4:
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.roughness=[.8,.44,.36,.42][i]
		mat.metallic=.42 if i==1 else .08
		if i==2 or i==3:
			mat.emission_enabled=true
			mat.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
			mat.emission=Color.WHITE
			mat.emission_energy_multiplier=2.23 if i==2 else .48
		var m:=MeshInstance3D.new()
		m.mesh=_sets[i].commit()
		m.material_override=mat
		if i>=2:m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hall.add_child(m)
	_sets.clear()

# Vertices use the Godot clockwise front face and a flat normal per facet.
func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,col:Color,kind:int=0) -> void:
	var s:SurfaceTool=_sets[kind]
	var norm:=(c-a).cross(b-a).normalized()
	var swap:=norm.dot(n)<0
	s.set_normal(-norm if swap else norm)
	s.set_color(col)
	for point in ([a,c,b,a,d,c] if swap else [a,b,c,a,c,d]):
		s.add_vertex(point)

func _box(x:float,y:float,z:float,w:float,h:float,l:float,color:Color,kind:int=0) -> void:
	var a:=Vector3(x-w*.5,y-h*.5,z-l*.5)
	var u:=Vector3(w,0,0)
	var v:=Vector3(0,h,0)
	var t:=Vector3(0,0,l)
	var b:=a+u+v+t
	_face(a+t,a+t+v,b,a+t+u,Vector3.BACK,color,kind)
	_face(a,a+u,a+u+v,a+v,Vector3.FORWARD,color,kind)
	_face(a+v,a+v+u,b,a+v+t,Vector3.UP,color,kind)
	_face(a,a+t,a+t+u,a+u,Vector3.DOWN,color,kind)
	_face(a,a+v,a+v+t,a+t,Vector3.LEFT,color,kind)
	_face(a+u,a+u+t,b,a+u+v,Vector3.RIGHT,color,kind)

func _taper(p:Vector3,bottom:float,top:float,height:float,sides:int,col:Color,kind:int=0,skew:float=0.0) -> void:
	var apex:=p+Vector3(skew,height,0)
	for i in sides:
		var a:=(i+.5)*TAU/sides
		var r:=Vector3(cos(a),0,sin(a))
		var z:=Vector3(cos(a+TAU/sides),0,sin(a+TAU/sides))
		var shade:=col.darkened(.10 if i%2==0 else 0.0)
		var u:=p+bottom*r
		var v:=p+bottom*z
		var t:=apex+top*r
		var q:=apex+top*z
		_face(u,v,q,t,z+r,shade,kind)
		if top>.009:_face(t,q,apex,apex,Vector3.UP,shade,kind)

func _tile(x:float,z:float,c:Color) -> void:
	var o:=Vector3(x,-.041,z)
	var outline:=[Vector2(-.44,-.493),Vector2(.44,-.493),Vector2(.493,-.44),Vector2(.493,.44),Vector2(.44,.493),Vector2(-.44,.493),Vector2(-.493,.44),Vector2(-.493,-.44)]
	var y:=Vector3.UP*_rng.randf_range(.029,.039)
	for i in 8:
		var a:Vector2=outline[i]
		var b:Vector2=outline[(i+1)%8]
		var av:=Vector3(a.x,0,a.y)
		var bv:=Vector3(b.x,0,b.y)
		var u:=o+av*.948+y
		var v:=o+bv*.948+y
		_face(o+av,o+bv,v,u,av+bv,c.lightened(.036),0)
		_face(u,v,o+y,o+y,Vector3.UP,c,0)

func _ring(o:Vector3,r:float,width:float,a:float,b:float,color:Color,kind:int=1,flat:bool=true,n:int=64) -> void:
	var y:=Vector3.BACK if flat else Vector3.UP
	var normal:=Vector3.UP if flat else Vector3.BACK
	for i in n:
		var v:=lerpf(a,b,float(i)/n)
		var u:=lerpf(a,b,float(i+1)/n)
		var p:=Vector3.RIGHT*cos(v)+y*sin(v)
		var q:=Vector3.RIGHT*cos(u)+y*sin(u)
		_face(o+p*r,o+p*(r+width),o+q*(r+width),o+q*r,normal,color,kind)

func _diamond(o:Vector3,right:Vector3,v:Vector3,col:Color,kind:int) -> void:
	_face(o+v,o+right,o-v,o-right,Vector3.BACK if absf(v.y)>0 else Vector3.UP,col,kind)

func _floor() -> void:
	_box(0,-.23,0,17,.37,12,DEEP)
	for i in range(-8,8):
		for j in range(-5,6):
			var tint:Color=[Color("414966"),Color("444862"),Color("3b4860"),Color("494b63"),Color("484c65")][_rng.randi_range(0,4)]
			if abs(i+.5)>4.5 or abs(j+.5)>3.5:tint=tint.darkened(.24)
			_tile(i+.5,j+.5,tint.darkened(.19+.25*clampf((Vector2(i+.5,j+.5).length()-2.)*.25,0,1)))
	var o:=Vector3(0,.001,0)
	_ring(o,3.05,.13,0,TAU,DEEP,0)
	_ring(o+Vector3.UP*.001,3.07,.057,0,TAU,BRASS)
	_ring(o,2.77,.032,0,TAU,BRASS)
	_ring(o+Vector3.UP*.001,1.22,.022,0,TAU,BRASS)
	for i in 12:
		var a:=i*TAU/12
		var dir:=Vector3(cos(a),0,sin(a))
		var ortho:=dir.cross(Vector3.UP)
		_ring(o,2.92,.024,a+.09,a+.43,_tone.darkened(.52),3,true,6)
		var pos:=o+dir*2.934+Vector3.UP*.003
		_diamond(pos,ortho*.108,dir*.237,BRASS,1)
		_diamond(pos+Vector3.UP*.002,ortho*.052,dir*.12,_tone.darkened(.13),3)
		if i%3==0:
			_diamond(o+dir*.86,ortho*.154,dir*.83,Color("665750"),1)
	_diamond(o+Vector3.UP*.004,Vector3.RIGHT*.46,Vector3.BACK*.48,BRASS,1)
	_diamond(o+Vector3.UP*.006,Vector3.RIGHT*.35,Vector3.BACK*.37,EDGE,0)
	for side in [-1,1]:
		_box(side*5.04,-.02,.1,.065,.054,8.3,BRASS,1)
		_box(side*5.18,-.02,.1,.023,.055,8.3,GOLD,1)
	for i in 5:
		_box(0,.081+i*.16,-4.00-i*.43,5.68-i*.31,.16,1.2,MID if i%2==0 else EDGE)
		_box(0,.15+i*.16,-3.40-i*.43,5.64-i*.31,.026,.032,BRASS,1)
		_box(0,.081+i*.16,-3.40-i*.43,1.63,.171,.06,_cloth.darkened(.14))
		_box(0,.17+i*.16,-3.62-i*.43,1.63,.014,.42,_cloth)
		for sx in [-1,1]:_box(sx*.742,.178+i*.16,-3.62-i*.43,.038,.009,.42,GOLD,1)

func _plane(o:Vector3,size:Vector2,code:String) -> void:
	var face:=QuadMesh.new()
	face.size=size
	var mesh:=MeshInstance3D.new()
	mesh.mesh=face
	mesh.position=o
	var mat:=ShaderMaterial.new()
	var s:=Shader.new()
	s.code=code
	mat.shader=s
	mat.set_shader_parameter("dye",_tone)
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hall.add_child(mesh)

func _portal() -> void:
	var o:=Vector3(0,TOP,BACK)
	_plane(Vector3(0,2.35,BACK),Vector2(3.0,3.5),VEIL)
	_box(0,.41,BACK,4.2,.81,1.55,EDGE)
	for i in 17:
		var a:=i*PI/17+.008
		var b:=(i+1)*PI/17-.008
		var u:=Vector3(cos(a),sin(a),0)
		var v:=Vector3(cos(b),sin(b),0)
		var p:=o+Vector3.BACK*.22
		var r:=1.45
		var t:=2.1 if i%4==0 else 2.0
		var d:=Vector3.FORWARD*.57
		_face(p+u*r,p+u*t,p+v*t,p+v*r,Vector3.BACK,MID if i%2==0 else EDGE)
		_face(p+u*r,p+u*r+d,p+v*r+d,p+v*r,-(u+v),BRASS,1)
		_face(p+u*t,p+u*t+d,p+v*t+d,p+v*t,u+v,MID)
		_ring(p+Vector3.BACK*.01,1.54,.058,a,b,BRASS,1,false,3)
		_ring(p+Vector3.BACK*.01,1.89,.048,a,b,BRASS,1,false,3)
		var dir:=(u+v).normalized()
		var edge_axis:=dir.cross(Vector3.BACK)
		var center:=p+dir*1.744+Vector3.BACK*.018
		_diamond(center,edge_axis*.103,dir*.143,GOLD,1)
		_diamond(center+Vector3.BACK*.006,edge_axis*.057,dir*.089,_tone,2)
	_ring(o+Vector3.BACK*.26,1.39,.06,0,PI,_tone,2,false)
	for side in [-1,1]:
		var x:float=side*1.72
		_box(x,1.54,BACK,.56,1.7,.45,MID)
		_box(x,1.54,BACK+.235,.25,1.7,.032,DEEP)
		_box(side*1.416,1.54,BACK+.262,.061,1.66,.033,_tone,2)
		for h in [1.,2.34]:
			_box(x,h,BACK,.72,.15,.69,BRASS,1)
			_box(x,h+.09,BACK,.78,.065,.7,GOLD,1)
		_diamond(Vector3(x,1.72,BACK+.264),Vector3.RIGHT*.091,Vector3.UP*.38,_tone,2)
	var center:=o+Vector3.BACK*.35
	_ring(center,.69,.027,0,TAU,_pale,2,false)
	_ring(center,.81,.013,0,TAU,_tone,2,false)
	for i in 12:
		var a:=i*PI/6
		var dir:=Vector3(cos(a),sin(a),0)
		_diamond(center+dir*.79,dir.cross(Vector3.BACK)*.046,dir*(.25 if i%3==0 else .10),_pale,2)
	_diamond(center,Vector3.RIGHT*.37,Vector3.UP*.64,_pale,2)
	_diamond(center+Vector3.BACK*.01,Vector3.RIGHT*.28,Vector3.UP*.51,DEEP,0)
	_diamond(center+Vector3.BACK*.02,Vector3.RIGHT*.112,Vector3.UP*.24,CREAM,2)
	_light(Vector3(0,1.9,-4.2),_tone,4.,5.3)

func _post(x:float,z:float,h:float,scale_factor:float) -> void:
	var u:=scale_factor
	_box(x,h*.5,z,.78*u,h,.78*u,EDGE)
	_box(x,h*.5,z+.397*u,.48*u,h,.035,DEEP)
	for side in [-1,1]:
		_box(x+u*.32*side,h*.5,z+u*.4,u*.058,h,.08,LIT)
	for y in [.22,.56,h-.3]:
		_box(x,y,z,1.12*u,.3,1.12*u,MID)
		_box(x,y+.16,z,1.18*u,.074,1.18*u,BRASS,1)
		_box(x,y-.14,z,1.16*u,.072,1.16*u,LIT)
	_box(x,h,z,1.27*u,.27,1.27*u,MID)
	_taper(Vector3(x,h+.14,z),.53*u,.02,1.11,4,MID)
	_diamond(Vector3(x,1.46,z+.43*u),Vector3.RIGHT*.155*u,Vector3.UP*.54,BRASS,1)
	_diamond(Vector3(x,1.46,z+.46*u),Vector3.RIGHT*.084*u,Vector3.UP*.37,_tone,2)

func _fire(x:float,z:float,h:float) -> void:
	var o:=Vector3(x,h,z)
	_taper(Vector3(x,0,z),.41,.27,.21,8,MID)
	_taper(Vector3(x,.21,z),.22,.18,h-.5,8,BRASS,1)
	_taper(o-Vector3.UP*.32,.19,.44,.27,10,DEEP)
	_taper(o-Vector3.UP*.058,.445,.448,.071,10,GOLD,1)
	_taper(o,.33,.298,.046,10,AMBER,2)
	for i in 4:
		var flame:=MeshInstance3D.new()
		var mesh:=SphereMesh.new()
		mesh.radial_segments=6
		mesh.rings=4
		mesh.radius=.155 if i==0 else .092
		mesh.height=.69 if i==0 else .52
		flame.mesh=mesh
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=CREAM if i==0 else _ember
		mat.emission_enabled=true
		mat.emission=mat.albedo_color
		mat.emission_energy_multiplier=3.8
		flame.material_override=mat
		flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position=o+Vector3.ZERO if i==0 else o+Vector3(sin(i*TAU/3)*.15,0,cos(i*TAU/3)*.15)
		flame.position.y+=.30 if i==0 else .19
		_hall.add_child(flame)
		_flames.append([flame,flame.position,_rng.randf()*7.0])
	_light(o+Vector3.UP*.56,_ember,3.45,4.4)

func _crystal(x:float,z:float,foot:float,scale_factor:float) -> void:
	for j in range(-1,2):
		var u:=scale_factor*(1.0 if j==0 else .52+_rng.randf()*.29)
		var o:=Vector3(x+j*scale_factor*.18,foot,z+_rng.randf_range(-.12,.12))
		var bias:=u*(j*.31+.03)
		_taper(o,.135*u,.16*u,.68*u,5,_tone.darkened(.11),3,bias)
		var upper:=o+Vector3(bias,.68*u,0)
		_taper(upper,.16*u,.001,u*.34,5,_tone,2,bias*.47)
		_taper(o,.175*u,.149*u,.18*u,5,MID)

func _flag(x:float,z:float,y:float) -> void:
	_box(x,y,z,1.60,.052,.09,GOLD,1)
	for side in [-1,1]:
		_box(x+side*.79,y,z,.12,.14,.13,GOLD,1)
	_box(x,y-1.02,z,1.18,2.0,.05,_cloth)
	_face(Vector3(x-.59,y-2.02,z+.025),Vector3(x+.59,y-2.02,z+.025),Vector3(x,y-2.52,z+.025),Vector3(x,y-2.52,z+.025),Vector3.BACK,_cloth)
	for side in [-1,1]:
		_box(x+side*.53,y-1,z+.033,.035,1.95,.035,GOLD,1)
		_box(x+side*.38,y,z,.085,.19,.16,BRASS,1)
	var o:=Vector3(x,y-1.17,z+.05)
	_diamond(o,Vector3.RIGHT*.37,Vector3.UP*.52,GOLD,1)
	_diamond(o+Vector3.BACK*.02,Vector3.RIGHT*.26,Vector3.UP*.39,_cloth,0)
	_diamond(o+Vector3.BACK*.046,Vector3.RIGHT*.085,Vector3.UP*.81,GOLD,1)

func _decor() -> void:
	for s in [-1,1]:
		_post(s*2.77,-5.37,5.3,1.04)
		_post(s*5.64,-4.84,5.9,1.23)
		_post(s*6.55,-1.35,4.32,1.25)
		_post(s*6.70,2.91,4.0,.95)
		_box(s*4.1,4.18,-5.16,3.23,.34,.72,EDGE)
		_box(s*4.1,3.96,-5.16,3.19,.114,.76,BRASS,1)
		_flag(s*4.14,-4.87,3.90)
		_fire(s*3.13,-3.36,1.28)
		_fire(s*5.96,1.62,.89)
		_crystal(s*4.93,-3.8,.0,1.31)
		_crystal(s*2.61,-4.76,.0,.84)
		_crystal(s*5.93,-.28,.0,.77)
		_crystal(s*5.51,3.2,0,.69)
		for i in 43:
			var x:=_rng.randf_range(2.94,6.3)
			var z:=_rng.randf_range(-4.43,-3.17)
			if i>22:
				x=_rng.randf_range(5.24,6.35)
				z=_rng.randf_range(-3.33,3.52)
			var w:=_rng.randf_range(.045,.31)
			_taper(Vector3(s*x,0,z),w,w*.77,w*_rng.randf_range(.38,.99),5,MID if i%2==0 else EDGE)
		if _family==3:
			for i in 6:
				var o:=Vector3(s*(3.15+i*.43),0,-6.48)
				_taper(o,.4,.025,2.6+.27*i,5,BRASS,1,s*.49)

func _relics() -> void:
	if _family==3:
		# The empty throne rests on the landing of the red gate.
		_box(0,1.05,-5.30,1.78,.46,.72,DEEP)
		_box(0,1.29,-5.30,1.92,.11,.75,BRASS,1)
		_box(0,1.41,-5.34,1.49,.16,.67,_cloth)
		_box(0,1.93,-5.63,1.46,1.28,.16,DEEP)
		_box(0,1.94,-5.53,1.25,1.23,.08,_cloth.darkened(.29))
		_diamond(Vector3(0,2.11,-5.46),Vector3.RIGHT*.23,Vector3.UP*.38,GOLD,1)
		_diamond(Vector3(0,2.11,-5.45),Vector3.RIGHT*.14,Vector3.UP*.24,_tone,2)
		for s in [-1,1]:
			_box(s*.82,1.72,-5.3,.25,.864,.78,EDGE)
			_box(s*.82,2.16,-5.3,.32,.117,.83,BRASS,1)
			_box(s*.7,2.32,-5.49,.13,1.42,.17,BRASS,1)
			for i in 3:
				_taper(Vector3(s*(.67+.19*i),1.51,-5.59),.127,.007,1.92-i*.32,4,GOLD,1,s*.22)
			_diamond(Vector3(s*.82,1.78,-4.88),Vector3.RIGHT*.10,Vector3.UP*.26,_tone,2)
	elif _family==1:
		for s in [-1,1]:
			for j in 3:
				var x:float=s*(3.22+j*.84)
				_box(x,.009,-4.52,.78,.025,2.05,AMBER,2)
				for i in 8:
					var z:=-5.43+i*.26
					_taper(Vector3(x+_rng.randf_range(-.18,.18),.025,z),.29,.23,_rng.randf_range(.02,.13),5,DEEP)
	elif _family==2:
		for s in [-1,1]:
			var pos:=Vector3(s*4.11,2.69,-4.61)
			_ring(pos,.83,.02,0,TAU,_pale,2,false)
			_ring(pos,.91,.008,0,TAU,_tone,2,false)
			for i in 12:
				var a:=i*PI/6
				var d:=Vector3(cos(a),sin(a),0)
				_diamond(pos+d*.87,d.cross(Vector3.BACK)*.054,d*(.185 if i%3==0 else .122),_pale,2)

func _scenery() -> void:
	_plane(Vector3(0,2,-14.9),Vector2(46,19),SKY)
	for i in 42:
		var x:=_rng.randf_range(-16,16)
		var z:=_rng.randf_range(-13.6,-8.3)
		var h:=_rng.randf_range(-.75,3.88)
		var r:=_rng.randf_range(.2,.59)
		var o:=Vector3(x,h,z)
		var tint:=DEEP.lerp(_haze,.38)
		_taper(o-Vector3.UP*6,r,r,6,5,tint)
		_taper(o,r*1.18,.002,r*3.1,5,EDGE)
		for y in 2:_box(x,h-.38-y*.41,z+r,.068,.22,.031,_pale if i%3==1 else AMBER,3)

func _light(o:Vector3,col:Color,energy:float,reach:float) -> void:
	var om:=OmniLight3D.new()
	om.position=o
	om.omni_range=reach
	om.light_color=col
	om.light_energy=energy
	om.omni_attenuation=1.28
	_hall.add_child(om)

func _lighting() -> void:
	var node:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=_haze
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b5caff")
	env.ambient_light_energy=.42
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.89
	env.glow_enabled=true
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity=.64
	env.glow_bloom=.04
	env.glow_hdr_threshold=.98
	env.ssao_enabled=true
	env.ssao_radius=.84
	env.ssao_intensity=2.35
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=13.0
	env.fog_depth_end=31.0
	env.fog_density=.68
	env.fog_light_color=_haze.lightened(.05)
	node.environment=env
	_hall.add_child(node)
	var sun:=DirectionalLight3D.new()
	sun.light_color=Color("ffe6c8")
	sun.rotation_degrees=Vector3(-47,-32,0)
	sun.light_energy=1.03
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=35
	sun.light_angular_distance=1.8
	sun.shadow_bias=.05
	_hall.add_child(sun)
	var rim:=DirectionalLight3D.new()
	rim.light_color=_tone.lerp(Color("bbcfff"),.38)
	rim.light_energy=1.34
	rim.rotation_degrees=Vector3(-24,146,0)
	_hall.add_child(rim)
	_light(Vector3(-1,3,2),Color("ffedc8"),1.77,7.8)

func _particles() -> void:
	var dust:=MultiMeshInstance3D.new()
	_wisps=MultiMesh.new()
	_wisps.transform_format=MultiMesh.TRANSFORM_3D
	_wisps.use_colors=true
	var gem:=BoxMesh.new()
	gem.size=Vector3.ONE
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled=true
	mat.emission=Color.WHITE
	mat.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_energy_multiplier=2.6
	gem.material=mat
	_wisps.mesh=gem
	_wisps.instance_count=134
	dust.multimesh=_wisps
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in _wisps.instance_count:
		var o:=Vector3(_rng.randf_range(-7,7),_rng.randf_range(0,5),_rng.randf_range(-7,2.5))
		if i<68:
			var fire:Node3D=_flames[(i%4)*4][0]
			o.x=fire.position.x+_rng.randf_range(-.21,.21)
			o.z=fire.position.z+_rng.randf_range(-.21,.21)
		_seeds.append(o)
		_wisps.set_instance_color(i,_ember if i<68 else _pale)
	_hall.add_child(dust)

func _process(delta:float) -> void:
	if not _hall:return
	_time+=delta
	var t:=_time
	for item in _flames:
		var m:Node3D=item[0]
		var w:float=item[2]
		m.scale.y=1.0+sin(t*11+w)*.2+sin(t*17+w)*.12
		m.rotation.z=.24*sin(8*t+w)
		m.position.y=item[1].y+.041*sin(t*9+w)
	for i in _seeds.size():
		var o:Vector3=_seeds[i]
		var ember:=i<68
		var height:=1.0 if ember else 5.0
		var run:=fposmod(o.y+t*(.78 if ember else .12),height)
		var size:=.021*sin(PI*run/height)*(.86+.37*sin(i*3.+t*4))
		o.x+=.18*sin(t*1.85+i)
		o.y=run
		if ember:o.y+=_flames[(i%4)*4][0].position.y+.10
		_wisps.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),o))