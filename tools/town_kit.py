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
