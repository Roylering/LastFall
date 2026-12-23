import numpy as np, json, sys
from sdf import *
from scipy.interpolate import PchipInterpolator as PI, CubicSpline
from shapely.geometry import Polygon, box as sbox, LineString, Point
from shapely.ops import triangulate, unary_union
rng=np.random.default_rng(4)
# Frame: x = his left, y = up, z = forward. Metres.
J={ # joint: (parent, position)
 'hips':(None,(0,.97,0)),'spine':('hips',(0,1.09,0)),'chest':('spine',(0,1.25,-.005)),
 'neck':('chest',(0,1.47,-.012)),'head':('neck',(0,1.555,.0)),
 'hair1':('head',(0,1.60,-.085)),'hair2':('hair1',(0,1.45,-.12)),
 'saya':('hips',(.138,1.009,.094)),'bow':('hips',(-.03,1.06,.125))}
for s,k in((1,'L'),(-1,'R')):
    J['shoulder'+k]=('chest',(s*.05,1.44,0));J['upperarm'+k]=('shoulder'+k,(s*.182,1.43,-.005))
    J['forearm'+k]=('upperarm'+k,(s*.275,1.172,-.012));J['hand'+k]=('forearm'+k,(s*.342,.932,.006))
    J['thigh'+k]=('hips',(s*.09,.95,0));J['shin'+k]=('thigh'+k,(s*.135,.52,.012));J['foot'+k]=('shin'+k,(s*.172,.085,-.012))
    J['hairf'+k]=('head',(s*.078,1.60,.0))
J['sode']=('shoulderL',J['upperarmL'][1])     # the shoulder guard rides on the arm without twisting with it
_a,_b=np.array(J['forearmL'][1]),0
def _grip():                                   # rest place of the sword: in the right fist
    E_,H=np.array(J['forearmR'][1]),np.array(J['handR'][1]);U=(H-E_)/np.linalg.norm(H-E_);q=-np.cross([0,0,1.],U);q=-q if q[0]*-1>0 else q;Z=np.cross(U,q);Z*=np.sign(Z[2]);return tuple(H+U*.092+q*.0215-Z*.055)
J['sword']=('hips',_grip());J['gourd']=('hips',(-.105,.985,.165))
names=list(J);idx={n:i for i,n in enumerate(names)}
P={n:np.array(J[n][1],float) for n in names}
COL=dict(skin='c08a60',lip='a06a4c',stubble='b17f58',beard='2b2523',hair='211f22',grey='85868a',kimono='4d586b',collar='363f4f',under='e2d8c3',
 hakama='59524b',belt='6b5a45',wrap='cdbfa6',wrapline='9c8d74',armor='34312f',trim='7d6138',straw='8d6c45',strap='33251d',steel='dfe4e6',grip='1f1c1d',saya='191718',
 scar='8a3527',white='ece6d8',iris='2a1a12',ink='17120f',line='7d5238',cord='7c4839',gourd='a9793f',coat='3a3c40',lining='6d463a',crest='b3a88f',patchA='5f6a7a',patchB='7a6f63',thread='d8ccb4',inkline='16130f')
def noise(p,s,seed=0):
    p=p*s+seed*7.3;return (np.sin(p[...,0]*1.0+1.7*np.sin(p[...,1]*.8+seed))+np.sin(p[...,1]*1.3+1.5*np.sin(p[...,2]*.9))+np.sin(p[...,2]*1.1+1.6*np.sin(p[...,0]*.7)))/3
parts=[] # name, v, F, material, weights(N,joints)
def add(name,v,F,mat,wf,n=None):
    W=np.zeros((len(v),len(names)),np.float32)
    for b,w in wf(v).items(): W[:,idx[b]]+=w
    vv=np.asarray(v,float);c=np.ones((len(vv),3));uv=np.zeros((len(vv),2))
    if mat in('kimono','collar','hakama','belt','coat','lining','under','wrap','patchA','patchB'):
        y=vv[:,1];b=noise(vv,16.,1)+.6*noise(vv,37.,2);c*=(1-.10*ss(.15,.75,b)-.05*ss(.2,.7,-b))[:,None]                     # uneven, sun-bleached dye
        if mat in('hakama','coat','lining'): c*=1-ss(.62,.27,y)[:,None]*np.array([.10,.17,.27])
        if mat in('kimono','coat'): c*=(1-.20*ss(1.24,1.10,y))[:,None]
        if mat=='hakama': c*=(1-.22*ss(.94,1.08,y))[:,None]
        uv=np.stack([np.arctan2(vv[:,0],vv[:,2])*.17+.35*vv[:,0],y],1)+2.
    parts.append(dict(c=c.astype(np.float32),uv=uv.astype(np.float32),name=name,v=np.asarray(v,np.float32),F=np.asarray(F),mat=mat,W=W,n=normals(v,F) if n is None else n))
one=lambda b:(lambda v:{b:np.ones(len(v))})
def chain(v):
    y=v[:,1]+.35*np.maximum(v[:,2],0)*(v[:,1]>1.45)
    h=ss(1.50,1.55,y);n=ss(1.44,1.50,y)*(1-h);c=ss(1.13,1.28,v[:,1]);r=1-h-n
    s=ss(1.03,1.12,v[:,1]);return {'head':h,'neck':n,'chest':r*c,'spine':r*(1-c)*s,'hips':r*(1-c)*(1-s)}

# ---------- head ----------
def head(p):
    m=mirror(p)
    d=ell(p,(0,1.668,.014),(.0735,.080,.092))
    d=smin(d,ell(p,(0,1.614,.048),(.0590,.074,.0625)),.03)
    d=smin(d,ell(p,(0,1.569,.054),(.0415,.032,.0475)),.020)            # lower face
    d=smin(d,cap(m,(.0530,1.5790,.018),(.0165,1.5440,.0880),.0118,.0108),.012)   # jaw edge
    d=smin(d,cap(m,(.0565,1.6120,.006),(.0535,1.5810,.016),.0110,.0118),.016)   # jaw corner up to the ear
    d=smin(d,ell(p,(0,1.5420,.0945),(.0175,.0130,.0128)),.013)         # small round chin
    d=smin(d,ell(m,(.0410,1.6165,.0765),(.0205,.0155,.0190)),.026)      # soft, full cheeks
    d=smin(d,cap(m,(.010,1.6530,.1010),(.043,1.6550,.0855),.0060,.0055),.018)
    d=smax(d,-ell(m,(.031,1.637,.1215),(.0185,.0090,.0165)),.010)
    nose=cap(p,(0,1.6370,.1015),(0,1.6010,.1185),.0062,.0070)          # low bridge, short projection
    nose=smin(nose,ell(p,(0,1.5990,.1180),(.0092,.0066,.0082)),.007)
    nose=smin(nose,ell(m,(.0105,1.5970,.1105),(.0066,.0056,.0078)),.006)
    d=smin(d,nose,.011)
    d=smin(d,ell(p,(0,1.5725,.1055),(.0185,.0042,.0070)),.007)
    d=smin(d,ell(p,(0,1.5638,.1040),(.0150,.0046,.0068)),.007)
    d=smax(d,-ell(p,(0,1.5545,.1135),(.0150,.0040,.0085)),.007)        # dip under the lip
    e=ell(m,(.0745,1.617,.008),(.0075,.028,.0165)); e=smax(e,-ell(m,(.084,1.62,.013),(.008,.018,.009)),.004)
    return smin(d,e,.006)
TY=[1.00,1.08,1.15,1.25,1.33,1.40,1.45,1.48,1.51,1.56]
tw=PI(TY,[.140,.132,.128,.147,.166,.172,.148,.100,.062,.05]);td=PI(TY,[.100,.092,.088,.098,.109,.104,.083,.066,.055,.05])
def tube(p,w,d,cz=0.):
    x=p[...,0]/w;z=(p[...,2]-cz)/d;r=(np.abs(x)**2.3+np.abs(z)**2.3)**(1/2.3)
    return (r-1)*np.minimum(w,d)
def torso(p):
    y=p[...,1];yy=np.clip(y,1.0,1.56);m=mirror(p)
    d=tube(p,tw(yy).astype(np.float32),td(yy).astype(np.float32),-.006)
    d=smin(d,ell(m,(.066,1.345,.070),(.070,.050,.040)),.018)
    return smax(d,y-1.53,.02)
def upper(p):
    m=mirror(p);d=torso(p)
    d=smin(d,cap(p,(0,1.60,.0),(0,1.45,-.014),.052,.060),.03)
    d=smin(d,cap(m,(.055,1.585,-.012),(.016,1.462,.052),.0125,.011),.014)
    d=smin(d,cap(m,(.018,1.458,.060),(.13,1.470,.018),.009,.008),.012)
    d=smax(d,-cap(p,(0,1.40,.125),(0,1.25,.112),.012,.010),.02)
    d=smin(d,head(p),.018)
    return smax(d,1.12-p[...,1],.004)
v,F=mc(upper,(-.19,1.11,-.13),(.19,1.76,.15),.0026,15000)
c=v[F].mean(1);F=F[~(((np.abs(c[:,0])>.088)&(c[:,1]<1.50))|((c[:,2]<.0)&(c[:,1]<1.47))|((np.abs(c[:,0])>.066)&(c[:,2]<.03)&(c[:,1]<1.50)))];uq,iv=np.unique(F,return_inverse=True);n0=normals(v,F)[uq];v=v[uq];F=iv.reshape(-1,3)
def soft(p):
    m=mirror(p);d=ell(p,(0,1.640,.022),(.074,.114,.093));return smin(d,ell(p,(0,1.5990,.1150),(.011,.012,.012)),.020)
g=np.stack([soft((v+e_).astype(np.float32))-soft((v-e_).astype(np.float32)) for e_ in np.eye(3)*.002],1);g/=np.linalg.norm(g,axis=1)[:,None]
k_=(.62*ss(1.572,1.600,v[:,1])*ss(.02,.06,v[:,2])*(np.abs(v[:,0])<.074))[:,None];n0=n0*(1-k_)+g*k_;n0/=np.linalg.norm(n0,axis=1)[:,None]
add('skin',v,F,'skin',chain,n0)

# ---------- things drawn on the face ----------
AX=np.array([0,0,.02])
def onface(uy,off):
    th=uy[:,0]/.1;d=np.stack([np.sin(th),0*th,np.cos(th)],1);o=np.stack([0*th,uy[:,1],0*th+AX[2]],1)
    lo=np.zeros(len(uy))+.02;hi=np.zeros(len(uy))+.16
    r=np.full(len(uy),.17)
    for _ in range(60): r-=np.clip(upper((o+d*r[:,None]).astype(np.float32)),-.01,.01)*.8
    return o+d*(r+off)[:,None]
def decal(name,poly,mat,layer,g=.004,two=False,wf=None):
    if two:
        for s in(1,-1): decal(name,Polygon([(s*x,y) for x,y in poly.exterior.coords]),mat,layer,g)
        return
    poly=poly.buffer(0);x0,y0,x1,y1=poly.bounds;V=[];T=[]
    for i in range(int(x0//g),int(x1//g)+1):
        for j in range(int(y0//g),int(y1//g)+1):
            c=poly.intersection(sbox(i*g,j*g,(i+1)*g,(j+1)*g))
            for q in getattr(c,'geoms',[c]):
                if q.geom_type!='Polygon' or q.area<1e-10: continue
                for t in triangulate(q):
                    if q.contains(t.representative_point()):
                        T.append([len(V),len(V)+1,len(V)+2]);V+=list(t.exterior.coords)[:3]
    V=np.array(V);T=np.array(T)
    a,b,c=V[T[:,0]],V[T[:,1]],V[T[:,2]];cr=(b-a)[:,0]*(c-a)[:,1]-(b-a)[:,1]*(c-a)[:,0]
    T[cr<0]=T[cr<0][:,::-1]
    V,inv=np.unique(np.round(V,6),axis=0,return_inverse=True);T=inv.reshape(-1)[T]
    T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])]
    W=onface(V,.0007*layer);e=lambda i,j:np.linalg.norm(W[T[:,i]]-W[T[:,j]],axis=1);T=T[np.maximum.reduce([e(0,1),e(1,2),e(2,0)])<max(.012,3.5*g)];add(name,W,T,mat,wf or one('head'))
def stroke(pts,w):   # tapered pen stroke
    pts=np.array(pts,float);t=np.linspace(0,1,len(pts));tt=np.linspace(0,1,14)
    c=CubicSpline(t,pts)(tt) if len(pts)>2 else np.stack([np.interp(tt,t,pts[:,i]) for i in(0,1)],1)
    d=np.gradient(c,axis=0);n=np.stack([-d[:,1],d[:,0]],1)/np.linalg.norm(d,axis=1)[:,None]
    ww=(w*np.sin(np.pi*np.clip(tt*.94+.03,0,1))**.6)[:,None]/2
    return Polygon(np.vstack([c+n*ww,(c-n*ww)[::-1]])).buffer(0)
eye=Polygon([(.0165,1.6325),(.0215,1.6358),(.029,1.6372),(.037,1.6367),(.0445,1.6338),(.038,1.6314),(.030,1.6303),(.022,1.6308)])
decal('eye',eye,'white',1,.003,True)
decal('iris',Point(.0300,1.6350).buffer(.0056).intersection(eye),'ink',2,.002,True)
decal('glint',Point(.0282,1.6356).buffer(.0009),'white',3,.002,True)
decal('lid',Polygon([(.0148,1.6312),(.0205,1.6350),(.029,1.6363),(.038,1.6357),(.0490,1.6318),(.0410,1.6388),(.030,1.6397),(.0205,1.6378)]),'ink',3,.003,True)
decal('lowlid',stroke([(.021,1.6303),(.030,1.6293),(.040,1.6312)],.0009),'line',2,.003,True)
decal('bag',stroke([(.0175,1.6270),(.028,1.6225),(.0400,1.6245)],.0014),'line',2,.003,True)
decal('crease',stroke([(.027,1.6420),(.035,1.6428),(.045,1.6400)],.0007),'line',2,.003,True)
decal('brow',Polygon([(.0095,1.6468),(.0105,1.6528),(.024,1.6568),(.040,1.6588),(.0545,1.6525),(.041,1.6542),(.026,1.6517),(.0140,1.6462)]),'hair',2,.003,True)
decal('crow',stroke([(.049,1.6350),(.054,1.6375)],.0009),'line',2,.003,True);decal('crow',stroke([(.0495,1.6320),(.0560,1.6300)],.0009),'line',2,.003,True)
decal('fore',stroke([(-.026,1.6765),(0,1.6780),(.027,1.6765)],.0013),'line',2);decal('fore',stroke([(-.017,1.6850),(0,1.6862),(.019,1.6850)],.0009),'line',2)
decal('fold',stroke([(.0195,1.5985),(.0262,1.5890),(.0300,1.5760),(.0305,1.5690)],.0015),'line',2,.003,True)
decal('fold',stroke([(.0285,1.5640),(.0300,1.5575),(.0285,1.5520)],.0010),'line',2,.003,True)
decal('fold',stroke([(.0180,1.6240),(.0265,1.6165),(.0370,1.6140)],.0011),'line',2,.003,True)
decal('fold',stroke([(.0560,1.6060),(.0530,1.5930),(.0470,1.5810)],.0012),'line',2,.003,True)
decal('crow',stroke([(.0500,1.6285),(.0560,1.6240)],.0009),'line',2,.003,True)
decal('frown',stroke([(.0050,1.6480),(.0062,1.6570)],.0010),'line',2,.003,True)
decal('fore',stroke([(-.028,1.6690),(-.010,1.6700),(.012,1.6698),(.026,1.6688)],.0010),'line',2)
decal('nostril',stroke([(.0040,1.5922),(.0088,1.5926)],.0014),'line',2,.002,True)
decal('noseline',stroke([(.0165,1.6000),(.0182,1.5965),(.0162,1.5930)],.0008),'line',2,.002,True)
decal('mouth',stroke([(-.0225,1.5668),(-.0125,1.5664),(-.004,1.5671),(0,1.5665),(.004,1.5671),(.0125,1.5664),(.0230,1.5672)],.0019),'ink',5)
decal('lip',stroke([(-.0095,1.5588),(0,1.5578),(.0095,1.5588)],.0011),'line',4)
def body(name,pts,w,**k): decal(name,stroke(pts,w),'line',2,.005,wf=chain,**k)     # drawn on the chest, so they move with the chest
for s_ in(1,-1):
    body('fold',[(s_*.008,1.322),(s_*.016,1.317),(s_*.024,1.314)],.0032);body('fold',[(s_*.014,1.452),(s_*.030,1.456),(s_*.046,1.460)],.0024)
body('fold',[(0,1.425),(.001,1.37),(0,1.315)],.0026);body('fold',[(0,1.312),(-.001,1.306),(0,1.300)],.0026);body('fold',[(-.006,1.305),(-.003,1.306),(0,1.305)],.0018)
body('fold',[(-.016,1.470),(-.027,1.492),(-.035,1.513)],.0020);body('fold',[(.016,1.470),(.027,1.492),(.035,1.513)],.0020)
# short beard: soft shadow first, then darker hair with a ragged edge
def blob(cx,cy,rx,ry,seed):
    q=np.random.default_rng(seed);a=np.linspace(0,2*np.pi,26,endpoint=False);k=1+.16*np.sin(3*a+q.uniform(0,6))+.10*np.sin(5*a+q.uniform(0,6));return Polygon(np.stack([cx+rx*k*np.cos(a),cy+ry*k*np.sin(a)],1)).buffer(0)
for b in((.0165,1.5815,.0105,.0042,1),(-.0155,1.5818,.0095,.0036,2),(.002,1.5415,.0165,.0085,3)): decal('stubble',blob(*b),'stubble',1,.004)
hr=np.random.default_rng(21)
patch=lambda u,y:.5+.5*np.sin(u*210+1.3)*np.sin(y*330+u*90)      # bare and full patches
def hairs(n,place,ang,ln,wd,accept):
    out=[]
    while len(out)<n:
        u,y=place()
        if hr.uniform()>accept(u,y): continue
        out.append((u,y,ang(u,y)+hr.normal(0,.20),float(np.clip(hr.lognormal(np.log(ln(u)),.38),.0014,ln(u)*2.3)),wd*hr.uniform(.65,1.2),hr.normal(0,.5)))
    return out
H=[]
side=lambda u,l,r_:l if u>0 else r_           # his left is fuller than his right, where the scar is
def mst():
    k=hr.choice([1,-1]);t=hr.uniform(0,1);return k*(.0035+.0265*t),1.5868-.0125*t**1.6-hr.uniform(0,.0068)
H+=hairs(210,mst,lambda u,y:-np.pi/2+np.sign(u)*(.55+14*abs(u)),lambda u:side(u,.0052,.0042),.00062,lambda u,y:side(u,.95,.62)*min(1,.25+abs(u)/.012))
H+=hairs(150,lambda:(hr.normal(.0015,.0085),hr.uniform(1.5335,1.5515)),lambda u,y:-np.pi/2+u*16,lambda u:side(u,.0068,.0056),.00066,lambda u,y:np.exp(-(u/.017)**2)*(.35 if y>1.548 else 1))
H+=hairs(22,lambda:(hr.normal(0,.0040),hr.uniform(1.5515,1.5560)),lambda u,y:-np.pi/2,lambda u:.0032,.00055,lambda u,y:1)
def jaw():
    k=hr.choice([1,-1]);t=hr.uniform(0,1);return k*(.022+.066*t),1.5385+.034*t**1.5+hr.uniform(-.004,.013)
H+=hairs(170,jaw,lambda u,y:-np.pi/2-np.sign(u)*.35,lambda u:side(u,.0040,.0029),.00050,lambda u,y:side(u,.75,.34)*patch(u,y)**1.5)
H+=hairs(170,lambda:(hr.choice([1,-1])*hr.uniform(.0935,.1090),hr.uniform(1.600,1.646)),lambda u,y:-np.pi/2-np.sign(u)*.15,lambda u:side(u,.0058,.0048),.00060,lambda u,y:np.clip((y-1.596)/.024,0,1))
H+=hairs(70,lambda:(hr.choice([1,-1])*hr.uniform(.030,.080),hr.uniform(1.556,1.588)),lambda u,y:-np.pi/2,lambda u:.0016,.00045,lambda u,y:side(u,.6,.3)*patch(u,y))
def hairmesh(H):
    V=[];F=[];off=[]
    for u,y,a,l,w,c in H:
        t=np.linspace(0,1,4);an=a+c*t;P_=np.stack([u+np.cumsum(np.r_[0,np.cos(an[:-1])])*l/3,y+np.cumsum(np.r_[0,np.sin(an[:-1])])*l/3],1)
        n=np.stack([-np.sin(an),np.cos(an)],1);ww=(w*np.array([.8,1,.7,.05]))[:,None]/2;k=len(V)
        for q in range(4): V+=[P_[q]-n[q]*ww[q],P_[q]+n[q]*ww[q]];off+=[.0011+.10*l*t[q]]*2
        for q in range(3): A=k+2*q;F+=[[A,A+2,A+1],[A+1,A+2,A+3]]
    V=np.array(V);F=np.array(F);a,b,c=V[F[:,0]],V[F[:,1]],V[F[:,2]];cr=(b-a)[:,0]*(c-a)[:,1]-(b-a)[:,1]*(c-a)[:,0];F[cr<0]=F[cr<0][:,::-1]
    W=onface(V,0.);th=V[:,0]/.1;W+=np.stack([np.sin(th),0*th,np.cos(th)],1)*np.array(off)[:,None];e=lambda i,j:np.linalg.norm(W[F[:,i]]-W[F[:,j]],axis=1);F=F[np.maximum.reduce([e(0,1),e(1,2),e(2,0)])<.0085];return W,F
g_=hr.uniform(size=len(H))<.20
for nm,mt,q in(('chinb','beard',[h for h,g in zip(H,g_) if not g]),('mst','grey',[h for h,g in zip(H,g_) if g])): v,F=hairmesh(q);add(nm,v,F,mt,one('head'))
decal('scar',stroke([(-.090,1.6060),(-.075,1.5920),(-.062,1.5740),(-.054,1.5560)],.0034),'scar',4,.003)
for s in(1,-1): decal('grey',Polygon([(s*x,y) for x,y in[(.074,1.694),(.083,1.676),(.091,1.660),(.0965,1.646),(.101,1.636),(.106,1.630),(.112,1.638),(.120,1.69)]]),'grey',1,.004)

# ---------- hair ----------
Yl=PI([-.12,-.03,-.008,.012,.030,.048,.066,.085,.16],[1.50,1.535,1.585,1.640,1.648,1.664,1.690,1.697,1.692])
def capf(p):
    y=p[...,1];z=np.clip(p[...,2],-.12,.16)
    q=p-np.array((0,1.675,-.03),np.float32);ph=np.arctan2(q[...,0],q[...,1])
    d=ell(p,(0,1.6705,.010),(.0815,.0855,.1005))-.0016*np.abs(np.sin(ph*13+2.0*np.sin(p[...,2]*28)))
    line=Yl(z).astype(np.float32)-.006*np.exp(-(p[...,0]/.012)**2)*(z>.05)
    d=smax(d,(line-y)*.8,.004)
    b=ell(p,(0,1.680,-.098),(.029,.027,.025))-.0015*np.abs(np.sin(np.arctan2(q[...,0],q[...,1]-.005)*5+p[...,2]*90))
    return smin(d,b,.006)
v,F=mc(capf,(-.1,1.49,-.14),(.1,1.77,.13),.0022,13000);
c=v[F].mean(1);yy=c[:,1]-.10*np.clip(.05-c[:,2],0,.2)            # follow hair combed back toward the knot
fr=np.abs(((yy*70)%1)-.5)*2;fr2=np.abs(((yy*163+.3)%1)-.5)*2
g=(np.abs(c[:,0])>.050)&(yy>1.622)&(yy<1.690)&(c[:,2]>.030-.075*fr**.7*(.45+.55*fr2))
for sel,mt,nm in((~g,'hair','haircap'),(g,'grey','hairgrey')):
    ff=F[sel];u,i=np.unique(ff,return_inverse=True);add(nm,v[u],i.reshape(-1,3),mt,one('head'),normals(v,F)[u])
v,F=mc(lambda p:np.maximum(np.abs(np.hypot(p[...,0],p[...,1]-1.680)-.021)-.005,np.abs(p[...,2]+.079)-.006),(-.04,1.64,-.10),(.04,1.72,-.06),.0022,600);add('tie',v,F,'under',one('head'))
def lock(pts,w,flat=.5,seg=13,side=7,up=None):
    pts=np.array(pts,float);t=np.linspace(0,1,len(pts));tt=np.linspace(0,1,seg);c=CubicSpline(t,pts)(tt)
    T=np.gradient(c,axis=0);T/=np.linalg.norm(T,axis=1)[:,None]
    o=c-np.array([0,0,-.01]);o[:,1]=0;o/=np.maximum(np.linalg.norm(o,axis=1),1e-6)[:,None]
    B=np.cross(T,o);B/=np.maximum(np.linalg.norm(B,axis=1),1e-6)[:,None];N=np.cross(B,T)
    prof=np.interp(tt,[0,.12,.55,.85,1],[.55,1,.95,.55,.02])*w
    a=np.linspace(0,2*np.pi,side,endpoint=False)
    V=c[:,None]+prof[:,None,None]*(np.cos(a)[None,:,None]*B[:,None]+flat*np.sin(a)[None,:,None]*N[:,None])
    V=V.reshape(-1,3);F=[]
    for i in range(seg-1):
        for j in range(side):
            A=i*side+j;Bq=i*side+(j+1)%side;F+=[[A,Bq,A+side],[Bq,Bq+side,A+side]]
    F+=[[0,j+1,j] for j in range(1,side-1)]
    F=np.array(F);cc=V.mean(0);aa,bb,cr=V[F[:,0]]-cc,V[F[:,1]]-cc,V[F[:,2]]-cc
    if np.einsum('ij,ij->i',aa,np.cross(bb,cr)).sum()<0:F=F[:,::-1]
    return V,F
def many(name,L,mat,wf):
    V=[];F=[];n=0
    for v,f in L: V.append(v);F.append(f+n);n+=len(v)
    add(name,np.vstack(V),np.vstack(F),mat,wf)
def hb(v):
    a=ss(1.62,1.54,v[:,1]);b=ss(1.50,1.36,v[:,1]);return {'head':1-a,'hair1':a*(1-b),'hair2':a*b}
L=[]
for layer in range(3):
    n=[15,13,9][layer]
    for i in range(n):
        u=(i/(n-1)*2-1);u+=rng.uniform(-.04,.04);x=u*.078;end=1.335+.115*abs(u)**1.4+rng.uniform(-.03,.02)+layer*.02
        zc=-.052-.045*np.sqrt(max(0,1-u*u))-layer*.008
        L.append(lock([(x*.95,1.655-.015*abs(u),zc+.012),(x*1.12,1.59,zc-.012),(x*1.25+.006*np.sin(i),1.50,-.090-.030*(1-u*u)-layer*.009),(x*1.12+.008*np.sin(2.1*i),(1.50+end)/2,-.123-.018*(1-u*u)-layer*.008),(x*.75+rng.uniform(-.012,.012),end,-.128-rng.uniform(0,.02))],rng.uniform(.013,.017),.55))
many('hairback',L,'hair',hb)
for s,k in((-1,'R'),(1,'L')):
    L=[];n=11 if s<0 else 8
    for i in range(n):
        q=i/(n-1);z0=-.045+.056*q;e=(1.335 if s<0 else 1.405)+.055*(1-np.sin(np.pi*q**.8))+rng.uniform(-.022,.022);fw=q**.7
        L.append(lock([(s*.078,1.650-.012*q,z0-.01),(s*(.088+.004*np.sin(i)),1.580,z0+.004*q),(s*(.103-.004*q),1.515,z0+.030*fw),(s*(.107-.010*q),1.455,.006+.082*fw),(s*(.102-.018*q+rng.uniform(-.008,.008)),e,.012+.112*fw)],rng.uniform(.010,.0145),.55,15))
    many('hairside'+k,L,'hair',lambda v,k=k:{'head':1-ss(1.61,1.54,v[:,1]),'hairf'+k:ss(1.61,1.54,v[:,1])})
# loose strands on the forehead, and grey streaks combed back from the temples
L=[]
for i in range(30):
    u=hr.normal(.0015,.0070);b=onface(np.array([[u,hr.uniform(1.5325,1.5400)]]),-.0005)[0];l=float(np.clip(hr.lognormal(np.log(.0085 if u>0 else .0068),.35),.004,.017));sw=hr.normal(0,.12)
    L.append(lock([b,b+np.array([sw*l*.4,-l*.5,.0012]),b+np.array([sw*l,-l,-.0005+hr.normal(0,.0008)])],hr.uniform(.00055,.00085),.8,5,4))
many('soul',L,'beard',one('head'))
L=[lock([(s*.030,1.703,.088),(s*.040,1.698,.110),(s*(.047+.004*j),1.665,.114-.006*j),(s*(.050+.007*j),1.628-.013*j,.108-.012*j)],.0021,.7,13,6) for s in(1,-1) for j in(0,1,2)]
many('strands',L,'hair',one('head'))

# ---------- cloth tools ----------
def march(f,o,d,r0,off,n=70):
    r=np.full(len(o),r0)
    for _ in range(n): r-=np.clip(f((o+d*r[:,None]).astype(np.float32)),-.02,.02)*.75
    return o+d*(r+off)[:,None]
def around(f,R=.17,z0=0.,r0=.42,sx=1.):      # (u,y) on the body: u/R is the angle from the front, his left positive
    def g(uy,off):
        th=uy[:,0]/R;d=np.stack([np.sin(th)*sx,0*th,np.cos(th)],1);d/=np.linalg.norm(d,axis=1)[:,None];return march(f,np.stack([0*th,uy[:,1],0*th+z0],1),d,r0,off)
    return g
def strip(pts,w,seg=18):
    pts=np.array(pts,float);t=np.linspace(0,1,len(pts));tt=np.linspace(0,1,seg);c=CubicSpline(t,pts)(tt) if len(pts)>2 else np.stack([np.interp(tt,t,pts[:,i]) for i in(0,1)],1)
    d=np.gradient(c,axis=0);n=np.stack([-d[:,1],d[:,0]],1)/np.maximum(np.linalg.norm(d,axis=1),1e-9)[:,None];ww=(w*np.interp(tt,[0,.12,.45,1],[.35,1,.8,.03]))[:,None]/2
    V=np.empty((2*seg,2));V[::2]=c-n*ww;V[1::2]=c+n*ww;F=[]
    for q in range(seg-1):A=2*q;F+=[[A,A+2,A+1],[A+1,A+2,A+3]]
    return V,np.array(F)
def orient(V,W,F,centre):
    a,b,c=W[F[:,0]],W[F[:,1]],W[F[:,2]];n=np.cross(b-a,c-a);o=(a+b+c)/3-centre((a+b+c)/3);bad=np.einsum('ij,ij->i',n,o)<0;F[bad]=F[bad][:,::-1];return F
spine_c=lambda q:np.stack([0*q[:,0],q[:,1],0*q[:,0]],1)
def pen(name,lines,mat,pj,wf,off=.0016,centre=spine_c):    # brush strokes laid on cloth
    V=[];F=[];n=0
    for pts,w in lines: v,f=strip(pts,w);V.append(v);F.append(f+n);n+=len(v)
    V=np.vstack(V);F=np.vstack(F);W=pj(V,off);F=orient(V,W,F,centre);add(name,W,F,mat,wf)
def patch(name,poly,mat,pj,wf,off=.0010,g=.010,centre=spine_c):
    poly=poly.buffer(0);x0,y0,x1,y1=poly.bounds;V=[];T=[]
    for i in range(int(x0//g),int(x1//g)+1):
        for j in range(int(y0//g),int(y1//g)+1):
            c=poly.intersection(sbox(i*g,j*g,(i+1)*g,(j+1)*g))
            for q in getattr(c,'geoms',[c]):
                if q.geom_type!='Polygon' or q.area<1e-9: continue
                for t in triangulate(q):
                    if q.contains(t.representative_point()):T.append([len(V),len(V)+1,len(V)+2]);V+=list(t.exterior.coords)[:3]
    V,inv=np.unique(np.round(np.array(V),6),axis=0,return_inverse=True);T=inv.reshape(-1)[np.array(T)];T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])]
    W=pj(V,off);T=orient(V,W,T,centre);add(name,W,T,mat,wf)
def rough(pts,amp,seed,n=9):
    q=np.random.default_rng(seed);P_=np.array(pts,float);o=[]
    for a,b in zip(P_,np.roll(P_,-1,0)):
        for t in np.linspace(0,1,n,endpoint=False):o.append(a+(b-a)*t+q.normal(0,amp,2))
    return Polygon(o).buffer(0)
def stitches(poly,gap=.010,ln=.0055,w=.0016,inset=.005):
    r=poly.buffer(-inset);r=r if r.geom_type=='Polygon' else max(r.geoms,key=lambda g:g.area);r=r.exterior;return [([np.array(r.interpolate(s_).coords[0]),np.array(r.interpolate(s_+ln).coords[0])],w) for s_ in np.arange(0,r.length-gap,gap)]
def crease(p,lines,R,sharp=.006,soft=.030,depth=.010,sx=1.):
    """Folds with a crisp side and a soft side, along the same lines the brush follows."""
    u=np.arctan2(p[...,0]/sx,p[...,2])*R;y=p[...,1];out=np.zeros(u.shape,np.float32)
    for pts,k in lines:
        pts=np.array(pts,float);t=np.linspace(0,1,len(pts));c=CubicSpline(t,pts)(np.linspace(0,1,9)) if len(pts)>2 else pts
        best=np.full(u.shape,9.,np.float32);sg=np.zeros(u.shape,np.float32);al=np.zeros(u.shape,np.float32)
        for i in range(len(c)-1):
            a,b=c[i],c[i+1];ab=b-a;L2=ab@ab;s_=np.clip(((u-a[0])*ab[0]+(y-a[1])*ab[1])/L2,0,1);dx=u-a[0]-s_*ab[0];dy=y-a[1]-s_*ab[1];dd=np.hypot(dx,dy);m_=dd<best
            best=np.where(m_,dd,best);sg=np.where(m_,np.sign(ab[0]*dy-ab[1]*dx),sg);al=np.where(m_,(i+s_)/(len(c)-1),al)
        fade=np.interp(al,[0,.15,.6,1],[.5,1,.8,0]);out+=(depth*k*fade*np.where(sg>0,np.exp(-best/sharp),.0)-depth*.55*k*fade*np.where(sg<=0,np.exp(-(best/soft)**2),np.exp(-best/sharp))).astype(np.float32)
    return out
mirror2=lambda L:[([(-u,y) for u,y in pts],k) for pts,k in L]

# ---------- robe: fitted to the chest, closed higher ----------
KY=[1.06,1.13,1.175,1.25,1.33,1.40,1.445,1.475,1.50,1.56]
kw=PI(KY,[.146,.143,.146,.161,.179,.187,.170,.124,.082,.060]);kd=PI(KY,[.106,.103,.106,.114,.124,.119,.099,.082,.069,.060])
def kt(p):
    y=np.clip(p[...,1],1.06,1.56);m=mirror(p);d=tube(p,kw(y).astype(np.float32),kd(y).astype(np.float32),-.006)
    return smin(d,ell(m,(.068,1.345,.076),(.074,.054,.045)),.022)
xL=PI([1.06,1.29,1.40,1.50,1.56],[-.118,-.020,.038,.068,.080]);xR=PI([1.06,1.29,1.40,1.50,1.56],[-.012,-.022,-.050,-.068,-.080])
TF=[([(.105,1.165),(.075,1.215),(.050,1.275)],1.),([(.150,1.160),(.135,1.225),(.115,1.290)],.8),([(.205,1.350),(.160,1.325),(.105,1.330)],1.),([(.215,1.310),(.180,1.265),(.150,1.215)],.9)]
TB=[([(.420,1.160),(.440,1.230),(.470,1.310)],1.),([(.360,1.165),(.375,1.245),(.400,1.330)],.9),([(.300,1.345),(.345,1.310),(.395,1.300)],.9)]
TL=TF+mirror2(TF)+TB+mirror2(TB)
def vcut(p):
    y=np.clip(p[...,1],1.06,1.56);x=p[...,0];return np.maximum.reduce([(x-xL(y)-.009).astype(np.float32),(xR(y)-x-.009).astype(np.float32),.0-p[...,2],1.285-p[...,1]])
def neckhole(p,g=0.): return cap(p,(0,1.64,.012),(0,1.46,-.010),.076+g,.074+g)
def robe(p):
    d=kt(p)-crease(p,TL,.17)*.8;d=np.maximum(d,-vcut(p));d=smax(d,-neckhole(p),.006);return np.maximum(d,1.07-p[...,1])
v,F=mc(robe,(-.22,1.06,-.16),(.22,1.53,.16),.0034,14000)
kchain=lambda v:(lambda c,sh:{'chest':c*(1-sh),'spine':(1-c),'shoulderL':c*sh*(v[:,0]>0),'shoulderR':c*sh*(v[:,0]<=0)})(ss(1.12,1.24,v[:,1]),.55*ss(.09,.19,np.abs(v[:,0]))*ss(1.30,1.42,v[:,1]))
add('kimono',v,F,'kimono',kchain)
def bands(p,inn,lift,wide,top,ring=.011):
    x,y=p[...,0],p[...,1];yc=np.clip(y,1.06,1.56);d=kt(p);sh=np.maximum(d-lift,-(d+.012))
    a=np.maximum(np.abs(x-xL(yc)-wide+inn)-wide,-p[...,2]);b=np.maximum.reduce([np.abs(x-xR(yc)+wide-inn)-wide,-p[...,2],1.297-y,x-xL(yc)+inn])
    f=np.maximum(np.maximum(sh,np.minimum(a,b)),y-(1.487 if inn==0 else 1.472));n=neckhole(p,-inn*.45)
    r_=np.maximum.reduce([n-ring,-n-.001,1.445-y+.25*np.maximum(p[...,2],0),y-top+.35*np.maximum(p[...,2]+.02,0),p[...,2]-.055]);return smin(f.astype(np.float32),r_.astype(np.float32),.014)
v,F=mc(lambda p:bands(p,0,.0080,.0170,1.510),(-.16,1.06,-.12),(.16,1.53,.17),.0027,8000);add('collar',v,F,'collar',kchain)
v,F=mc(lambda p:bands(p,.0105,.0040,.0120,1.517,.007),(-.16,1.06,-.12),(.16,1.53,.17),.0027,7000);add('juban',v,F,'under',kchain)

def axes(k): return P['upperarm'+k],P['forearm'+k],P['hand'+k]
for s,k in((1,'L'),(-1,'R')):
    S,E_,H=axes(k);D=(E_-S)/np.linalg.norm(E_-S);out=np.array([s*abs(D[1]),abs(D[0]),0]);M=np.array([D,out,[0,0,1.]])
    rO=PI([-.10,-.03,.06,.16,.26,.36],[.020,.044,.0585,.0640,.0700,.0760]);rZ=PI([-.10,-.03,.06,.16,.26,.36],[.050,.069,.0705,.0720,.0770,.0820])
    # folds: pulled from the armpit, and gathered above the elbow
    SL=[([(.05,-2.2),(.10,-1.2),(.13,-.2)],1.),([(.09,2.4),(.14,1.4),(.165,.5)],.9),([(.20,1.9),(.185,.9),(.205,-.1)],.9),([(.245,-1.9),(.225,-.9),(.24,.1)],.9),([(.255,2.6),(.24,3.3),(.25,4.0)],.7)]
    def secs(q,g=0.):
        t=q[...,0];tc=np.clip(t,-.1,.36);sag=-.012*ss(.05,.30,tc);o=q[...,1]-sag;z=q[...,2];return ((np.abs(o/(rO(tc)-g))**2.3+np.abs(z/(rZ(tc)-g))**2.3)**(1/2.3)-1)*.066,np.arctan2(z,o),t,tc
    def scre(a,t):
        out_=np.zeros(t.shape,np.float32);R=.07
        for pts,kk in SL:
            c=CubicSpline(np.linspace(0,1,3),np.array(pts))(np.linspace(0,1,7))
            for i in range(6):
                A,B_=c[i],c[i+1];da=(a-A[1]+np.pi)%(2*np.pi)-np.pi;ab=np.array([B_[0]-A[0],(B_[1]-A[1])*R]);X_=t-A[0];Y_=da*R;h=np.clip((X_*ab[0]+Y_*ab[1])/(ab@ab),0,1);dx=X_-h*ab[0];dy=Y_-h*ab[1];dd=np.hypot(dx,dy);sg=np.sign(ab[0]*dy-ab[1]*dx);f_=np.interp((i+h)/6,[0,.2,.7,1],[.4,1,.7,0])
                out_=np.maximum(out_,(kk*f_*np.exp(-dd/np.where(sg>0,.005,.018))).astype(np.float32))
        return out_*.0075
    endf=lambda a:.280+.004*np.sin(a*3)-.045*ss(-.35,.9,np.sin(a))
    def sleeve(p,g=0.,band=False):
        q=(p-S.astype(np.float32))@M.T.astype(np.float32);d,a,t,tc=secs(q);f=scre(a,t);end=endf(a);d=d+f
        if band: return np.maximum.reduce([np.abs(d+.003)-.0062,np.abs(t-end+.009)-.0105]).astype(np.float32)
        e=smax(smax(d,t-end,.004),-.075-t,.04);inner=np.maximum(d+.009,.10-t);return smax(e,-inner,.003).astype(np.float32)
    lo=np.minimum(S,E_)-.13;hi=np.maximum(S,E_)+.12
    def sw(v,k=k,S=S,D=D): t=(v-S)@D;a=ss(-.055,.05,t);f=.30*ss(.20,.31,t);return {'shoulder'+k:(1-a),'upperarm'+k:a*(1-f),'forearm'+k:a*f}
    v,F=mc(sleeve,lo,hi,.0036,10000);add('sleeve'+k,v,F,'kimono',sw)
    v,F=mc(lambda p:sleeve(p,0,True),lo,hi,.0030,4200);add('sleeveband'+k,v,F,'collar',sw)
    def spj(uv,off,S=S,M=M):   # (t along the arm, angle*.07)
        a=uv[:,1]/.07;o=S+np.outer(uv[:,0],M[0])+np.outer(-.012*ss(.05,.30,uv[:,0]),M[1]);d=np.outer(np.cos(a),M[1])+np.outer(np.sin(a),M[2]);return march(sleeve,o,d,.12,off)
    sc=lambda q,S=S,D=D:S+np.outer((q-S)@D,D)
    pen('sd_fold'+k,[([(t_,a_*.07) for t_,a_ in pts],.0042*kk) for pts,kk in SL],'inkline',spj,sw,centre=sc)
    if k=='R':
        pt=rough([(.085,-.012),(.175,-.020),(.182,.050),(.092,.058)],.0016,3);patch('sd_patch',pt,'patchA',spj,sw,centre=sc);pen('sd_st',stitches(pt),'thread',spj,sw,.0022,centre=sc)
    U=(H-E_)/np.linalg.norm(H-E_)
    armw=lambda v,k=k,E_=E_,U=U:(lambda f:{'upperarm'+k:1-f,'forearm'+k:f})(ss(-.05,.03,(v-E_)@U))
    def arm(p):
        d=cap(p,S+D*.12,E_,.046,.040);d=smin(d,cap(p,E_,E_+U*.10,.041,.040),.02);d=smin(d,ell(p,E_+U*.07+np.array([s*.008,0,.006]),(.036,.075,.040)),.02);return smin(d,cap(p,E_+U*.10,H,.037,.026),.02)
    v,F=mc(arm,np.minimum(S,H)-.08,np.maximum(S,H)+.07,.004,2600);c=v[F].mean(1);F=F[((c-S)@D>.15)&((c-E_)@U<.105)];uq,iv=np.unique(F,return_inverse=True);v=v[uq];F=iv.reshape(-1,3)
    add('arm'+k,v,F,'skin',armw)
    def wrap(p):
        q=p-(E_+U*.075).astype(np.float32);t=q@U.astype(np.float32);x=q-t[...,None]*U.astype(np.float32);r=np.linalg.norm(x,axis=-1);a=np.arctan2(x[...,2],x[...,0])
        sp=((t/.021+a/(2*np.pi)*s+.18*np.sin(a*2))%1.);R=np.interp(t,[0,.06,.19],[.0480,.0440,.0325])+.0032*sp
        return np.maximum(np.maximum((r-R)*.8,-t),t-.172).astype(np.float32)
    v,F=mc(wrap,np.minimum(E_,H)-.06,np.maximum(E_,H)+.06,.0026,6000);add('armwrap'+k,v,F,'wrap',one('forearm'+k))
    if k=='L':
        def splint(p,cordp=False):
            q=p-(E_+U*.075).astype(np.float32);t=q@U.astype(np.float32);x=q-t[...,None]*U.astype(np.float32);r=np.linalg.norm(x,axis=-1);a=np.arctan2(x[...,2],x[...,0]*s);R=np.interp(t,[0,.06,.19],[.0530,.0490,.0375])
            if cordp: return np.maximum(np.abs(r-R-.003)-.0030,np.minimum(np.abs(t-.036),np.abs(t-.122))-.0042).astype(np.float32)
            g=((a+.0+np.pi)%(2*np.pi)-np.pi);k_=np.round(np.clip(g/.52,-2,2))*.52;return np.maximum.reduce([np.abs(r-R)-.0032,np.abs(g-k_)*R-.0088,np.abs(t-.080)-.066+.010*np.abs(k_)]).astype(np.float32)
        v,F=mc(splint,np.minimum(E_,H)-.07,np.maximum(E_,H)+.07,.0024,5000);add('splint',v,F,'armor',one('forearm'+k))
        v,F=mc(lambda p:splint(p,True),np.minimum(E_,H)-.07,np.maximum(E_,H)+.07,.0024,3000);add('splintcord',v,F,'cord',one('forearm'+k))
    # hand: a relaxed fist that can hold the sword. a = down the arm, q = toward palm, z = thumb side
    q_=np.cross(np.array([0,0,1.]),U)*s;q_=-q_ if q_[0]*s>0 else q_;Zf=np.cross(U,q_);Zf*=np.sign(Zf[2])
    G=lambda a,b,c:H+U*a+q_*b+Zf*c
    def hand(p):
        Mh=np.array([U,q_,Zf]);d=rbox(p,G(.048,.004,.0),(.042,.0145,.040),.013,Mh)
        d=smin(d,cap(p,G(-.02,0,0),G(.02,.002,.0),.0265,.025),.02)
        d=smin(d,ell(p,G(.040,.016,.024),(.018,.018,.016)),.012)
        fg=None
        for c,l,r in((.0305,1.,.0100),(.0105,1.07,.0104),(-.0095,1.02,.0099),(-.0285,.88,.0088)):
            pts=[G(.082,.001,c),G(.082+.032*l,.011,c*.97),G(.082+.026*l,.034,c*.94),G(.082-.006,.0385,c*.92)]
            f=np.minimum.reduce([cap(p,pts[0],pts[1],r*1.05,r),cap(p,pts[1],pts[2],r,r*.95),cap(p,pts[2],pts[3],r*.95,r*.82)])
            fg=f if fg is None else smin(fg,f,.0025)
        d=smin(d,fg,.006)
        th=np.minimum(cap(p,G(.022,.010,.030),G(.056,.034,.044),.0135,.0112),cap(p,G(.056,.034,.044),G(.090,.047,.026),.0108,.0092))
        return smin(d,th,.007)
    c=G(.06,.02,0);v,F=mc(hand,c-.105,c+.105,.0022,5200)
    add('hand'+k,v,F,'skin',lambda v,k=k:(lambda t:{'forearm'+k:1-t,'hand'+k:t})(ss(-.012,.012,(v-H)@U)))
    if k=='R': GRIP=dict(o=G(.092,.0215,0),z=Zf,u=U,q=q_)
    J_grip=globals().setdefault('GR',{});J_grip[k]=dict(o=G(.092,.0215,0).tolist(),z=Zf.tolist(),u=U.tolist(),q=q_.tolist())


# ---------- his old army surcoat ----------
AL,AR=axes('L'),axes('R')
def armt(p):
    m=mirror(p);S,E_,_=AL;D=(E_-S)/np.linalg.norm(E_-S);q=m-S.astype(np.float32);return q@D.astype(np.float32),m,D
edge=PI([1.06,1.20,1.32,1.42,1.50,1.56],[.088,.094,.090,.082,.076,.074])
VB=[([(.330,1.170),(.350,1.260),(.385,1.350)],1.),([(.440,1.165),(.455,1.225),(.480,1.290)],.8),([(.255,1.330),(.310,1.300),(.370,1.300)],.8)]
VF=[([(.215,1.300),(.170,1.255),(.140,1.190)],.9),([(.200,1.170),(.185,1.215),(.180,1.260)],.6)]
VL=VB+mirror2(VB)+VF+mirror2(VF)
def coatsolid(p):
    t,m,D=armt(p);S=AL[0];return smin(kt(p)-.0065,cap(m,(.100,1.436,-.006),S+D*.055+np.array([.001,-.001,0]),.050,.0690),.030)-crease(p,VL,.17)*.7
def coat(p,trim=False):
    t,m,D=armt(p);y=p[...,1];x=np.abs(p[...,0]);e=(edge(np.clip(y,1.06,1.56))-x).astype(np.float32);fr=np.where(p[...,2]>-.01,e,-9.)
    d=coatsolid(p);nk=-neckhole(p,.012);rim=-.034+.003*np.sin(p[...,2]*60)
    if trim:
        sh=np.maximum(d-.0095,-(d+.001));b=np.maximum(np.maximum(np.abs(e+.008)-.0085,-.01-p[...,2]),y-1.478);b=np.maximum(np.maximum(b,np.maximum(fr,nk)-.001),1.10-y);return np.maximum.reduce([sh,b,np.minimum(t-rim,x-.146)]).astype(np.float32)
    sh=np.maximum(d-.0068,-d);return np.maximum.reduce([sh,fr,nk,np.minimum(t-rim,x-.146),1.10-y]).astype(np.float32)
def coatw(v):
    w=kchain(v);S,E_,_=AL;D=(E_-S)/np.linalg.norm(E_-S);m=v.copy();m[:,0]=np.abs(m[:,0]);a=.55*ss(-.05,.05,(m-S)@D)*ss(.13,.19,m[:,0])
    w={k_:q*(1-a) for k_,q in w.items()};w['upperarmL']=a*(v[:,0]>0);w['upperarmR']=a*(v[:,0]<=0);return w
v,F=mc(coat,(-.31,1.085,-.18),(.31,1.57,.18),.0033,21000);add('coat',v,F,'coat',coatw)
v,F=mc(lambda p:coat(p,True),(-.31,1.085,-.18),(.31,1.57,.18),.0024,12000);add('coattrim',v,F,'lining',coatw)
bpj=around(lambda p:coatsolid(p)-.0068,z0=-.006)
C=np.pi*.17;cx,cy=C,1.252           # the crest, between the shoulder blades
wrapu=lambda g:g
ring=Point(cx,cy).buffer(.0600,64).difference(Point(cx,cy).buffer(.0510,64))
moon=Point(cx-.006,cy).buffer(.037,48).difference(Point(cx+.013,cy+.006).buffer(.0315,48));bar=sbox(cx+.006,cy-.033,cx+.013,cy+.033)
gone=unary_union([Polygon([(cx-.075,cy+.030),(cx+.070,cy-.046),(cx+.074,cy-.036),(cx-.070,cy+.043)]),Polygon([(cx-.05,cy-.058),(cx+.062,cy+.040),(cx+.056,cy+.047),(cx-.058,cy-.050)]),rough([(cx+.018,cy+.020),(cx+.075,cy+.030),(cx+.06,cy+.075),(cx+.012,cy+.062)],.004,8)])
crest=unary_union([ring,moon,bar]).difference(gone)
for g in crest.geoms:
    if g.area>2e-6: patch('cd_crest',g,'crest',bpj,coatw,.0014,.007)
pen('cd_cut',[([(cx-.082,cy+.040),(cx,cy-.002),(cx+.080,cy-.044)],.0050),([(cx-.060,cy-.058),(cx,cy-.004),(cx+.064,cy+.048)],.0045)],'lining',bpj,coatw,.0020)
pen('cd_coatfold',[(pts,.0046*kk) for pts,kk in VL],'inkline',bpj,coatw,.0018)
pen('cd_robefold',[(pts,.0040*kk) for pts,kk in TF[:1]+mirror2(TF[:1])],'inkline',around(kt,z0=-.006),kchain,.0022)

# ---------- shoulder guard ----------
S=np.array([.190,1.436,-.004]);D=np.array([.150,-.225,0]);D/=np.linalg.norm(D);O=np.array([abs(D[1]),abs(D[0]),0]);LF=.0760
def plates(p,rim=False):
    q=p-S.astype(np.float32);t=q@D.astype(np.float32);o=q@O.astype(np.float32);z=q[...,2];res=np.full(t.shape,9.,np.float32);R=.112
    for i in range(6):
        c=-.040+i*.034;lift=LF+.0022*i;hw=.066+.0040*i;cy_=np.hypot(o-(lift-R)-.12*(t-c),z)-R;a=np.arctan2(z,o-(lift-R))*R;dent=.004*np.exp(-((a-.03)**2+(t-.08)**2)/.0004)
        d=np.maximum.reduce([np.abs(cy_+dent)-.0045,np.abs(t-c)-.0205,np.abs(a)-hw])
        if rim: d=np.maximum(np.abs(cy_)-.0062,np.minimum(np.maximum(np.abs(t-c-.0188)-.0024,np.abs(a)-hw-.001),np.maximum(np.abs(np.abs(a)-hw)-.0026,np.abs(t-c)-.0205)))
        res=np.minimum(res,d)
    if not rim:
        for h in((-.028,.055,.009),(.034,.105,.011)): res=np.maximum(res,-(np.hypot((t-h[1]),(np.arctan2(z,o-(LF-R))*R-h[0])*.6)-h[2]*.62))
    return res.astype(np.float32)
def lace(p):       # rows of knotted cord on each plate, the way lamellar armour is held together
    q=p-S.astype(np.float32);t=q@D.astype(np.float32);o=q@O.astype(np.float32);z=q[...,2];res=np.full(t.shape,9.,np.float32);R=.112
    for i in range(6):
        c=-.040+i*.034;lift=LF+.0022*i;hw=.066+.0040*i;cy_=np.hypot(o-(lift-R)-.12*(t-c),z)-R;a=np.arctan2(z,o-(lift-R))*R;g=(a+hw)%.022-.011
        res=np.minimum(res,np.maximum(np.maximum(np.abs(cy_-.0045)-.0028,np.abs(np.abs(g)-.0026-.0)-.0017),np.maximum(np.abs(t-c-.004)-.0095,np.abs(a)-hw+.008)))
    return res.astype(np.float32)
c=S+D*.05+O*.06;sodew=lambda v:{'sode':ss(.115,.150,v[:,0]),'chest':1-ss(.115,.150,v[:,0])}
v,F=mc(plates,c-.18,c+.18,.0030,10000);add('sode',v,F,'armor',sodew)
v,F=mc(lambda p:plates(p,True),c-.18,c+.18,.0025,8500);add('soderim',v,F,'trim',sodew)
v,F=mc(lace,c-.18,c+.18,.0022,9000);add('sodelace',v,F,'cord',sodew)
L=[lock([S+D*-.048+O*.074+np.array([0,0,zz]),np.array([.125,1.500,zz*.9]),np.array([.092,1.505,zz*.7])],.0048,.8,9,6) for zz in(.042,-.052)]
L+=[lock([S+D*.10+O*.070+np.array([0,0,.074]),np.array([.232,1.30,.096]),np.array([.212,1.25,.100]),np.array([.203+.01*j,1.19-.02*j,.103])],.0030,.9,10,6) for j in(0,1)]
many('cords',L,'cord',sodew)

# ---------- hakama: knife pleats that fall straight ----------
hw=PI([.18,.30,.50,.70,.90,1.03,1.10],[.268,.262,.241,.214,.183,.155,.146]);hd=PI([.18,.30,.50,.70,.90,1.03,1.10],[.178,.174,.163,.151,.134,.113,.106])
ED=np.radians([0,13,30,50,74,102,130,156,180])
def pleat(a):
    b=np.abs(a);i=np.clip(np.searchsorted(ED,b,side='right')-1,0,len(ED)-2);f=(b-ED[i])/(ED[i+1]-ED[i]);return ((1-f)*ss(0,.10,f)).astype(np.float32)
hr2=np.random.default_rng(12);th=np.linspace(-np.pi,np.pi,121);hy=.285+.012*np.sin(th*2+.6)+hr2.normal(0,.0035,121)
for c_,w_,h_ in((-2.45,.10,.085),(-1.15,.07,.055),(.55,.06,.045),(1.75,.10,.095),(2.75,.07,.05)): hy+=h_*np.clip(1-np.abs(th-c_)/w_,0,1)     # a few real tears
hy[-1]=hy[0]
def hbase(p,hem=True):
    x,y,z=p[...,0],p[...,1],p[...,2];yc=np.clip(y,.18,1.1);a=np.arctan2(x/1.45,z);w=hw(yc).astype(np.float32);dd=hd(yc).astype(np.float32)
    A=.004+.020*ss(1.07,.42,yc);return tube(p,w,dd,-.004)-A*(pleat(a+.05*np.sin(y*4)*ss(.95,.5,yc))-.55)+np.exp(-(x/.012)**2)*ss(1.04,.80,yc)*.016*(z>0),a,yc
def hakama(p):
    base,a,yc=hbase(p);x,y=p[...,0],p[...,1];gap=np.interp(yc,[.2,.33,.60,.66],[.026,.020,.002,-.02]).astype(np.float32);g=gap-np.abs(x);d=smax(base,g,.024)
    inner=np.maximum(smax(base+.009,g+.009,.024),y-.54);d=np.maximum(d,-inner);return np.maximum(np.maximum(d,(np.interp(a,th,hy).astype(np.float32)-y)*.5),y-1.09)
def hakw(v):
    y=v[:,1];leg=ss(1.0,.72,y);wd=.006+.075*ss(.60,.86,y);side=ss(-1,1,v[:,0]/wd);sh=.75*ss(.66,.40,y);return {'hips':1-leg,'thighL':leg*side*(1-sh),'thighR':leg*(1-side)*(1-sh),'shinL':leg*side*sh,'shinR':leg*(1-side)*sh}
v,F=mc(hakama,(-.31,.24,-.22),(.31,1.10,.22),.0040,34000);add('hakama',v,F,'hakama',hakw)
hpj=around(lambda p:hbase(p)[0],R=.20,z0=-.004,r0=.40,sx=1.45);wy=lambda y:.05*np.sin(y*4)*ss(.95,.5,y)
hl=[]
for e_ in ED[1:-1]:
    for sg in(1,-1): hl.append(([((sg*e_-wy(y_))*.20,y_) for y_ in(1.02,.85,.66,.48,.345)],.0032 if e_<1.4 else .0028))
pen('cd_pleat',hl,'inkline',hpj,hakw,.0020)
kn=rough([(-.176,.605),(-.122,.612),(-.120,.505),(-.173,.498)],.0022,5);patch('cd_kn',kn,'patchA',hpj,hakw,.0030);pen('cd_knst',stitches(kn,.011,.006,.0018),'thread',hpj,hakw,.0046)
kn2=rough([(-.106,.530),(-.062,.538),(-.060,.448),(-.104,.442)],.0018,6);patch('cd_kn2',kn2,'patchB',hpj,hakw,.0030);pen('cd_kn2st',stitches(kn2,.010,.005,.0017),'thread',hpj,hakw,.0046)
kn3=rough([(.176,.470),(.240,.478),(.242,.388),(.178,.380)],.0018,9);patch('cd_kn3',kn3,'patchB',hpj,hakw,.0030);pen('cd_kn3st',stitches(kn3,.010,.005,.0017),'thread',hpj,hakw,.0046)
L=[]
for _ in range(46):     # loose threads at the hem
    a_=hr2.uniform(-np.pi,np.pi);y_=float(np.interp(a_,th,hy))+.006;b=hpj(np.array([[a_*.20,y_]]),-.004)[0]
    if abs(b[0])<.04: continue
    l=hr2.uniform(.010,.034);o=b*np.array([1,0,1]);o/=np.linalg.norm(o);L.append(lock([b,b+np.array([0,-l*.5,0])+o*.003,b+np.array([hr2.normal(0,.004),-l,0])+o*.002],.0011,.9,5,4))
many('threads',L,'hakama',hakw)
# coat tails behind the hips, split for riding and clear of the scabbard
tail=np.interp(th,[-np.pi,-2.6,-2.0,-1.25,1.9,2.5,np.pi],[.80,.765,.79,.86,.86,.79,.80])+hr2.normal(0,.004,121)+.05*np.clip(1-np.abs(th+2.1)/.07,0,1)+.04*np.clip(1-np.abs(th-2.7)/.06,0,1)
def tails(p,trim=False):
    base,a,yc=hbase(p);y=p[...,1];b=tube(p,(hw(yc)+.014+.020*ss(1.05,.80,yc)).astype(np.float32),(hd(yc)+.012+.022*ss(1.05,.80,yc)).astype(np.float32),-.004)+.004*np.abs(np.sin(a*5+y*6))*ss(1.02,.85,yc);b=np.minimum(b,base-.006) if False else b
    lim=np.where(a<0,1.22+a,1.98-a);cut=np.maximum(lim*.16,.007-np.abs(p[...,0])*(p[...,2]<0)-9.*(p[...,2]>=0));hem=np.interp(a,th,tail).astype(np.float32)-y
    k=np.maximum(cut,hem*.7);sh=np.abs(b)-.0036
    if trim: return np.maximum.reduce([np.abs(b)-.0052,np.maximum(k,-k-.011),y-1.07]).astype(np.float32)
    return np.maximum.reduce([sh,k,y-1.085]).astype(np.float32)
v,F=mc(tails,(-.27,.74,-.22),(.27,1.10,.10),.0036,12000);add('tails',v,F,'coat',hakw)
v,F=mc(lambda p:tails(p,True),(-.27,.74,-.22),(.27,1.08,.10),.0030,6500);add('tailtrim',v,F,'lining',hakw)

# ---------- sash, back board and flat ties ----------
bW=PI([1.04,1.11,1.18],[.170,.166,.167]);bD=PI([1.04,1.11,1.18],[.130,.126,.127])
def sash(p):
    y=p[...,1];yc=np.clip(y,1.04,1.18);u_=y-1.066+.045*p[...,0]*(p[...,2]>0);r=.0032*np.abs(np.sin(u_*np.pi/.030))**.5
    return smax(tube(p,bW(yc).astype(np.float32),bD(yc).astype(np.float32),-.004)+.0035-r,np.abs(y-1.115)-.046,.005)
bw=lambda v:{'hips':np.full(len(v),.65),'spine':np.full(len(v),.35)}
v,F=mc(sash,(-.19,1.05,-.15),(.19,1.18,.15),.0030,7000);add('belt',v,F,'belt',bw)
def ties(p):
    y=p[...,1];yc=np.clip(y,1.04,1.18);d=tube(p,bW(yc).astype(np.float32),bD(yc).astype(np.float32),-.004)-.0035;c1=np.abs(y-1.090-.05*p[...,0])-.0085;c2=np.abs(y-1.112+.04*p[...,0])-.0085
    return np.maximum(np.abs(d)-.0036,np.minimum(c1,c2)).astype(np.float32)
v,F=mc(ties,(-.19,1.05,-.15),(.19,1.18,.15),.0028,6500);add('ties',v,F,'hakama',bw)
def board(p):
    y=p[...,1];yc=np.clip(y,1.04,1.2);d=tube(p,bW(np.minimum(yc,1.18)).astype(np.float32),bD(np.minimum(yc,1.18)).astype(np.float32),-.004)-.006;return np.maximum.reduce([np.abs(d)-.0045,np.abs(p[...,0])-(.075-.45*(y-1.06)),np.abs(y-1.105)-.040,p[...,2]]).astype(np.float32)
v,F=mc(board,(-.10,1.05,-.16),(.10,1.16,-.08),.0028,1800);add('board',v,F,'hakama',bw)
def rib(p,a,b,w,t,n):
    a,b,n=[np.array(q_,float) for q_ in(a,b,n)];x=b-a;l=np.linalg.norm(x);x/=l;n=n-x*(n@x);n/=np.linalg.norm(n);return rbox(p,(a+b)/2,(l/2,w,t),.0022,np.array([x,np.cross(n,x),n]))
K0=np.array([-.020,1.098,.134])
def knot(p):
    n=(-.1,0,1);d=np.minimum(rbox(p,K0+[0,0,.004],(.013,.016,.009),.005),rib(p,K0+[-.060,.004,-.010],K0+[.056,.000,-.003],.0095,.0032,n));d=np.minimum(d,rib(p,K0+[-.050,-.004,-.004],K0+[.048,.006,.003],.0088,.0030,n))
    d=np.minimum(d,rib(p,K0+[-.005,-.006,.002],K0+[-.024,-.105,.016],.0100,.0028,n));return np.minimum(d,rib(p,K0+[.004,-.006,.000],K0+[.018,-.135,.018],.0100,.0028,n)).astype(np.float32)
v,F=mc(knot,(-.11,.94,.09),(.07,1.13,.18),.0024,3600);add('bow',v,F,'hakama',one('bow'))

# ---------- legs and feet ----------
for s,k in((1,'L'),(-1,'R')):
    K,A_=P['shin'+k],P['foot'+k];U=(A_-K)/np.linalg.norm(A_-K);yaw=s*np.radians(13);f=np.array([np.sin(yaw),0,np.cos(yaw)]);sd=np.array([np.cos(yaw),0,-np.sin(yaw)])
    def shin(p):
        q=p-(K+U*.04).astype(np.float32);t=q@U.astype(np.float32);x=q-t[...,None]*U.astype(np.float32);r=np.hypot(x[...,0],x[...,2]+.010*np.sin(np.clip(t/.3,0,1)*np.pi));a=np.arctan2(x[...,2],x[...,0])
        sp=((t/.030+a/(2*np.pi)*s+.22*np.sin(a*2+.6)+.1*np.sin(t*60))%1.);R=np.interp(t,[0,.10,.22,.34,.40],[.058,.0605,.050,.0405,.043])+.0040*sp
        return np.maximum(np.maximum((r-R)*.8,-t),t-.395).astype(np.float32)
    v,F=mc(shin,np.minimum(K,A_)-.08,np.maximum(K,A_)+.09,.0032,7500);add('shinwrap'+k,v,F,'wrap',lambda v,k=k,A_=A_:(lambda t:{'shin'+k:1-t,'foot'+k:t})(ss(.10,.065,v[:,1])))
    B=np.array([A_[0],0,A_[2]]);Q=lambda a,b,c:B+f*a+np.array([0,b,0])+sd*c*s   # c>0 = outer side
    def foot(p):
        d=smin(ell(p,Q(-.028,.046,0),(.031,.030,.034)),cap(p,Q(-.01,.072,0),Q(.085,.044,-.004),.034,.024),.03)
        d=smin(d,cap(p,Q(.08,.040,.018),Q(.118,.036,.014),.019,.017),.02);d=smin(d,cap(p,Q(.08,.041,-.018),Q(.125,.037,-.018),.021,.017),.02)
        for i,(c,l) in enumerate(((-.024,.158),(-.004,.150),(.010,.143),(.023,.133),(.035,.121))): d=smin(d,cap(p,Q(.105,.036,c*.95),Q(l,.031,c),.0115-.0012*(i>0)-.0005*i,.0105-.0018*(i>0)-.0005*i),.005)
        return np.maximum(d,.023-p[...,1])
    c=Q(.05,.06,0);v,F=mc(foot,c-np.array([.10,.05,.14]),c+np.array([.10,.07,.14]),.0028,3600);add('foot'+k,v,F,'skin',one('foot'+k))
    def sole(p):
        q=p-B.astype(np.float32);a=q@f.astype(np.float32);c=(q@sd.astype(np.float32))*s;w=np.interp(a,[-.07,-.03,.03,.10,.15,.18],[.026,.037,.038,.050,.044,.020])
        e=np.maximum(np.abs(c-.003)-w,np.abs(a-.052)-.120);return smax(e+.0012*np.sin(a*330),np.abs(p[...,1]-.0135)-.0125,.006).astype(np.float32)
    v,F=mc(sole,c-np.array([.10,.07,.15]),c+np.array([.10,.0,.15]),.0030,2600);add('sole'+k,v,F,'straw',one('foot'+k))
    L=[]
    def strap(pts,w=.0068):
        q=[]
        for a in pts:
            a=np.array(a,float);o=np.array([0,.045,0])+B+f*np.clip((a-B)@f,-.03,.11);dr=a-o;dr/=np.linalg.norm(dr);r=.10
            for _ in range(40): r-=float(np.minimum(foot((o+dr*r).astype(np.float32)[None]),shin((o+dr*r).astype(np.float32)[None]))[0])*.8
            q.append(o+dr*(r+.003))
        L.append(lock(q,w,.6,17,6))
    strap([Q(.128,.034,-.013),Q(.112,.062,-.010),Q(.080,.085,.020),Q(.040,.070,.050),Q(.0,.035,.055)]);strap([Q(.128,.034,-.013),Q(.112,.062,-.014),Q(.080,.085,-.030),Q(.040,.065,-.055),Q(.0,.035,-.055)])
    strap([Q(.0,.040,.055),Q(-.045,.060,.030),Q(-.065,.065,0),Q(-.045,.060,-.030),Q(.0,.040,-.055)])
    many('straps'+k,L,'strap',one('foot'+k))

# ---------- katana ----------
def sword(o,z,e,l0,l1,kind,bone,tag,curve=.035):
    """o = grip centre, z = toward the tip, e = edge side"""
    o=np.array(o,float);z=np.array(z,float)/np.linalg.norm(z);e=np.array(e,float);e-=z*(e@z);e/=np.linalg.norm(e);n=np.cross(z,e);M=np.array([z,e,n])
    loc=lambda p:(p-o.astype(np.float32))@M.T.astype(np.float32)
    def grid(f,a,b,h,t,mat,nm):
        R=lambda q:f(q);v,F=mc(R,a,b,h,t);W=o+v@M
        if np.linalg.det(M)<0:F=F[:,::-1]
        add(nm+tag,W,F,mat,one(bone))
    if 'handle' in kind:
        def tsuka(q):
            a=np.clip(q[...,0],-.13,.13);w=.0175-.0025*np.cos(a*12);dia=np.abs(np.sin((a*np.pi/.030)+np.pi/2*np.sign(q[...,2])*0))*np.exp(-(q[...,1]/.010)**2)*.0022
            d=(np.sqrt((q[...,1]/w)**2+(q[...,2]/.0125)**2)-1)*.012+dia;return smax(d,np.abs(q[...,0])-.128,.004)
        grid(tsuka,(-.14,-.03,-.03),(.14,.03,.03),.0019,3600,'grip','tsuka')
        def tsuba(q):
            r=np.hypot(q[...,1],q[...,2]);a=np.arctan2(q[...,2],q[...,1]);d=smax(r-.037-.0025*np.cos(4*a),np.abs(q[...,0]-.133)-.0035,.002)
            d=np.minimum(d,np.maximum(np.sqrt((q[...,1]/.021)**2+(q[...,2]/.0155)**2)*.017-.017,np.abs(np.abs(q[...,0]-.0)-.128)-.007));return d
        grid(tsuba,(-.145,-.05,-.05),(.145,.05,.05),.0021,3000,'trim','tsuba')
    if 'saya' in kind:
        def saya(q):
            t=np.clip((q[...,0]-.14)/.72,0,1);y=q[...,1]+curve*t*t
            d=(np.sqrt((y/.0205)**2+(q[...,2]/.0135)**2)-1)*.014;return smax(d,np.abs(q[...,0]-.495)-.352,.006)
        grid(saya,(.13,-.08,-.025),(.86,.04,.025),.0030,4200,'saya','saya')
        def rings(q):
            t=np.clip((q[...,0]-.14)/.72,0,1);y=q[...,1]+curve*t*t;r=(np.sqrt((y/.0225)**2+(q[...,2]/.0155)**2)-1)*.015
            return np.minimum(np.maximum(r,np.abs(q[...,0]-.262)-.008),np.maximum(r,np.abs(q[...,0]-.838)-.014))
        grid(rings,(.24,-.08,-.03),(.87,.04,.03),.0026,1800,'cord','rings')
    if 'blade' in kind:
        n_=26;V=[];F=[]
        for i in range(n_):
            t=i/(n_-1);x=.136+.70*t;y=-curve*t*t;w=.0150-.0035*t;th_=.0036
            tip=ss(.945,1,t);edge=y+w*(1-1.9*tip);back=y-w
            for a,b in((back,.0022*(1-tip)),(y-w*.35*(1-tip)-w*tip*.9,th_*(1-.9*tip)),(edge,0),(y-w*.35*(1-tip)-w*tip*.9,-th_*(1-.9*tip)),(back,-.0022*(1-tip))): V.append((x,a,b))
        for i in range(n_-1):
            for j in range(5):
                A=i*5+j;B_=i*5+(j+1)%5;F+=[[A,A+5,B_],[B_,A+5,B_+5]]
        V=np.array(V);F=np.array(F);cc=V.mean(0)
        if np.einsum('ij,ij->i',V[F[:,0]]-cc,np.cross(V[F[:,1]]-cc,V[F[:,2]]-cc)).sum()<0:F=F[:,::-1]
        W=o+V@M;F=F if np.linalg.det(M)>0 else F[:,::-1];W=W[F].reshape(-1,3);F=np.arange(len(W)).reshape(-1,3)
        add('blade'+tag,W,F,'steel',one(bone))
pom=np.array([.055,1.205,.225]);tipd=np.array([.335,.545,-.215])-pom;tipd/=np.linalg.norm(tipd)
sword(pom+tipd*.13,tipd,(-.3,.9,-.6),0,0,('handle',),'saya','_sheathed');sword(pom+tipd*.13,tipd,(-.3,.9,-.6),0,0,('saya',),'saya','')
g=GRIP;sword(g['o']-g['z']*.055,g['z'],g['u'],0,0,('handle','blade'),'sword','_drawn');assert np.allclose(g['o']-g['z']*.055,J['sword'][1],atol=1e-6),(g['o']-g['z']*.055,J['sword'][1])

# ---------- the gourd he drinks from, hung on his sash ----------
GO=np.array(J['gourd'][1])
def gourd(p):
    q=p-GO.astype(np.float32);d=smin(ell(q,(0,-.030,0),(.036,.037,.036)),ell(q,(0,.024,0),(.0235,.025,.0235)),.014);return smin(d,cap(q,(0,.04,0),(0,.056,0),.0095,.008),.006)
v,F=mc(gourd,GO-.075,GO+.075,.0026,3600);add('gourd',v,F,'gourd',one('gourd'))
v,F=mc(lambda p:rbox(p,GO+[0,.063,0],(.0075,.010,.0075),.003),GO-.075,GO+.08,.0022,500);add('stopper',v,F,'cord',one('gourd'))
v,F=mc(lambda p:np.maximum(np.abs(np.hypot(p[...,0]-GO[0],p[...,2]-GO[2])-.0155)-.0038,np.abs(p[...,1]-GO[1]+.002)-.0045),GO-.075,GO+.08,.0022,1500);add('gourdcord',v,F,'cord',one('gourd'))
L=[lock([GO+[0,.004,.012],GO+[.012,.045,.004],np.array([-.085,1.075,.135])],.0030,.9,9,6)]
many('gourdstring',L,'cord',lambda v:(lambda t:{'gourd':1-t,'hips':t})(ss(.02,.07,v[:,1]-GO[1])))
_m=np.array([.0914,1.1205,.1678]);_t=np.array([.3242,-.7649,-.5567]);_q=lambda a:_m+_t*a
L=[lock([_q(.262)+[.019,.004,.004],_q(.225)+[.030,.012,.010],[.168,1.045,.062],[.166,1.090,.050]],.0042,.9,12,6),lock([_q(.262)+[.004,.010,-.020],_q(.24)+[.012,.030,-.032],[.170,1.050,.018],[.167,1.095,.012]],.0042,.9,12,6),
   lock([_q(.262)+[.019,.004,.004],_q(.30)+[.034,-.020,.010],_q(.36)+[.040,-.050,.012]],.0036,.9,10,6)]
many('sageo',L,'cord',lambda v:(lambda t:{'saya':1-t,'hips':t})(ss(1.005,1.07,v[:,1])))
np.savez_compressed('parts.npz',n=len(parts),**{f'{i}_{q}':p[q] for i,p in enumerate(parts) for q in('v','F','n','W','c','uv')})
json.dump(dict(parts=[(p['name'],p['mat']) for p in parts],joints={n:[J[n][0],list(map(float,J[n][1]))] for n in names},colors=COL,grip=GR),open('meta.json','w'))
print('triangles',sum(len(p['F']) for p in parts));print({p['name']:len(p['F']) for p in parts})
