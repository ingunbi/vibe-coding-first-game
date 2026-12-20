extends Node3D
# Ground projections use the same centre and radius as the hit tests.
const MINT:=Color("4ffbea")
const WHITE:=Color("fff8dc")
const GOLD:=Color("ffc25d")
const RED:=Color("ff3c39")
const LILAC:=Color("ce7dff")
var effects:Array=[]
var warnings:Dictionary={}
var pips:Dictionary={}
var dome:Node3D
var paused:=false
var rng:=RandomNumberGenerator.new()
var resource_bank:Dictionary={}

func point(pos:Vector2,h:float=0.06) -> Vector3:
	return Vector3(pos.x,h,pos.y)

func shader_for(col:Color,power:float) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=col
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.emission_enabled=true
	m.emission=Color(col.r,col.g,col.b)
	m.emission_energy_multiplier=power
	return m

func part(parent:Node3D,mesh:Mesh,col:Color,at:Vector3,powr:float=0.8) -> MeshInstance3D:
	var body:=MeshInstance3D.new()
	body.mesh=mesh
	body.material_override=shader_for(col,powr)
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(body)
	body.position=at
	return body

func band(r:float=0.94,extent:float=TAU,soft:bool=false) -> ArrayMesh:
	var key:=str([r,extent,soft])
	if resource_bank.has(key):return resource_bank[key]
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in 60:
		var a:=float(n)*extent/60
		var b:=float(n+1)*extent/60
		var A:=Vector3(cos(a),0,sin(a))
		var B:=Vector3(cos(b),0,sin(b))
		var k:=1.0-(sin(n*PI/60.0)*(1-r)) if soft else r
		var l:=1.0-(sin((n+1)*PI/60.0)*(1-r)) if soft else r
		for p in [A,B,B*l,B*l,A*k,A]:
			s.add_vertex(p)
	var mesh:=s.commit()
	resource_bank[key]=mesh
	return mesh

func ring(parent:Node3D,at:Vector3,r:float,w:float,col:Color,power:float=0.8) -> MeshInstance3D:
	var n:=part(parent,band(w),col,at,power)
	n.scale=Vector3.ONE*r
	return n

func track(n:Node3D,duration:float,end_size:Vector3,travel:=Vector3.ZERO,turn:=0.0) -> void:
	effects.append([n,duration,duration,n.scale,end_size,n.position,travel,turn])

func wave(pos:Vector2,col:Color,radius:float,secs:float=0.42,h:float=0.084) -> void:
	var n:=ring(self,point(pos,h),0.18,0.942,col,1.2)
	track(n,secs,Vector3.ONE*radius)

func dash(src:Vector2,end:Vector2,col:Color,large:bool=false) -> void:
	var at:=point(src,1.05)
	var slash:=part(self,band(0.86 if large else 0.91,2.7,true),col,at,1.8)
	var a:=(end-src).angle()
	slash.rotation=Vector3(-0.28 if rng.randf()>0.5 else 0.32,-a+1.8,0.06)
	slash.scale=Vector3.ONE*(1.28 if large else 1.0)
	track(slash,0.26 if large else 0.19,Vector3.ONE*(2.32 if large else 1.85),Vector3(0,-0.15,0),-1.35)

func ray(start:Vector3,finish:Vector3,col:Color,thickness:float=0.052) -> void:
	var dist:=start.distance_to(finish)
	if dist<0.05:return
	var beam:=BoxMesh.new()
	beam.size=Vector3(thickness,thickness,dist)
	var n:=part(self,beam,col,(start+finish)*0.5,2.0)
	n.look_at(finish,Vector3.RIGHT if absf(start.y-finish.y)>dist*0.98 else Vector3.UP)
	track(n,0.25,Vector3(0.06,0.06,1))

func motes(pos:Vector2,col:Color,count:int=10,high:float=1.0) -> void:
	var shard:=BoxMesh.new()
	shard.size=Vector3(0.045,0.18,0.045)
	for k in count:
		var angle:=rng.randf_range(0,TAU)
		var n:=part(self,shard,WHITE if k%4==0 else col,point(pos,high),1.5)
		n.rotation=Vector3(rng.randf_range(-1.1,1.1),angle,rng.randf_range(-1.3,1.3))
		n.scale=Vector3.ONE*rng.randf_range(0.42,1.16)
		var drift:=Vector3(sin(angle),rng.randf_range(-0.3,1.65),cos(angle))*rng.randf_range(0.41,1.14)
		track(n,rng.randf_range(0.22,0.50),Vector3.ONE*0.03,drift,2.2)

func handle(e:Array) -> void:
	var pos:Vector2=e[2]
	var aim:Vector2=e[3]
	match e[0]:
		"strike":
			match e[5]:
				"magic","spark":
					ray(point(aim,3.7),point(aim,0.18),MINT,0.11)
					wave(aim,MINT,1.48)
					motes(aim,MINT,12)
				"reflect":
					motes(aim,GOLD,14)
					ray(point(pos,0.9),point(aim,1.2),GOLD)
				_:
					dash(pos,aim,GOLD if e[5]=="crit" else MINT,true)
					motes(aim,GOLD if e[5]=="crit" else WHITE,8)
		"blast":
			wave(pos,MINT,5.5,0.62)
			wave(pos,WHITE,3.7,0.5,0.55)
			dash(pos,aim,WHITE,true)
			motes(pos,MINT,16)
		"impact":
			if e[5]=="heavy":
				wave(aim,RED,2.1,0.33)
				motes(aim,RED,15,0.3)
				ray(point(aim,3.1),point(aim,0.1),RED,0.17)
			elif e[5]=="mage":ray(point(pos,1.62),point(aim,0.8),LILAC,0.096)
			else:dash(pos,aim,RED)
		"parry":
			wave(pos,GOLD,2.76)
			motes(pos,GOLD,17)
		"guard":wave(pos,MINT,1.4,0.28)
		"heal","green":
			wave(pos,Color("53ff9b"),1.32)
			motes(pos,Color("53ff9b"),8)
		"fall":motes(pos,GOLD,14)
		"rage":wave(pos,RED,4.2,0.58)

func warn(key:int,e:Dictionary) -> void:
	if not warnings.has(key):
		var root:=Node3D.new()
		add_child(root)
		ring(root,Vector3.ZERO,1.0,0.0,Color(1,0.055,0.02,0.34),0.22)
		ring(root,Vector3(0,0.011,0),1.0,0.956,RED,1.8)
		ring(root,Vector3(0,0.022,0),1.0,0.91,GOLD,1.35)
		warnings[key]=root
	var n:Node3D=warnings[key]
	n.position=point(e.aim,0.11)
	n.scale=Vector3.ONE*e.radius
	n.get_child(2).scale=Vector3.ONE*clampf(1-e.timer/e.span,0.01,1.0)

func mark(uid:int,pos:Vector2,radius:float,col:Color) -> void:
	if not pips.has(uid):pips[uid]=ring(self,point(pos),1.0,0.94,col)
	pips[uid].position=point(pos,0.083)
	pips[uid].scale=Vector3.ONE*radius
	pips[uid].visible=true

func reset() -> void:
	for child in get_children(): child.queue_free()
	effects.clear()
	warnings.clear()
	pips.clear()
	dome=null

func show_state(s:RefCounted) -> void:
	for n in pips.values():n.visible=false
	for n in warnings.values():n.visible=false
	if is_instance_valid(dome):dome.visible=false
	if s.mode!="fight" and s.mode!="pause":return
	mark(0,s.hero,0.68,MINT)
	for e in s.enemies:
		if e.hp<=0:continue
		if e.timer>0 and (e.heavy or e.kind=="mage"):
			warn(e.uid,e)
			warnings[e.uid].visible=true
		if s.target==e.uid or s.chosen==e.uid: mark(e.uid,e.pos,0.92 if e.boss else 0.67,GOLD)
	if s.block>0:
		if not is_instance_valid(dome):
			var sphere:=SphereMesh.new()
			sphere.height=2.52
			sphere.radius=1.26
			dome=part(self,sphere,Color(0.06,0.82,1.0,0.18),Vector3.ZERO,1.2)
			for k in 3:
				var circ:=ring(dome,Vector3.ZERO,1.25,0.982,MINT)
				circ.rotation=Vector3(0.45+k*0.6,1.1*k,0.0)
		dome.visible=true
		dome.position=point(s.hero,1.06)
		dome.rotation.y=s.active*3.1

func advance(dt:float) -> void:
	for j in range(effects.size()-1,-1,-1):
		var a:Array=effects[j]
		a[1]-=dt
		if a[1]<=0:
			a[0].queue_free()
			effects.remove_at(j)
			continue
		var f:=1.0-pow(a[1]/a[2],2.0)
		var n:MeshInstance3D=a[0]
		n.scale=a[3].lerp(a[4],f)
		n.position=a[5]+a[6]*f
		n.rotation.y+=a[7]*dt/a[2]
		n.transparency=f*0.94