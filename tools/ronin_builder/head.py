"""The shape of his head and neck, shared by build.py and faces.py. Frame: x = his left, y = up, z = forward. Metres."""
import numpy as np
from sdf import *
from scipy.interpolate import PchipInterpolator as PI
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
AX=np.array([0,0,.02])
def onface(uy,off):
    th=uy[:,0]/.1;d=np.stack([np.sin(th),0*th,np.cos(th)],1);o=np.stack([0*th,uy[:,1],0*th+AX[2]],1)
    lo=np.zeros(len(uy))+.02;hi=np.zeros(len(uy))+.16
    r=np.full(len(uy),.17)
    for _ in range(60): r-=np.clip(upper((o+d*r[:,None]).astype(np.float32)),-.01,.01)*.8
    return o+d*(r+off)[:,None]
