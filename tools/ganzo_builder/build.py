"""Ganzo, the first opponent: a giant with an iron war club.

He is sculpted at the ronin's 175 cm so both share the same skeleton and movement code, with a giant's
proportions: small head, thick neck, wide shoulders, heavy limbs. The game scales him up to 198 cm.
Frame: x = his left, y = up, z = forward. Metres.
"""
import numpy as np, json, sys
from sdf import *
from scipy.interpolate import PchipInterpolator as PI, CubicSpline
from shapely.geometry import Polygon, Point, box as sbox
from shapely.ops import unary_union
import kit, faces
from kit import *
rng=np.random.default_rng(8)
J={'hips':(None,(0,.97,0)),'spine':('hips',(0,1.09,0)),'chest':('spine',(0,1.25,-.005)),'neck':('chest',(0,1.47,-.012)),'head':('neck',(0,1.555,.0)),
 'hair1':('head',(0,1.665,-.100)),'hair2':('hair1',(0,1.56,-.125)),'saya':('hips',(.138,1.009,.094)),'bow':('hips',(-.108,1.075,.140))}
for s,k in((1,'L'),(-1,'R')):
    J['shoulder'+k]=('chest',(s*.06,1.445,0));J['upperarm'+k]=('shoulder'+k,(s*.222,1.432,-.005))
    J['forearm'+k]=('upperarm'+k,(s*.325,1.168,-.012));J['hand'+k]=('forearm'+k,(s*.398,.920,.008))
    J['thigh'+k]=('hips',(s*.105,.95,0));J['shin'+k]=('thigh'+k,(s*.155,.52,.012));J['foot'+k]=('shin'+k,(s*.195,.085,-.012));J['hairf'+k]=('head',(s*.078,1.60,.0))
J['sode']=('shoulderL',J['upperarmL'][1]);J['sodeR']=('shoulderR',J['upperarmR'][1])
HS=1.10                                                            # big hands
def fist(k):
    E_,H=np.array(J['forearm'+k][1]),np.array(J['hand'+k][1]);U=(H-E_)/np.linalg.norm(H-E_);s=1 if k=='L' else -1
    q=np.cross([0,0,1.],U);q=-q if q[0]*s>0 else q;Z=np.cross(U,q);Z*=np.sign(Z[2]);return H,U,q,Z,H+U*.092*HS+q*.0215*HS
_g=fist('R');J['sword']=('hips',tuple(_g[4]-_g[3]*.085));J['gourd']=('hips',(-.105,.985,.165))
names=list(J);P={n:np.array(J[n][1],float) for n in names}
COL=dict(skin='b57f57',lip='96604a',stubble='8a5a3c',beard='1d191a',hair='1b181a',grey='6f6d6c',under='d8ccb2',coat='74352b',lining='33272a',hakama='3a3733',wrap='b8a888',straw='a58a58',
 armor='323136',trim='8a6936',cord='8c3f2e',iron='46464d',stud='7f8087',grip='241d1a',strap='2e241c',scar='7c3a2c',maw='2b0f0e',teeth='d8cba9',tongue='76332f',white='e8dfcb',iris='2a1a12',ink='17120f',line='6e4229',
 crest='c9b486',inkline='16110f',bead='51321f',band='c8bda4',thread='cdbf9f',belt='6b5a45',patchA='5b4a3a',patchB='4a4a4e',kimono='74352b',collar='33272a')

# ---------- head: broad jaw, heavy brow, a nose that was broken more than once ----------
def head(p):
    m=mirror(p)
    d=ell(p,(0,1.668,.012),(.0775,.079,.094))
    d=smin(d,ell(p,(0,1.612,.046),(.0650,.074,.0625)),.03)
    d=smin(d,ell(p,(0,1.566,.052),(.0520,.034,.0480)),.020)
    d=smin(d,cap(m,(.0610,1.5780,.018),(.0250,1.5400,.0840),.0150,.0135),.014)
    d=smin(d,cap(m,(.0630,1.6120,.006),(.0610,1.5790,.016),.0125,.0145),.016)
    d=smin(d,ell(p,(0,1.5400,.0930),(.0260,.0160,.0145)),.013)
    d=smin(d,ell(m,(.0450,1.6185,.0765),(.0205,.0145,.0185)),.022)
    d=smin(d,cap(m,(.007,1.6510,.1035),(.046,1.6545,.0875),.0082,.0068),.016)   # brow ridge
    d=smax(d,-ell(m,(.031,1.636,.1215),(.0190,.0088,.0172)),.009)
    nose=smin(cap(p,(0,1.6380,.0985),(.0034,1.6215,.1060),.0070,.0084),cap(p,(.0034,1.6215,.1060),(-.0010,1.6010,.1165),.0080,.0086),.008)
    nose=smin(nose,ell(p,(-.0008,1.5985,.1165),(.0120,.0074,.0086)),.007)
    nose=smin(nose,ell(m,(.0140,1.5965,.1100),(.0082,.0066,.0090)),.006)
    d=smin(d,nose,.011)
    d=smin(d,ell(p,(0,1.5730,.1055),(.0205,.0048,.0075)),.007)
    d=smin(d,ell(p,(0,1.5632,.1042),(.0170,.0054,.0074)),.007)
    d=smax(d,-ell(p,(0,1.5530,.1130),(.0170,.0038,.0080)),.007)
    e=ell(m,(.0805,1.617,.006),(.0085,.029,.0170)); e=smax(e,-ell(m,(.091,1.62,.011),(.009,.018,.009)),.004)
    return smin(d,e,.006)
TY=[.98,1.04,1.10,1.17,1.25,1.33,1.40,1.45,1.48,1.51,1.56]
tw=PI(TY,[.158,.158,.156,.158,.176,.204,.214,.192,.150,.098,.07]);td=PI(TY,[.122,.122,.124,.124,.126,.134,.132,.108,.088,.072,.065])
def tube(p,w,d,cz=0.):
    x=p[...,0]/w;z=(p[...,2]-cz)/d;r=(np.abs(x)**2.3+np.abs(z)**2.3)**(1/2.3);return (r-1)*np.minimum(w,d)
def shell(p):                                        # the outline his clothes hang on
    y=np.clip(p[...,1],.98,1.56);m=mirror(p);d=tube(p,tw(y).astype(np.float32),td(y).astype(np.float32),-.006)
    return smin(d,ell(m,(.086,1.352,.090),(.088,.058,.048)),.022)
def torso(p):
    y=np.clip(p[...,1],.98,1.56);m=mirror(p);d=tube(p,tw(y).astype(np.float32),td(y).astype(np.float32),-.006)
    d=smin(d,ell(m,(.120,1.330,-.070),(.080,.105,.052)),.022)       # back
    d=smin(d,ell(m,(.086,1.352,.088),(.086,.058,.050)),.012)        # chest
    for yy,zz,r in((1.262,.108,.030),(1.212,.107,.029),(1.162,.106,.029)): d=smin(d,ell(m,(.034,yy,zz),(.034,r,.026)),.008)
    d=smax(d,-cap(p,(0,1.39,.150),(0,1.12,.142),.010,.010),.014)
    d=smin(d,cap(m,(.040,1.552,-.022),(.182,1.468,-.012),.034,.034),.030)          # neck to shoulder
    d=smin(d,cap(m,(.020,1.462,.070),(.160,1.476,.026),.0105,.0095),.012)
    d=smax(d,-cap(p,(0,1.44,-.135),(0,1.08,-.128),.010,.010),.024)
    return smax(d,p[...,1]-1.60,.02)
def upper(p):
    m=mirror(p);d=torso(p);d=smin(d,cap(p,(0,1.605,-.004),(0,1.46,-.016),.066,.076),.03)
    d=smin(d,cap(m,(.062,1.582,-.010),(.020,1.470,.056),.0150,.0135),.014);d=smin(d,head(p),.018)
    return smax(d,1.045-p[...,1],.004)
def onface(uy,off):
    th=uy[:,0]/.1;d=np.stack([np.sin(th),0*th,np.cos(th)],1);o=np.stack([0*th,uy[:,1],0*th+.02],1);r=np.full(len(uy),.17)
    for _ in range(60): r-=np.clip(upper((o+d*r[:,None]).astype(np.float32)),-.01,.01)*.8
    return o+d*(r+off)[:,None]
kit.begin(names,onface);faces.onface=onface
def chain(v):
    y=v[:,1]+.35*np.maximum(v[:,2],0)*(v[:,1]>1.45);h=ss(1.50,1.55,y);n=ss(1.44,1.50,y)*(1-h)*ss(.17,.09,np.abs(v[:,0]));c=ss(1.13,1.28,v[:,1]);r=1-h-n;s=ss(1.03,1.12,v[:,1]);return {'head':h,'neck':n,'chest':r*c,'spine':r*(1-c)*s,'hips':r*(1-c)*(1-s)}
v,F=mc(upper,(-.26,1.035,-.17),(.26,1.76,.17),.0028,30000);n0=normals(v,F)
def soft(p): m=mirror(p);d=ell(p,(0,1.640,.020),(.080,.114,.093));return smin(d,ell(p,(0,1.5990,.1150),(.014,.013,.013)),.020)
g=np.stack([soft((v+e_).astype(np.float32))-soft((v-e_).astype(np.float32)) for e_ in np.eye(3)*.002],1);g/=np.linalg.norm(g,axis=1)[:,None]
k_=(.45*ss(1.572,1.600,v[:,1])*ss(.02,.06,v[:,2])*(np.abs(v[:,0])<.080))[:,None];n0=n0*(1-k_)+g*k_;n0/=np.linalg.norm(n0,axis=1)[:,None]
add('skin',v,F,'skin',chain,n0)

full_mc=mc
def mc(f,lo,hi,h,tris=None): return full_mc(f,lo,hi,h,int(tris*.68))      # everything else can be lighter: he is seen from a few metres away

# ---------- drawn on the face ----------
eye=Polygon([(.0165,1.6325),(.0215,1.6358),(.029,1.6372),(.037,1.6367),(.0445,1.6338),(.038,1.6314),(.030,1.6303),(.022,1.6308)])
decal('eye',eye,'white',1,.003,True);decal('iris',Point(.0300,1.6350).buffer(.0056).intersection(eye),'ink',2,.002,True);decal('glint',Point(.0282,1.6356).buffer(.0009),'white',3,.002,True)
decal('lid',Polygon([(.0140,1.6306),(.0205,1.6350),(.029,1.6363),(.038,1.6357),(.0485,1.6322),(.0410,1.6392),(.030,1.6402),(.0200,1.6384)]),'ink',3,.003,True)
decal('lowlid',stroke([(.021,1.6303),(.030,1.6293),(.040,1.6312)],.0010),'line',2,.003,True)
decal('bag',stroke([(.0165,1.6275),(.028,1.6215),(.0420,1.6240)],.0018),'line',2,.003,True)
decal('crease',stroke([(.026,1.6428),(.035,1.6436),(.047,1.6402)],.0009),'line',2,.003,True)
ha=np.random.default_rng(3)
top_=[(.0600-.0520*t,1.6560+.0062*np.sin(np.pi*(.30+.45*t))-.0040*t*t+(.0005 if i%2 else -.0002)+ha.normal(0,.0003)) for i,t in enumerate(np.linspace(0,1,15))]   # bushy: a ragged upper edge
decal('brow',Polygon([(.0085,1.6442),(.020,1.6474),(.034,1.6510),(.047,1.6528),(.0610,1.6540)]+top_).buffer(0),'hair',2,.003,True)
decal('frown',stroke([(.0048,1.6475),(.0060,1.6560)],.0015),'line',2,.003,True);decal('fore',stroke([(-.026,1.6700),(0,1.6712),(.027,1.6698)],.0016),'line',2)
decal('fold',stroke([(.0215,1.5985),(.0295,1.5900),(.0335,1.5790)],.0020),'line',2,.003,True)
decal('crow',stroke([(.050,1.6350),(.0565,1.6385)],.0011),'line',2,.003,True);decal('crow',stroke([(.0505,1.6315),(.0585,1.6290)],.0011),'line',2,.003,True)
decal('fold',stroke([(.0480,1.6150),(.0560,1.6060),(.0600,1.5950)],.0015),'line',2,.003,True)
decal('noseline',stroke([(.0090,1.6235),(.0030,1.6260),(-.0050,1.6240)],.0016),'scar',3,.002)                       # where it broke
decal('nostril',stroke([(.0055,1.5905),(.0120,1.5912)],.0018),'line',2,.002,True);decal('noseline',stroke([(.0225,1.6010),(.0245,1.5965),(.0215,1.5920)],.0011),'line',2,.002,True)
decal('mouth',stroke([(-.0225,1.5668),(-.0125,1.5664),(-.004,1.5671),(0,1.5665),(.004,1.5671),(.0125,1.5664),(.0230,1.5672)],.0023),'ink',5)
decal('lip',stroke([(-.0110,1.5572),(0,1.5560),(.0110,1.5572)],.0013),'line',4)
decal('scar',stroke([(.0480,1.6760),(.0400,1.6560),(.0355,1.6430)],.0034),'scar',4,.003);decal('scar',stroke([(.0345,1.6275),(.0360,1.6120),(.0420,1.5985)],.0036),'scar',4,.003)   # a blade crossed his left eye

# ---------- beard, headband ----------
hr=kit.hr=np.random.default_rng(5)
def beardline(u): a=np.abs(u);return np.interp(a,[0,.022,.030,.045,.070,.095,.112],[1.5530,1.5535,1.5640,1.5700,1.5800,1.6060,1.6360])        # upper edge of the beard
def beardbase(p):
    u=np.arctan2(p[...,0],p[...,2]-.02)*.1;y=p[...,1];d=upper(p);f=.0062+.0022*np.sin(u*300)*np.sin(y*260);e=(y-beardline(u)).astype(np.float32)
    return np.maximum.reduce([d-f*ss(.0,-.012,e)-.0006,-d-.003,e,1.532-y+.55*np.maximum(.105-p[...,2],0)*(np.abs(u)<.1),np.abs(u)-.112,.012-p[...,2]]).astype(np.float32)
v,F=mc(beardbase,(-.10,1.48,0.),(.10,1.66,.13),.0022,9000);add('soul',v,F,'beard',one('head'));parts[-1]['root']=v
B={0:[],1:[]};R={0:[],1:[]}
def tuft(u,y,l,w,out,side=0.,grey=.0,curl=0.):
    b=onface(np.array([[u,y]]),-.002)[0];th=u/.1;o=np.array([np.sin(th),0,np.cos(th)]);t=np.array([np.cos(th),0,-np.sin(th)])
    a=b+o*(.006+out*l*.4)+np.array([0,-l*.38,0])+t*side*l*.3;c=b+o*(.004+out*l*.45)+np.array([0,-l*.78,0])+t*side*l*.7;e=b+o*(out*l*.30-curl*l*.3)+np.array([0,-l,0])+t*side*l
    q=int(hr.uniform()<grey);v_,f_=lock([b,a,c,e],w,.55,9,5);B[q].append((v_,f_));R[q].append(np.tile(b,(len(v_),1)))
for row,(dy,ls,wd) in enumerate(((.030,1.0,.0078),(.019,.90,.0074),(.008,.72,.0066),(.001,.50,.0054))):
    n=[17,19,21,23][row]
    for i in range(n):
        u=(i/(n-1)*2-1)*.100+hr.normal(0,.0015);yy=float(beardline(np.array([u]))[0])-dy*(1-.45*ss(.05,.10,abs(u)))-.002
        if yy<1.534: yy=1.534+hr.uniform(0,.004)
        l=float(np.interp(abs(u),[0,.02,.045,.07,.10],[.056,.050,.040,.034,.028]))*ls*hr.uniform(.85,1.15);tuft(u,yy,l,wd*np.interp(abs(u),[0,.06,.10],[1,.9,.62]),.62-.20*row/3,side=-np.sign(u)*.22 if abs(u)<.03 else np.sign(u)*.05,curl=.4)
for s in(1,-1):                 # two grey streaks beside the chin
    for dy,l in((.004,.050),(.010,.044),(.016,.038)): tuft(s*(.0225+.15*dy),1.5490-dy*.6,l,.0050,.70,side=s*.10,grey=1.,curl=.3)
for s in(1,-1):                 # moustache, sweeping down past the corners of his mouth
    for i in range(9):
        t=i/8;u=s*(.0035+.0235*t);b=onface(np.array([[u,1.5860-.0085*t**1.5]]),-.001)[0];th=u/.1;o=np.array([np.sin(th),0,np.cos(th)]);l=.016+.020*t;dx=s*(.55-.25*t)
        pts=[b,b+o*.0055+np.array([dx*l*.45,-l*.30,0]),b+o*.0050+np.array([dx*l*.85,-l*.68,-.001]),b+o*.0015+np.array([dx*l*.95,-l,-.003])];q=0;v_,f_=lock(pts,.0042+.0012*t,.6,8,5);B[q].append((v_,f_));R[q].append(np.tile(b,(len(v_),1)))
for q,mt in((0,'beard'),(1,'grey')):
    if B[q]: many('soul',B[q],mt,one('head'));parts[-1]['root']=np.vstack(R[q])
for q in range(140):            # shadow of shaved hair
    pass
H=hairs(420,lambda:(hr.uniform(-.17,.17),hr.uniform(1.640,1.700)),lambda u,y:-np.pi/2,lambda u:.0024,.00050,lambda u,y:float(ss(.070,.095,abs(u))*ss(1.70,1.66,y)))
v,F,uy_,off_=hairmesh(H);add('stubbles',v,F,'beard',one('head'));parts[-1].update(uy=uy_,off=off_)
def band(p,gap=0.):
    y=p[...,1]-1.6880-.10*(p[...,2]-.02)*-.35;d=ell(p,(0,1.668,.012),(.0775,.079,.094));d=smin(d,ell(p,(0,1.612,.046),(.0650,.074,.0625)),.03)
    r=.0012*np.sin(np.arctan2(p[...,0],p[...,2])*7+y*220);return np.maximum(np.abs(d-.0035-r)-.0034,np.abs(y+.004*np.sin(np.arctan2(p[...,0],p[...,2])*2))-.0125).astype(np.float32)
v,F=mc(band,(-.1,1.65,-.12),(.1,1.73,.13),.0024,6000);add('band',v,F,'band',one('head'))
knot=np.array([0,1.678,-.090]);v,F=mc(lambda p:smin(ell(p,knot,(.017,.013,.010)),ell(mirror(p),(.016,1.680,-.090),(.011,.009,.007)),.004),knot-.04,knot+.04,.0022,900);add('bandknot',v,F,'band',one('head'))
hb=lambda v:(lambda a,b:{'head':1-a,'hair1':a*(1-b),'hair2':a*b})(ss(1.672,1.630,v[:,1]),ss(1.58,1.50,v[:,1]))
many('bandtails',[lock([knot,knot+[.02*s,-.035,-.020],knot+[.030*s,-.100,-.030],knot+[.026*s+.01,-.165-.02*s,-.034],knot+[.040*s,-.215-.03*s,-.030]],.0105,.22,15,6) for s in(1,-1)],'band',hb)

# ---------- arms: bare, with the muscles drawn in ----------
def axes(k): return P['upperarm'+k],P['forearm'+k],P['hand'+k]
GR={}
for s,k in((1,'L'),(-1,'R')):
    S,E_,H=axes(k);D=(E_-S)/np.linalg.norm(E_-S);U=(H-E_)/np.linalg.norm(H-E_);out=np.array([s*abs(D[1]),abs(D[0]),0]);fz=np.array([0,0,1.])
    def arm(p):
        d=smin(ell(p,S+D*.030+out*.004,(.074,.082,.076)),cap(p,S+D*.06,E_,.058,.046),.025)
        d=smin(d,ell(p,S+D*.165+fz*.022,(.046,.080,.044)),.012);d=smin(d,ell(p,S+D*.150-fz*.026+out*.006,(.046,.090,.040)),.012)
        d=smin(d,cap(p,E_,E_+U*.12,.048,.050),.02);d=smin(d,ell(p,E_+U*.075+np.array([s*.012,0,.008]),(.045,.085,.048)),.02);return smin(d,cap(p,E_+U*.10,H,.043,.032),.02)
    armw=lambda v,k=k,E_=E_,U=U,S=S,D=D:(lambda f,t:{'shoulder'+k:.45*t*(1-f),'upperarm'+k:(1-f)*(1-.45*t),'forearm'+k:f})(ss(-.055,.035,(v-E_)@U),ss(.02,-.07,(v-S)@D))
    v,F=mc(arm,np.minimum(S,H)-.10,np.maximum(S,H)+.09,.0034,9000);add('arm'+k,v,F,'skin',armw)
    def apj(uv,off,S=S,D=D,out=out,arm=arm): a=uv[:,1]/.07;o=S+np.outer(uv[:,0],D);return march(arm,o,np.outer(np.cos(a),out)+np.outer(np.sin(a),fz),.12,off)
    sc=lambda q,S=S,D=D:S+np.outer((q-S)@D,D)
    pen('fold',[([(.085,.02),(.112,.055),(.105,.090)],.0036),([(.090,-.010),(.118,-.040),(.108,-.075)],.0036),([(.115,.062),(.170,.052),(.225,.066)],.0032),([(.235,.075),(.262,.100),(.268,.130)],.0030),([(.120,-.050),(.180,-.060),(.220,-.080)],.0030)],'line',apj,armw,.0012,centre=sc)
    if k=='R': pen('fold',[([(.13,.004),(.165,.024),(.205,.030)],.0052)],'scar',apj,armw,.0016,centre=sc)
    fw=one('forearm'+k)
    def wrap(p):
        q=p-(E_+U*.070).astype(np.float32);t=q@U.astype(np.float32);x=q-t[...,None]*U.astype(np.float32);r=np.linalg.norm(x-np.array([s*.006,0,.004],np.float32)*ss(.10,.0,t)[...,None],axis=-1);a=np.arctan2(x[...,2],x[...,0])
        sp=((t/.024+a/(2*np.pi)*s+.18*np.sin(a*2))%1.);R=np.interp(t,[0,.06,.13,.20],[.0600,.0575,.0480,.0400])+.0034*sp;return np.maximum(np.maximum((r-R)*.8,-t),t-.180).astype(np.float32)
    v,F=mc(wrap,np.minimum(E_,H)-.08,np.maximum(E_,H)+.07,.0028,5200);add('armwrap'+k,v,F,'wrap',fw)
    def splint(p,part=0):
        q=p-(E_+U*.070).astype(np.float32);t=q@U.astype(np.float32);x=q-t[...,None]*U.astype(np.float32);r=np.linalg.norm(x-np.array([s*.006,0,.004],np.float32)*ss(.10,.0,t)[...,None],axis=-1);a=np.arctan2(x[...,2],x[...,0]*s);R=np.interp(t,[0,.06,.13,.20],[.0660,.0630,.0535,.0450])
        if part==1: return np.maximum(np.abs(r-R-.003)-.0036,np.minimum(np.abs(t-.030),np.abs(t-.132))-.0060).astype(np.float32)
        k_=np.round(np.clip(a/.50,-2,2))*.50
        if part==2: return (np.sqrt((r-R-.004)**2+((a-k_)*R)**2+(((t-.080+.020)%.040)-.020)**2)-.0058+9*(np.abs(t-.080)>.045)).astype(np.float32)
        return np.maximum.reduce([np.abs(r-R)-.0044,np.abs(a-k_)*R-.0120,np.abs(t-.080)-.072+.010*np.abs(k_)]).astype(np.float32)
    lo,hi=np.minimum(E_,H)-.09,np.maximum(E_,H)+.08
    v,F=mc(splint,lo,hi,.0026,5200);add('splint'+k,v,F,'iron',fw);v,F=mc(lambda p:splint(p,1),lo,hi,.0026,2800);add('splintcord'+k,v,F,'cord',fw);v,F=mc(lambda p:splint(p,2),lo,hi,.0024,3000);add('splintstud'+k,v,F,'stud',fw)
    _,U_,q_,Zf,mid=fist(k);G=lambda a,b,c:H+(U*a+q_*b+Zf*c)*HS
    def hand(p):
        Mh=np.array([U,q_,Zf]);h=HS;d=rbox(p,G(.048,.004,.0),(.042*h,.0145*h,.040*h),.013*h,Mh);d=smin(d,cap(p,G(-.02,0,0),G(.02,.002,.0),.0285*h,.027*h),.02);d=smin(d,ell(p,G(.040,.016,.024),(.018*h,.018*h,.016*h)),.012)
        fg=None
        for c,l,r in((.0305,1.,.0106),(.0105,1.07,.0110),(-.0095,1.02,.0105),(-.0285,.88,.0095)):
            pts=[G(.082,.001,c),G(.082+.032*l,.011,c*.97),G(.082+.026*l,.034,c*.94),G(.082-.006,.0385,c*.92)];r=r*h
            f=np.minimum.reduce([cap(p,pts[0],pts[1],r*1.05,r),cap(p,pts[1],pts[2],r,r*.95),cap(p,pts[2],pts[3],r*.95,r*.82)]);fg=f if fg is None else smin(fg,f,.0025)
        d=smin(d,fg,.006);th=np.minimum(cap(p,G(.022,.010,.030),G(.056,.034,.044),.0140*h,.0116*h),cap(p,G(.056,.034,.044),G(.090,.047,.026),.0112*h,.0095*h));return smin(d,th,.007)
    c=G(.06,.02,0);v,F=mc(hand,c-.115,c+.115,.0024,5200);add('hand'+k,v,F,'skin',lambda v,k=k,H=H,U=U:(lambda t:{'forearm'+k:1-t,'hand'+k:t})(ss(-.012,.012,(v-H)@U)))
    GR[k]=dict(o=mid.tolist(),z=Zf.tolist(),u=U.tolist(),q=q_.tolist())

# ---------- torso: drawn muscles, belly wrap, open vest ----------
tpj=around(torso,R=.17,z0=-.006);kchain=lambda v:(lambda c:{'chest':c,'spine':1-c})(ss(1.12,1.24,v[:,1]))
M=[([(.010,1.300),(.055,1.292),(.105,1.306),(.135,1.340)],.0050),([(.0,1.415),(.002,1.36),(0,1.300)],.0042),([(.022,1.462),(.060,1.454),(.100,1.462)],.0034),
   ([(.004,1.284),(.002,1.25),(.003,1.222)],.0032),([(.052,1.284),(.058,1.25),(.052,1.222)],.0030),([(.008,1.238),(.030,1.234),(.050,1.240)],.0034),([(.085,1.290),(.100,1.265),(.106,1.235)],.0030),([(.110,1.300),(.124,1.280),(.128,1.255)],.0028)]
pen('fold',M+[([(-u,y) for u,y in p_],w) for p_,w in M if p_[0][0]>.003],'line',tpj,kchain,.0014)
pen('fold',[([(-.095,1.405),(-.050,1.370),(-.015,1.330)],.0060),([(.060,1.400),(.080,1.375),(.105,1.360)],.0045)],'scar',tpj,kchain,.0018)
bwt=lambda v:(lambda c:{'chest':c*.35,'spine':.65*c+.6*(1-c),'hips':.4*(1-c)})(ss(1.10,1.22,v[:,1]))
def belly(p):
    y=p[...,1];a=np.arctan2(p[...,0],p[...,2]);d=smin(shell(p),ell(p,(0,1.15,.030),(.120,.080,.100)),.03);sp=((y/.030+a/(2*np.pi)+.12*np.sin(a*2+1))%1.);return np.maximum(np.abs(d-.004-.0040*sp)-.0045,np.abs(y-1.138-.010*np.sin(a+.8))-.066).astype(np.float32)
v,F=mc(belly,(-.21,1.05,-.17),(.21,1.23,.18),.0032,11000);add('belly',v,F,'under',bwt)
S=P['upperarmL'];Da=(P['forearmL']-S)/np.linalg.norm(P['forearmL']-S)
VF=[([(.245,1.150),(.225,1.225),(.215,1.300)],1.),([(.175,1.130),(.168,1.190),(.172,1.250)],.8)];VB=[([(.330,1.130),(.350,1.230),(.385,1.330)],1.),([(.440,1.120),(.455,1.200),(.480,1.290)],.9),([(.265,1.350),(.310,1.310),(.370,1.300)],.9)];VL=VF+mirror2(VF)+VB+mirror2(VB)
def vsolid(p): return smin(shell(p)-.0095,cap(mirror(p),(.045,1.530,-.026),(.170,1.462,-.012),.046,.044),.026)-crease(p,VL,.17)*.8
def vest(p,trim=False):
    m=mirror(p);x=m[...,0];y=p[...,1];a=np.arctan2(p[...,0],p[...,2]);front=np.where(p[...,2]>-.02,np.interp(y,[1.06,1.25,1.40,1.50,1.56],[.128,.122,.108,.088,.080])-x,-9.).astype(np.float32)
    hole=.090-np.linalg.norm(m-(S+np.array([.012,-.020,0])).astype(np.float32),axis=-1);hole=np.maximum(hole,.080-np.linalg.norm(np.stack([m[...,1]-1.375,m[...,2]],-1),axis=-1)-9.*(m[...,0]<.16));neck=np.maximum(-(cap(p,(0,1.66,.004),(0,1.500,-.016),.094,.094)),y-1.522-.30*np.maximum(-p[...,2],0))
    hem=1.075+.010*np.sin(a*3)+.022*np.clip(1-np.abs(a-2.2)/.12,0,1)+.028*np.clip(1-np.abs(a+1.3)/.10,0,1)-y;d=vsolid(p);k=np.maximum.reduce([front,hole,neck,hem]).astype(np.float32)
    if trim: return np.maximum.reduce([np.abs(d-.0036)-.0070,np.abs(k+.007)-.0070]).astype(np.float32)
    return np.maximum(np.maximum(d-.0072,-d),k).astype(np.float32)
vw=lambda v:(lambda c,h:{'chest':c*(1-h),'spine':1-c,'shoulderL':c*h*(v[:,0]>0),'shoulderR':c*h*(v[:,0]<=0)})(ss(1.12,1.24,v[:,1]),.50*ss(.10,.20,np.abs(v[:,0]))*ss(1.34,1.44,v[:,1]))
v,F=mc(vest,(-.27,1.05,-.20),(.27,1.60,.20),.0034,20000);add('coat',v,F,'coat',vw);v,F=mc(lambda p:vest(p,True),(-.27,1.05,-.20),(.27,1.60,.20),.0027,13000);add('coattrim',v,F,'lining',vw)
vpj=around(lambda p:vsolid(p)-.0072,z0=-.006);pen('cd_coatfold',[(pts,.0048*kk) for pts,kk in VL],'inkline',vpj,vw,.0018)
# prayer beads, one for every man he has beaten
L=[];rb=.0165
ring=np.array([(.0,1.392,.158),(.055,1.404,.160),(.100,1.440,.128),(.118,1.492,.070),(.108,1.522,.006),(.070,1.522,-.058),(0,1.512,-.084)]);ring=np.vstack([ring,(ring[1:-1]*[-1,1,1])[::-1]]);t_=np.linspace(0,1,len(ring)+1);cs=CubicSpline(t_,np.vstack([ring,ring[:1]]),bc_type='periodic');q=cs(np.linspace(0,1,2000));l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))];nb=int(l[-1]/(2*rb*.98));C_=np.array([[np.interp(i/nb*l[-1],l,q[:,j]) for j in range(3)] for i in range(nb)])
def beads(p):
    d=np.full(p.shape[:-1],9.,np.float32)
    for i,c in enumerate(C_): d=np.minimum(d,np.linalg.norm(p-c.astype(np.float32),axis=-1)-(rb if i else rb*1.35))
    return d
v,F=mc(beads,(-.15,1.36,-.12),(.15,1.56,.20),.0028,nb*340);add('beads',v,F,'bead',lambda v:(lambda n:{'chest':1-n,'neck':n})(.25*ss(1.46,1.52,v[:,1])))

# ---------- shoulder guards: three thick iron plates with studs, on both arms ----------
S=np.array([.232,1.438,-.004]);D=np.array([.150,-.215,0]);D/=np.linalg.norm(D);O=np.array([abs(D[1]),abs(D[0]),0]);LF=.0890;RR=.118;NP=4;HT=.050
def plates(p,part=0):
    q=p-S.astype(np.float32);t=q@D.astype(np.float32);o=q@O.astype(np.float32);z=q[...,2];res=np.full(t.shape,9.,np.float32)
    for i in range(NP):
        c=-.050+i*HT;lift=LF+.0040*i;hw=.084+.0055*i;cy_=np.hypot(o-(lift-RR)-.14*(t-c),z)-RR;a=np.arctan2(z,o-(lift-RR))*RR;dent=.006*np.exp(-((a+.035)**2+(t-.045)**2)/.0005)
        if part==0: d=np.maximum.reduce([np.abs(cy_+dent)-.0056,np.abs(t-c)-HT*.59,np.abs(a)-hw])
        elif part==1: d=np.maximum(np.abs(cy_+dent)-.0076,np.minimum(np.maximum(np.abs(t-c-HT*.53)-.0036,np.abs(a)-hw-.001),np.maximum(np.abs(np.abs(a)-hw)-.0036,np.abs(t-c)-HT*.59)))
        elif part==2: g=((a+.0145)%.029)-.0145;d=np.sqrt((cy_-.006)**2+g**2+(t-c-HT*.20)**2)-.0072;d=np.where(np.abs(a)<hw-.008,d,9.)
        else: g=((a+hw)%.042)-.021;d=np.maximum(np.maximum(np.abs(cy_-.0055)-.0034,np.abs(np.abs(g)-.0036)-.0024),np.maximum(np.abs(t-c+HT*.22)-.0120,np.abs(a)-hw+.010))
        res=np.minimum(res,d)
    return res.astype(np.float32)
c=S+D*.06+O*.05;sw=lambda n:(lambda v:{n:ss(.125,.170,np.abs(v[:,0])),'chest':1-ss(.125,.170,np.abs(v[:,0]))})
for nm,mt,part,h,t in(('sode','armor',0,.0034,9000),('soderim','trim',1,.0030,8000),('sodestud','stud',2,.0026,6000),('sodelace','cord',3,.0026,6000)):
    v,F=mc(lambda p:plates(p,part),c-.22,c+.22,h,t);add(nm,v,F,mt,sw('sode'));add(nm+'R',v*[-1,1,1],F[:,::-1],mt,sw('sodeR'))
L=[lock([S+D*-.060+O*.084+np.array([0,0,zz]),np.array([.140,1.515,zz*.9]),np.array([.085,1.535,zz*.6])],.0062,.8,9,6) for zz in(.050,-.060)]
many('cords',L,'cord',sw('sode'));many('cordsR',[(v_*[-1,1,1],f_[:,::-1]) for v_,f_ in L],'cord',sw('sodeR'))

# ---------- wide trousers tied into iron shin guards ----------
def pants(p):
    m=mirror(p);T,K,A_=P['thighL'],P['shinL'],P['foot'+'L'];m1=K+(A_-K)*.40
    q=(m-T.astype(np.float32));ax=(K-T)/np.linalg.norm(K-T);t=q@ax.astype(np.float32);a=np.arctan2(m[...,2]-T[2],m[...,0]-.12)
    d=cap(m,T+[.004,.01,-.004],K+[.006,.02,-.004],.122,.112);d=smin(d,cap(m,K+[.006,.02,-.004],m1+[0,.02,-.006],.112,.082),.03);d=smin(d,tube(p,np.float32(.166),np.float32(.130),-.004)+9*np.maximum(np.abs(p[...,1]-1.0)-.09,0),.035)
    f=.0065*np.abs(np.sin(a*3.2+1.2*np.sin(p[...,1]*9)+.4))*ss(1.02,.86,p[...,1])+.0055*np.sin(p[...,1]*70+a*2)*np.exp(-((p[...,1]-.375)/.05)**2)
    d=d+f;d=smax(d,.004-np.abs(p[...,0])-.02*ss(.70,.86,p[...,1]),.012);return np.maximum(d,p[...,1]-1.07).astype(np.float32)
def legw(v,low=.62,high=.42):
    y=v[:,1];leg=ss(1.0,.80,y);wd=.004+.060*ss(.66,.90,y);side=ss(-1,1,v[:,0]/wd);sh=ss(low,high,y);return {'hips':1-leg,'thighL':leg*side*(1-sh),'thighR':leg*(1-side)*(1-sh),'shinL':leg*side*sh,'shinR':leg*(1-side)*sh}
v,F=mc(pants,(-.32,.33,-.20),(.32,1.08,.20),.0044,30000);add('hakama',v,F,'hakama',legw)
for s,k in((1,'L'),(-1,'R')):
    T,K=P['thigh'+k],P['shin'+k];ax=(K-T)/np.linalg.norm(K-T);ol=np.cross(ax,[0,0,1.]);ol*=np.sign(ol[0]*s);fz=np.cross(ol,ax);fz*=np.sign(fz[2])
    lpj=lambda uv,off,T=T,ax=ax,ol=ol,fz=fz:march(pants,T+np.outer(uv[:,1],ax),np.outer(np.cos(uv[:,0]/.10),ol)+np.outer(np.sin(uv[:,0]/.10),fz),.20,off)
    lc=lambda q,T=T,ax=ax:T+np.outer((q-T)@ax,ax)
    pen('cd_pleat',[([(.05,.05),(.07,.20),(.09,.36)],.0052),([(.13,.12),(.15,.26),(.13,.40)],.0050),([(.205,.10),(.19,.24),(.20,.38)],.0044),([(-.02,.06),(-.03,.22),(.0,.40)],.0050),([(-.10,.10),(-.12,.26),(-.10,.40)],.0048),([(.06,.42),(.10,.455),(.15,.45)],.0056),([(.17,.47),(.12,.500),(.06,.49)],.0050)],'inkline',lpj,legw,.0022,centre=lc)

# ---------- armour skirt, rope belt, and the crest he still wears ----------
hipw=PI([.70,.86,1.00,1.10],[.232,.214,.190,.174]);hipd=PI([.70,.86,1.00,1.10],[.196,.180,.158,.146])
CEN=np.radians([-154,-100,-46,46,100,154]);WID=np.array([.075,.070,.060,.060,.070,.075])
def skirt(p,part=0):
    y=p[...,1];yc=np.clip(y,.70,1.10);a=np.arctan2(p[...,0]/1.2,p[...,2]);base=tube(p,hipw(yc).astype(np.float32),hipd(yc).astype(np.float32),-.004);res=np.full(y.shape,9.,np.float32)
    for c,w in zip(CEN,WID):
        g=((a-c+np.pi)%(2*np.pi)-np.pi)*.20;nr=5;h=.058;low=1.045-nr*h
        i=np.clip(np.floor((1.045-y)/h),0,nr-1);f=(1.045-y)/h-i;lift=base+.0070-.010*f;inside=np.maximum(np.maximum(low-y,y-1.050),np.abs(g)-w-.004*i)
        if part==0: d=np.maximum(np.abs(lift)-.0052,inside)
        elif part==1: d=np.maximum(np.abs(lift)-.0070,np.minimum(np.maximum(np.abs(f-.93)*h-.0040,inside),np.maximum(np.abs(np.abs(g)-w-.004*i+.003)-.0032,np.maximum(low-y,y-1.050))))
        else: q=((g+.0125)%.025)-.0125;d=np.maximum(np.maximum(np.abs(lift-.0050)-.0032,np.abs(np.abs(q)-.0030)-.0020),np.maximum(np.abs(f-.45)*h-.0130,np.maximum(np.abs(g)-w+.008,np.maximum(low-y,y-1.045))))
        res=np.minimum(res,d)
    return res.astype(np.float32)
def skw(v): y=v[:,1];leg=.90*ss(1.03,.86,y);side=ss(-.05,.05,v[:,0]);return {'hips':1-leg,'thighL':leg*side,'thighR':leg*(1-side)}
for nm,mt,part,h,t in(('skirt','armor',0,.0038,22000),('skirtrim','trim',1,.0034,16000),('skirtlace','cord',2,.0030,20000)):
    v,F=mc(lambda p:skirt(p,part),(-.29,.73,-.24),(.29,1.07,.24),h,t);add(nm,v,F,mt,skw)
def rope(p):
    y=p[...,1];a=np.arctan2(p[...,0]/1.2,p[...,2]);d=tube(p,np.float32(.176),np.float32(.146),-.004)-.012;yy=y-1.072+.006*np.sin(a*2+.6);r=np.hypot(d,yy);b=np.arctan2(yy,d);return ((r-.0245-.0045*np.abs(np.sin((b+a*13)*1.5)))*.7).astype(np.float32)
v,F=mc(rope,(-.24,1.02,-.20),(.24,1.12,.20),.0032,14000);add('rope',v,F,'straw',lambda v:{'hips':np.full(len(v),.8),'spine':np.full(len(v),.2)})
K0=np.array([-.108,1.070,.158])
def rknot(p):
    d=smin(ell(p,K0,(.034,.026,.026)),ell(p,K0+[.026,.010,.002],(.022,.018,.020)),.006);d=d+.0030*np.sin((p[...,0]+p[...,1])*330)
    for dx,l in((-.020,.150),(.016,.185)):
        e=K0+[dx*1.6,-l,.020];d=np.minimum(d,cap(p,K0,e,.0115,.0125)+.0022*np.sin(p[...,1]*420+p[...,0]*300));d=np.minimum(d,cap(p,e,e+[0,-.052,.002],.0105,.0200)+.0026*np.sin(np.arctan2(p[...,0]-e[0],p[...,2]-e[2])*7))
    return d.astype(np.float32)
v,F=mc(rknot,K0+[-.09,-.27,-.05],K0+[.09,.05,.08],.0030,8000);add('bow',v,F,'straw',one('bow'))
def apron(p,trim=False):
    y=p[...,1];x=p[...,0];yc=np.clip(y,.62,1.08);z0=np.interp(yc,[.62,.80,.95,1.02,1.08],[.196,.188,.176,.162,.150])-.35*x*x/.16+.004*np.sin(x*70+y*8);w=.066+.012*ss(1.0,.65,yc);hem=.625+.008*np.sin(x*60)+.030*np.clip(1-np.abs(x-.030)/.010,0,1)
    k=np.maximum.reduce([np.abs(x)-w,hem-y,y-1.075]);d=np.abs(p[...,2]-z0)
    return np.maximum(d-(.0058 if trim else .0040),np.abs(k+.006)-.006 if trim else k).astype(np.float32)
def apw(v): y=v[:,1];leg=.80*ss(1.02,.74,y);side=ss(-.075,.075,v[:,0]);return {'hips':1-leg,'thighL':leg*side,'thighR':leg*(1-side)}
v,F=mc(apron,(-.10,.60,.10),(.10,1.09,.22),.0036,5200);add('apron',v,F,'coat',apw);v,F=mc(lambda p:apron(p,True),(-.10,.60,.10),(.10,1.09,.22),.0030,4000);add('aprontrim',v,F,'lining',apw)
cy=.850;wide_=lambda uv,off:march(lambda p:apron(p),np.stack([uv[:,0],uv[:,1],0*uv[:,0]],1),np.tile([0,0,1.],(len(uv),1)),.30,off)
crest=unary_union([Point(0,cy).buffer(.0520,64).difference(Point(0,cy).buffer(.0440,64)),Point(-.005,cy).buffer(.0320,48).difference(Point(.0115,cy+.005).buffer(.0272,48)),sbox(.005,cy-.0285,.0115,cy+.0285)])
for g in crest.geoms: patch('cd_crest',g,'crest',wide_,apw,.0016,.007,centre=lambda q:q-np.array([0,0,1.]))

# ---------- shins and feet ----------
for s,k in((1,'L'),(-1,'R')):
    K,A_=P['shin'+k],P['foot'+k];U=(A_-K)/np.linalg.norm(A_-K);yaw=s*np.radians(13);f=np.array([np.sin(yaw),0,np.cos(yaw)]);sd=np.array([np.cos(yaw),0,-np.sin(yaw)]);FS=1.10
    ab=lambda p:(lambda q,t:(t,q-t[...,None]*U.astype(np.float32)))((p-K.astype(np.float32)),(p-K.astype(np.float32))@U.astype(np.float32))
    def shin(p):
        t,x=ab(p);r=np.hypot(x[...,0],x[...,2]+.010*np.sin(np.clip((t-.04)/.36,0,1)*np.pi));a=np.arctan2(x[...,2],x[...,0]);sp=((t/.032+a/(2*np.pi)*s+.22*np.sin(a*2+.6))%1.);R=np.interp(t,[.12,.20,.30,.40,.46],[.070,.0660,.0560,.0480,.050])+.0042*sp
        return np.maximum(np.maximum((r-R)*.8,.12-t),t-.435).astype(np.float32)
    sw_=lambda v,k=k:(lambda t:{'shin'+k:1-t,'foot'+k:t})(ss(.10,.065,v[:,1]))
    v,F=mc(shin,np.minimum(K,A_)-.10,np.maximum(K,A_)+.10,.0034,6500);add('shinwrap'+k,v,F,'wrap',sw_)
    def guard(p,part=0):
        t,x=ab(p);r=np.hypot(x[...,0],x[...,2]);a=np.arctan2(x[...,0],x[...,2]);R=np.interp(t,[.10,.20,.30,.40],[.094,.082,.072,.066]);k_=np.round(np.clip(a/.40,-2,2))*.40
        if part==1: return np.maximum(np.abs(r-R-.004)-.0040,np.minimum(np.abs(t-.185),np.abs(t-.335))-.0070).astype(np.float32)
        if part==2: return (np.sqrt((r-R-.004)**2+((a-k_)*R)**2+((t-.26+.028)%.056-.028)**2)-.0066+9*(np.abs(t-.26)>.10)).astype(np.float32)
        return np.maximum.reduce([np.abs(r-R)-.0052,np.abs(a-k_)*R-.0140,np.abs(t-.260)-.120+.014*np.abs(k_)]).astype(np.float32)
    lo,hi=np.minimum(K,A_)-.12,np.maximum(K,A_)+.12
    for nm,mt,part,h,t in(('shinguard','iron',0,.0032,5200),('shincord','cord',1,.0030,3600),('shinstud','stud',2,.0028,3600)): v,F=mc(lambda p:guard(p,part),lo,hi,h,t);add(nm+k,v,F,mt,one('shin'+k))
    kc=K+np.array([0,.005,.122])
    def knee(p,rim=False):
        q=p-kc.astype(np.float32);r=np.hypot(q[...,0],q[...,1]*.92);z=q[...,2]+r*r*4.2-.010
        return np.maximum(np.abs(z)-(.0080 if rim else .0058),np.abs(r-.0560)-.0050 if rim else r-.0590).astype(np.float32)
    kw=lambda v,k=k:{'thigh'+k:np.full(len(v),.5),'shin'+k:np.full(len(v),.5)}
    v,F=mc(knee,kc-.08,kc+.08,.0032,1800);add('knee'+k,v,F,'iron',kw);v,F=mc(lambda p:knee(p,True),kc-.08,kc+.08,.0028,2200);add('kneerim'+k,v,F,'trim',kw);v,F=mc(lambda p:np.linalg.norm(p-(kc+[0,0,.012]).astype(np.float32),axis=-1)-.0125,kc-.03,kc+.04,.003,400);add('kneestud'+k,v,F,'stud',kw)
    B_=np.array([A_[0],0,A_[2]]);Q=lambda a,b,c:B_+(f*a+sd*c*s)*FS+np.array([0,b,0])
    def foot(p):
        d=smin(ell(p,Q(-.028,.046,0),(.034,.030,.037)),cap(p,Q(-.01,.074,0),Q(.085,.046,-.004),.038,.027),.03);d=smin(d,cap(p,Q(.08,.040,.018),Q(.118,.036,.014),.022,.019),.02);d=smin(d,cap(p,Q(.08,.041,-.018),Q(.125,.037,-.018),.024,.019),.02)
        for i,(c,l) in enumerate(((-.024,.158),(-.004,.150),(.010,.143),(.023,.133),(.035,.121))): d=smin(d,cap(p,Q(.105,.036,c*.95),Q(l,.031,c),.0128-.0012*(i>0)-.0005*i,.0117-.0018*(i>0)-.0005*i),.005)
        return np.maximum(d,.023-p[...,1])
    c=Q(.05,.06,0);v,F=mc(foot,c-np.array([.12,.05,.15]),c+np.array([.12,.08,.15]),.0030,3600);add('foot'+k,v,F,'skin',one('foot'+k))
    def sole(p):
        q=p-B_.astype(np.float32);a=q@f.astype(np.float32)/FS;c=(q@sd.astype(np.float32))*s/FS;w=np.interp(a,[-.07,-.03,.03,.10,.15,.18],[.026,.037,.038,.050,.044,.020]);e=np.maximum(np.abs(c-.003)-w,np.abs(a-.052)-.120)*FS;return smax(e+.0012*np.sin(a*330),np.abs(p[...,1]-.0135)-.0125,.006).astype(np.float32)
    v,F=mc(sole,c-np.array([.12,.07,.17]),c+np.array([.12,.0,.17]),.0032,2600);add('sole'+k,v,F,'straw',one('foot'+k));L=[]
    def strap(pts,w=.0078):
        q=[]
        for a in pts:
            a=np.array(a,float);o=np.array([0,.045,0])+B_+f*np.clip((a-B_)@f,-.03,.12);dr=a-o;dr/=np.linalg.norm(dr);r=.11
            for _ in range(40): r-=float(np.minimum(foot((o+dr*r).astype(np.float32)[None]),shin((o+dr*r).astype(np.float32)[None]))[0])*.8
            q.append(o+dr*(r+.003))
        L.append(lock(q,w,.6,17,6))
    strap([Q(.128,.034,-.013),Q(.112,.062,-.010),Q(.080,.090,.020),Q(.040,.070,.050),Q(.0,.035,.055)]);strap([Q(.128,.034,-.013),Q(.112,.062,-.014),Q(.080,.090,-.030),Q(.040,.065,-.055),Q(.0,.035,-.055)]);strap([Q(.0,.040,.055),Q(-.045,.060,.030),Q(-.065,.065,0),Q(-.045,.060,-.030),Q(.0,.040,-.055)])
    many('straps'+k,L,'strap',one('foot'+k))

# ---------- the club: an iron-bound oak post with eight rows of studs ----------
_,U,q_,Z,mid=fist('R');o=mid-Z*.085;MM=np.array([Z,U,np.cross(Z,U)])
def club(q,part=0):
    x=q[...,0];r=np.hypot(q[...,1],q[...,2]);a=np.arctan2(q[...,2],q[...,1]);g=((a+np.pi/8)%(np.pi/4))-np.pi/8;fl=r*np.cos(g);R=np.interp(x,[.15,.20,.34,1.0,1.04],[.020,.030,.0385,.0560,.0540]).astype(np.float32)
    if part==0: return smax(fl-R,np.maximum(.155-x,x-1.040),.010).astype(np.float32)
    if part==1: b=np.minimum.reduce([np.abs(x-c)-w for c,w in((.178,.018),(.345,.012),(.690,.012),(1.018,.016))]);d=np.maximum(fl-R-.0050,b);return np.minimum(d,np.minimum(np.linalg.norm(q-np.array([-.222,0,0],np.float32),axis=-1)-.0275,np.maximum(np.hypot(x-1.045,0*x)-.012,r-.030))).astype(np.float32)
    if part==2:
        n=((x-.390+.0275)//.055);xx=(x-.390+.0275)%.055-.0275;ok=(n>=0)&(n<=11)&(n!=5);h=fl-R;s_=r*np.sin(g);c_=np.hypot(xx,s_);d=(c_*.80+h*.62-.0118);return np.where(ok,np.maximum(d,-h-.004),9.).astype(np.float32)
    w=.0178+.0012*np.abs(np.sin(x*105+a))+.0006*np.sin(x*210-a*2);return np.maximum(r-w,np.maximum(-.202-x,x-.160)).astype(np.float32)
for nm,mt,part,lo,hi,h,t in(('club','iron',0,(.14,-.07,-.07),(1.06,.07,.07),.0040,6500),('clubbands','trim',1,(-.26,-.075,-.075),(1.07,.075,.075),.0036,9000),('clubstuds','stud',2,(.36,-.085,-.085),(1.03,.085,.085),.0030,20000),('clubgrip','grip',3,(-.21,-.03,-.03),(.17,.03,.03),.0022,6000)):
    v,F=mc(lambda q:club(q,part),lo,hi,h,t);W=o+v@MM;F=F if np.linalg.det(MM)>0 else F[:,::-1];add(nm,W,F,mt,one('sword'))

# ---------- a giant's head is small for his body ----------
def shrink(parts_):
    c=np.array([0,1.515,-.006])
    def f(v): t=.075*ss(1.50,1.585,v[:,1]+.0*v[:,2])[:,None];return t
    for p in parts_:
        if not p['W'][:,names.index('head')].any() and not p['W'][:,names.index('hair1')].any(): continue
        root=np.asarray(p.get('root',p['v']),float);t=f(root) if p['name'] in('skin','soul') else np.full((len(p['v']),1),.075)
        v=np.asarray(p['v'],float);p['v']=(v+(c-v)*t).astype(np.float32)
        for s_ in p.get('targets',{}): p['targets'][s_]=p['targets'][s_]*(1-t)
for n in('head','hair1','hair2','hairfL','hairfR'): J[n]=(J[n][0],tuple(P[n]+(np.array([0,1.515,-.006])-P[n])*.075))
import pickle;pickle.dump(dict(parts=parts,names=names,J={n:[J[n][0],list(map(float,J[n][1]))] for n in names},COL=COL,GR=GR),open('body.pkl','wb'))
faces.sculpt(after=shrink);print({p['name']:len(p['F']) for p in parts})
