"""Tools for sculpting and drawing a character, shared by every builder: strokes on skin and cloth, hair, folds, patches."""
import numpy as np
from sdf import *
from scipy.interpolate import PchipInterpolator as PI, CubicSpline
from shapely.geometry import Polygon, box as sbox, LineString, Point
from shapely.ops import triangulate, unary_union
names=[];idx={};parts=[];_face=None;hr=None
def begin(joint_names,face):
    """Call first: the skeleton's joint names, and a function that puts (u,y) on the face."""
    global _face
    names[:]=joint_names;idx.update({n:i for i,n in enumerate(joint_names)});_face=face
def noise(p,s,seed=0):
    p=p*s+seed*7.3;return (np.sin(p[...,0]*1.0+1.7*np.sin(p[...,1]*.8+seed))+np.sin(p[...,1]*1.3+1.5*np.sin(p[...,2]*.9))+np.sin(p[...,2]*1.1+1.6*np.sin(p[...,0]*.7)))/3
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
    W=_face(V,.0007*layer);e=lambda i,j:np.linalg.norm(W[T[:,i]]-W[T[:,j]],axis=1);T=T[np.maximum.reduce([e(0,1),e(1,2),e(2,0)])<max(.012,3.5*g)];add(name,W,T,mat,wf or one('head'));parts[-1].update(uy=V,off=np.full(len(V),.0007*layer))
def stroke(pts,w):   # tapered pen stroke
    pts=np.array(pts,float);t=np.linspace(0,1,len(pts));tt=np.linspace(0,1,14)
    c=CubicSpline(t,pts)(tt) if len(pts)>2 else np.stack([np.interp(tt,t,pts[:,i]) for i in(0,1)],1)
    d=np.gradient(c,axis=0);n=np.stack([-d[:,1],d[:,0]],1)/np.linalg.norm(d,axis=1)[:,None]
    ww=(w*np.sin(np.pi*np.clip(tt*.94+.03,0,1))**.6)[:,None]/2
    return Polygon(np.vstack([c+n*ww,(c-n*ww)[::-1]])).buffer(0)
def blob(cx,cy,rx,ry,seed):
    q=np.random.default_rng(seed);a=np.linspace(0,2*np.pi,26,endpoint=False);k=1+.16*np.sin(3*a+q.uniform(0,6))+.10*np.sin(5*a+q.uniform(0,6));return Polygon(np.stack([cx+rx*k*np.cos(a),cy+ry*k*np.sin(a)],1)).buffer(0)
def hairs(n,place,ang,ln,wd,accept):
    out=[]
    while len(out)<n:
        u,y=place()
        if hr.uniform()>accept(u,y): continue
        out.append((u,y,ang(u,y)+hr.normal(0,.20),float(np.clip(hr.lognormal(np.log(ln(u)),.38),.0014,ln(u)*2.3)),wd*hr.uniform(.65,1.2),hr.normal(0,.5)))
    return out
def hairmesh(H):
    V=[];F=[];off=[]
    for u,y,a,l,w,c in H:
        t=np.linspace(0,1,4);an=a+c*t;P_=np.stack([u+np.cumsum(np.r_[0,np.cos(an[:-1])])*l/3,y+np.cumsum(np.r_[0,np.sin(an[:-1])])*l/3],1)
        n=np.stack([-np.sin(an),np.cos(an)],1);ww=(w*np.array([.8,1,.7,.05]))[:,None]/2;k=len(V)
        for q in range(4): V+=[P_[q]-n[q]*ww[q],P_[q]+n[q]*ww[q]];off+=[.0011+.10*l*t[q]]*2
        for q in range(3): A=k+2*q;F+=[[A,A+2,A+1],[A+1,A+2,A+3]]
    V=np.array(V);F=np.array(F);a,b,c=V[F[:,0]],V[F[:,1]],V[F[:,2]];cr=(b-a)[:,0]*(c-a)[:,1]-(b-a)[:,1]*(c-a)[:,0];F[cr<0]=F[cr<0][:,::-1]
    W=_face(V,0.);th=V[:,0]/.1;W+=np.stack([np.sin(th),0*th,np.cos(th)],1)*np.array(off)[:,None];e=lambda i,j:np.linalg.norm(W[F[:,i]]-W[F[:,j]],axis=1);F=F[np.maximum.reduce([e(0,1),e(1,2),e(2,0)])<.0085];return W,F,V,np.array(off)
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

