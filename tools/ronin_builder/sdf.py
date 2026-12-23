import numpy as np
from skimage import measure
import fast_simplification as fs
def smin(a,b,k):
    h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
def ell(p,c,r):
    q=(p-np.array(c,np.float32)); r=np.array(r,np.float32)
    k0=np.linalg.norm(q/r,axis=-1); k1=np.linalg.norm(q/(r*r),axis=-1)
    return k0*(k0-1)/np.maximum(k1,1e-6)
def cap(p,a,b,r1,r2=None):
    r2=r1 if r2 is None else r2
    a=np.array(a,np.float32);b=np.array(b,np.float32);ba=b-a
    t=np.clip(((p-a)@ba)/(ba@ba),0,1)
    return np.linalg.norm(p-a-t[...,None]*ba,axis=-1)-(r1+(r2-r1)*t)
def rbox(p,c,half,r,M=None):
    q=p-np.array(c,np.float32)
    if M is not None: q=q@np.array(M,np.float32).T   # rows of M = local axes
    d=np.abs(q)-(np.array(half,np.float32)-r)
    return np.linalg.norm(np.maximum(d,0),axis=-1)+np.minimum(d.max(-1),0)-r
def ss(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mirror(p): 
    q=p.copy(); q[...,0]=np.abs(q[...,0]); return q
def mc(f,lo,hi,h,tris=None):
    lo=np.array(lo,float);hi=np.array(hi,float)
    ax=[np.arange(lo[i],hi[i]+h,h,dtype=np.float32) for i in range(3)]
    vol=np.empty([len(a) for a in ax],np.float32)
    Y,Z=np.meshgrid(ax[1],ax[2],indexing='ij')
    n=max(1,int(1.5e6//Y.size))
    for i in range(0,len(ax[0]),n):
        xs=ax[0][i:i+n]
        P=np.empty((len(xs),)+Y.shape+(3,),np.float32)
        P[...,0]=xs[:,None,None];P[...,1]=Y;P[...,2]=Z
        vol[i:i+n]=f(P)
    v,F,_,_=measure.marching_cubes(vol,0,spacing=(h,)*3,gradient_direction='ascent')
    v=v+lo
    a,b,c=v[F[:,0]],v[F[:,1]],v[F[:,2]]
    if np.einsum('ij,ij->i',a,np.cross(b,c)).sum()<0: F=F[:,::-1]
    if tris: tris=int(tris*.54)
    if tris and len(F)>tris:
        v,F=fs.simplify(v.astype(np.float32),F.astype(np.int32),target_reduction=1-tris/len(F),agg=4)
    return v.astype(np.float32),F.astype(np.int64)
def normals(v,F):
    n=np.zeros_like(v);fn=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]])
    for i in range(3): np.add.at(n,F[:,i],fn)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
