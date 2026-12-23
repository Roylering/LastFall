"""His facial expressions, sculpted as shapes the game can mix (morph targets).

Each shape moves one part of the face: a brow, an eyelid, the jaw. An expression such as "pain" is a mix of
shapes, written in game/scripts/ronin_faces.gd. Run build.py first; then this file can be run alone.
"""
import numpy as np, json, pickle
from scipy.interpolate import PchipInterpolator as PI, CubicSpline
from scipy.spatial import cKDTree
from sdf import ss
from head import onface

SHAPES = ['brow_angry_L','brow_angry_R','brow_sad_L','brow_sad_R','brow_up_L','brow_up_R',
          'eye_close_L','eye_close_R','eye_half_L','eye_half_R','eye_squint_L','eye_squint_R','eye_wide_L','eye_wide_R','eye_smile_L','eye_smile_R',
          'look_left','look_right','look_down','look_up',
          'mouth_open','mouth_shout','mouth_grit','mouth_smile_L','mouth_smile_R','mouth_frown','mouth_press','snarl']

# ---- eyes (his left eye; the right one is its mirror) ----
top=PI([.0165,.0215,.029,.037,.0445],[1.6325,1.6358,1.6372,1.6367,1.6338])
low=PI([.0165,.022,.030,.038,.0445],[1.6325,1.6308,1.6303,1.6314,1.6338])
IC=np.array([.0300,1.6350]);IR=.0056
inx=lambda x:np.clip(x,.0166,.0444)
def lids(shape,x):
    """New upper and lower edge of the eye at x."""
    x=inx(x);t,l=top(x),low(x);b=np.sqrt(np.clip(1-((x-.0305)/.0142)**2,0,1))
    return {'eye_close':(l+.0001-.0006*b,l-.0006*b),'eye_smile':(1.6322+.0030*b,1.6318+.0030*b),'eye_half':(l+(t-l)*.50,l),'eye_squint':(t-.0024*b,l+.0013*b),'eye_wide':(t+.0036*b,l-.0010*b),
            'brow_angry':(t-.0016*ss(.034,.018,x)*b**.5,l),'brow_sad':(t-.0010*ss(.028,.043,x)*b**.5,l),'brow_up':(t+.0009*b,l),'look_down':(t-.0022*b,l),'look_up':(t+.0012*b,l)}.get(shape,(t,l))
def circle(x,r=IR): return np.sqrt(np.clip(r*r-(x-IC[0])**2,0,None))
def eyepart(name,shape,x,y,sgn):
    x0=x.copy();t0,l0=top(inx(x)),low(inx(x));t1,l1=lids(shape,x)
    if name=='lid':
        k=ss(.0140,.0185,x)*ss(.0500,.0440,x);d=(t1-t0)*k
        if shape in('eye_close','eye_smile'):y=y+d-(y-t0)*.35*k          # a closed lid is a thinner line
        else: y=y+d
        return x,y
    if name=='lowlid': return x,y+(l1-l0)
    if name=='crease': return x,y+(t1-t0)*(.55 if shape!='eye_wide' else .8)
    if name=='bag': return x,y+(l1-l0)*.8+(.0012*ss(.05,.03,x) if shape=='eye_squint' else 0)
    if name=='eye':
        if shape in('eye_wide','brow_up','look_up'):u=np.clip((y-l0)/np.maximum(t0-l0,1e-5),0,1);return x,l1+u*(t1-l1)
        return x,np.clip(y,np.minimum(l1,t1),t1)
    c=IC.copy()
    if name=='glint':
        if shape in('eye_close','eye_smile'): return 0*x+c[0],0*y+lids(shape,c[:1])[1]
        g=np.array([.0282,1.6356]);dx,dy={'look_left':(.0048*sgn,0),'look_right':(-.0048*sgn,0),'look_down':(0,-.0030),'look_up':(0,.0018)}.get(shape,(0,0));T,Lw=lids(shape,np.array([g[0]+dx]))
        return x+dx,y+dy+min(0,float(T[0])-.0011-(g[1]+dy))
    if name=='iris':
        r=IR*(.80 if shape=='eye_wide' else 1);b0=np.maximum(IC[1]-circle(x),l0);a0=np.minimum(IC[1]+circle(x),t0);u=np.clip((y-b0)/np.maximum(a0-b0,1e-6),0,1)
        dx,dy={'look_left':(.0048*sgn,0),'look_right':(-.0048*sgn,0),'look_down':(0,-.0034),'look_up':(0,.0026)}.get(shape,(0,0))
        xl=IC[0]+(x-IC[0])*r/IR;xn=inx(xl+dx);t1,l1=lids(shape,xn)
        if shape in('eye_wide','brow_up') or dx or dy:
            h=circle(xl,r);b1=np.clip(IC[1]+dy-h,l1,t1);a1=np.clip(IC[1]+dy+h,l1,t1);return xn,b1+u*(a1-b1)
        return x,np.clip(y,np.minimum(l1,t1),t1)
EYE={'eye','iris','glint','lid','lowlid','crease','bag'}

# ---- brows and the lines around them ----
def browpart(name,shape,x,y):
    i=1-ss(.006,.040,x);o=ss(.030,.056,x);m=1-i-o*.8
    k=1. if name=='brow' else ss(1.6640,1.6560,y) if name=='frown' else .45*ss(1.70,1.664,y) if name=='fore' else 0
    if name=='frown': o=0*o
    if shape=='brow_angry': return x-.0026*i*k,y+k*(-.0068*i-.0012*m+.0016*o)
    if shape=='brow_sad': return x-.0012*i*k,y+k*(.0082*i-.0004*m-.0088*o)
    if shape=='brow_up': return x,y+k*(.0050*i+.0074*np.clip(m,0,1)+.0052*o)
    return x,y

# ---- mouth ----
HW=.0225
_mx=np.array([-.0225,-.0125,-.004,0,.004,.0125,.0230]);_my=np.array([1.5668,1.5664,1.5671,1.5665,1.5671,1.5664,1.5672]);_c=CubicSpline(_mx,_my)
line=lambda x:_c(np.clip(x,-.0225,.0230))
MOUTH={ # jaw degrees, width, upper lip up, lower lip down, roundness (higher = squarer), depth
 'mouth_open':dict(jaw=6.5,wide=.80,up=.0008,down=.0004,sq=2.0,deep=.006,teeth=(.0020,.0)),
 'mouth_shout':dict(jaw=17.,wide=1.02,up=.0036,down=.0016,sq=2.4,deep=.012,teeth=(.0052,.0022)),
 'mouth_grit':dict(jaw=2.6,wide=1.20,up=.0030,down=.0028,sq=4.5,deep=.001,teeth=(1.,1.))}
def corner(shape,x):       # closed mouths: where the line goes
    s=np.clip(np.abs(x)/HW,0,1.1);sg=np.sign(x)
    if shape.startswith('mouth_smile'):
        k=ss(-.35,.6,(x if shape.endswith('L') else -x)/HW);return .0036*sg*s**2*k*(sg*(1 if shape.endswith('L') else -1)>0),(-.0008+.0056*s**2.3)*k
    if shape=='mouth_frown': return .0006*sg*s**2,.0022*(1-s**2)-.0052*s**2.2
    if shape=='mouth_press': return -.0034*sg*s**1.5,.0007*(1-s)
    if shape=='snarl': return 0*x,.0016*(1-np.clip(s,0,1)**2)*(1+.6*sg*s)
    return 0*x,0*x
PIV=np.array([0,1.612,.012])
def jaw_turn(p,deg):
    a=np.radians(deg);q=p-PIV;c,s=np.cos(a),np.sin(a);y=q[:,1]*c-q[:,2]*s;z=q[:,1]*s+q[:,2]*c;return np.stack([p[:,0],y,z],1)+PIV-p
def reach(shape,x,side):     # how much of the jaw's motion the upper (0) or lower (1) lip takes
    c=ss(.30,1.0,np.abs(x)/(HW*MOUTH[shape]['wide']));return .42*c if side==0 else 1-.58*c
def flesh(shape,p):
    """How the skin moves."""
    if shape not in MOUTH: return np.zeros_like(p)
    M=MOUTH[shape];x,y,z=p.T;m=line(x);c=ss(.30,1.0,np.abs(x)/(HW*M['wide']));u,l=reach(shape,x,0),reach(shape,x,1);soft=.0010+.012*ss(1.,1.8,np.abs(x)/(HW*M['wide']))
    up=u*ss(.030,.0,y-m);dn=l+(1-l)*ss(.0,.024,m-y);w=up+(dn-up)*ss(soft,-soft,y-m)
    w*=ss(.022,.060,z)*ss(1.503,1.536,y)*ss(.084,.058,np.abs(x))
    d=jaw_turn(p,M['jaw'])*w[:,None]
    e=(1-c)**.5;d[:,2]-=(M['deep']+.0035)*e*np.exp(-((y-m)/.0030)**2)*(z>.06)*(M['deep']>.002)
    return d

def smooth_curve(pts,n=14):
    pts=np.array(pts,float);t=np.linspace(0,1,len(pts));tt=np.linspace(0,1,n);return CubicSpline(t,pts)(tt) if len(pts)>2 else np.stack([np.interp(tt,t,pts[:,i]) for i in(0,1)],1)

# Lines that only appear with an expression: (points, width, {shape: how strongly}). Drawn on both sides.
LINES=[
 ([(.0042,1.6440),(.0030,1.6500),(.0040,1.6580)],.0017,{'brow_angry':1,'brow_sad':.35}),                    # between the brows
 ([(.0085,1.6460),(.0078,1.6510),(.0092,1.6560)],.0010,{'brow_angry':1}),
 ([(.0010,1.6330),(.0050,1.6316),(.0078,1.6290)],.0012,{'snarl':1,'brow_angry':.45}),                        # across the bridge of the nose
 ([(.0012,1.6275),(.0062,1.6258),(.0092,1.6225)],.0011,{'snarl':1}),
 ([(.0060,1.6735),(.0200,1.6755),(.0330,1.6735),(.0420,1.6690)],.0014,{'brow_up':1,'brow_sad':.45}),         # forehead
 ([(.0080,1.6800),(.0210,1.6818),(.0330,1.6795)],.0011,{'brow_up':1}),
 ([(.0205,1.5990),(.0290,1.5895),(.0335,1.5770),(.0325,1.5665)],.0021,{'mouth_grit':1,'mouth_shout':.75,'snarl':.7,'mouth_smile':.8}),   # nose to mouth
 ([(.0290,1.5630),(.0315,1.5560),(.0290,1.5490)],.0016,{'mouth_frown':1,'mouth_grit':.6}),
 ([(.0165,1.6275),(.0235,1.6232),(.0330,1.6226),(.0420,1.6256)],.0014,{'eye_squint':1,'eye_smile':1,'eye_close':.25}),     # under the eye
 ([(.0480,1.6345),(.0545,1.6385),(.0600,1.6440)],.0012,{'eye_squint':1}),([(.0485,1.6320),(.0560,1.6325),(.0630,1.6350)],.0012,{'eye_squint':1}),
 ([(.0235,1.5695),(.0262,1.5668),(.0245,1.5635)],.0014,{'mouth_press':1,'mouth_frown':.7}),
]

def sculpt(after=None):
    B=pickle.load(open('body.pkl','rb'));parts=B['parts'];names=B['names'];hi=names.index('head')
    # A finer skin around the mouth, so it can open
    S=next(p for p in parts if p['name']=='skin')
    for _ in range(2):
        v,F=S['v'],S['F'];m=v[F].mean(1);near=(np.abs(m[:,0])<.036)&(m[:,1]>1.545)&(m[:,1]<1.588)&(m[:,2]>.06);E=np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1)
        cut=np.unique(np.sort(np.concatenate([F[near][:,[0,1]],F[near][:,[1,2]],F[near][:,[2,0]]]),1),axis=0);mid={tuple(e):len(v)+i for i,e in enumerate(cut)}
        for k in('v','n','W','c','uv'): S[k]=np.vstack([S[k],(S[k][cut[:,0]]+S[k][cut[:,1]])/2]).astype(np.float32)
        S['n']/=np.maximum(np.linalg.norm(S['n'],axis=1,keepdims=True),1e-9);out=[]
        for f in F:
            h=[mid.get((min(f[i],f[(i+1)%3]),max(f[i],f[(i+1)%3]))) for i in range(3)];n=sum(q is not None for q in h)
            if n==0: out.append(f);continue
            if n==3: a,b,c=f;out+=[[a,h[0],h[2]],[h[0],b,h[1]],[h[2],h[1],c],[h[0],h[1],h[2]]];continue
            r=next(i for i in range(3) if h[i] is not None and (n==1 or h[(i+1)%3] is not None));a,b,c=f[r],f[(r+1)%3],f[(r+2)%3];h=[h[(r+i)%3] for i in range(3)]
            out+=[[a,h[0],c],[h[0],b,c]] if n==1 else [[h[0],b,h[1]],[a,h[0],c],[h[0],h[1],c]]
        S['F']=np.array(out)
    sv=S['v'].astype(float);skin={s:flesh(s,sv) for s in MOUTH};S['targets']={s:d for s,d in skin.items()}
    face=np.unique(S['F'][(sv[S['F']].mean(1)[:,1]>1.49)],axis=0);T=sv[face];tree=cKDTree(T.mean(1))
    def ride(q,shape):           # anything on the skin moves exactly as the skin below it does
        if shape not in skin: return np.zeros_like(q)
        _,I=tree.query(q,k=14);a,b,c=T[I][:,:,0],T[I][:,:,1],T[I][:,:,2];e0,e1,w=b-a,c-a,q[:,None]-a
        d00,d01,d11,d20,d21=[(x*y).sum(-1) for x,y in((e0,e0),(e0,e1),(e1,e1),(w,e0),(w,e1))];D=np.maximum(d00*d11-d01**2,1e-18);g=np.clip((d11*d20-d01*d21)/D,0,1);h=np.clip((d00*d21-d01*d20)/D,0,1);t=np.maximum(g+h,1);g/=t;h/=t
        far=np.linalg.norm(a+g[...,None]*e0+h[...,None]*e1-q[:,None],axis=-1);j=far.argmin(1);r=np.arange(len(q));f=face[I[r,j]];g,h=g[r,j][:,None],h[r,j][:,None];Z=skin[shape];return Z[f[:,0]]*(1-g-h)+Z[f[:,1]]*g+Z[f[:,2]]*h
    base=lambda uy:onface(np.asarray(uy,float),0.)
    def lifted(uy,off): th=uy[:,0]/.1;return base(uy)+np.stack([np.sin(th),0*th,np.cos(th)],1)*np.asarray(off)[:,None]
    def moved(uy,off,shape): b=base(uy);th=uy[:,0]/.1;return b+np.stack([np.sin(th),0*th,np.cos(th)],1)*np.asarray(off)[:,None]+ride(b,shape)

    # ---- the mouth: a dark inside, two rows of teeth and a tongue, all folded flat behind the closed line ----
    def lip(shape,x,side,off):
        """A point on the upper (0) or lower (1) lip edge. x runs along the closed mouth."""
        off=np.full(len(x),off)
        if shape in MOUTH:
            M=MOUTH[shape];s=np.clip(np.abs(x)/HW,0,1);e=(1-s**M['sq'])**(1/2.);xx=x*M['wide'];dy=M['up']*e if side==0 else -M['down']*e
            if shape=='mouth_grit':dy=dy-.0008*s**2
            p=lifted(np.stack([xx,line(xx)+dy],1),off);w=reach(shape,xx,side)
            return p+jaw_turn(p,M['jaw'])*w[:,None]
        dx,dy=corner(shape,x);return lifted(np.stack([x+dx,line(x)+dy],1),off)
    def sheet(name,mat,ns,nt,lo,hi_,xk,off,order):
        """A strip between two heights of the open mouth. lo/hi: shape -> (from, to), 0 = upper lip, 1 = lower lip."""
        s=np.sin(np.linspace(-1,1,ns)*np.pi/2);t=np.linspace(0,1,nt);SS,TT=np.meshgrid(s,t,indexing='ij');x=(SS*HW*xk).ravel();t_=TT.ravel()
        rest=lifted(np.stack([x,line(x)],1),np.full(len(x),off));tg={}
        for sh in SHAPES:
            if sh in MOUTH:
                a,b=lip(sh,x,0,off),lip(sh,x,1,off);gap=np.linalg.norm(a-b,axis=1);f0,f1=lo(sh,gap,a,b),hi_(sh,gap,a,b);k=f0+(f1-f0)*t_;dp=MOUTH[sh]['deep']*np.sin(np.pi*np.clip(k,0,1))**.6*np.clip(gap/.012,0,1)*order
                q=a+(b-a)*k[:,None];q[:,2]-=dp;tg[sh]=q-rest
            elif sh.startswith('mouth') or sh=='snarl': tg[sh]=lip(sh,x,0,off)-rest
        F=[]
        for i in range(ns-1):
            for j in range(nt-1): A=i*nt+j;F+=[[A,A+1,A+nt],[A+1,A+nt+1,A+nt]]
        new(name,rest,np.array(F),mat,tg,np.tile([0,.1,1.],(len(x),1)))
    def new(name,v,F,mat,tg,n):
        W=np.zeros((len(v),len(names)),np.float32);W[:,hi]=1;n=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
        w=v+(max(tg.values(),key=lambda d:np.abs(d).sum()));f=np.cross(w[F[:,1]]-w[F[:,0]],w[F[:,2]]-w[F[:,0]])[:,2];F=np.where((f<0)[:,None],F[:,::-1],F)
        parts.append(dict(name=name,mat=mat,v=v.astype(np.float32),F=F,n=n.astype(np.float32),W=W,c=np.ones((len(v),3),np.float32),uv=np.zeros((len(v),2),np.float32),targets=tg))
    z=lambda g:np.zeros_like(g);o=lambda g:np.ones_like(g)
    sheet('maw','maw',29,9,lambda s,g,*_:z(g),lambda s,g,*_:o(g),1.,.0016,1.)
    def bite(row):        # teeth end in a level line, so they shrink to nothing where the lip curves toward the corner
        def f(s,g,a,b):
            h=MOUTH[s]['teeth'][row]
            if h>=1: return .455+0*g
            if h==0: return 0*g
            e=a if row==0 else b;mid=len(e)//2;level=e[mid,1]-h if row==0 else e[mid,1]+h
            return np.clip((e[:,1]-level if row==0 else level-e[:,1])/np.maximum(np.abs(a[:,1]-b[:,1]),1e-4),0,.47)
        return f
    up_,dn_=bite(0),bite(1)
    sheet('teeth','teeth',31,3,lambda s,g,a,b:0*g,lambda s,g,a,b:up_(s,g,a,b),.96,.0019,.45)
    sheet('teeth','teeth',31,3,lambda s,g,a,b:1-dn_(s,g,a,b),lambda s,g,a,b:1+0*g,.94,.0019,.45)
    # thin lines between the teeth when he bares them
    q=np.linspace(-.80,.80,9);v=[];F=[];tg={k:[] for k in SHAPES if k.startswith('mouth') or k=='snarl'}
    for i,s_ in enumerate(q):
        x=np.array([s_*HW]);r0=lifted(np.stack([x,line(x)],1),[.0014])[0];w_=.00016*(1+.5*np.sin(i*2.3))
        for a_,b_ in((.10,-1),(.10,1),(.90,-1),(.90,1)):
            v.append(r0)
            for k in tg:
                u_,l_=lip(k,x,0,.0022)[0],lip(k,x,1,.0022)[0];tg[k].append((u_+(l_-u_)*a_+np.array([b_*w_,0,.0002]) if k=='mouth_grit' else u_-np.array([0,0,.001]))-r0)
        F+=[[4*i,4*i+1,4*i+2],[4*i+1,4*i+3,4*i+2]]
    new('mouthlow',np.array(v),np.array(F),'line',{k:np.array(d) for k,d in tg.items()},np.tile([0,.1,1.],(len(v),1)))
    sheet('tongue','tongue',17,5,lambda s,g,a,b:(1-.36*np.clip(1-np.linspace(-1,1,17).repeat(5)**2,0,1)**.5 if s!='mouth_grit' else 1.+0*g),lambda s,g,a,b:1.+0*g,.60,.0018,.75)
    # the lower edge of the open mouth, hidden behind the closed line at rest
    s=np.sin(np.linspace(-1,1,41)*np.pi/2);x=np.repeat(s*HW,2);e=np.tile([-.5,.5],41)*.0016*np.repeat(np.clip(1-s**6,.10,1),2);dv=np.stack([0*e,e,0*e],1);r=lifted(np.stack([x,line(x)],1),np.full(82,.0030));tg={h:lip(h,x,1,.0030)+dv-r for h in SHAPES if h.startswith('mouth') or h=='snarl'}
    F=np.array([q for i in range(40) for q in([2*i,2*i+2,2*i+1],[2*i+1,2*i+2,2*i+3])]);new('mouthlow',r,F,'ink',tg,np.tile([0,.1,1.],(82,1)))

    # ---- everything drawn on the face ----
    for p in parts:
        if 'uy' not in p or p['uy'][:,1].max()<1.530: continue
        uy=np.asarray(p['uy'],float);off=p['off'];sg=np.where(uy[:,0]>=0,1.,-1.);x=np.abs(uy[:,0]);y=uy[:,1];s0=1. if uy[:,0].mean()>=0 else -1.;rest=p['v'].astype(float);tg={};n=p['name']
        for sh in SHAPES:
            core=sh[:-2] if sh[-2:] in('_L','_R') else sh;mine=not sh.endswith(('_L','_R')) or (sh[-1]=='L')==(s0>0)
            if n in EYE and mine and (core.startswith(('eye','look','brow'))) :
                x1,y1=eyepart(n,core,x.copy(),y.copy(),s0)
                if np.abs(x1-x).max()+np.abs(y1-y).max()>1e-7: tg[sh]=lifted(np.stack([x1*s0,y1],1),off)-rest
            elif n in('brow','frown','fore') and core.startswith('brow'):
                x1,y1=browpart(n,core,x,y);k=1. if mine and n!='fore' else 0.
                if n=='fore': k=ss(-.012,.012,uy[:,0]*(1 if sh[-1]=='L' else -1))
                tg[sh]=lifted(np.stack([(x+(x1-x)*k)*sg,y+(y1-y)*k],1),off)-rest
            elif n=='mouth':
                if sh.startswith('mouth') or sh=='snarl': d=y-line(uy[:,0]);q=lip(sh,uy[:,0],0,float(off[0]));q[:,1]+=d;tg[sh]=q-rest
            elif n not in EYE and sh in MOUTH and n not in('nostril','noseline','brow','fore','frown'): tg[sh]=ride(base(uy),sh)
            elif n in('nostril','noseline') and sh in('snarl','mouth_grit','mouth_shout'): k={'snarl':1.,'mouth_grit':.5,'mouth_shout':.6}[sh];tg[sh]=lifted(np.stack([uy[:,0]*(1+.07*k),y+.0012*k],1),off)-rest
            elif n=='lip' and sh in('mouth_frown','mouth_press'): tg[sh]=lifted(np.stack([uy[:,0],y+.0014],1),off)-rest
        p['targets']={k:d for k,d in tg.items() if np.abs(d).max()>2e-5}
    for p in parts:
        if p['name']=='soul' or 'root' in p: p['targets']={s:ride(np.asarray(p.get('root',p['v']),float),s) for s in MOUTH}     # a hair moves with its root

    # ---- lines that appear with an expression ----
    for pts,w,on in LINES:
        for sd in(1,-1):
            c=smooth_curve(pts);d=np.gradient(c,axis=0);nn=np.stack([-d[:,1],d[:,0]],1)/np.linalg.norm(d,axis=1)[:,None];ww=(w*np.sin(np.pi*(np.linspace(0,1,len(c))*.94+.03))**.6)[:,None]/2
            c0=np.repeat(c,2,0)*[sd,1];wide=np.stack([c+nn*ww,c-nn*ww],1).reshape(-1,2)*[sd,1];off=np.full(len(c0),.0015);r=lifted(c0,off-.0030);full=lifted(wide,off);tg={}   # at rest: a hair under the skin and no width
            for sh in SHAPES:
                core=sh[:-2] if sh[-2:] in('_L','_R') else sh
                if core in on and not(sh[-2:] in('_L','_R') and (sh[-1]=='L')!=(sd>0)):
                    k=on[core];mid=lifted(c0+(wide-c0)*k,off);tg[sh]=mid-r+(ride(base(c0),sh) if sh in MOUTH else 0)
                elif sh in MOUTH: tg[sh]=ride(base(c0),sh)
            F=np.array([q for i in range(len(c)-1) for q in([2*i,2*i+2,2*i+1],[2*i+1,2*i+2,2*i+3])]);th=c0[:,0]/.1
            new('fold',r,F,'line',{k:v for k,v in tg.items() if np.abs(v).max()>1e-6},np.stack([np.sin(th),0*th,np.cos(th)],1))

    if after: after(parts)
    arr={f'{i}_{q}':p[q] for i,p in enumerate(parts) for q in('v','F','n','W','c','uv')}
    for i,p in enumerate(parts):
        for s_,d in p.get('targets',{}).items(): arr[f'{i}_t_{s_}']=np.asarray(d,np.float32)
    np.savez_compressed('parts.npz',n=len(parts),**arr)
    json.dump(dict(parts=[(p['name'],p['mat']) for p in parts],joints=B['J'],colors=B['COL'],grip=B['GR'],shapes=SHAPES),open('meta.json','w'))
    print('triangles',sum(len(p['F']) for p in parts),'face shapes',len(SHAPES))
if __name__=='__main__': sculpt()
