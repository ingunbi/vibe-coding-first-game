"""Blender --background --factory-startup --python knights.py -- <models output directory>."""
from pathlib import Path
# Reuse the book's character and rig factories without running their illustration render.
base = Path(__file__).resolve().with_name('make_models.py')
definitions, marker, _ = base.read_text(encoding='utf-8-sig').partition('\nif "heroes" in ARGS[2:]:')
assert marker
exec(compile(definitions, str(base), 'exec'))

# A folded mantle. Each panel tapers to the neckline; the lining follows the hem.
def mantle(b, color, lining, reach=1.0):
    def point(x, t):
        crest = math.cos(x * 4 * math.pi)
        return (x * (.40 + .35*t) * reach,
                .29 + t*(.40 + .072*crest - .12*x*x) + .045*math.sin(5*t+x*3),
                1.10 - t*(.93 - .12*x*x - .038*crest))
    for m in [color, lining]:
        if m not in b.mats:
            b.mats.append(m)
    if 'cape' not in b.groups:
        b.groups.append('cape')
    deform = b.bm.verts.layers.deform.verify()
    def vertex(x,t):
        v=b.bm.verts.new(point(x,t))
        v[deform][b.groups.index('cape')]=1.0
        return v
    for sign in [1,-1]:
        prev=None
        for t in [0,.25,.5,.72,.86,.89,.97,1]:
            row=[vertex(i/24, t) for i in range(-24,25)]
            if prev:
                for i in range(48):
                    corners=[prev[i],prev[i+1],row[i+1],row[i]]
                    f=b.bm.faces.new(corners[::sign])
                    f.material_index=b.mats.index(lining if t in [.89,1] or i in [0,47] else color)
                    f.smooth=True
            prev=row

def jewel(b, bone, pos, radius):
    x,y,z = pos
    b.part('box', trim, bone, pos, (radius,.045,radius),(0,45,0),.01)
    b.part('ico', gem, bone, (x,y-.033,z), (radius*.85,.06,radius*1.05),sub=1)

def sword(b, blade, guard, grip, **kw):
    h='hand.R'
    b.part('cyl',grip,h,(HX,-.014,HZ),(.075,.075,.39),(90,0,0))
    b.part('ico',trim,h,(HX,.2,HZ),(.14,.16,.14),sub=1)
    b.part('ico',gem,h,(HX,.25,HZ),(.09,.11,.09),sub=1)
    b.part('box',edge,h,(HX,-.71,HZ),(.071,1.01,.216), bevel=.031)
    b.part('cyl',edge,h,(HX,-1.337,HZ),(.085,.216,.25),(90,0,0),seg=4,r2=0)
    b.part('box',enamel,h,(HX,-.69,HZ),(.076,.92,.126),bevel=.015)
    b.part('box',gem,h,(HX,-.745,HZ),(.084,.79,.049),bevel=.012)
    for s in [-1,1]:
        b.part('cyl',trim,h,(HX,-.22,HZ+s*.16),(.119,.135,.333),(24*s,0,0),seg=5,r1=1 if s>0 else .08,r2=.08 if s>0 else 1)
        b.part('box',trim,h,(HX,-.306,HZ+s*.088),(.106,.249,.042),(-8*s,0,0),.012)
        b.part('box',trim,h,(HX+s*.066,-.21,HZ),(.04,.197,.197),(45,0,0),.01)
        b.part('ico',gem,h,(HX+s*.094,-.21,HZ),(.057,.202,.13),sub=1)

def decorate(b, arm):
    if KIND in ('hero','boss','captain','mage'):
        mantle(b, fabric, trim,1.34 if elite else 1.26)
    if KIND=='hero' or elite:
        b.part('box',enamel,'chest',(0,0,.867),(.77,.545,.389),bevel=.1)
        jewel(b,'chest',(0,-.298,.892),.187)
        for s,side in [(1,'L'),(-1,'R')]:
            upper='arm_upper.'+side
            lower='arm_lower.'+side
            leg='leg.'+side
            b.part('box',trim,'chest',(.169*s,-.271,.916),(.318,.043,.073),(0,-24*s,0),.016)
            b.part('box',trim,'chest',(.142*s,-.269,.786),(.29,.04,.036),(0,-15*s,0),.01)
            b.part('cyl',trim,upper,(.523*s,0,1.032),(.49,.47,.169),(0,14*s,0),seg=10,r2=.76,bevel=.018)
            b.part('cyl',enamel,upper,(.532*s,0,1.074),(.467,.438,.143),(0,14*s,0),seg=10,r2=.61,bevel=.019)
            b.part('box',trim,lower,(.498*s,0,.68),(.275,.29,.205),bevel=.055)
            b.part('box',enamel,lower,(.498*s,0,.68),(.299,.301,.104),bevel=.029)
            b.part('box',enamel,leg,(.177*s,-.121,.236),(.253,.18,.241),bevel=.045)
            b.part('box',trim,leg,(.177*s,-.1,.306),(.263,.241,.057),bevel=.02)
        for i in range(8):
            a=math.pi*i/4
            b.part('ico',trim,'arm_lower.L',(.716,-.03+.252*math.cos(a),.7+.252*math.sin(a)),(.045,.046,.046),sub=1)
        b.part('ico',gem,'arm_lower.L',(.755,-.03,.7),(.078,.128,.177),sub=1)
    if KIND=='hero':
        jewel(b,'head',(0,-.518,1.84),.157)
        for z in [1.789,1.902]:
            b.part('box',trim,'head',(0,.03,z),(1.09,1.04,.024),bevel=.012)
        for s in [-1,1]:
            for i in range(3):
                b.part('cyl',trim,'head',(s*(.519+i*.038),-.307+i*.09,1.864+i*.066),(.116,.16,.316),(-26,49*s,0),seg=5,r2=0)
            jewel(b,'head',(s*.485,-.469,1.836),.089)
            for i in range(2):
                b.part('cyl',mat('sunlit','#a85631'),'head',(s*(.184+.165*i),.018+.081*i,2.132-i*.037),(.355,.53,.41),(-42,s*(23+i*19),0),seg=7,r2=0)
    if elite:
        for z,d in [(1.818,1.144),(1.906,1.103)]:
            b.part('cyl',trim,'head',(0,.02,z),(d,d,.053),seg=20,bevel=.008)
        jewel(b,'head',(0,-.538,1.879),.18)
        for s in [-1,1]:
            b.part('cyl',trim,'arm_upper.'+('L' if s>0 else 'R'),(.686*s,0,1.141),(.167,.167,.416),(0,47*s,0),seg=6,r2=0)
            b.part('cyl',enamel,'head',(.642*s,.02,1.881),(.277,.274,.494),(0,56*s,0),seg=6,r2=.53)
            b.part('cyl',trim,'head',(.836*s,.02,2.142),(.178,.18,.435),(0,12*s,0),seg=6,r2=0)
        if KIND=='boss':
            b.part('cyl',trim,'head',(0,.02,2.151),(.889,.889,.137),seg=12,r1=.88,bevel=.015)
            for i in range(8):
                a=i*math.pi/4
                x,y=math.sin(a),-math.cos(a)
                height=.59 if i%2==0 else .373
                b.part('cyl',trim,'head',(.401*x,.02+.401*y,2.159+height/2),(.259,.236,height),(16,0,a*180/math.pi),seg=5,r2=0)
                b.part('ico',gem,'head',(.417*x,.02+.417*y,2.212),(.12,.12,.182),sub=1)
    if KIND=='mage':
        jewel(b,'head',(0,-.429,2.088),.134)
        for s in [-1,1]:
            b.part('cyl',trim,'hand.R',(HX+s*.115,-.05,HZ+1.398),(.078,.078,.3),(0,s*33,0),seg=6,r2=.03)
    return finish(b,arm)

def adjust_fringe(b,kind,material,bone=None,loc=(0,0,0),*args,**kwargs):
    if material.name=='hf_hair' and loc[1]<-.4:
        loc=(loc[0],loc[1],loc[2]+.045)
    return part(b,kind,material,bone,loc,*args,**kwargs)

part=Builder.part
Builder.part=adjust_fringe
finish=Builder.finish
Builder.finish=decorate
classic_sword=add_sword
for KIND,primary,glow in [
        ('minion','#be541c','#ff912d'),('rogue','#08785d','#48ffc2'),
        ('warrior','#9d1a37','#ff5423'),('mage','#7736b7','#eb82ff'),
        ('captain','#541085','#ce65ff'),('boss','#a10c35','#ff3442'),
        ('hero','#006594','#29e7ff')]:
    MATS.clear()
    elite=KIND in ('boss','captain')
    fabric=mat('mantle',primary,.6,.02,.16)
    trim=mat('sun_gold','#ffbf42' if KIND!='captain' else '#ae98df',.34,.39,.145)
    enamel=mat('plate','#14447a' if KIND=='hero' else '#301d42',.38,.42,.13)
    edge=mat('dawn_edge','#bcffff' if KIND=='hero' else glow,.22,.3,.8)
    gem=mat('dawn_core',glow,.2,.12,1.24)
    MATS.update(k_cloth=fabric,k_gold=trim,hs_red=mat('scarf','#00b8ca',emit=.14),s_glow=gem)
    if elite:
        MATS.update(s_iron=enamel,s_rust=trim)
    add_sword=sword if elite or KIND=='hero' else classic_sword
    if KIND=='hero':
        for i,pose in enumerate([IDLE_A,IDLE_B]):
            pose.update({'arm_upper.R':P(-18,19),'arm_lower.R':P(-37-i*4),'hand.R':P(-28,-33,-19),'arm_upper.L':P(-2,-21,-47),'cape':P(6+i*5,-5+i*6,4-i*8)})
        # The hero uses a distinct idle. Clear the previously exported action names.
        for act in ACTIONS:
            bpy.data.actions.remove(act, do_unlink=True)
        ACTIONS.clear()
    model=build_hero('face') if KIND=='hero' else build_skeleton('warrior' if elite else KIND,primary)
    export_glb(os.path.join(OUT,'dawn_'+KIND+'.glb'),list(model))
