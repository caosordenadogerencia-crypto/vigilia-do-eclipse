"""Gera os dois modelos GLB com Python 3 e NumPy, sem Blender."""
import math, struct, json
from pathlib import Path
from collections import defaultdict
import numpy as np
from math import sin,cos,pi
V=lambda *a:np.array(a,float)
def unit(v):return v/max(np.linalg.norm(v),1e-12)
def rig():
    global joints,par,parts
    joints={};par={};parts=defaultdict(list)
    def add(name,parent,x,y,z=0):
        joints[name]=V(x,y,z);par[name]=parent
    add('Hips',None,0,.878)
    add('Spine','Hips',0,1.005)
    add('Chest','Spine',0,1.195)
    add('Head','Chest',0,1.455)
    add('Train','Chest' if B else 'Hips',0,1.35 if B else .98,.122)
    add('Mid','Train',0,1.05 if B else .78,.175 if B else .165)
    add('Hem','Mid',0,.72 if B else .56,.225 if B else .205)
    add('HemTip','Hem',0,.38 if B else .35,.265 if B else .235)
    for s,k in [(1,'R'),(-1,'L')]:
        add('Train'+k,'Train',s*(.14 if B else .075),1.28 if B else .92,.135 if B else .145)
        add('Mid'+k,'Train'+k,s*(.21 if B else .135),.98 if B else .72,.18 if B else .185)
        add('Hem'+k,'Mid'+k,s*(.27 if B else .195),.66 if B else .52,.22 if B else .215)
        add('Tip'+k,'Hem'+k,s*(.32 if B else .245),.35 if B else .33,.25 if B else .235)
    if B:
        add('Plume','Head',0,1.733,.052)
        add('Plume2','Plume',0,1.56,.155)
        add('Plume3','Plume2',0,1.36,.255)
        add('Tip','Plume3',0,1.14,.335)
    for s,k in [(1,'R'),(-1,'L')]:
        add('Arm'+k,'Chest',s*W,1.345)
        add('Elbow'+k,'Arm'+k,s*(W+.071),1.094,.015)
        add('Hand'+k,'Elbow'+k,s*(.387 if B else .294),.85,-.07)
        add('Thigh'+k,'Hips',s*.1,.865)
        add('Knee'+k,'Thigh'+k,s*(.126 if B else .082),(.532 if B else .56),-.018)
        add('Foot'+k,'Knee'+k,s*(.131 if B else .082),.092)
    add('Blade','HandR',(.387 if B else .294),(.851 if B else .86),-.07)

# Coordenadas medidas nas duas pranchas de 2688 x 1512.
# Cada seção contém uma altura, duas bordas e a profundidade, em pixels.
def vert(x,y,z,u,v):
    return (V((F-x)*U,(1413-y)*U,z*U),V(u/2688,v/1512))
def panel(j,a,b,c,d,flip=False):
    if flip:b,d=d,b
    for u,v,w in [(a,b,c),(a,c,d)]:
        n=unit(np.cross(v[0]-u[0],w[0]-u[0]))
        for p,uv in (u,v,w):parts['Atlas'].append((p,n,list(joints).index(j),uv))
def loft(j,rows,back=None,offset=0,mirror=False,rev=False,n=16):
    # Fechar o volume pelas duas metades elípticas, com projeções independentes.
    if back is None:back=G
    for side in [-1,1]:
        prev=None
        for i,line in enumerate(rows):
            y,l,r,h,*o=line
            depth=o[0] if o else 0
            v=y
            a,b=l,r
            if side==1:
                a,b=back+F-r,back+F-l
                if rev:a,b=l,r
                if len(o)>=3:a,b=o[1:3]
                if len(o)>=4:v=o[3]
            ring=[]
            for k in range(n+1):
                angle=pi*k/n
                t=(1-cos(angle))*.5
                x=l+(r-l)*t
                uv_t=1-t if side==1 else t
                inset=.965 if j in ('Chest','Head','Spine') else .87
                if j.startswith(('Hand','Foot')):inset=.76
                if j.startswith('Arm') and y>600:inset=.77
                u=(a+b)/2+(b-a)*inset*(uv_t-.5)
                if side==1 and j=='ArmR' and not B and y<610:
                    u=1440+(u-1440)*.85
                if mirror:
                    x=2*F-x
                    if side==1 and not rev:u=2*back-u
                    else:u=2*F-u
                if j.startswith('Knee') and y>1130:
                    center_x=(F if side<0 else back)
                    shift=np.interp(y,[1130,1220,1310,1360],[77,86,94,99] if B else [55,56,57,56])
                    width=np.interp(y,[1130,1220,1310,1360],[27,24,18,19] if B else [22,18,13,15])
                    sign=(1 if mirror else -1)*(-side)
                    u=center_x+sign*(shift+(1-2*t)*width)
                if j.startswith('Hand'):
                    u=((285 if B else 236) if side<0 else (2203 if B else 1543))+(t-.5)*14*(-side)
                    if mirror:u=2*(F if side<0 else back)-u
                    v=min(y,925 if B else 858)
                if j.startswith('Foot') and side==1:
                    u=back+(1 if not mirror else -1)*((97 if B else 55)+(t-.5)*28)
                    v=min(1390,y)
                ring.append(vert(x,y,offset+depth+side*h*sin(angle),u,v))
            if prev:
                for k in range(n):
                    patch=[prev[k],prev[k+1],ring[k+1],ring[k]]
                    if j=='Head' and n>=20 and abs(cos(pi*(k+.5)/n))>.83:
                        def profile(vtx):
                            p,uv=vtx
                            py=uv[1]*1512
                            u=(956 if B else 871)+p[2]/U*.97
                            if B and py>464:u-=.23*(py-464)
                            if B and py<407:u+=.48*(407-py)
                            if not B and py>389:u+=.22*(py-389)
                            return p,V(u/2688,uv[1])
                        patch=list(map(profile,patch))
                    panel(j,*patch,(side==1)^mirror)
            else:
                center=vert((2*F-(l+r)*.5 if mirror else (l+r)*.5),y,offset+depth,ring[n//2][1][0]*2688,v)
                for k in range(n):panel(j,center,ring[k],ring[k+1],center,mirror^(side==-1))
            prev=ring
        center=vert((2*F-(l+r)*.5 if mirror else (l+r)*.5),y,offset+depth,ring[n//2][1][0]*2688,v)
        for k in range(n):panel(j,center,ring[k],ring[k+1],center,mirror^(side==1))
def cha():
    loft('Head',[(282,425,449,16),(287,410,465,35),(302,390,485,57),(327,377,497,68),(353,371,503,72),(377,367,508,74),(398,362,514,69),(419,363,510,56),(431,373,501,46),(439,389,484,34),(442,425,450,14)],n=24)
    loft('Chest',[(434,415,458,24),(449,407,467,33),(466,405,471,39),(474,377,497,42),(489,348,526,54),(514,352,523,65),(543,356,520,81,-7),(569,360,517,86,-10),(592,367,508,76,-6),(610,371,505,68),(625,373,503,64)])
    loft('Spine',[(579,370,506,63),(610,371,505,66),(646,375,501,63),(681,375,501,64),(709,365,511,71),(742,355,521,78),(758,347,527,78)])
    loft('Hips',[(694,369,507,65),(724,356,520,75),(752,338,537,83),(780,336,540,86),(807,344,532,80),(827,398,478,58),(835,433,443,23)],back=1855)
    for mir,k in [(False,'R'),(True,'L')]:
        def piece(j,rows,**kwargs):loft(j+k,rows,mirror=mir,**kwargs)
        piece('Arm',[(519,313,351,26),(553,304,351,31),(589,297,345,30),(631,288,330,24),(657,283,323,20)],back=1855)
        piece('Elbow',[(622,283,317,24),(639,276,327,31),(657,263,326,34),(679,271,315,27),(709,271,304,21,-9),(744,264,289,17,-19),(774,253,278,16,-29),(791,239,280,22,-34),(803,239,269,16,-37)])
        piece('Hand',[(782,252,273,15,-35),(811,228,264,23,-42),(841,222,260,24,-44),(865,225,252,19,-45),(891,231,250,11,-46),(897,242,249,5,-46)])
        piece('Thigh',[(782,358,426,43),(812,348,432,50),(850,341,431,51),(888,346,425,49),(933,353,417,43),(988,359,414,36,-7),(1038,356,411,33,-14),(1058,358,412,31,-15)],back=1855)
        piece('Knee',[(1001,382,391,21,-16),(1022,367,401,34,-16),(1043,345,420,44,-18),(1068,354,412,39,-16),(1101,355,410,35,-10),(1153,357,408,32,-2),(1211,363,405,26),(1268,367,402,20),(1306,361,408,24),(1335,361,410,26),(1353,366,403,21)])
        piece('Foot',[(1314,365,403,21),(1344,362,405,27,-5),(1369,358,411,43,-15),(1393,356,410,62,-30),(1403,365,403,60,-34),(1411,378,392,44,-42)])
        loft('Hips',[(694,357,369,13),(715,343,381,32),(739,335,372,45),(764,325,361,46),(793,311,347,45),(836,301,311,23)],mirror=mir)
    # A ombreira de penas mais alta fica na esquerda anatômica.
    loft('ArmR',[(464,349,354,6),(475,322,363,19),(486,314,375,33),(504,306,374,47),(524,305,367,53),(544,293,356,49),(563,292,351,40),(587,298,339,27),(599,305,329,16)])
    loft('ArmL',[(446,558,560,2),(463,542,555,16),(474,519,554,29),(484,504,571,39),(496,496,570,51),(514,503,579,58),(532,510,568,55),(554,521,571,46),(572,527,576,36),(590,536,573,25),(602,553,560,11)])
    for x,y,X,Y in [(527,479,534,449),(546,492,581,469),(553,512,589,497),(560,527,590,524),(545,546,582,570),(553,562,583,594)]:
        feather('ArmL',x,y,X,Y,10)
    for x,y,X,Y in [(345,492,355,466),(326,523,294,542),(323,544,290,571),(317,559,290,596)]:
        feather('ArmR',x,y,X,Y,9)
def feather(j,x,y,X,Y,w,depth=0):
    dx,dy=unit(V(X-x,Y-y))*w
    def p(a,b,d):return vert(a,b,d+depth,a,b)
    a=p(x-dy,y+dx,0);b=p(x+dy,y-dx,0);c=p(X,Y,0)
    for s in [-1,1]:
        h=p(x,y,38*s)
        panel(j,a,h,b,c,s==1)
def igris():
    loft('Head',[(358,477,482,3),(380,456,500,28),(400,443,517,47),(423,438,522,54),(443,433,526,57),(463,440,519,54,-3),(485,449,511,44,-10),(505,467,492,27,-22),(512,477,482,8,-38)],n=20)
    for mir in [False,True]:
        loft('Head',[(355,433,434,1),(384,430,437,5),(409,432,447,9),(430,439,458,13),(442,450,464,11)],mirror=mir,offset=-21)
        loft('Head',[(425,424,425,1),(442,433,439,6),(454,441,455,11),(466,446,458,8)],mirror=mir)
    loft('Chest',[(472,450,508,36),(503,431,527,56),(525,411,546,65),(542,387,573,79),(577,374,581,88),(609,381,575,97,-5),(633,394,563,90),(659,405,553,79),(676,410,548,72)])
    loft('Spine',[(620,403,555,82),(651,404,554,81),(690,410,548,76),(725,413,545,68),(757,406,553,71),(788,399,559,75)])
    loft('Hips',[(737,409,549,68),(771,390,568,79),(802,386,572,84),(838,390,568,80),(878,399,559,71),(907,426,532,55),(941,472,486,17)])
    for mir,k in [(False,'R'),(True,'L')]:
        def piece(j,rows,**kwargs):loft(j+k,rows,mirror=mir,**kwargs)
        piece('Arm',[(533,332,383,33),(583,316,386,47),(615,313,377,44),(658,312,370,36),(679,307,365,32),(706,307,354,28)])
        piece('Arm',[(483,381,383,3),(511,371,391,19),(515,346,392,35),(525,296,395,56),(550,310,399,69),(574,315,404,71),(593,299,384,61),(609,315,371,46),(627,305,346,21)])
        piece('Elbow',[(676,293,296,4),(703,289,350,35),(729,279,354,44),(752,275,338,42),(782,277,331,34,-8),(831,279,318,26,-21),(855,275,314,24,-29),(871,268,311,20,-31)])
        piece('Hand',[(851,280,310,20,-33),(877,275,309,25,-35),(908,265,307,26,-38),(936,277,303,20,-41),(950,291,305,11,-41)])
        piece('Thigh',[(868,387,449,43),(916,377,452,47),(944,361,450,48),(984,359,444,47),(1029,365,440,42),(1073,373,436,37,-8),(1097,374,432,35,-12)])
        piece('Knee',[(1069,396,412,18,-13),(1091,370,434,41,-14),(1103,365,444,45,-14),(1134,373,436,40,-12),(1167,368,438,39,-6),(1210,375,432,33),(1266,380,427,29),(1308,382,424,25),(1340,369,429,32),(1362,366,424,29)])
        piece('Foot',[(1332,376,426,29),(1351,366,424,39),(1384,344,414,63,-24),(1403,331,402,76,-36),(1413,329,370,72,-48)])
        for r in [[(525,292,296,2),(536,298,335,23),(562,316,359,36)],[(575,326,360,29),(596,294,354,26),(608,341,354,8)]]:piece('Arm',r)
        loft('Hips',[(735,397,403,7),(765,393,435,35),(789,383,441,51),(820,365,422,56),(850,354,408,50),(896,343,383,41),(948,333,340,6)],mirror=mir)
    loft('Plume',[(294,474,498,12,38,1487,1515),(313,460,512,27,34,1482,1529),(341,466,498,33,37,1482,1527),(356,472,489,27,32,1480,1521),(377,477,485,19,27,1481,1527)])
    # Mecha vermelha deslocada para trás para não atravessar o capacete.
    prev=None
    for y,l,r,d,h in [(282,1496,1500,62,5),(298,1479,1520,88,31),(329,1470,1536,121,46),(371,1470,1543,149,47),(434,1483,1540,176,42),(486,1466,1534,189,41),(554,1439,1520,211,45),(614,1433,1520,225,42),(680,1455,1533,249,36),(730,1480,1538,257,30),(776,1505,1528,261,16),(818,1497,1501,263,2)]:
        row=[]
        for k in range(25):
            a=2*pi*k/24;u=(l+r)/2+(r-l)/2*sin(a)
            row.append(vert(F-(u-1503),y,d-43+h*cos(a),u*.78+.22*(l+r)/2,y))
        if prev:
            for k in range(24):panel('Plume',prev[k],prev[k+1],row[k+1],row[k])
        prev=row
def cloth():
    for side in [1,-1]:
        prev=None
        for t in np.linspace(0,1,21):
            row=[]
            for i in range(31):
                f=i/30
                if B:
                    end=np.interp(f,[0,.12,.17,.26,.31,.44,.5,.6,.68,.73,.84,.9,.95,1],[1080,1218,1280,1110,1160,1060,1216,1108,1163,1093,1150,1270,1187,1125])
                    y=519+(end-519)*t
                    w=np.interp(y,[519,580,760,906,1041,1190,1300],[66,106,144,171,211,246,244])
                    u=1503+side*f*w
                    # Não duplicar a pluma já modelada sobre a capa.
                    if y<820 and abs(u-1503)<68:u=1503+side*(68+f*20)
                    x=F-side*(w*f)
                    z=69+145*t-100*f*f*t+19*t*sin(f*22)
                    u=1503+side*(72+f*min(68,max(16,w-80)))
                else:
                    end=1211-26*sin(f*pi)+21*f**4
                    y=724+t*(end-724)
                    w=np.interp(y,[724,796,862,950,1100,1190,1234],[79,104,120,146,192,215,225])
                    gap=max(0,(y-856)*.076)
                    u=1344+side*(gap+(w-gap)*f)
                    x=F-side*(gap+(w-gap)*f)
                    z=94+128*t-(72+165*t)*f**2+14*t*sin(f*16)
                row.append(vert(x,y,z,u,min(y,1043) if B else y))
            if prev:
                tag='TrainR' if side>0 else 'TrainL'
                for k in range(30):panel(tag,prev[k],prev[k+1],row[k+1],row[k],side<0)
            prev=row
def blade():
    if B:
        rows=[(659,2),(677,9),(697,6),(783,7),(793,16),(805,66),(811,56),(816,34),(828,24),(845,22),(859,32),(888,24),(922,19),(1071,16),(1112,14),(1166,1)]
        mid=2397;grip=743;scale=.00329
    else:
        rows=[(681,1),(695,8),(713,5),(784,6),(794,13),(798,51),(803,40),(810,23),(824,12),(837,22),(846,15),(867,11),(894,8),(1106,6),(1137,4),(1158,1)]
        mid=2238;grip=748;scale=.00298
    prev=None
    for y,w in rows:
        row=[]
        for dx,dy in [(-w,0),(0,1),(w,0),(0,-1),(-w,0)]:
            p=joints['Blade']*S+V(dx*scale,dy*(.017 if y<825 else .009),(grip-y)*scale)
            row.append((p,V((mid+dx*.86)/2688,y/1512)))
        if prev:
            for k in range(4):panel('Blade',prev[k],prev[k+1],row[k+1],row[k])
        prev=row

def quat(x,y,z):
    a,b,c=np.radians([x,y,z])*.5
    i,j,k=sin(a),sin(b),sin(c)
    l,m,n=cos(a),cos(b),cos(c)
    return [i*m*n+l*j*k,l*j*n-i*m*k,l*m*k-i*j*n,l*m*n+i*j*k]
# Animação em metros. Todas as poses são amostradas no GLB, sem IK por quadro no jogo.
DIRS={'walk':(0,-1),'back':(0,1),'left':(-1,0),'right':(1,0),
      'fl':(-1,-1),'fr':(1,-1),'bl':(-1,1),'br':(1,1)}
ATTACK={'light':(.46,.19),'light2':(.39,.16),'finish':(.59,.33),'heavy':(.94,.53),
        'phantom':(.42,.15),'solar':(.78,.32),'rain':(1.06,.6),'sweep':(1.45,.77),'smash':(1.95,1.12),
        'meteor':(2.24,1.46),'eclipse':(1.85,1.03)}
def durations():
    clips=dict(idle=3.45 if B else 2.85,guard=2.1,run=.63 if B else .54,hit=.24,death=.87,block=.32)
    for key in DIRS:
        clips[key]=.91 if B else .65
        clips['guard_'+key]=.89
    for key in ('dodge','dodge_left','dodge_right','dodge_back'):clips[key]=.43
    clips.update({k:a for k,(a,b) in ATTACK.items()})
    return clips

def mat(a):
    if isinstance(a,np.ndarray) and a.ndim==2:return a
    x,y,z=np.radians(a)
    return np.array([[cos(y),0,sin(y)],[0,1,0],[-sin(y),0,cos(y)]]) @ np.array([[1,0,0],[0,cos(x),-sin(x)],[0,sin(x),cos(x)]]) @ np.array([[cos(z),-sin(z),0],[sin(z),cos(z),0],[0,0,1]])

def rot(a):
    if not isinstance(a,np.ndarray) or a.ndim!=2:return quat(*a)
    # Escolhe a maior componente para não perder precisão em giros de 180 graus.
    x,y,z=np.diag(a)
    q=np.array([[1+x-y-z,a[0,1]+a[1,0],a[0,2]+a[2,0],a[2,1]-a[1,2]],
        [0,1+y-x-z,a[1,2]+a[2,1],a[0,2]-a[2,0]],
        [0,0,1+z-x-y,a[1,0]-a[0,1]],[0,0,0,1+x+y+z]])
    return unit((q+np.triu(q,1).T)[np.argmax(np.diag(q))])

def frame(d,pole):
    y=-unit(d);x=unit(np.cross(pole,y))
    return np.column_stack((x,y,np.cross(x,y)))

def leg(r,offset,k,s,ankle,tilt,toe):
    # Duas barras com polo do joelho orientado para fora e tornozelo em espaço do chão.
    h=mat(r['Hips'])
    hip=joints['Hips']+offset+h@(joints['Thigh'+k]-joints['Hips'])
    a=joints['Knee'+k]-joints['Thigh'+k];b=joints['Foot'+k]-joints['Knee'+k]
    l,m=np.linalg.norm(a),np.linalg.norm(b)
    d=ankle-hip;u=unit(d);n=min(l+m-.001,np.linalg.norm(d))
    proj=(n*n+l*l-m*m)/(2*n)
    pole=V(.18*s,0,-1)
    thigh=proj*u+unit(pole-u*np.dot(pole,u))*math.sqrt(max(0,l*l-proj*proj))
    shin=n*u-thigh
    upper=frame(thigh,pole)@frame(a,V(0,0,-1)).T
    lower=frame(shin,pole)@frame(b,V(0,0,-1)).T
    r['Thigh'+k]=h.T@upper
    r['Knee'+k]=upper.T@lower
    r['Foot'+k]=lower.T@mat((tilt,toe,0))

def keys(t,ts,*vs):
    # Hermite cúbica de tangentes limitadas para não ultrapassar os extremos.
    i=min(len(ts)-2,max(0,np.searchsorted(ts,t)-1))
    def slope(j):return (vs[j+1]-vs[j])/(ts[j+1]-ts[j])
    def tangent(j):
        if j==0 or j==len(ts)-1:return 0
        a,b=slope(j-1),slope(j)
        return 0 if a*b<=0 else 2*a*b/(a+b)
    w=ts[i+1]-ts[i];u=(t-ts[i])/w
    return vs[i]+(vs[i+1]-vs[i])*u*u*(3-2*u)+w*u*(1-u)*((1-u)*tangent(i)-u*tangent(i+1))

def pose(move,t):
    a=2*pi*t
    v=sin(a);breath=v+.18*sin(2*a-.6)
    guard=move.startswith('guard') or move=='block'
    gait=move.removeprefix('guard_')
    walk=gait in DIRS or gait=='run'
    run=gait=='run'
    idle=move in ('idle','guard')
    if not idle:breath=0
    base=-.065 if B else -.058
    offset=V(.022*breath,base+.013*breath,.01*breath)
    hip_pitch=(-4 if B else -6)+1.8*breath
    hip=(-22 if not B else -14)+3.5*breath
    hip_roll=(-2.5 if not B else -1.5)*breath
    lean=(-6 if B else -8)+2.4*breath
    twist=(16 if not B else 8)+3.2*breath;bank=(3.5 if not B else 1.5)-2.2*breath
    # Postura marcial com personalidade: Cha elegante com lamina baixa/recuada, Igris imponente.
    arm=(-14 if not B else 8)+4*breath;flare=(14 if not B else 10)+2*breath;reach=(-12 if not B else 0)
    elbow=(24 if not B else 16)+3*breath;left=(26 if not B else 10)-4*breath;balance=(-18 if not B else -10);free=(42 if not B else 22)+4*breath
    pitch=(-28 if not B else -20)+4*breath;yaw=(-48 if not B else -24)+6*breath;roll=-64
    trail=10;turn=3;weight=0;roundhouse=0
    if guard:
        recoil=keys(t,[0,.22,.52,1],0,1,.35,0) if move=='block' else 0
        offset+=V(.015,-.065-.045*recoil,.04+.065*recoil)
        hip_pitch=-10+6*recoil;hip=-24;hip_roll=-3
        twist=-18+2*breath+16*recoil;lean=-15+breath+18*recoil
        arm=32+breath;reach=30;flare=10;elbow=46+2*breath-14*recoil
        left=36;balance=-14;free=52+2*breath
        pitch=39+2*breath+14*recoil;yaw=68-4*breath;roll=-28
    feet={}
    for s,k in [(1,'R'),(-1,'L')]:
        feet[k]=[V(s*(.21 if B else .175),.093,s*(.19 if guard else .16)),0,-s*(14 if not B else 10)]
    if walk:
        dx,dz=unit(V(*DIRS.get(gait,(0,-1))))
        period=durations()[move]
        speed=(4.15 if B else 5.65) if run else (1.15 if guard else (1.72 if B else 2.55))
        speed*=1-.27*abs(dx)
        duty=(.27 if B else .22) if run else (.44 if B or guard else .38)
        travel=period*speed/S
        # Fase da passada: wave alterna perna esquerda/direita; bounce pulsa 2x por ciclo (peso no apoio + impulso).
        wave=cos(a-pi*duty)
        sway=sin(a-pi*duty)
        bounce=cos(2*(a-pi*duty))
        if run:
            # Corrida wuxia/anime com peso real, centro de gravidade baixo e espada para tras.
            offset+=V(.042*wave,(-.125 if B else -.148)-(.048 if B else .058)*bounce,-.055 if not B else -.035)
            hip_pitch=(-14 if B else -20)-3.5*bounce
            hip=(14 if B else 18)*sway
            hip_roll=(-8 if B else -11)*wave
            bank=-dx*12-(5.5 if B else 7.5)*wave
            lean=(-12 if B else -18)-3.0*bounce
            twist=(-22 if B else -28)*sin(a-pi*duty-.28)
            trail+=(32 if B else 48);turn+=14*wave
            swing=cos(a-.38)
            if not B:
                # Cha corre inclinada com a espada estendida para tras/lado em estilo Phantom Blade.
                arm=-54-12*swing;reach=-26;flare=22+6*wave;elbow=18+7*wave
                left=24+48*swing;balance=-16-5*wave;free=78+14*wave
                pitch=-26-6*swing;yaw=-138-10*swing;roll=-48
            else:
                # Igris corre pesado e agressivo com espada larga recuada.
                arm=-36-18*swing;reach=-14;flare=18+5*wave;elbow=26+8*wave
                left=12+36*swing;balance=-14-4*wave;free=62+10*wave
                pitch=-18-6*swing;yaw=-118-12*swing;roll=-56
        else:
            # Caminhada com personalidade: transferencia real de peso no quadril (hip_roll + sway), contra-rotacao de ombros.
            offset+=V((.052 if not guard else .032)*wave,-(.058 if not B else .052)-(.028 if not guard else .016)*bounce,0)
            hip_pitch=(-7 if guard else (-6 if not B else -5))-1.5*bounce
            hip=(-12 if guard else (-6 if not B else -4))+(11 if not guard else 6)*sway
            hip_roll=(-6.5 if not B else -4.5)*wave*(.55 if guard else 1.)
            bank=-dx*8-(4.5 if not B else 3.0)*wave
            lean+=dz*((10 if not B else 8)+2.2*bounce)
            twist+=(-15 if not B else -11)*sin(a-pi*duty-.32)
            trail+=(10 if B else 18);turn+=11*wave
            if not guard:
                swing=cos(a-.42)
                if not B:
                    # Cha caminha com elegancia marcial: braco da espada recuado/aberto atras do quadril, nunca raspando o chao.
                    arm=-34-12*swing;reach=-22;flare=22+5*wave;elbow=26+6*wave
                    left=18+28*swing;balance=-18-5*wave;free=42+10*wave
                    pitch=-18-5*swing;yaw=-98-10*swing;roll=-54
                else:
                    # Igris caminha com passo pesado de cavaleiro carmesim.
                    arm=-10-14*swing;reach=-8;flare=16+4*wave;elbow=22+6*wave
                    left=8+20*swing;balance=-12-3*wave;free=30+8*wave
                    pitch=-14-5*swing;yaw=-46-10*swing;roll=-60
            else:
                arm+=5*wave;pitch+=4*wave;left-=7*wave
        for s,k in [(1,'R'),(-1,'L')]:
            phase=(t+(0 if s==1 else .5))%1
            f=max(0,(phase-duty)/(1-duty))
            along=travel*(duty/2-phase+f*f*(3-2*f))
            lift=sin(pi*f)**2
            side=dx*along
            side=(s*side if s*side>0 else .124*math.tanh(s*side/.124))*s
            x=s*(.16 if dx else (.092 if not B else .125))+side+.026*s*lift
            height=(.31 if run else .115)*lift*(1+.52*cos(pi*f))
            if run:
                height+=.105*sin(pi*f)**2*(1+cos(pi*f))
                along*=1-.22*lift
            tilt=lift*((-38 if run else -18)-46*cos(pi*f))
            feet[k]=[V(x,.093+height,dz*along+dx*s*.075),tilt,-s*6-dx*14]
    elif move.startswith('dodge'):
        dx,dz={'dodge':(0,-1),'dodge_back':(0,1),'dodge_left':(-1,0),'dodge_right':(1,0)}[move]
        def c(*v):return keys(t,[0,.10,.36,.68,.85,1],*v)
        drive=c(0,-.38,1,.62,-.12,0)
        crouch=c(0,.78,1,.92,.48,0)
        offset+=V(dx*.11*drive,-.24*crouch+.11*sin(pi*t)**3,dz*.09*drive)
        hip_pitch=-22*crouch;hip+=dx*26*drive;hip_roll=-dx*16*crouch
        twist-=dx*42*drive
        lean-=c(0,22,42 if dz<=0 else 10,24,10,0)
        bank=-dx*c(0,8,38,24,8,0)
        arm-=58*drive;reach-=22*crouch;left+=42*drive;balance-=32*crouch;flare+=30*crouch
        yaw-=105*crouch;pitch+=18*crouch;trail+=54*crouch;turn=-dx*30*drive
        for s,k in [(1,'R'),(-1,'L')]:
            lead=1 if s==(dx or -dz) else -1
            stride=c(0,.20,.34,.26,.12,0)
            up=c(0,0,.17 if lead>0 else .25,.02 if lead>0 else .11,0,0)
            feet[k][0]+=V(dx*lead*stride,up,dz*lead*stride*.75)
            feet[k][1]=-145*up
    elif move in ATTACK:
        duration,hit=ATTACK[move];p=hit/duration
        def c(*v):return keys(t,[0,p*.48,p*.76,p,p+.14,p+.28,1],*v)
        if move=='light':
            # Corte Crescente Circular (amplo arco horizontal com giro de quadril e ombro).
            weight=c(0,-.55,-.72,1.15,1.35,.9,0)
            roundhouse=c(0,-38,-56,78,132,148,0)
            hip_pitch=c(-6,-14,-18,-22,-18,-12,-6)
            hip=c(-22,-42,-54,28,52,38,-22)
            hip_roll=c(0,-10,-12,12,14,8,0)
            twist=c(16,-35,-58,48,72,56,16)
            lean=c(-8,8,12,-24,-30,-18,-8);bank=c(3,-14,-18,16,20,12,3)
            arm=c(-14,32,56,88,76,44,-14);flare=c(14,58,72,38,24,16,14)
            reach=c(-12,-36,-42,26,56,42,-12);elbow=c(24,42,32,8,12,24,24)
            left=c(26,48,62,-28,-48,-36,26);balance=c(-18,-28,-40,-48,-38,-24,-18)
            yaw=c(-48,-128,-156,12,118,134,-48);pitch=c(-28,6,14,-6,-24,-22,-28);roll=-52
            offset+=V(-.08*weight,c(0,-.08,-.11,-.15,-.13,-.07,0),-.14*weight)
            trail+=c(0,18,28,52,58,34,0);turn+=c(0,26,38,-28,-48,-32,0)
        elif move=='light2':
            # Espiral Ascendente 360 graus (giro reverso continuo com leve salto wuxia).
            weight=c(0,-.48,-.65,1.1,1.25,.8,0)
            roundhouse=c(0,-85,-175,-295,-355,-368,-360)
            hop=.13*sin(pi*t)**1.6
            hip_pitch=c(-6,-16,-20,-12,-8,-10,-6)
            hip=c(-22,22,38,-28,-44,-26,-22)
            hip_roll=c(0,12,15,-12,-14,-6,0)
            twist=c(16,42,56,-46,-62,-38,16)
            lean=c(-8,-14,-22,-18,-10,-12,-8);bank=c(3,16,22,-18,-20,-8,3)
            arm=c(-14,48,74,98,84,42,-14);flare=c(14,22,42,64,54,22,14)
            reach=c(-12,34,54,18,-28,-18,-12);elbow=c(24,36,24,10,16,26,24)
            left=c(26,-16,-32,48,54,32,26);balance=c(-18,-36,-46,-34,-24,-18,-18)
            yaw=c(-48,88,128,-16,-116,-132,-48);pitch=c(-28,-24,-32,18,42,26,-28);roll=-72
            offset+=V(.07*weight,c(0,-.09,-.05,hop,hop*.6,-.08,0),-.12*weight)
            trail+=c(0,24,38,62,66,38,0);turn+=c(0,-34,-48,36,52,28,0)
            feet['R'][0]+=V(.04,hop*1.35,.12*hop/.13 if hop>.01 else 0)
            feet['L'][0]+=V(-.04,hop*1.85,-.10*hop/.13 if hop>.01 else 0)
            feet['R'][1]=-38*(hop/.13);feet['L'][1]=-45*(hop/.13)
        elif move=='finish':
            # Ciclone de Lotus 540 graus (giro acrobatico completo com manto abrindo 360).
            weight=c(0,-.5,-.7,1.25,1.4,.9,0)
            roundhouse=c(0,130,275,455,535,552,540)
            hop=.19*sin(pi*t)**1.5
            hip_pitch=c(-6,-18,-24,-16,-20,-14,-6)
            hip=c(-22,-32,-44,36,48,26,-22)
            hip_roll=c(0,-14,-18,14,16,8,0)
            twist=c(16,-44,-58,52,66,34,16)
            lean=c(-8,-18,-28,-22,-26,-14,-8);bank=c(3,-18,-26,18,22,10,3)
            arm=c(-14,54,84,96,88,46,-14);flare=c(14,62,78,68,48,20,14)
            reach=c(-12,-28,-36,28,54,32,-12);elbow=c(24,28,16,8,14,24,24)
            left=c(26,44,64,-34,-48,-24,26);balance=c(-18,-42,-54,-46,-32,-18,-18)
            yaw=c(-48,-122,-148,18,118,128,-48);pitch=c(-28,4,12,8,-14,-22,-28);roll=-46
            offset+=V(-.06*weight,c(0,-.14,-.08,hop,hop*.35,-.14,0),-.15*weight)
            trail+=c(0,28,46,72,76,44,0);turn+=c(0,40,56,-42,-58,-30,0)
            feet['R'][0]+=V(.05,hop*1.55,-.10*(hop/.19))
            feet['L'][0]+=V(-.05,hop*1.95,.14*(hop/.19))
            feet['R'][1]=-42*(hop/.19);feet['L'][1]=-50*(hop/.19)
        elif move=='phantom':
            # Passo Sombrio 360 graus (corte iaijutsu ultra-veloz e rente ao chao).
            weight=c(0,-.4,-.6,1.3,1.45,.9,0)
            roundhouse=c(0,115,245,355,382,374,360)
            hip_pitch=c(-6,-22,-28,-26,-22,-14,-6)
            hip=c(-22,-42,-52,44,58,34,-22)
            hip_roll=c(0,-16,-20,16,18,8,0)
            twist=c(16,-48,-64,58,74,42,16)
            lean=c(-8,-26,-36,-32,-28,-16,-8);bank=c(3,-20,-28,22,24,10,3)
            arm=c(-14,38,76,98,86,44,-14);flare=c(14,66,82,42,26,16,14)
            reach=c(-12,-34,-42,32,62,40,-12);elbow=c(24,22,12,6,12,24,24)
            left=c(26,52,68,-38,-52,-28,26);balance=c(-18,-40,-52,-48,-32,-18,-18)
            yaw=c(-48,-132,-162,24,126,118,-48);pitch=c(-28,-12,-18,6,14,-16,-28);roll=-42
            offset+=V(-.07*weight,c(0,-.16,-.21,-.18,-.15,-.09,0),-.20*weight)
            trail+=c(0,32,52,78,82,46,0);turn+=c(0,44,62,-44,-62,-32,0)
        elif move=='heavy' and not B:
            # Lua Quebrada: salto acrobatico circular + corte descendente esmagador!
            weight=c(0,-.6,-.75,1.25,1.45,.95,0)
            roundhouse=c(0,95,220,350,368,364,360)
            jump=keys(t,[0,p*.35,p*.72,p,p+.12,1],0,-.16,.36,.06,-.18,0)
            hip_pitch=c(-6,-18,16,-28,-32,-18,-6)
            hip=c(-22,-28,-36,24,36,20,-22)
            hip_roll=c(0,-10,-14,10,12,6,0)
            twist=c(16,-32,-42,36,48,26,16)
            lean=c(-8,12,24,-34,-40,-20,-8);bank=c(3,-12,-16,12,14,6,3)
            arm=c(-14,108,148,82,42,32,-14);flare=c(14,24,16,14,16,14,14)
            reach=c(-12,-8,2,14,26,18,-12);elbow=c(24,38,24,8,12,24,24)
            left=c(26,76,112,-28,-46,-26,26);balance=c(-18,-26,-36,-42,-30,-18,-18)
            yaw=c(-48,-24,-12,6,22,16,-48);pitch=c(-28,98,144,-14,-36,-30,-28);roll=-58
            offset+=V(-.05*weight,jump,-.16*weight)
            trail+=c(0,26,48,68,74,40,0);turn+=c(0,32,48,-36,-48,-24,0)
            air=max(0.,jump/.36)
            # Joelhos recolhidos atleticamente no salto circular (sem pernas esticadas!).
            feet['R'][0]+=V(.04,air*.55,-.22*air)
            feet['L'][0]+=V(-.05,air*.62,.26*air)
            feet['R'][1]=-58*air;feet['L'][1]=-66*air
        else:
            # Golpes do Igris (sweep, smash, eclipse, meteor) + solar/rain da Cha.
            overhead=move in ('heavy','smash')
            cast=move in ('rain','meteor')
            spin=move=='eclipse'
            weight=c(0,-.68,-.74,1.1,1.3,.88,0)
            hip_pitch=c(-5,-10,-14,-20,-22,-14,-5)
            hip+=c(0,-24,-34,26,38,22,0)
            hip_roll=c(0,-8,-10,10,12,6,0)
            twist+=c(0,-38,-52,36,58,46,0)
            lean+=c(0,12,10,-20,-28,-18,0);bank=c(0,-12,-16,10,14,8,0)
            arm=c(8,44,62,88,74,50,8);flare=c(10,50,62,18,12,10,10)
            reach=c(0,-28,-32,14,42,48,0);elbow=c(16,38,28,8,12,24,16)
            left=c(10,44,58,-22,-42,-34,10);balance=c(-10,-24,-36,-44,-36,-24,-10)
            yaw=c(-24,-114,-144,-4,94,110,-24);pitch=c(-20,12,26,2,-20,-18,-20)
            if overhead or cast:
                arm=c(8,118,148,108 if cast else 74,80 if cast else 42,54,8)
                flare=c(10,16,10,12,12,12,10);reach=c(0,0,2,8,16,12,0)
                pitch=c(-20,96,138,54 if cast else -10,24 if cast else -28,0 if cast else -24,-20)
                yaw=c(-24,-18,-8,2,16,12,-24)
                twist*=.58
                if cast:left=c(10,92,132,48,22,16,10)
            if spin:
                roundhouse=c(0,145,258,358,386,376,360)
                arm+=16*sin(t*pi);flare+=26*sin(t*pi);pitch*=1-.60*sin(t*pi)
            if move=='solar':
                roundhouse=c(0,-32,-48,44,72,58,0)
                pitch=c(-28,-14,-24,2,46,52,-28)
                arm+=22*sin(t*pi);lean-=12*sin(t*pi)
            offset+=V(-.045*weight,c(0,-.05,-.045,-.10,-.13,-.085,0),-.11*weight)
            trail+=c(0,14,24,44,52,30,0);turn+=c(0,26,38,-18,-42,-28,0)
        feet['L'][0][2]-=.16*max(0,weight)
        feet['R'][0][1]+=.062*max(0,weight)
        feet['R'][1]=-22*max(0,weight)
    elif move=='hit':
        recoil=keys(t,[0,.25,.65,1],0,1,.56,0)
        offset+=V(.042,-.075,.115)*recoil
        hip_pitch=14*recoil;lean+=26*recoil;twist+=26*recoil;balance-=28*recoil;flare+=22*recoil
    elif move=='death':
        f=keys(t,[0,.26,.73,.83,1],0,.22,1,.947,1)
        return dict(Hips=(87*f,0,0),Chest=(-9*f,0,0),Head=(-18*f,0,0),ArmL=(0,0,-55*f),ArmR=(0,0,59*f),Blade=(-70,-40,0)),V(0,-.713*f,0)
    # O olhar estabiliza enquanto quadril e torax rodam em oposicao.
    r=dict(Hips=(hip_pitch,hip,hip_roll),Spine=(lean*.54,twist*.44,bank*.52),Chest=(lean*.46,twist*.56,bank*.48),
        Head=(-.84*(lean+hip_pitch*.65)+(-6 if B else (-4 if run else 0)),-.80*(hip+twist),-.76*(bank+hip_roll*.6)),
        ArmR=(arm,reach,flare),ElbowR=(elbow,0,0),ArmL=(left,-5,balance),ElbowL=(free,-9,0),
        HandL=(3*sin(a-.6),-8,4),
        Train=(-trail*.55+2*sin(a-.6),turn*.4-hip*.4,3*sin(a-.7)),
        Mid=(-trail*.28+3*sin(a-1.0),turn*.3+4*sin(a-.95),4*sin(a-1.05)),
        Hem=(-4+4*sin(a-1.45),6*sin(a-1.25),5*sin(a-1.35)),
        HemTip=(-3+5*sin(a-1.9),7*sin(a-1.6),6*sin(a-1.75)),
        TrainL=(-trail*.22+2*sin(a-.75),3*sin(a-.85),3+3*sin(a-.7)),
        MidL=(-trail*.18+3*sin(a-1.15),5*sin(a-1.1),4*sin(a-1.1)),
        HemL=(-3+4*sin(a-1.55),6*sin(a-1.4),5*sin(a-1.45)),
        TipL=(-2+5*sin(a-2.0),7*sin(a-1.75),6*sin(a-1.85)),
        TrainR=(-trail*.22+2*sin(a-.65),-3*sin(a-.85),-3-3*sin(a-.7)),
        MidR=(-trail*.18+3*sin(a-1.05),-5*sin(a-1.1),-4*sin(a-1.1)),
        HemR=(-3+4*sin(a-1.45),-6*sin(a-1.4),-5*sin(a-1.45)),
        TipR=(-2+5*sin(a-1.9),-7*sin(a-1.75),-6*sin(a-1.85)),
        Plume=(-trail*.45+3*sin(a-.8),turn*.6,4*sin(a-.7)),
        Plume2=(-trail*.25+5*sin(a-1.25),6*sin(a-1.15),6*sin(a-1.1)),
        Plume3=(-4+6*sin(a-1.7),7*sin(a-1.5),8*sin(a-1.55)),
        Tip=(-3+7*sin(a-2.15),8*sin(a-1.9),9*sin(a-2.0)))
    for s,k in [(1,'R'),(-1,'L')]:leg(r,offset,k,s,*feet[k])
    wrist=np.eye(3)
    for bone in ('Hips','Spine','Chest','ArmR','ElbowR'):wrist=wrist@mat(r[bone])
    r['Blade']=wrist.T@mat((pitch,yaw,roll))
    if roundhouse:r['Hips']=(hip_pitch,hip+roundhouse,hip_roll)
    return r,offset

def weights(p,j,ids):
    name=ids[j];idx=[j,0,0,0];w=[1.,0,0,0]
    py=p[1]/S
    if name in ('TrainL','TrainR'):
        s=name[-1]
        y_top=1.42 if B else 1.02
        y_bot=.28 if B else .31
        v=float(np.clip((y_top-py)/(y_top-y_bot),0.,1.))
        seg=v*3.
        k=min(2,int(seg))
        frac=seg-k
        chain_c=['Train','Mid','Hem','HemTip']
        chain_s=['Train'+s,'Mid'+s,'Hem'+s,'Tip'+s]
        if B:
            fx=float(np.clip(abs(p[0]/S)/.26,0.,1.))
            sw=fx*fx*(3.-2.*fx)
        else:
            sw=float(np.clip((v-.05)/.18,0.,1.))
            sw=sw*sw*(3.-2.*sw)
        idx=[ids.index(chain_c[k]),ids.index(chain_c[k+1]),ids.index(chain_s[k]),ids.index(chain_s[k+1])]
        w=[(1.-sw)*(1.-frac),(1.-sw)*frac,sw*(1.-frac),sw*frac]
    elif name=='Plume':
        chain_p=['Plume','Plume2','Plume3','Tip']
        v=float(np.clip((1.78-py)/(1.78-1.02),0.,1.))
        seg=v*3.
        k=min(2,int(seg))
        frac=seg-k
        idx=[ids.index(chain_p[k]),ids.index(chain_p[k+1]),0,0]
        w=[1.-frac,frac,0.,0.]
    elif name in ('Spine','Chest','Head','ArmL','ArmR','ElbowL','ElbowR','ThighL','ThighR','KneeL','KneeR'):
        # Skinning organico suave na fronteira de cada junta para reduzir quebras rigidas.
        parent=par.get(name)
        if parent and parent in ids:
            jp=joints[name]*S
            d=float(np.linalg.norm(p-jp))
            radius=.11*S if name in ('Spine','Chest','ThighL','ThighR') else .075*S
            if d<radius:
                t=d/radius
                blend=.42*(1.-t*t*(3.-2.*t))
                idx[1]=ids.index(parent)
                w[:2]=[1.-blend,blend]
    return idx,w

def export(name):
    doc=dict(asset=dict(version='2.0',generator='Vigilia'),scene=0,scenes=[dict(nodes=[0,len(joints)])],skins=[],nodes=[],meshes=[],animations=[],buffers=[],bufferViews=[],accessors=[],materials=[])
    buf=bytearray()
    def acc(data,kind,dtype='<f4',bounds=False):
        a=np.array(data,dtype=dtype)
        a[a==0]=0
        view=dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes)
        buf.extend(a.tobytes());buf.extend(bytes(-len(buf)%4))
        out=dict(bufferView=len(doc['bufferViews']),componentType=5126 if dtype=='<f4' else 5123,count=len(a),type=kind)
        if bounds:out.update(min=a.min(0).reshape(-1).tolist(),max=a.max(0).reshape(-1).tolist())
        doc['bufferViews'].append(view);doc['accessors'].append(out)
        return len(doc['accessors'])-1
    matrices=[];ids=list(joints)
    for j,x in joints.items():
        a=np.eye(4);a[:3,3]=-x*S
        matrices.append(a.T.flatten())
        xyz=(x-joints.get(par[j],0))*S
        node=dict(name=j,translation=xyz.tolist())
        children=[i for i,k in enumerate(ids) if par[k]==j]
        if children:node.update(children=children)
        doc['nodes'].append(node)
    doc['nodes'].append(dict(mesh=0,skin=0,name=name))
    doc['skins'].append(dict(joints=list(range(len(ids))),inverseBindMatrices=acc(matrices,'MAT4'),skeleton=0))
    prim=[]
    for index,(c,vertices) in enumerate(parts.items()):
        mat=dict(name='Atlas',doubleSided=True,pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.97))
        image=Path(__file__).with_name(name+'.jpeg')
        if image.exists():source=image.read_bytes()
        else:
            existing=(Path(__file__).resolve().parents[1]/'models'/(name+'.glb')).read_bytes()
            skip=struct.unpack_from('<I',existing,12)[0]+28
            old=json.loads(existing[20:skip-8])
            view=old['bufferViews'][old['images'][0]['bufferView']]
            p=skip+view['byteOffset']
            source=existing[p:p+view['byteLength']]
        doc.update(images=[dict(bufferView=len(doc['bufferViews']),mimeType='image/jpeg')],textures=[dict(source=0)])
        doc['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=len(source)))
        buf.extend(source);buf.extend(bytes(-len(buf)%4))
        doc['materials'].append(mat)
        p,n,b,uv=zip(*vertices)
        ix,wt=zip(*(weights(pt,j,ids) for pt,j in zip(p,b)))
        attrs=dict(TEXCOORD_0=acc(uv,'VEC2'),POSITION=acc(p,'VEC3',bounds=True),NORMAL=acc(n,'VEC3'),JOINTS_0=acc(ix,'VEC4','<u2'),WEIGHTS_0=acc(wt,'VEC4'))
        prim.append(dict(attributes=attrs,material=index))
    doc['meshes'].append(dict(primitives=prim,name=name))
    for move,dur in durations().items():
        anim=dict(name=move,channels=[],samplers=[])
        times=np.linspace(0,1,max(31,round(60*dur)+1))
        ta=acc(times*dur,'SCALAR',bounds=True)
        poses=[pose(move,t) for t in times]
        for i,k in enumerate(ids+['offset']):
            pos=k=='offset'
            values=[(joints['Hips']+o)*S if pos else rot(r.get(k,(0,0,0))) for r,o in poses]
            if not pos:
                for n in range(1,len(values)):
                    if np.dot(values[n-1],values[n])<0:values[n]=-np.array(values[n])
            anim['channels'].append(dict(sampler=i,target=dict(node=0 if pos else i,path='translation' if pos else 'rotation')))
            anim['samplers'].append(dict(input=ta,output=acc(values,'VEC3' if pos else 'VEC4')))
        doc['animations'].append(anim)
    doc['buffers'].append(dict(byteLength=len(buf)))
    raw=json.dumps(doc,separators=(',',':')).encode()
    raw+=b' '*(-len(raw)%4)
    path=Path(__file__).resolve().parents[1]/'models'/(name+'.glb')
    path.write_bytes(struct.pack('<4sIIII',b'glTF',2,len(raw)+len(buf)+28,len(raw),0x4e4f534a)+raw+struct.pack('<II',len(buf),0x004e4942)+buf)
    print(name,len(ids),sum(map(len,parts.values()))//3,path.stat().st_size)
for B in [False,True]:
    S=1.19 if B else 1
    W=.226 if B else .156
    F,G,U=(479,2008,.002) if B else (438,1344,1.70/1132)
    rig()
    if B:igris()
    else:cha()
    cloth();blade()
    export('Igris' if B else 'Cha')
