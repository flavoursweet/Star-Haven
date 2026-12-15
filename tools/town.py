"""Windbell model kit. Run in Blender background with --factory-startup --python."""
import bpy, random, math
from math import sin,cos,pi,tau,fmod
from mathutils import Vector as V
from pathlib import Path
random.seed(1412)
out=Path(__file__).resolve().parents[1]/'assets/models/windbell'
out.mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
verts=[]; faces=[]; colors=[]
def face(ps,c):
    n=len(verts)
    verts.extend((x,-z,y) for x,y,z in ps)
    faces.append(tuple(range(n,len(verts))))
    colors.append(c)
def save(name,smooth_above=None):
    import bmesh
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    color=mesh.color_attributes.new(name="Col",type="BYTE_COLOR",domain="CORNER")
    palette={}
    for poly,c in zip(mesh.polygons,colors):
        if c not in palette: palette[c]=[v/255 for v in bytes.fromhex(c)]+[1.]
        for i in poly.loop_indices:color.data[i].color_srgb=palette[c]
    if smooth_above is not None:
        bm=bmesh.new()
        bm.from_mesh(mesh)
        weld=[v for v in bm.verts if v.co.z>=smooth_above]
        if weld:
            bmesh.ops.remove_doubles(bm,verts=weld,dist=0.002)
        for f in bm.faces:
            if len(f.verts)>=4 and sum(v.co.z for v in f.verts)/len(f.verts)>=smooth_above:
                f.smooth=True
        bm.to_mesh(mesh)
        bm.free()
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),use_selection=True,export_format="GLB",export_yup=True,export_vertex_color='ACTIVE',export_materials='NONE')
    bpy.data.objects.remove(obj,do_unlink=True)
    verts.clear();faces.clear();colors.clear()
def prism(a,b,c,cap=True):
    if cap:
        face(a[::-1],c)
        face(b,c)
    for i in range(len(a)):face([a[i-1],a[i],b[i],b[i-1]],c)
def box(x,y,z,w,h,d,c,angle=0):
    def layer(k):
        return [(x+u*cos(angle)-v*sin(angle),y+u*sin(angle)+v*cos(angle),z+k) for u,v in [(-w/2,-h/2),(w/2,-h/2),(w/2,h/2),(-w/2,h/2)]]
    prism(layer(-d/2),layer(d/2),c)
def line(p,q,r,c,n=8,s=None):
    p,q=V(p),V(q)
    ax=(q-p).normalized()
    u=ax.orthogonal().normalized()
    v=ax.cross(u)
    circle=[u*cos(i*tau/n)+v*sin(i*tau/n) for i in range(n)]
    prism([p+t*r for t in circle],[q+t*(r if s==None else s) for t in circle],c)
def cyl(x,y,z,r,h,c,s=None,n=16):line((x,y,z),(x,y+h,z),r,c,n,s)
def ball(x,y,z,a,b,d,c,n=8,rot=0):
    for j in range(n//2+1):
        t=pi*(2*j/n-.5)
        row=[]
        for i in range(n):
            u=a*cos(t)*cos(tau*i/n);v=b*sin(t)
            row.append((x+u*cos(rot)-v*sin(rot),y+v*cos(rot)+u*sin(rot),z-d*cos(t)*sin(tau*i/n)))
        if j:prism(prev,row,c,False)
        prev=row
cream='ffe7c0'; ivory='fff4d9'; gold='ffb22d';shine='ffe37a';oak='9e5435';wood='733f34';dark='502f38';blue='244967';glass='4696ae';sand='dcab7c';mint='279083';red='ce5048'
def disc(x,y,z,r,c,d=.1,n=24):line((x,y,z),(x,y,z+d),r,c,n)
def trim(x,y,z,r,w,c,ang=pi):
    for i in range(16):
        a=i*ang/16;b=a+ang/16
        box(x+r*cos(a+(b-a)/2),y+r*sin(a+(b-a)/2),z,(r+w/2)*ang/16+.015,w,w,c,(a+b)/2+pi/2)
def bell(x,y,z,r):
    def tier(h,a,b,t,c):cyl(x,y+h*r,z,a*r,t*r,c,b*r,24)
    tier(-.54,1,1,.13,gold);tier(-.41,.99,.67,.41,shine)
    tier(0,.67,.55,.67,gold)
    ball(x,y+.64*r,z,.56*r,.44*r,.56*r,gold,16)
    tier(-.34,.94,.89,.07,oak)
    ball(x,y-.62*r,z,.27*r,.28*r,.27*r,gold)
    ball(x,y+1.15*r,z,.21*r,.22*r,.21*r,shine)
def emblem(x,y,z,r,col):
    disc(x,y,z,r,wood)
    disc(x,y,z+.06,r*.94,gold)
    disc(x,y,z+.09,r*.82,col)
    ball(x,y-.22*r,z+.2,.42*r,.31*r,.1,ivory,14)
    for k in [-1.5,-.5,.5,1.5]:
        ball(x+k*.318*r,y+(.53-.19*abs(k))*r,z+.2,.135*r,.185*r,.1,ivory,10,-.26*k)
def window(x,y,z,r,h,col,door=False):
    for i,(k,c) in enumerate([(1.22,wood),(1.12,sand if door else gold),(.96,col if door else blue)]):
        a=r*k
        disc(x,y+h,z+i*.05,a,c)
        box(x,y+h/2,z+.05+i*.05,2*a,h+.01,.1,c)
    if not door:
        for t in [-1,1]:
            box(x+t*r*.414,y+h*.58,z+.21,.096,h*.63,.016,'70bed1',-.27)
    if door:
        for i in range(-3,4):box(x+i*r*.24,y+h*.5,z+.208,.018,h,.025,wood)
        for s in [-1,1]:
            ball(x+s*.18*r,y+h*.56,z+.255,.067,.09,.067,shine)
            box(x+s*.5*r,y+.21,z+.23,r*.86,.09,.08,sand)
            window(x+s*.46*r,y+h*.68,z+.215,r*.2,h*.23,glass)
    else:
        box(x,y+h*.5+r*.46,z+.22,.06,h+r,.06,shine)
        box(x,y+h*.91,z+.22,2*r,.065,.06,shine)
        box(x,y,z+.16,2.65*r,.11,.38,cream)
def flowerbox(x,y,z,w):
    box(x,y+.19,z,w,.38,.52,oak)
    for j in [.07,.32]:box(x,y+j,z,w+.08,.07,.58,sand)
    for i in range(int(w*6)):
        a=x-w*.47+i*.16
        ball(a,y+.46,z,.23,.24,.32,random.choice(['498444','6baf43','2c7a4d']),6)
        for j in range(2):
            b=y+.54+random.uniform(-.1,.19);d=z+random.uniform(.04,.31)
            c=random.choice(['ff7897','fffef4','ffbd1b','f2466f','fffbed','f8aaff'])
            for k in range(5):
                t=k*tau/5
                disc(a+.071*cos(t),b+.071*sin(t),d,.057,c,.052,5)
            disc(a,b,d+.05,.046,shine,.04,6)
# Architectural details, in the same +Z-facing space as the main kit.
def star(x,y,z,r,c=shine):
    for i in range(4):
        a=pi*i/2
        def p(t,s):return (x+r*cos(t)*s,y+r*sin(t)*s,z)
        face([(x,y,z+.066),p(a-pi/4,.3),p(a,1),p(a+pi/4,.3)],c)
def arch(x,y,z,r,w,c):
    for i in range(13):
        a=i*pi/13;b=(i+.98)*pi/13
        def row(d):
            return [(x+(r+h)*cos(t),y+(r+h)*sin(t),z+d) for t,h in [(a,0),(a,w),(b,w),(b,0)]]
        prism(row(-.09),row(.09),c if i%2==0 else cream)
    box(x,y+r+w*.5,z+.09,.19,.28,.18,ivory)
def vane(x,y,z,s):
    cyl(x,y,z,.052,s*1.35,gold,n=8)
    ball(x,y+.1,z,.153,.151,.153,gold)
    line((x-.65*s,y+.85*s,z),(x+.83*s,y+.85*s,z),.046,shine)
    star(x+.78*s,y+.85*s,z,.24*s)
    star(x,y+1.37*s,z,.18*s)
    for i in range(3):ball(x-.42*s,y+(.69+.17*i)*s,z,(.31+.088*i)*s,.088*s,.075,gold,10,-.37)
def plinth(x,y,z,r):
    for h,w,c in [(0,1.15,oak),(.09,1.24,sand),(.17,1.25,ivory)]:
        cyl(x,y+h,z,r*w,.09,c,n=16)
def spire(x,y,z,r,h,col,n=12):
    for i in range(9):
        def rad(j): return r*(.04+.96*(1-j/9)**1.65)
        cyl(x,y+h*i/9,z,rad(i),h/9,col if i%2 else mint,rad(i+1),n)
        if i in (0,2,6,8):cyl(x,y+h*i/9,z,rad(i)+.033,.067,gold if i!=2 else shine,n=n)
    vane(x,y+h,z,.86)
def timberwork(w,h,z,lab,clinic,roof):
    # Dressed blocks, pilasters, marquetry, stained glass and hanging signs.
    for side in [-1,1]:
        for direction in [1,-1]:
            for i in range(6):
                box(side*(1.49+i*.36),.28,direction*(z+.055),.33,.49,.17,random.choice([sand,'e8c398','d5a27f']))
            for y in [1.,h-.58]:
                box(side*(w-.08),y,direction*(z+.08),.36,.14,.41,sand)
                box(side*(w-.08),y+.1,direction*(z+.08),.41,.074,.41,ivory)
            box(side*(w-.66),h-.63,direction*(z+.06),1.26,.16,.23,oak,-side*.73)
        for i in range(8):
            box(side*(w+.05),.29,(i-3.5)*.62,.14,.48,.59,random.choice([sand,'e0b183','eec099']))
        for i in range(3):
            box(side*(w+.02),h*.54,(i-1)*2.37,.18,h*.81,.14,oak)
        box(side*(w+.09),3.29,0,.15,.13,5.06,oak)
        for j in [-1,1]:
            box(side*(w+.18),1.29,j*1.17,.36,.16,1.49,ivory)
            box(side*(w+.29),1.07,j*1.17,.32,.30,1.26,oak)
            for fk in range(-2,3):
                ball(side*(w+.33),1.33,j*1.17+fk*.22,.16,.16,.16,random.choice(['498444','6baf43','2c7a4d']),6)
                ball(side*(w+.42),1.38,j*1.17+fk*.22,.085,.085,.085,random.choice(['ff85a2','fff6d6','ffca42','f79ad3']),6)
            for k in [-1,1]:
                box(side*(w+.12),2.17,j*1.17+k*.78,.14,1.46,.24,roof[1])
                for sl in range(4):
                    box(side*(w+.18),1.68+sl*.31,j*1.17+k*.78,.06,.04,.20,wood)
            box(side*1.57,2.27,-z-.13,.98,1.33,.19,blue)
            box(side*1.57,2.27,-z-.24,.08,1.29,.07,cream)
            box(side*1.57,2.27,-z-.24,1.05,.083,.08,cream)
            box(side*1.57,1.57,-z-.18,1.36,.14,.43,sand)
            for k in [-1,1]:
                box(side*1.57+k*.64,2.27,-z-.14,.22,1.31,.14,roof[1])
            box(side*1.57,1.33,-z-.32,1.16,.28,.34,oak)
            for fk in range(-2,3):
                ball(side*1.57+fk*.22,1.56,-z-.36,.14,.14,.14,random.choice(['498444','6baf43']),6)
                if fk%2==0: ball(side*1.57+fk*.22,1.64,-z-.43,.08,.08,.08,random.choice(['ff85a2','fff6d6','ffca42']),6)
        cyl(side*(w-.45),.02,-z-.36,.28,.64,oak,n=10)
        for by in [.16,.48]: cyl(side*(w-.45),by,-z-.36,.30,.05,wood,n=10)
        for vi in range(5):
            ball(side*(w+.08),.6+vi*.58,sin(vi*1.3)*.32,.18,.22,.22,'3c8647' if vi%2 else '5ca342',6)
            if vi%2==1: ball(side*(w+.18),.62+vi*.58,sin(vi*1.3)*.32,.08,.08,.08,'ff89a8',6)
        # Copper gutters and water pipes
        cyl(side*w,.2,z-.18,.075,h-.28,'af7349',n=8)
        for y in [.6,2.18,3.4]:cyl(side*w,y,z-.18,.099,.086,gold,n=8)
        for j in range(6):
            box(side*1.19,.49+j*.239,z+.292,.205,.226,.158,cream if j%2 else 'f0c598')
        for y in [.7,1.43]:
            box(side*.84,y,z+.341,.314,.069,.077,gold)
            disc(side*.74,y,z+.38,.061,shine)
        box(side*.487,.782,z+.315,.409,.38,.049,oak,pi/4)
        star(side*.487,.782,z+.36,.193)
        for y in [1.14,1.72,2.24]:
            box(side*1.11,y,z+.399,.12,.062,.081,sand)
        arch(side*w*.685,2.28,z+.2,.544,.151,sand)
    arch(0,1.77,z+.319,1.082,.216,sand)
    disc(0,2.283,z+.331,.332,wood)
    disc(0,2.283,z+.389,.293,gold)
    disc(0,2.283,z+.43,.242,blue)
    star(0,2.283,z+.55,.194)
    if lab:
        for i in range(8):
            a=i*pi/4
            disc(1.044*cos(a),h+.46+1.044*sin(a),z+.399,.063,shine)
        # brass roof telescope
        cyl(-1.36,h+2.12,0,.52,1.24,ivory,n=12)
        plinth(-1.36,h+3.13,0,.47)
        for j in range(8):
            a=j*pi/4
            cyl(-1.36+.423*cos(a),h+3.38,.423*sin(a),.047,.49,oak,n=6)
        spire(-1.36,h+3.88,0,.72,.74,teals[1])
        line((1.26,h+2.72,1.27),(2.91,h+3.6,1.27),.15,gold,12,.31)
        line((2.7,h+3.49,1.27),(2.95,h+3.62,1.27),.356,oak,12)
        line((2.92,h+3.6,1.27),(2.99,h+3.65,1.27),.273,glass,12)
    if lab or clinic:
        for s in [-1,1]:
            box(s*2.47,.21,z+1.11,2.14,.38,.89,'deb185')
            box(s*2.47,.445,z+1.11,2.21,.11,.91,ivory)
            flowerbox(s*2.47,.5,z+1.15,1.91)
            for j in range(3):
                box(s*1.49,.12+j*.1,z+1.38-j*.36,.335,.24+j*.19,.45,sand)
                box(s*1.49,.26+j*.2,z+1.38-j*.36,.406,.089,.53,ivory)
    if clinic:
        for s in [-1,1]:
            box(s*2.49,3.38,z+.112,.19,.37,.091,red)
            box(s*2.49,3.38,z+.112,.37,.19,.091,red)
    # Brick chimney caps
    for i in range(4):
        box(1.88,h+1.87+i*.23,-1.3,.677,.047,.66,cream)
    for j in [-1,1]:
        cyl(1.88+j*.165,h+2.74,-1.3,.126,.45,oak,n=10)
        cyl(1.88+j*.165,h+3.14,-1.3,.157,.118,sand,n=10)
    # Street-side bracket sign
    side=1 if lab else -1
    x=side*(w-.38)
    line((x,3.84,z),(x,3.84,z+1.36),.045,wood)
    line((x,3.52,z),(x,3.84,z+.46),.042,oak)
    for off in [-.22,.22]:
        cyl(x+off,3.44,z+1.,.019,.42,gold,n=6)
    disc(x,3.22,z+.932,.396,oak,.147)
    disc(x,3.22,z+1.04,.349,gold,.07)
    disc(x,3.22,z+1.09,.307,red if clinic else mint,.064)
    if clinic:
        box(x,3.22,z+1.16,.141,.47,.043,ivory)
        box(x,3.22,z+1.16,.47,.141,.043,ivory)
    else:star(x,3.22,z+1.165,.25)
    # Roof crest and cross-gabled dormers
    for j in range(11):
        line((0,h+(3 if lab else 2.48)+.194,(j-5)*.55-.27),(0,h+(3 if lab else 2.48)+.194,(j-5)*.55+.27),.172,roof[1],10)
    if not lab:
        for s in [-1,1]:
            start=len(verts)
            box(0,h+1.2,1.69,1.21,1.28,1.23,cream)
            disc(0,h+1.77,2.14,.58,cream,.16)
            window(0,h+1.08,2.315,.349,.49,glass)
            for k in [-1,1]:
                box(.394*k,h+2.044,1.63,1.12,.18,1.84,roof[1],-.69*k)
                box(.394*k,h+2.004,2.59,1.16,.114,.14,oak,-.69*k)
            for i in range(start,len(verts)):
                x,nz,y=verts[i];verts[i]=(-s*nz,s*x+.48,y)

def shingles(s,cx,cy,a,l,roof,i):
    # Sloping, overlapping tiles with rounded exposed ends.
    u=V((cos(a),sin(a),0));v=V((-s*sin(a),s*cos(a),0))
    for j in range(12):
        z=-3.06+j*.556+(.247 if i%2 else 0)
        if z>3.12:continue
        p=V((cx,cy,z))
        def row(k):
            return [p+u*(x*l)+v*(k+.039*x)+V((0,0,d)) for x,d in [(-.64,-.274),(.45,-.274),(.61,-.177),(.664,.0),(.61,.177),(.45,.274),(-.64,.274)]]
        prism(row(.144),row(.232),random.choice(roof))
    for j in [-1,1]:
        box(cx,cy+.042,j*3.412,l+.046,.423,.233,roof[1],a)
        box(cx,cy-.087,j*3.544,l+.047,.064,.046,gold if roof==teals else sand,a)
        if i%2==0:disc(cx,cy+.08,3.53,.038,shine,.03,8)


def house(name,roof,accent,lab=False,clinic=False):
    w=3.65 if lab else 3.1
    h=4.65 if lab else 3.85
    rise=3 if lab else 2.48
    z=2.55
    box(0,h/2,0,2*w,h,2*z,cream)
    for y,b,c in [(.28,.6,sand),(.62,.12,ivory),(h-.21,.21,oak),(h,.16,wood)]:
        box(0,y,0,2*w+.16,b,2*z+.17,c)
    for s in (-1,1):
        for i in [-1,1]:box((w-.07)*s,h*.5,i*z,.22,h,.27,oak)
        for i in range(4):box((w-.08)*s,.2+i*.39,z,.45,.35,.39,sand if i%2 else cream)
        for i in (-1.17,1.17):
            box(s*w,2.15,i,.16,1.84,1.23,wood)
            box(s*(w+.083),2.15,i,.11,1.61,1.04,glass)
            for b,d in [(.09,1.2),(1.61,.08)]:box(s*(w+.16),2.15,i,.1,b,d,cream)
        x=s*(w*.685)
        window(x,1.24,z+.05,.49,1.04,glass)
        for t in [-1,1]:
            box(x+t*.71,1.84,z+.179,.24,1.28,.18,mint if lab else glass)
            for k in range(5):box(x+t*.71,1.43+k*.21,z+.27,.21,.04,.04,blue)
        flowerbox(x,.76,z+.47,1.57)
        for j in range(2):
            box(s*1.39,1.81,z+.11,.18,3.62,.19,oak)
            box(s*1.39,2.55,z+.22,.31,.18,.3,sand)
        bell(s*1.4,3.24,z+.46,.265)
        line((s*1.4,3.63,z),(s*1.4,3.63,z+.49),.061,wood)
    window(0,.24,z+.1,1,1.53,mint if lab else accent,True)
    for i in range(2):box(0,.06+.12*i,z+.53,2.63-i*.1,.12,1.28-i*.38,ivory)
    def curve(t):
        return (w+.45)*t,h+rise*(max(0,1-t*t)**.58 if lab else 1-t**1.36)-.16*t
    for s in [-1,1]:
        for i in range(12):
            x,y=curve(i/12);X,Y=curve((i+1)/12)
            a=math.atan2(Y-y,s*(X-x));l=math.hypot(Y-y,X-x)
            cx=s*(x+X)/2;cy=(y+Y)/2
            box(cx,(cy+h-.8)/2,0,X-x+.012,cy-h+.8,2*z,cream)
            box(cx,cy,0,l+.09,.26,6.18,wood,a)
            shingles(s,cx,cy,a,l,roof,i)
        for k in [1,2]:
            x,y=curve(k*.28)
            box(s*x,(h+y)/2,z+.05,.14,y-h,.18,oak)
        box(s*1.9,h+.68,z+.08,1.7,.14,.16,oak,-s*.8)
    cyl(0,h+rise+.14,2.85,.118,.48,oak)
    ball(0,h+rise+.61,2.85,.19,.23,.19,gold)
    box(1.88,h+rise-.24,-1.3,.61,2,.61,sand)
    box(1.88,h+rise+.71,-1.3,.79,.25,.79,cream)
    if lab or clinic:
        emblem(0,h+.46,z+.27,1.01 if lab else .86,mint if lab else red)
        if lab:
            for s in [-1,1]:
                for i in range(10):
                    box(s*(.05+i*.155),4.17-.41*sin(i*pi/9),z+.37,.24,.17,.18,mint)
            bell(0,3.65,z+.53,.3)
    else:
        window(0,h-.3,z+.16,.55,.69,glass)
        if name=='cider':
            for ai in range(7):
                box((ai-3)*.36,2.14,z+.66,.35,.12,.92,reds[1] if ai%2==0 else ivory)
        elif name=='ink':
            disc(0,h+1.26,z+.24,.36,gold,.08)
            disc(0,h+1.26,z+.30,.28,blue,.07)
            star(0,h+1.26,z+.38,.20)
        elif name=='herb':
            for hi in range(-4,5):
                ball(hi*.34,3.52-.24*cos(hi*.35),z+.30,.19,.17,.16,'428c45' if hi%2 else '65ac46',6)
                if hi%2==0: ball(hi*.34,3.54-.24*cos(hi*.35),z+.42,.08,.08,.08,'ffd454' if hi%4 else 'ff85a2',6)
    timberwork(w,h,z,lab,clinic,roof)
    save(name)
teals=['349c8e','50b398','3aa493','278882']
reds=['c64d44','df6043','ec7855','ce553c']
blues=['365e8d','4274a2','5288ac']
house('institute',teals,mint,True)
house('clinic',reds,red,False,True)
house('cider',reds,oak)
house('ink',blues,blue)
house('herb',teals,oak)
# Observatory conservatory
cyl(0,0,0,2.29,.67,sand,n=28)
cyl(0,.67,0,2.15,2.43,glass,n=28)
ball(0,3.1,0,2.14,2.2,2.14,'75c2d0',28)
for y in [.68,1.9,3.1,4.3,5.06]:
    r=2.23*math.sqrt(1-(max(0,y-3.1)/2.27)**2)
    cyl(0,y,0,r,.082,gold,n=28)
for i in range(16):
    a=i*pi/8
    p=V((cos(a)*2.17,.65,sin(a)*2.17))
    for j in range(9):
        t=j*pi/16
        q=V((cos(a)*2.17*cos(t),3.1+2.23*sin(t),sin(a)*2.17*cos(t)))
        line(p,q,.056,oak,6);p=q
cyl(0,5.27,0,.5,.41,gold,.11)
ball(0,5.8,0,.18,.18,.18,shine)
save('dome')
# Belltower
box(0,4.35,0,3.5,8.7,3.5,cream)
for y in [.34,3.94,5.33,8.7,10.97]:
    box(0,y,0,3.98,.34,3.98,sand)
    box(0,y+.16,0,4.11,.16,4.11,ivory)
for s in [-1,1]:
    for t in [-1,1]:
        for i in range(19):
            box(1.59*s,.24+i*.458,1.59*t,.47,.43,.47,ivory if i%3 else sand)
        box(1.57*s,9.75,1.57*t,.45,2.4,.45,cream)
        box(1.57*s,10.48,1.57*t,.63,.24,.63,sand)
    box(s*.53,9.84,1.58,.22,2.13,.22,cream)
    box(s*1.29,3,1.95,.61,2.27,.07,gold)
    box(s*1.29,3,2.,.54,2.14,.063,mint)
    star(s*1.29,3.,2.045,.213)
    for y in [4.35,8.98,10.86]:box(s*1.63,y,1.66,.654,.174,.68,ivory)
    for j in range(4):
        box(s*1.323,4.33+j*.197,1.751,.452,.171,.079,sand)
    for j in range(2):
        x=s*(.535+j*1.035)
        arch(x,10.04,1.62,.419,.167,sand)
    for j in range(2):
        box(1.743*s,6.74,j*1.174-.59,.19,1.96,.67,sand)
        box(1.838*s,6.74,j*1.174-.59,.12,1.77,.483,blue)
        box(1.91*s,6.74,j*1.174-.59,.08,1.77,.058,gold)
    box(s*1.29,2.93,2,.26,.26,.05,shine,pi/4)
    bell(1.04*s,9.65,1.4,.36)
bell(0,9.68,1.41,.45)
window(0,.03,1.8,.74,1.83,mint,True)
disc(0,7.05,1.79,1.45,oak)
disc(0,7.05,1.87,1.36,gold)
disc(0,7.05,1.95,1.22,'224977')
for i in range(12):
    a=i*pi/6
    box(sin(a)*1.045,7.05+cos(a)*1.045,2.082,.079,.25,.04,shine,-a)
for a,r in [(.85,.87),(-.99,.63)]:
    line((0,7.05,2.14),(sin(a)*r,7.05+cos(a)*r,2.14),.055,shine)
disc(0,7.05,2.1,.123,gold)
arch(0,1.86,2.03,.887,.21,sand)
for s in [-1,1]:
    window(.499*s,4.41,1.84,.269,.39,blue)
    bell(.499*s,4.81,2.18,.182)
for i in range(9):
    def tier(j):
        t=j/9;w=2.37*(1-t)**1.88+.11
        return [(x*w,11.17+t*3.69,z*w) for x,z in [(1,1),(-1,1),(-1,-1),(1,-1)]]
    prism(tier(i),tier(i+1),['2b8b83','369c94','37948d'][i%3])
    for p,q in zip(tier(i),tier(i+1)):line(p,q,.062,shine,6)
    for j in range(4):
        row=tier(i)
        line(row[j-1],row[j],.062 if i else .123,gold if i==0 else '187573',7)
for s in [-1,1]:
    for j in range(12):
        def p(k):return (s*.188*k,11.15+.746*(1-k/12)**2,2.42)
        line(p(j),p(j+1),.125,teals[0])
        line(V(p(j))+V((0,-.09,.065)),V(p(j+1))+V((0,-.09,.065)),.06,gold)
    ball(s*2.24,11.22,2.43,.14,.21,.16,gold)
disc(0,11.22,2.36,.339,gold)
disc(0,11.22,2.44,.248,blue)
star(0,11.22,2.56,.184)
vane(0,14.95,0,1.17)
save('clock')
# Winged plaza fountain
for y,r,h,c,t in [(0,2.57,.17,sand,2.57),(.17,2.48,.48,cream,2.4),(.65,2.5,.16,ivory,2.5),(.79,2.31,.06,'44c7eb',2.31),(.82,.81,.23,sand,.58),(1,.56,.62,cream,.42),(1.5,.42,.51,cream,1.18),(1.99,1.19,.1,gold,1.19),(2.07,1.15,.08,'6be6ff',1.15),(2.09,.36,.52,gold,.24)]:
    cyl(0,y,0,r,h,c,t,40)
for i in range(32):
    a=tau*i/32
    line((2.44*cos(a),.2,2.44*sin(a)),(2.395*cos(a),.64,2.395*sin(a)),.033,sand,6)
bell(0,3.15,0,.87)
for s in [-1,1]:
    for j in range(4):
        l=.36+.129*j
        ball(s*(.63+l*.86),3.44+.222*j,0,l,.16,.13,shine,12,s*.51)
        ball(s*(.63+l*.86),3.4+.222*j,.08,l,.14,.09,gold,12,s*.51)
    ball(s*.27,4.36,0,.38,.13,.1,mint,10,s*.51)
for i in range(28):
    a=i*tau/28;b=(i+.975)*tau/28
    def coping(y):
        return [(cos(t)*r,y,sin(t)*r) for t,r in [(a,2.275),(b,2.275),(b,2.55),(a,2.55)]]
    prism(coping(.675),coping(.865),cream if i%3 else ivory)
for i in range(12):
    a=i*tau/12
    ball(2.442*cos(a),.441,2.442*sin(a),.133,.121,.131,gold,8)
for y,r,c in [(.288,2.486,sand),(.971,.67,gold),(1.446,.544,sand),(1.87,.993,gold),(2.364,.34,shine)]:
    cyl(0,y,0,r,.073,c,n=40)
for s in [-1,1]:
    for j in range(4):
        ball(s*(1.07+j*.154),3.46+j*.222,.14,.309+j*.109,.075,.066,shine,12,s*.54)
disc(0,3.34,.532,.233,oak)
disc(0,3.34,.602,.191,mint)
star(0,3.34,.708,.164)
star(0,4.66,.023,.212)
save('fountain')
flowerbox(0,0,0,2.07)
save('roses')
for i in range(3):
    box(0,.42,i*.19-.19,2,.12,.177,oak)
    box(0,.67+i*.156,-.25,2,.14,.11,oak)
for s in [-1,1]:
    box(.79*s,.56,-.31,.12,1.16,.12,wood)
    box(.79*s,.22,.19,.13,.44,.12,wood)
    box(.79*s,.66,0,.1,.09,.58,gold)
    ball(.79*s,1.15,-.31,.094,.094,.094,gold)
for k in [-1,1]:
    for j in range(13):
        def end(i):
            a=i*.389
            return (k*.873,.656+.136*cos(a),.247+.137*sin(a))
        line(end(j),end(j+1),.029,gold,6)
    for i in range(3):disc(k*.79,.663+.15*i,-.191,.033,gold,.043,6)
save('bench')
for s in [-1,1]:
    for t in [-1,1]:box(s*1.59,1.4,t*.87,.145,2.8,.145,wood)
box(0,.45,.56,3.48,.9,.99,oak)
for i in range(16):box(i*.21-1.57,.44,1.07,.188,.86,.08,sand)
box(0,.92,.57,3.68,.13,1.29,wood)
for i in range(12):
    x=(i-5.5)*.314
    c=ivory if i%2 else 'e44e42'
    line((x,3.22,-.95),(x,2.57,1.31),.13,c,6)
    prism([(x-.157,3.22,-.95),(x-.157,2.57,1.31),(x-.157,2.45,1.31),(x-.157,3.1,-.95)],[(x+.157,3.22,-.95),(x+.157,2.57,1.31),(x+.157,2.45,1.31),(x+.157,3.1,-.95)],c)
    disc(x,2.45,1.22,.158,c)
    for j in range(3):
        ball(x,1.09,.32+j*.29,.143,.156,.143,[red,shine,'8ac14a','814d85'][i//3])
    if i%3==0:bell(x,2.02,.76,.16)
for j in [-1,1]:
    box(j*1.51,.58,1.24,.398,.517,.317,oak)
    for k in range(4):box(j*1.51,.42+k*.126,1.42,.425,.076,.061,sand)
    ball(1.27*j,1.71,.83,.195,.172,.15,cream)
    for k in [-1,1]:
        ball(1.27*j+.104*k,1.93,.83,.061,.152,.061,'ff9eb3',8,k*-.23)
        disc(1.27*j+.066*k,1.741,.968,.029,wood,.035,8)
box(0,1.485,.71,3.32,.12,.39,oak)
for i in range(7):
    x=(i-3)*.307
    cyl(x,1.55,.756,.114,.267,[red,mint,shine][i%3],.099,10)
    cyl(x,1.817,.756,.124,.072,sand,n=10)
    disc(x,1.697,.855,.067,ivory,.026,7)
emblem(0,.536,1.131,.437,red)
save('market')
# Second bazaar stall variant: Teal-cream floral tea & pastry stall (breaks visual repetition)
for s in [-1,1]:
    for t in [-1,1]:box(s*1.59,1.4,t*.87,.145,2.8,.145,wood)
box(0,.45,.56,3.48,.9,.99,oak)
for i in range(16):box(i*.21-1.57,.44,1.07,.188,.86,.08,'e8cfa6' if i%2 else sand)
box(0,.92,.57,3.68,.13,1.29,wood)
for i in range(12):
    x=(i-5.5)*.314
    c=ivory if i%2 else mint
    line((x,3.22,-.95),(x,2.57,1.31),.13,c,6)
    prism([(x-.157,3.22,-.95),(x-.157,2.57,1.31),(x-.157,2.45,1.31),(x-.157,3.1,-.95)],[(x+.157,3.22,-.95),(x+.157,2.57,1.31),(x+.157,2.45,1.31),(x+.157,3.1,-.95)],c)
    disc(x,2.45,1.22,.158,c)
    if i%4==1:bell(x,2.04,.78,.17)
for cx,col in [(-1.15,'ff8aa8'),(-.42,'ffd557'),(.42,'86e0c8'),(1.15,'ffa654')]:
    cyl(cx,.98,.58,.29,.26,sand,.24,10)
    for k in range(5):
        a=k*tau/5
        ball(cx+.15*cos(a),1.31,.58+.15*sin(a),.13,.13,.13,col if k%2 else '529c46',7)
    ball(cx,1.38,.58,.15,.14,.15,col,7)
box(0,1.485,.71,3.32,.12,.39,oak)
for i in range(6):
    x=(i-2.5)*.45
    cyl(x,1.55,.74,.14,.28,[mint,shine,'ff8aa8',blue][i%4],.11,10)
    ball(x,1.86,.74,.08,.08,.08,gold,8)
for j in [-1,1]:
    cyl(j*1.46,.02,1.24,.28,.54,oak,n=10)
    ball(j*1.46,.62,1.24,.24,.18,.24,'55a147',7)
    ball(j*1.46,.74,1.24,.14,.12,.14,'ff85a8' if j<0 else shine,7)
disc(0,.54,1.13,.44,wood)
disc(0,.54,1.19,.39,gold)
disc(0,.54,1.22,.33,mint)
star(0,.54,1.29,.22)
save('market_tea')
# Carved fairytale stone vista stele (replaces plain white cylinder post)
for y,r,h,c in [(0,.68,.22,sand),(.22,.56,.26,cream),(.48,.42,.92,ivory),(1.40,.49,.16,sand),(1.56,.44,.12,gold)]:
    cyl(0,y,0,r,h,c,r*.94,8)
for i in range(4):
    a=i*pi/2
    box(.41*cos(a),.94,.41*sin(a),.14,.78,.14,sand,a)
    star(.45*cos(a),.94,.45*sin(a),.16)
for i in range(18):
    a=-pi*.35+i*pi*1.7/18
    b=-pi*.35+(i+1)*pi*1.7/18
    line((.52*cos(a),2.05+.52*sin(a),0),(.52*cos(b),2.05+.52*sin(b),0),.038,gold,6)
for i in range(10):
    a=i*tau/10
    ball(.66*cos(a),.14,.66*sin(a),.16,.14,.16,'4a8c44' if i%2 else '68ad44',6)
    if i%2==0: ball(.68*cos(a),.24,.68*sin(a),.08,.07,.08,random.choice(['ff88a8','fff6d2','ffcb45']),6)
save('stele')
# Sculpted lotus pond shoreline kit: natural layered stones, wooden dock deck, rockery & cattails
for i in range(28):
    a=i*tau/28
    if .58<a<1.26: continue
    rad=3.54+sin(i*2.7)*.14
    sx=.54+random.uniform(-.10,.22)
    sy=.24+random.uniform(.02,.28)
    sz=.46+random.uniform(-.08,.18)
    col=['d9c4a3','bfa588','a39484','e6d3b1'][i%4]
    ball(rad*cos(a),sy*.55,rad*sin(a),sx,sy,sz,col,9,a)
    if i%3==0:
        ball((rad+.22)*cos(a),sy*.95,(rad+.22)*sin(a),sx*.55,sy*.55,sz*.55,'599b47',7)
for pi_i in range(7):
    t=(pi_i-3)*.34
    px=cos(.92)*3.18-sin(.92)*t
    pz=sin(.92)*3.18+cos(.92)*t
    box(px,.22,pz,1.45,.11,.28,oak if pi_i%2 else 'b06a41',-.92)
for s in [-1,1]:
    px=cos(.92)*2.65-sin(.92)*(s*1.08)
    pz=sin(.92)*2.65+cos(.92)*(s*1.08)
    cyl(px,0,pz,.09,.82,wood,n=8)
    ball(px,.86,pz,.12,.12,.12,gold,8)
for bx,by,bz,rx,ry,rz,col in [(-2.9,.42,-2.2,.95,.68,.88,'8f8c82'),(-2.4,.85,-1.9,.64,.55,.58,'a59f92'),(-3.3,.28,-1.5,.68,.42,.62,'7c8279')]:
    ball(bx,by,bz,rx,ry,rz,col,9)
    ball(bx,by+ry*.62,bz,rx*.65,ry*.32,rz*.65,'539848',7)
for i in range(18):
    a=1.65+i*tau*0.68/18
    r=3.35+random.uniform(-.15,.28)
    rx,rz=r*cos(a),r*sin(a)
    for k in range(3):
        h=random.uniform(.68,1.25)
        ox,oz=rx+random.uniform(-.18,.18),rz+random.uniform(-.18,.18)
        line((ox,.12,oz),(ox+cos(a)*.14,h,oz+sin(a)*.14),.028,'448b42' if k else '5ea348',5,.012)
        if k==0 and i%2==0:
            cyl(ox+cos(a)*.12,h-.24,oz+sin(a)*.12,.052,.22,'7a4730',n=6)
for i in range(13):
    a=i*2.38
    r=1.05+fmod(i*.71,1.65)
    lx,lz=r*cos(a),r*sin(a)
    cyl(lx,.215,lz,.36+random.uniform(-.06,.11),.035,'52a64c' if i%2 else '6bbd54',n=10)
    if i%2==0:
        for p_k in range(6):
            pa=p_k*tau/6
            ball(lx+.13*cos(pa),.285,lz+.13*sin(pa),.10,.06,.07,'ff9ec4' if i%4 else 'fff2f7',6,pa)
        ball(lx,.305,lz,.07,.06,.07,shine,6)
save('pond_shore')
# Flowering street trees. Painted crown interiors with a fringe of folded leaves.
def leaf(x,y,z,r,a,c):
    p=V((x,y,z)); u=V((cos(a),random.uniform(-.45,1.12),sin(a))).normalized()*r
    v=V((-sin(a),0,cos(a)))*r*.43
    m=p+u*.52+V((0,r*.168,0))
    face([p,p+u*.47-v,m],c);face([m,p+u*.47-v,p+u],c)
    face([p,m,p+u*.47+v],c);face([m,p+u,p+u*.47+v],c)
def flowering_tree(cherry):
    tones=(['d46387','ec82a2','ffa8be','ffc9d4','ffe8e0'] if cherry else ['337a52','4f9446','7eb346','acd14b','d4ea72'])
    line((0,0,0),(.14,1.48,0),.425,wood,10,.262)
    line((.14,1.48,0),(-.24,3.4,0),.268,oak,10,.13)
    for i in range(7):
        a=i*2.4
        line((0,.7,0),(.74*cos(a),.03,.74*sin(a)),.21,wood,7,.054)
        q=V((1.18*cos(a),2.47+i*.119,1.18*sin(a)))
        line((.05,1.39+i*.15,0),q,.169,oak,7,.108)
        line(q,q+V((.64*cos(a),1.,.64*sin(a))),.115,oak,6,.041)
    for j in range(18):
        a=j*2.397
        r=1.68*math.sqrt(1-((j+1)/18)**2)
        x=r*cos(a);y=3.12+j*.145+.25*sin(3.1*a);z=r*sin(a)
        level=min(3,j//5)
        ball(x,y,z,1.17,1.003,1.16,tones[level],12)
        for i in range(34):
            t=i*2.4
            h=random.uniform(-.65,1)
            b=math.sqrt(1-h*h)
            u=x+1.13*b*cos(t);w=z+1.13*b*sin(t);v=y+h*.986
            k=max(0,min(4,round(level+h+.58+random.random()*.61)))
            leaf(u,v,w,random.uniform(.23,.459),t,tones[k])
            if cherry and i%3==0:
                for m in range(5):
                    tt=tau*m/5
                    disc(u+.076*cos(tt),v+.076*sin(tt),w,.062,tones[4 if i%2 else 3],.031,5)
                disc(u,v,w+.03,.046,shine,.023,5)
for name in ['tree','cherry']:
    flowering_tree(name=='cherry')
    save(name,smooth_above=2.15)
# Low hedges, split rails and shaded meadow patches
for i in range(11):
    x=i*.251-1.25
    ball(x,.37,0,.454,.39+random.random()*.16,.46,random.choice(['408240','508f38','689e43']),8)
    for m in range(16):
        a=m*2.4
        leaf(x,.46+random.random()*.35,.32*sin(a),.25,a,random.choice(['7cab39','91bf4d','5c9a3a']))
    for k in range(5):
        a=k*2.4
        u=x+.174*cos(a);h=.629+random.random()*.384;d=.37*sin(a)
        tone=random.choice(['ff6684','ffb9ce','ffebea','fff0aa','e679be'])
        for b in range(5):
            t=b*tau/5
            ball(u+.09*cos(t),h+.09*sin(t),d,.068,.071,.071,tone,6)
        ball(u,h,d+.04,.061,.064,.071,shine,6)
save('hedge')
for i in range(54):
    x=random.uniform(-1.18,1.18);z=random.uniform(-.88,.88)
    for k in range(3):
        h=random.uniform(.127,.39)
        face([(x-.041,0,z),(x+.044,0,z),(x+.16*cos(k*2),h,z+.117*sin(k*2))],random.choice(['73a532','9fca46','bedc5d','87b848']))
    if i%4==0:
        cyl(x,0,z,.015,.314,'71a635',n=4)
        for k in range(5):
            a=tau*k/5
            face([(x,.3,z),(x+.108*cos(a),.36,z+.108*sin(a)),(x+.108*cos(a+1.03),.36,z+.108*sin(a+1.03))],ivory if i%3 else 'ffc445')
        ball(x,.348,z,.049,.045,.049,gold,6)
save('clover')
for s in [-1,1]:
    box(s*1.39,.54,0,.196,1.08,.196,oak)
    box(s*1.39,.97,0,.253,.08,.253,sand)
    cyl(s*1.39,1.04,0,.176,.21,gold,.019,4)
for j in [.33,.79]:box(0,j,0,2.83,.146,.12,'bf7947')
for i in range(8):
    box((i-3.5)*.33,.43,.09,.166,.86,.078,'edb676')
    box((i-3.5)*.33,.854,.09,.117,.117,.077,'edb676',pi/4)
save('fence')
# Bell lamp with a forked enamel pennant
for h,r,b,c,t in [(0,.33,.17,wood,.32),(.16,.29,.41,blue,.213),(.56,.249,.125,gold,.259),(.69,.21,.16,wood,.127),(.8,.109,2.47,blue,.083),(3.24,.168,.116,gold,.167),(3.36,.171,.221,wood,.054)]:
    cyl(0,h,0,r,b,c,t,12)
for h in [.28,.79,1.02,2.66,2.83,3.085]:
    cyl(0,h,0,.145,.062,gold,n=12)
ball(0,3.62,0,.179,.174,.175,gold,12)
for s in [-1,1]:
    for i in range(10):
        def pt(j):return (0,3.1+.196*sin(j*pi/10),s*(.087+j*.088))
        line(pt(i),pt(i+1),.063,oak,7)
    ball(0,3.1,s*.974,.095,.094,.094,gold)
bell(0,2.59,.97,.314)
cyl(0,2.02,-.94,.159,.11,gold,.268,8)
cyl(0,2.13,-.94,.222,.53,'ffda75',.262,8)
for j in range(4):
    a=j*tau/4+pi/4
    cyl(.23*cos(a),2.11,-.94+.23*sin(a),.023,.58,wood,n=5)
cyl(0,2.66,-.94,.317,.36,blue,.049,8)
cyl(0,2.67,-.94,.325,.05,gold,n=8)
for x,c,w in [(0,gold,.519),(.018,mint,.449),(-.018,mint,.449)]:
    face([(x,2.94,.17),(x,2.94,.17+w),(x,1.89,.17+w),(x,1.64,.17+w*.5),(x,1.89,.17)],c)
for s in [-1,1]:
    for j in range(4):
        a=j*pi*.5
        def p(t,l):return (.029*s,2.27+.344*cos(t)*l,.41+.173*sin(t)*l)
        face([p(a-.785,.36),p(a,1),p(a+.785,.36),p(a,0)],shine)
save('lantern')


for s in [-1,1]:
    box(s*4,2.68,0,1.07,5.36,1.63,cream)
    for j in range(6):box(s*4,.19+j*.43,0,1.19,.41,1.79,sand if j%2 else cream)
    box(s*4,5.3,0,1.62,.31,2,wood)
    cyl(s*4,5.39,0,1.38,2.34,mint,.05,8)
    ball(s*4,7.75,0,.18,.23,.18,gold)
    bell(s*4,4,1,.4)
for i in range(24):
    a=i*pi/24;b=(i+1)*pi/24
    def stones(z):
        return [((4+r)*cos(t),3.35+(2.96+r)*sin(t),z) for r,t in [(-.47,a),(.47,a),(.47,b),(-.47,b)]]
    prism(stones(-.61),stones(.61),sand if i%2 else cream)
emblem(0,6.29,.64,.8,mint)
start=len(verts)
emblem(0,6.29,.64,.8,mint)
for i in range(start,len(verts)):
    x,y,z=verts[i];verts[i]=(-x,-y,z)
for k in [-1,1]:
    for j in [-1,1]:
        box(k*4,3.62,j*.86,.744,2.87,.061,gold)
        box(k*4,3.62,j*.91,.642,2.72,.07,mint)
        star(k*4,3.13,j*.957,.274)
        for i in range(11):
            t=.215+i*.127
            x=k*4.17*cos(t)
            y=3.35+3.23*sin(t)
            ball(x,y,j*.645,.32,.24,.21,['639640','42834a'][i%2],7)
            for q in range(3):
                ball(x+.19*cos(q*2.1),y+.172*sin(q*2.1),j*.804,.086,.083,.085,random.choice(['ff8495',ivory,'ffaac8']),6)
    vane(k*4,7.86,0,.89)
save('gate')
# North-west mill, plus an independently animated sail assembly.
for y,r,h,col,s in [(0,2.72,.46,sand,2.72),(.46,2.68,1.74,cream,2.51),(2.2,2.57,.19,oak,2.57),(2.39,2.49,7.82,'f5d7a1',1.81),(4.47,2.95,.34,wood,2.95),(4.82,2.95,.095,sand,2.95),(9.96,2.16,.32,oak,2.16)]:
    cyl(0,y,0,r,h,col,s,24)
for i in range(20):
    a=tau*i/20;b=tau*(i+1)/20
    def rail(t,y,r=2.82):return (r*cos(t),y,r*sin(t))
    line(rail(a,4.82),rail(a,5.84),.065,oak,6)
    line(rail(a,4.54),rail(a,3.74,2.32),.087,oak,6)
    line(rail(a,5.78),rail(b,5.78),.081,sand)
    line(rail(a,5.22),rail(b,5.22),.045,gold)
    ball(*rail(a,5.89),.088,.097,.088,gold)
for i in range(10):
    def slope(j):return 2.79*(1-j/10)**1.5+.08
    cyl(0,10.19+i*.37,0,slope(i),.39,reds[i%4],slope(i+1),24)
    cyl(0,10.19+i*.37,0,slope(i)+.046,.066,oak if i%3 else gold,n=24)
vane(0,13.96,0,1.31)
window(0,.03,2.7,.911,1.72,mint,True)
arch(0,1.75,2.95,.965,.21,sand)
for i in range(8):
    start=len(verts)
    window(0,6.33,2.139,.436,.985,glass)
    if i%2==1:flowerbox(0,4.94,2.793,1.32)
    if i in [1,2,3,4,5,6,7]:window(0,1.05,2.61,.41,.739,blue)
    a=i*pi/4
    for j in range(start,len(verts)):
        x,y,z=verts[j];verts[j]=(x*cos(a)-y*sin(a),x*sin(a)+y*cos(a),z)
disc(0,9.4,1.7,.526,wood,1.48)
save('mill')
for k in range(4):
    a=k*pi/2
    def sail(x,y,z,w,h,d,c):box(x*cos(a)-y*sin(a),x*sin(a)+y*cos(a),z,w,h,d,c,a)
    sail(0,3.23,0,.19,6.32,.24,oak)
    sail(.742,3.93,0,1.32,4.73,.089,ivory)
    sail(1.408,3.93,0,.091,4.82,.12,wood)
    for i in range(7):
        sail(.724,1.63+i*.773,.052,1.59,.083,.152,sand)
    for j in [2.02,5.89]:
        sail(.748,j,.063,1.314,.268,.046,red)
    sail(.747,4.,.06,1.31,.14,.055,mint)
disc(0,0,-.15,.675,oak,.48)
disc(0,0,.32,.55,gold,.15)
disc(0,0,.464,.47,blue)
star(0,0,.579,.391)
save('sails')
# Distant silhouettes avoid drawing the leaf fringe, window boxes and shingles twice.
for name,tones in [('tree',['3c8a4f','7ab344','a8d154']),('cherry',['d95f89','ff93ac','ffccd4'])]:
    cyl(0,0,0,.372,3.72,wood,.18,7)
    for i in range(10):
        a=i*2.397
        r=1.52*math.sqrt(1-((i+1)/10)**2)
        ball(cos(a)*r,3.21+i*.26,sin(a)*r,1.44,1.28,1.44,tones[i//4],10)
    save(name+'_far',smooth_above=2.15)
for name,roof in [('cider',reds),('ink',blues),('herb',teals)]:
    box(0,1.915,0,6.2,3.83,5.1,cream)
    for y in [.23,3.57]:box(0,y,0,6.36,.33,5.26,sand)
    for s in [-1,1]:
        for i in range(5):
            def xy(u):return (s*3.61*u,3.85+2.48*(1-u**1.36)-.16*u)
            x,y=xy(i/5);xx,yy=xy((i+1)/5)
            box((x+xx)/2,(y+yy+6.4)/4,0,abs(xx-x)+.011,(y+yy)/2-3.2,5.1,cream)
            box((x+xx)/2,(y+yy)/2+.087,0,math.hypot(xx-x,yy-y)+.17,.35,6.88,roof[1],math.atan2(yy-y,xx-x))
        for j in [-1,1]:
            box(s*2.11,1.94,j*2.57,1.16,1.74,.198,blue)
            box(s*2.11,1.94,j*2.69,.099,1.74,.071,cream)
            box(s*3.117,1.94,j*1.31,.12,1.74,1.14,glass)
    box(0,1.28,2.6,2.,2.53,.26,oak)
    box(1.88,5.63,-1.3,.612,2.35,.61,sand)
    box(1.88,6.95,-1.3,.78,.24,.78,cream)
    save(name+'_far')
