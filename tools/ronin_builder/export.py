import numpy as np, json, struct
# The ronin changes his clothes, so his model is cut into pieces: group "body_skin_hands" = prefix, material, piece.
# Pieces without a name here are the road clothes. A part called "plate@helmet" goes to the piece "helmet".
PIECES={'skin':'head','handL':'hands','handR':'hands','armL':'arms','armR':'arms','footL':'feet','footR':'feet','soleL':'sandals','soleR':'sandals','strapsL':'sandals','strapsR':'sandals',
 'armwrapL':'armwraps','armwrapR':'armwraps','splint':'armwraps','splintcord':'armwraps','shinwrapL':'shins','shinwrapR':'shins','tie':'knot','haircap':'cap','hairgrey':'cap','hairback':'back','hairsideL':'side','hairsideR':'side','strands':'strands',
 'chinb':'head','mst':'head','soul':'head','stopper':'gourd','gourd':'gourd','gourdcord':'gourd','gourdstring':'gourd','sageo':'sageo','rings':'saya','saya':'saya'}
def cut_chest(d,m):
    """The skin of his chest becomes a piece of its own: an outfit with a bare chest brings a complete body."""
    k=[i for i,(n,_) in enumerate(m['parts']) if n=='skin'][0];v=d[f'{k}_v'];F=d[f'{k}_F'];low=v[F][:,:,1].max(1)<1.505;out={}
    for i,sel in((k,~low),(len(m['parts']),low)):
        u,q=np.unique(F[sel],return_inverse=True)
        for a in [x for x in d if x.startswith(f'{k}_') and x!=f'{k}_F']: out[f'{i}_'+a[len(f'{k}_'):]]=d[a][u]
        out[f'{i}_F']=q.reshape(-1,3)
    d.update(out);m['parts'].append(['chestskin','skin'])
    for i,p in enumerate(m['parts']):
        if p[0]=='fold' and d[f'{i}_v'][:,1].max()<1.52: p[0]='fold@chest'
def write(path,anims=None,scale=1.0,pieces=False,soft=(),stains={}):
    d=np.load('parts.npz');d={k:d[k] for k in d.files};m=json.load(open('meta.json'))
    if pieces: PIECES['chestskin']='chest';cut_chest(d,m)
    names=list(m['joints']);par={n:m['joints'][n][0] for n in names};pos={n:np.array(m['joints'][n][1]) for n in names}
    groups={};keys=set(d);faced={}
    DEC={'hair_','eye','iris','glint','lid','lowlid','bag','crease','brow','crow','frown','fore','fold','nostril','noseline','mouth','lip','stubble','mst','chinb','soul','scar','grey','stubbles','maw','teeth','tongue','mouthlow'}
    for i,(n,mat) in enumerate(m['parts']):
        n,_,piece=n.partition('@');piece=piece or (PIECES.get(n,'') if pieces else '')
        g=('gourd_' if n=='gourdstring' else 'stopper_' if n=='stopper' else 'sheathed_' if n.endswith('_sheathed') else 'drawn_' if n.endswith('_drawn') else 'ink_' if n in DEC else 'cink_' if n.startswith('cd_') else 'sink_' if n.startswith('sd_') else 'sleeve_' if n.startswith('sleeve') else 'cloth_' if n.startswith('soft') else 'body_')+mat+('_'+piece if piece else '');groups.setdefault(g,[]).append(i)
    buf=bytearray();views=[];acc=[]
    def put(a,ct,typ,target=None,mm=False):
        while len(buf)%4: buf.append(0)
        o=len(buf);b=a.tobytes();buf.extend(b);v=dict(buffer=0,byteOffset=o,byteLength=len(b));
        if target:v['target']=target
        views.append(v);A=dict(bufferView=len(views)-1,componentType=ct,count=len(a),type=typ)
        if mm:A['min']=np.atleast_1d(a.min(0)).tolist();A['max']=np.atleast_1d(a.max(0)).tolist()
        acc.append(A);return len(acc)-1
    lin=lambda h:[((int(h[i:i+2],16)/255+.055)/1.055)**2.4 if int(h[i:i+2],16)>10 else int(h[i:i+2],16)/255/12.92 for i in(0,2,4)]+[1.]
    def extra(q,t):
        if not t.any(): return {}
        c=put(np.hstack([np.clip(q[:,:3],0,1)*255+.5,np.full((len(q),1),255) if q.shape[1]==3 else 255-255*np.clip(q[:,3:],0,1)]).astype(np.uint8),5121,'VEC4',34962);acc[c]['normalized']=True
        return dict(COLOR_0=c,TEXCOORD_0=put(t.astype(np.float32),5126,'VEC2',34962))
    nodes=[];mats=[];mi={};meshes=[]
    for n in names:
        t=pos[n]-(pos[par[n]] if par[n] else 0);nodes.append(dict(name=n,translation=t.tolist()))
    for n in names:
        ch=[names.index(c) for c in names if par[c]==n]
        if ch:nodes[names.index(n)]['children']=ch
    ibm=np.tile(np.eye(4,dtype=np.float32),(len(names),1,1))
    for i,n in enumerate(names): ibm[i,3,:3]=-pos[n]   # column-major
    skin=dict(joints=list(range(len(names))),inverseBindMatrices=put(ibm.reshape(-1,16),5126,'MAT4'),skeleton=0);roots=[0]
    for g,ids in groups.items():
        V=[];N=[];F=[];W=[];Q=[];T=[];k=0;have=[s for s in m.get('shapes',[]) if any(f'{i}_t_{s}' in keys for i in ids)];D={s:[] for s in have}
        for i in ids: v=d[f'{i}_v'];V.append(v);N.append(d[f'{i}_n']);W.append(d[f'{i}_W']);Q.append(d[f'{i}_c']);T.append(d[f'{i}_uv']);F.append(d[f'{i}_F']+k);k+=len(v);[D[s].append(d[f'{i}_t_{s}'] if f'{i}_t_{s}' in keys else np.zeros_like(v)) for s in have]
        V=np.vstack(V).astype(np.float32);N=np.vstack(N).astype(np.float32);F=np.vstack(F);W=np.vstack(W)
        N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
        j=np.argsort(-W,1)[:,:4];w=np.take_along_axis(W,j,1);w=(w/w.sum(1,keepdims=True)).astype(np.float32);j[w==0]=0
        mat=g.split('_')[1]
        if mat not in mi: mi[mat]=len(mats);mats.append(dict(name=mat,pbrMetallicRoughness=dict(baseColorFactor=lin(m['colors'][mat]),metallicFactor=0,roughnessFactor=1. if mat in soft else .9),doubleSided=False,**(dict(emissiveFactor=lin(stains[mat])[:3]) if mat in stains else {})))
        it=(np.uint16,5123) if len(V)<65536 else (np.uint32,5125)
        meshes.append(dict(name=g,primitives=[dict(attributes=dict(POSITION=put(V,5126,'VEC3',34962,True),NORMAL=put(N,5126,'VEC3',34962),JOINTS_0=put(j.astype(np.uint8),5121,'VEC4',34962),WEIGHTS_0=put(w,5126,'VEC4',34962),**extra(np.vstack(Q),np.vstack(T))),indices=put(F.reshape(-1).astype(it[0]),it[1],'SCALAR',34963),material=mi[mat])]))
        if have:      # facial expressions: how far each vertex moves for each shape
            meshes[-1]['primitives'][0]['targets']=[dict(POSITION=put(np.vstack(D[s]).astype(np.float32),5126,'VEC3',34962,True)) for s in have];meshes[-1].update(weights=[0.]*len(have),extras=dict(targetNames=have));faced[len(nodes)]=have
        nodes.append(dict(name=g,mesh=len(meshes)-1,skin=0));roots.append(len(nodes)-1)
    G=dict(asset=dict(version='2.0',generator='ronin build'),scene=0,scenes=[dict(nodes=roots)],nodes=nodes,meshes=meshes,materials=mats,skins=[skin],accessors=acc,bufferViews=views)
    if anims:
        G['animations']=[]
        for an,(times,tracks,hip,moved,face) in anims.items():
            t=put(np.array(times,np.float32),5126,'SCALAR',None,True);S=[];C=[]
            for n,q in tracks.items(): S.append(dict(input=t,output=put(np.array(q,np.float32),5126,'VEC4'),interpolation='LINEAR'));C.append(dict(sampler=len(S)-1,target=dict(node=names.index(n),path='rotation')))
            if hip: S.append(dict(input=t,output=put(np.array(hip,np.float32),5126,'VEC3'),interpolation='LINEAR'));C.append(dict(sampler=len(S)-1,target=dict(node=0,path='translation')))
            for n,p in moved.items(): S.append(dict(input=t,output=put(np.array(p,np.float32),5126,'VEC3'),interpolation='LINEAR'));C.append(dict(sampler=len(S)-1,target=dict(node=names.index(n),path='translation')))
            for node,have in faced.items():        # face: a list of {shape: amount}, one per time
                S.append(dict(input=t,output=put(np.array([[f.get(s,0.) for s in have] for f in face],np.float32).reshape(-1),5126,'SCALAR'),interpolation='LINEAR'));C.append(dict(sampler=len(S)-1,target=dict(node=node,path='weights')))
            G['animations'].append(dict(name=an,samplers=S,channels=C))
    G['buffers']=[dict(byteLength=len(buf))]
    while len(buf)%4:buf.append(0)
    js=json.dumps(G,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
    open(path,'wb').write(struct.pack('<III',0x46546C67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(buf),0x004E4942)+bytes(buf))
    print(path,(28+len(js)+len(buf))//1024,'KB')
if __name__=='__main__': write('ronin.glb')
