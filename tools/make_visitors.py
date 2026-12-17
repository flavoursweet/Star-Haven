"""Run in Blender with --background --factory-startup --python. Uses Godot Y-up coordinates."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode=True
from town_kit import *
import make_pets as pets

def potion(x,y,z,c):
    ball(x,y+.15,z,.127,.16,.127,c,10)
    cyl(x,y+.22,z,.068,.14,c)
    cyl(x,y+.34,z,.08,.05,gold)
    cyl(x,y+.39,z,.048,.05,wood)
    ball(x-.04,y+.19,z+.115,.035,.047,.014,ivory)

def gear(x,y,z,r):
    trim(x,y,z,r*.8,.12,gold,tau)
    disc(x,y,z-.1,r*.29,oak,.2)
    disc(x,y,z+.105,r*.17,shine)
    for k in range(12):
        a=tau*k/12
        box(x+r*cos(a),y+r*sin(a),z,r*.29,r*.22,.2,sand,a)
        if k%2==0: box(x+r*.44*cos(a),y+r*.44*sin(a),z,r*.76,.08,.09,gold,a)

def room(kind):
    lab=kind==1
    clinic=kind==2
    accent=[None,"12747a","b74254","334975"][kind]
    wall=[None,"badbd2","ffe2c7","56608c"][kind]
    box(0,-.18,0,14,.33,9,wood)
    for i in range(18):
        for j in range(4):
            box((j-1.5)*3.5,-.056,(i-8.5)*.5,3.486,.11,.486,random.choice(["bb714e","c87f51","d9915d"]))
    box(0,2.95,-4.4,14,6,.25,wall)
    for x in [-6.8,-3.12,3.12,6.8]:
        box(x,2.9,-4.2,.22,6,.25,wood)
    for y in [.17,1.26,5.4]:
        box(0,y,-4.18,14,.2,.29,wood)
        box(0,y,-4.01,14,.056,.08,gold)
    for s in [-1,1]:
        box(6.85*s,2,0,.35,4,9,accent)
        box(6.85*s,4.05,0,.41,.16,9,oak)
        x=s*4.78
        box(x,1.69,-3.93,2.96,3.31,.56,wood)
        for level in range(5):
            y=level*.62+.18
            box(x,y,-3.72,3.04,.095,.87,sand)
            for i in range(8):
                u=x+(i-3.5)*.344
                c=random.choice([red,mint,"4773ae",gold,"67bed1","995480"])
                if clinic or (lab and level%2):
                    potion(u,y+.055,-3.48,c)
                elif lab or level<2:
                    h=random.uniform(.32,.55)
                    box(u,y+.045+h*.5,-3.52,.268,h,.39,c)
                    box(u,y+.116,-3.31,.268,.044,.023,shine)
                elif i%2: bell(u-.165,y+.29,-3.46,.215)
        box(x,3.36,-3.69,3.25,.18,.97,oak)
        flowerbox(x,3.44,-3.67,1.93)
        window(2.05*s,1.62,-4.14,.65,1.76,glass)
        arch(2.05*s,3.38,-3.88,.825,.16,gold)
        for j in range(4):
            box(s*(2.73+.07*j),2.76,-3.75,.109,3.15,.17,accent if j%2 else mint)
        cyl(s*2.86,2.34,-3.75,.24,.096,gold)
        line((s*3,5.61,-3.1),(s*3,3.47,-3.1),.026,gold)
        bell(s*3,3.31,-3.1,.285)
        # Low side workstations with their own silhouettes.
        x=s*5.25
        if clinic:
            box(x,.38,-.74,2.25,.62,3.57,oak)
            box(x,.79,-.74,2.27,.32,3.52,ivory)
            box(x,.993,-.25,2.29,.14,2.42,"6fbec1")
            for k in range(4): box(x,1.077,.94-k*.154,2.3,.017,.06,ivory)
            ball(x,1.006,-1.97,.86,.26,.41,"fffbe4",16)
            box(x,1.15,-2.56,2.38,1.47,.16,oak)
            emblem(x,1.45,-2.44,.47,red)
        elif lab:
            cyl(x,0,-.8,.94,.28,oak)
            cyl(x,.28,-.8,.72,.68,accent,.56)
            cyl(x,.96,-.8,1.05,.1,gold)
            ball(x,1.87,-.8,.78,.78,.78,"2d6397",20)
            for i in range(11):
                a=i*2.4
                ball(x+.61*cos(a),1.87+.58*sin(a),-.44,.22,.18,.28,mint,8)
            trim(x,1.87,-.77,1.,.088,gold,tau)
            for i in [-1,1]: star(x+i*.8,2.72,-.62,.17)
        else:
            for k in range(3):
                gear(x+.35*(k%2),1.02+k*1.3,-2+k*.18,.87-.21*k)
            cyl(x,0,-1,.73,.27,oak)
            bell(x,.85,-1,.85)
        for z in [1.67,2.53,3.4]: flowerbox(s*5.95,.1,z,1.23)
    # Inlaid compass rug, brass points and woven edging.
    for y,r,c in [(0,3.11,wood),(.018,3.02,shine),(.034,2.93,accent),(.049,2.55,cream),(.065,2.49,accent)]:
        cyl(0,y,.08,r,.016,c,n=56)
    for i in range(16):
        a=i*tau/16
        for axis in [0,pi/2]:
            def pt(u,v):
                return (cos(a)*2.73+u*cos(axis)-v*sin(axis),.09,.08+sin(a)*2.73+u*sin(axis)+v*cos(axis))
            face([pt(-.153,0),pt(0,.04),pt(.153,0),pt(0,-.04)],shine)
        if i%2==0:
            def tip(t,r):return (cos(t)*r,.095,.08+sin(t)*r)
            face([tip(a-.38,.48),tip(a+.38,.48),tip(a,1.88 if i%4==0 else 1.18)],sand)
    cyl(0,.097,.08,.61,.012,gold,n=32)
    cyl(0,.112,.08,.53,.01,accent,n=32)
    if kind==3:
        for s in [-1,1]: gear(1.22*s,1.82,-3.64,.67)
        for r,c,z in [(1.65,wood,-3.95),(1.55,gold,-3.82),(1.44,blue,-3.69)]: disc(0,3.46,z,r,c)
        for k in range(12):
            a=tau*k/12
            box(1.22*cos(a),3.46+1.22*sin(a),-3.52,.22,.08,.06,ivory,a)
        for a,r in [(.78,1.15),(2.54,.81)]: box(cos(a)*r/2,3.46+sin(a)*r/2,-3.43,r,.1,.08,shine,a)
        disc(0,3.46,-3.37,.13,ivory)
    else:
        emblem(0,3.45,-3.99,1.25,accent)
        for s in [-1,1]:
            star(s*1.03,4.53,-3.59,.31)
    box(0,.5,-2.23,4.2,1.,.92,wood)
    box(0,.52,-1.745,4.02,.76,.08,accent)
    for i in range(-3,4): star(i*.56,.51,-1.684,.195)
    box(0,1.02,-2.23,4.48,.13,1.18,sand)
    box(0,.92,-2.23,4.35,.079,1.15,gold)
    for j in [-1,0,1]:
        if kind==3: bell(j*1.42,1.43,-2.14,.376)
        elif j==-1: flowerbox(-1.52,1.09,-2.18,.73)
        elif j==1:
            for k in range(3): potion(.96+.35*k,1.09,-2.21,[red,mint,glass][k])
        else:
            for s in [-1,1]: box(s*.24,1.158,-2.1,.49,.1,.64,ivory,.105*s)
    save(["","field_lab","herbal_clinic","chime_loft"][kind])

winter_only = '--winter' in sys.argv
if not winter_only:
    for k in (1,2,3): room(k)
    # Street wayfinding pylons, stamped with the paw crest.
    for k in range(3):
        cyl(0,0,0,.34,.16,wood)
        cyl(0,.16,0,.14,1.9,oak,.09)
        for y in [.21,1.05,1.93]: cyl(0,y,0,.17,.08,gold)
        emblem(0,1.54,.05,.525,[mint,red,blue][k])
        bell(0,2.18,0,.19)
        flowerbox(0,0,.13,.81)
        save("crest_%d"%k)


P=pets.PartBuilder
def oval(p,x,y,z,a,b,d,col,tilt=0):
    p.ellipsoid((x,y,z),(a,b,d),col,(0,0,tilt),12,8)
def sweep(p,points,widths,colors):
    p.loft(points,[(w,w) if isinstance(w,(float,int)) else w for w in widths],colors,12)

def ranger():
    pets.clear_scene()
    skin="ffd2a4"; hair="884735"; teal="1b6966"; coat="269e96"
    t=P("Coat")
    parts=[t]
    sweep(t,[(0,y,0) for y in [.56,.59,.68,.93,1.23,1.31]],
          [(.38,.28),(.39,.3),(.36,.28),(.278,.224),(.324,.216),(.15,.15)],
          [teal,gold,coat,coat,teal])
    for y in [.74,.89,1.04]: oval(t,0,y,.268,.037,.038,.028,shine)
    # Scalloped capelet, high scarf, crossbody straps and brass satchel fittings
    for i in range(9):
        a=i*pi/8
        t.leaf_blade((0,1.29,0),(.367*cos(a),1.021,-.344*sin(a)),.125,.035,teal,coat,.03)
    oval(t,0,1.302,0,.386,.142,.315,"d44832")
    oval(t,0,1.25,.316,.112,.104,.055,gold)
    oval(t,0,1.25,.364,.064,.056,.03,"54daca")
    oval(t,0,.97,-.36,.338,.362,.205,"763328")
    oval(t,0,1.108,-.391,.336,.243,.219,"bf663d")
    oval(t,0,1.033,-.607,.11,.106,.037,gold)
    oval(t,0,1.032,-.639,.062,.061,.026,mint)
    for s,side in [(-1,"L"),(1,"R")]:
        oval(t,s*.22,.928,-.516,.037,.23,.044,sand)
        oval(t,s*.227,1.056,.203,.048,.212,.044,wood,.19*s)
        a=P("Arm"+side,(.32*s,1.19,0)); parts.append(a)
        sweep(a,[(s*.279,1.22,0),(s*.373,1.09,0),(s*.414,.855,.026),(s*.427,.811,.038)],
              [.074,.132,.124,.116],[coat,teal,gold])
        oval(a,s*.43,.743,.044,.109,.132,.12,skin)
        f=P("Boot"+side,(s*.157,.64,0)); parts.append(f)
        oval(f,s*.157,.474,0,.134,.229,.134,blue)
        oval(f,s*.157,.173,.047,.146,.162,.202,wood)
        oval(f,s*.157,.078,.067,.151,.072,.211,dark)
        oval(f,s*.157,.299,.003,.154,.064,.148,"cb8249")
        oval(f,s*.157,.3,.146,.041,.042,.02,gold)
    h=P("Hat"); parts.append(h)
    h.ellipsoid((0,1.704,0),(.424,.411,.393),skin,u_seg=26,v_seg=18)
    oval(h,0,1.82,-.124,.463,.426,.406,hair)
    for i in range(13):
        a=(i-6)*.297
        oval(h,.395*sin(a),1.63,-.357*cos(a),.119,.267+.037*cos(i),.138,hair,.161*sin(i))
    for i in range(-3,4):
        oval(h,i*.103,1.955-.013*abs(i),.324-.014*i*i,.107,.158+.043*sin(i*1.85),.09,"793f30",-.47)
    for s in [-1,1]:
        pets.add_anime_eye(h,s,(s*.161,1.69,.354),.914,"136967")
        oval(h,.258*s,1.59,.297,.074,.038,.028,"ff9987")
        oval(h,.422*s,1.588,0,.079,.106,.064,skin)
    sweep(h,[(-.054,1.586,.373),(0,1.564,.375),(.054,1.586,.373)],[.01,.014,.009],wood)
    if winter_only:
        h=P("Straw"); parts.append(h)
    h.ellipsoid((0,2.075,0),(.627,.072,.604),"eea449",u_seg=32)
    h.ellipsoid((0,2.098,0),(.576,.291,.526),"ffc45a",u_seg=30)
    sweep(h,[(0,2.106,0),(0,2.16,0),(0,2.206,0)],[(.583,.538),(.578,.531),(.548,.506)],[teal,mint])
    for i in range(3):
        h.leaf_blade((.39,2.147,.367),(.491+.108*i,2.561-.106*i,.31),.084,.027,["159787",ivory,red][i],shine,.12)
    oval(h,.426,2.167,.389,.087,.082,.075,gold)
    if winter_only:
        winter(parts)
        pets.export_pet("WinterRanger",parts,"winter.glb")
    else:
        pets.export_pet("BellRanger",parts,"ranger.glb")

def winter(parts):
    white="fff6df"; berry="d32b42"; pine="127360"; ice="73d7fe"
    def piece(name):
        part=P(name)
        parts.append(part)
        return part
    def snow(p,x,y,z,r):
        for i in range(3):
            oval(p,x,y,z,.009,r,.008,white,i*pi/3)
        oval(p,x,y,z,.015,.015,.012,"fff5a0")
    hat=piece("Santa")
    sweep(hat,[(0,2.04,-.03),(0,2.26,-.04),(.08,2.44,-.05),(.32,2.56,-.05),(.53,2.44,0),(.59,2.29,.05)],
          [(.55,.51),(.49,.46),(.35,.32),(.20,.19),(.12,.12),(.04,.04)], [berry,"e63740",berry,"ba1c39",berry])
    for i in range(22):
        a=tau*i/22
        oval(hat,.50*cos(a),2.095,.465*sin(a)-.035,.11,.103,.106,white)
    oval(hat,.61,2.26,.05,.154,.154,.154,white)
    oval(hat,-.12,2.286,.407,.061,.065,.035,gold)
    scarf=piece("Ice")
    oval(scarf,0,1.295,0,.421,.163,.409,ice)
    oval(scarf,0,1.248,0,.408,.124,.411,"51b7ec")
    for side in [-1,1]:
        x=side*.16
        y=.82 if side<0 else .94
        sweep(scarf,[(x,1.26,.328),(x,1.10,.33),(x*1.26,y,.36),(x*1.29,y-.04,.37)],
              [(.106,.062),(.104,.057),(.11,.055),(.114,.056)],[ice,ice,white])
        snow(scarf,x*1.16,y+.09,.414,.063)
        for i in range(5): oval(scarf,x*1.29+.038*(i-2),y-.058,.37,.012,.043,.015,white)
    snow(scarf,0,1.275,.416,.068)
    knit=piece("Jumper")
    sweep(knit,[(0,y,0) for y in [.53,.59,.65,.72,.95,1.19,1.29]],
          [(.401,.319),(.416,.326),(.41,.326),(.393,.31),(.342,.311),(.358,.284),(.25,.21)],
          [pine,white,berry,berry,berry,pine])
    for i in range(-3,4):
        a=i*.38
        oval(knit,.386*sin(a),.709,.316*cos(a),.024,.028,.024,white)
    for i in range(3):
        y=.86+i*.072
        for s in [-1,1]: oval(knit,.05*s,y,.319,.109-.02*i,.035,.02,pine,s*.46)
    oval(knit,0,1.07,.32,.035,.035,.018,gold)
    for s,side in [(-1,"L"),(1,"R")]:
        glove=piece("Mitten"+side)
        oval(glove,s*.43,.736,.044,.128,.156,.138,white)
        oval(glove,s*.367,.747,.15,.063,.083,.064,white)
        oval(glove,s*.423,.837,.035,.145,.054,.15,"e9bb84")
        oval(glove,s*.43,.744,.18,.033,.029,.012,berry)
        sleeve=piece("Sleeve"+side)
        sweep(sleeve,[(s*.269,1.24,0),(s*.37,1.1,0),(s*.413,.893,.025),(s*.422,.844,.032),(s*.427,.803,.038)],
              [.10,.156,.149,.143,.134],[berry,berry,white,pine])


def guest(k):
    pets.clear_scene()
    c,trimc=[("ed783f","9e3b30"),("9a75d5","533e92"),("40bcb4","0a777c"),("5575b9","233365")][k]
    t=P("Torso");parts=[t]
    # Distinct body plans: quadruped, hovering moth, stream newt and upright raccoon.
    if k==0:
        oval(t,0,-.273,-.247,.304,.267,.458,c)
        oval(t,0,-.262,.075,.244,.217,.179,ivory)
        for s in [-1,1]:
            for z in [-.47,.044]:
                oval(t,s*.197,-.423,z,.105,.16,.119,trimc)
                oval(t,s*.197,-.53,z+.051,.108,.069,.135,ivory)
        for i in range(-2,3):
            t.leaf_blade((0,-.105,.071),(i*.169,-.327+.056*abs(i),.304),.089,.045,ivory,ivory,.036)
    elif k==1:
        sweep(t,[(0,-.65,-.17),(0,-.49,-.12),(0,-.382,-.056),(0,-.285,-.04),(0,-.123,0)],
              [.025,.134,.166,.186,.166],[shine,trimc,gold,c])
        for i in range(8):
            a=tau*i/8
            oval(t,.204*cos(a),-.152,.195*sin(a),.133,.115,.129,ivory)
    elif k==2:
        oval(t,0,-.347,-.204,.356,.213,.54,c)
        oval(t,0,-.396,.043,.303,.163,.318,"ffecb3")
        for s in [-1,1]:
            for z in [-.415,.095]:
                oval(t,s*.312,-.439,z,.109,.149,.139,trimc,s*.71)
                for j in [-1,0,1]: oval(t,s*.395+j*.068,-.538,z+.093,.041,.036,.101,"ffac75")
    else:
        t.ellipsoid((0,-.216,-.04),(.31,.331,.318),c,taper_y=.19)
        oval(t,0,-.237,.193,.214,.251,.148,"b5dcf2")
        for s in [-1,1]:
            oval(t,s*.181,-.477,.054,.127,.097,.146,trimc)
            oval(t,s*.313,-.208,.103,.092,.167,.105,c,s*.46)
    if k==2:
        oval(t,0,-.03,.151,.526,.32,.427,c)
        oval(t,0,-.141,.289,.441,.194,.299,"fff2bc")
        for j in [-1,0,1]: oval(t,j*.105,.204,.406,.035,.037,.032,shine)
        sweep(t,[(-.144,-.061,.566),(0,-.081,.586),(.144,-.061,.566)],[.012,.017,.012],trimc)
    elif k==1:
        oval(t,0,.191,.026,.363,.334,.348,c)
        oval(t,0,.138,.175,.319,.239,.235,"fff2ee")
        oval(t,0,.092,.411,.038,.043,.024,"7e4774")
    else:
        t.ellipsoid((0,.161,.045),(.466,.419,.397),c,u_seg=24,v_seg=16)
        oval(t,0,.048,.352,.267,.167,.103,ivory)
        oval(t,0,.089,.453,.058,.042,.032,dark)
        for s in [-1,1]:
            if k==3:
                oval(t,.225*s,.196,.362,.197,.153,.075,trimc,s*.31)
            else:
                oval(t,.24*s,.046,.298,.173,.108,.082,ivory,.38*s)
    for s,side in [(-1,"L"),(1,"R")]:
        ex,ey,ez=[(.187,.189,.409),(.154,.176,.39),(.25,.03,.521),(.204,.198,.442)][k]
        e=P("Eye"+side,(s*ex,ey,ez)); parts.append(e)
        pets.add_anime_eye(e,s,(s*ex,ey,ez),[1.06,1.16,.93,1.1][k],trimc)
        oval(t,s*(ex+.093),ey-.096,ez-.045,.065,.036,.022,"ff968e")
        if k in [0,3]:
            ear=P("Ear"+side,(s*.291,.416,0)); parts.append(ear)
            sweep(ear,[(s*.26,.379,0),(s*.36,.548,0),(s*.469,.853 if k==0 else .681,0)],
                  [.157,.135,.017],[c,trimc])
            oval(ear,s*.36,.549,.092,.071,.139,.049,"ffa69c",-.39*s)
        if k==1:
            wing=P("Wing"+side,(s*.24,.026,-.17)); parts.append(wing)
            for j in range(2):
                x=s*(.641-.034*j);y=.306-j*.495
                oval(wing,x,y,-.24,.241,.492-.16*j,.096,trimc,-s*(.746+j))
                oval(wing,x,y,-.174,.204,.39-.13*j,.074,"f590bb" if j else "b6e4ff",-s*(.746+j))
                oval(wing,x,y,-.108,.079,.118,.034,shine)
            sweep(t,[(s*.1,.476,0),(s*.19,.72,0),(s*.33,.782,0)],[.031,.027,.017],trimc)
            oval(t,s*.33,.79,0,.065,.071,.067,shine)
        if k==2:
            fin=P("Fin"+side,(s*.375,.095,-.051));parts.append(fin)
            for j in range(3):
                fin.leaf_blade((s*.373,-.024,.061),(s*(.689+.098*sin(j*1.5)),.39-.32*j,-.13),.102,.051,"ff8a73","ffe38a",.1)
        if k==3:
            oval(t,s*.224,.368,.354,.101,.036,.029,shine,.55*s)
    tail=P("Tail",(0,-.303,-.252));parts.append(tail)
    if k==0:
        sweep(tail,[(0,-.3,-.22),(.338,-.26,-.45),(.512,-.036,-.49),(.643,.271,-.446),(.725,.543,-.35)],
              [.09,.211,.237,.172,.015],[trimc,c,c,ivory])
        t.leaf_blade((0,.555,0),(.265,.666,.17),.107,.03,mint,"81df6f",.19)
    elif k==2:
        sweep(tail,[(0,-.29,-.18),(0,-.35,-.59),(.22,-.258,-.747),(.39,.064,-.9)],
              [.121,.176,.137,.016],[trimc,c,mint])
        for j in range(3): oval(t,(j-1)*.138,.268-.028*abs(j-1),.014,.089,.146,.092,shine)
    elif k==3:
        sweep(tail,[(0,-.31,-.18),(-.353,-.292,-.454),(-.579,-.01,-.375),(-.57,.18,-.31)],[.065,.087,.072,.048],trimc)
        oval(tail,-.57,.192,-.31,.114,.132,.118,shine)
    if k==3:
        for i in range(4):
            a=i*pi/2
            oval(tail,-.57+.103*cos(a),.192+.103*sin(a),-.31,.089,.034,.055,gold,a)
        oval(t,0,-.145,.356,.082,.082,.051,gold)
    if k==1:
        oval(tail,0,-.643,-.179,.074,.07,.076,shine)
    if k in [0,2]:
        tail.pivot.y-=.044
        tail.pivot.z-=.268
    pets.export_pet("Visitor%d"%k,parts,"pet_%d.glb"%(4+k))

ranger()
if not winter_only:
    for k in range(4): guest(k)

