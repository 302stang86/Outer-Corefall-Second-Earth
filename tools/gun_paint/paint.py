"""Painted Frontier finish for a weapon: unwraps the model, then paints each texel from its 3D position - material colours, broad brush
patches, pale worn edges, dark creases, wood grain - so every view agrees. paint.py parts.json out.glb"""
import sys,json,numpy as np,xatlas,trimesh
from scipy.spatial import cKDTree
from PIL import Image
src,out=sys.argv[1:3]; SMALL=any(k in src for k in('holdout','dagger','machinepistol','lastverdict','undertaker','paradox')); S=2048; rng=np.random.default_rng(7)
hx=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],float)/255
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
PAL={'metal':('#2B2E34','#5B6067','#8F969B','#CFC4B4'),'steel':('#3C4147','#7B8187','#A9AEB0','#D3CABC'),'dark':('#1E2125','#383B41','#6B6F75','#A39C92'),
 'furn':('#47311F','#7E543A','#A97B55','#CDA67E'),'rubber':('#22262B','#3E434A','#6E757D','#8E9092'),'shell':('#6A3C33','#9C5846','#BC7D62','#D3A389'),
 'poly':('#1F2226','#3A3D42','#686C71','#9A948B'),'blade':('#23262C','#3A3F47','#6D747B','#B9B2A6'),'edge':('#7B7E80','#A5A7A5','#CDCBC4','#E0D8CB'),'slate':('#29333F','#46566A','#73869A','#B5B9B8'),
 'ivory':('#9C8769','#D0BA98','#E6D6BB','#C98F5C'),'wrap':('#1E2024','#34373C','#5D5C5B','#8A7763'),'glow':('#2E93B8','#5CC4E0','#C0E9FA','#E6FAFF'),
 'ochre':('#5E4418','#A07A34','#CDA658','#E6CF9A'),'crimson':('#3A1518','#6E2A30','#98494B','#C9A39A'),'amber':('#B06A18','#E0A040','#FBDFA0','#FFF0C8'),'violet':('#5A38A0','#9A70D8','#D9C2F8','#EEE0FF'),
 'bronze':('#573A20','#8F6236','#BE8D56','#DAB682'),
 'navy':('#282C34','#4B525C','#87929A','#CFC4B4'),'rust':('#48291F','#794A38','#A66C54','#CDB29C'),'chest':('#43281B','#74442E','#A26948','#CFA484'),
 'brown':('#33261E','#5C4536','#8A6C55','#AE9470'),'khaki':('#4E4534','#82745A','#AB9978','#CBBDA4'),'cloth':('#5A4F3E','#938572','#C0B29B','#DDD2BE'),'leather':('#432E1D','#74563A','#A98860','#CBB593'),'lens':('#1B2B3B','#33526B','#7FA3B5','#7FA3B5'),
 'brass':('#6B5233','#A98A58','#CDB183','#E0CFA9'),'hole':('#0B0C0E','#121418','#1A1D21','#1A1D21')}
parts=json.load(open(src)); V=[];N=[];PT=[];tags=[]
def node(p,a,z):
    if p.get('node','Body')!='Body' or not src.endswith('shotgun.json') or 'drum' in src: return p.get('node') or 'Body'
    t=p['tag']; return 'Pump' if (t=='furn' and a[2]>.24) or (t=='steel' and a[2]>.17 and z[2]<.26) else 'Body'
nodes=[]
for i,p in enumerate(parts):
    v=np.array(p['pos']).reshape(-1,3); n=np.array(p['nor']).reshape(-1,3); V.append(v);N.append(n);PT.append(np.full(len(v)//3,i)); tags.append(p['tag']); nodes.append(node(p,v.min(0),v.max(0)))
V=np.vstack(V);N=np.vstack(N);PT=np.concatenate(PT)
key=np.round(np.hstack([V,N,np.repeat(PT,3)[:,None]]),5); _,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); v=V[ix];n=N[ix];f=inv.reshape(-1,3)
ar=np.linalg.norm(np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]),axis=1); ok=ar>1e-12; f=f[ok];PT=PT[ok]
# ---- convex sharp edges and creases, per part
P0,P1=[],[]
fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); fn/=np.linalg.norm(fn,axis=1,keepdims=True); cen=v[f].mean(1)
q=np.unique(np.round(v,5),axis=0,return_inverse=True)[1].ravel(); E={}
for t in range(len(f)):
    for a,b in ((0,1),(1,2),(2,0)):
        i,j=q[f[t,a]],q[f[t,b]]; E.setdefault((PT[t],min(i,j),max(i,j)),[]).append((t,f[t,a],f[t,b]))
for k,l in E.items():
    if len(l)!=2: continue
    (t,a,b),(u,_,_)=l; c=fn[t]@fn[u]
    if c<np.cos(np.radians(31)) and (cen[u]-v[a])@fn[t]<0: P0.append(v[a]);P1.append(v[b])
P0,P1=np.array(P0),np.array(P1); tE=[]
for a,b in zip(P0,P1): m=max(2,int(np.linalg.norm(b-a)/(.00025 if SMALL else .0008))); tE.append(a+(b-a)*np.linspace(0,1,m)[:,None])
kE=cKDTree(np.vstack(tE))
# ---- unwrap
at=xatlas.Atlas(); at.add_mesh(v.astype(np.float32),f.astype(np.uint32),n.astype(np.float32)); po=xatlas.PackOptions(); po.resolution=S; po.padding=5; po.bilinear=True; at.generate(pack_options=po)
vm,fi,uv=at[0]; W,Hh=at.width,at.height; print('atlas',W,Hh,'tris',len(f),'util',round(at.utilization,2))
uv=uv.copy(); v2,n2=v[vm],n[vm]
# ---- raster: every texel gets its place, normal and part
px=np.zeros((S,S,3));nn=np.zeros((S,S,3));pid=np.full((S,S),-1)
T=uv*S
for t,tri in enumerate(fi):
    a,b,c=T[tri]; x0,y0=np.floor(np.min([a,b,c],0)-1.5).astype(int).clip(0,S-1); x1,y1=np.ceil(np.max([a,b,c],0)+1.5).astype(int).clip(0,S-1)
    X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
    if abs(d)<1e-9: continue
    l0=((b[1]-c[1])*(X-c[0])+(c[0]-b[0])*(Y-c[1]))/d; l1=((c[1]-a[1])*(X-c[0])+(a[0]-c[0])*(Y-c[1]))/d; l2=1-l0-l1
    m=(l0>=-1e-4)&(l1>=-1e-4)&(l2>=-1e-4); yy,xx=np.nonzero(m)
    if not len(yy): continue
    L=np.stack([l0[m],l1[m],l2[m]],1); px[yy+y0,xx+x0]=L@v2[tri]; nn[yy+y0,xx+x0]=L@n2[tri]; pid[yy+y0,xx+x0]=PT[t]
M=pid>=0; P=px[M];Q=nn[M]/np.linalg.norm(nn[M],axis=1,keepdims=True);I=pid[M]; print('texels',M.sum())
# ---- noise
def lattice(p,seed):
    r=np.random.default_rng(seed).random(4096); i=np.floor(p).astype(int); g=p-i; g=g*g*(3-2*g); o=0
    for a in (0,1):
        for b in (0,1):
            for c in (0,1):
                h=((i[:,0]+a)*73856093^(i[:,1]+b)*19349663^(i[:,2]+c)*83492791)&4095
                o=o+r[h]*np.where(a,g[:,0],1-g[:,0])*np.where(b,g[:,1],1-g[:,1])*np.where(c,g[:,2],1-g[:,2])
    return o
def patches(p,size,seed):                # broad angled brush patches with soft joins
    p=p+(np.stack([lattice(p/size*1.3,seed+k) for k in (1,2,3)],1)-.5)*size*.7
    R=trimesh.transformations.rotation_matrix(.6,[1,0,0])[:3,:3]; w=(p@R)/np.array([.7,.55,1.5])/size
    lo,hi=w.min(0)-1,w.max(0)+1; c=lo+np.random.default_rng(seed).random((int(np.prod(hi-lo)*1.0)+8,3))*(hi-lo); val=np.random.default_rng(seed+9).random(len(c))
    d,j=cKDTree(c).query(w,k=2); s=np.clip((d[:,1]-d[:,0])/.12,0,1)*.5+.5; return val[j[:,0]]*s+val[j[:,1]]*(1-s)
tag=np.array(tags)[I]; col=np.zeros((len(P),3)); rough=np.full(len(P),.72)
dE=kE.query(P,distance_upper_bound=.012)[0]; dE=np.minimum(dE,.012)
# creases: close to the surface of another part
crease=np.zeros(len(P)); smp=rng.choice(len(P),min(len(P),700000),False); 
kd=cKDTree(P[smp]); d,j=kd.query(P,k=24,distance_upper_bound=.007); oth=np.where(j<len(smp),I[smp][np.minimum(j,len(smp)-1)]!=I[:,None],False)
front=np.where(oth,(np.einsum('ijk,ik->ij',P[smp][np.minimum(j,len(smp)-1)]-P[:,None],Q)>.0004),False)
dd=np.where(front,d,.007).min(1); crease=1-np.clip(dd/.007,0,1)
if SMALL: q=cKDTree(P[::3]); _,j=q.query(P,k=36,workers=2); crease=crease[::3][j].mean(1)
ext=np.array([np.sort(np.ptp(np.array(p['pos']).reshape(-1,3),axis=0))[:2] for p in parts]); thin=np.clip(ext[:,0]/.020,.12,1)[I]*np.clip(ext[:,1]/.03,.35,1)[I]; groove=(ext[:,0]<.0016)[I]
br=patches(P,.030,21); b2=patches(P,.013,55); n1=lattice(P/.004,5); n2_=lattice(P/.0016,6); big=lattice(P/.055,8)
mix=lambda a,b,t:a*(1-t[:,None])+b*t[:,None]
for t in set(tags):
    m=tag==t; dk,md,lt,wr=[hx(h)[None] for h in PAL[t]]; k=m.sum()
    if not k: continue
    val=.48+.20*(br[m]-.5)+.12*(b2[m]-.5)+.17*Q[m,1]+.10*(big[m]-.5)
    if t in('furn','chest'):
        p=P[m] if 'handgun' not in src else P[m][:,[0,2,1]]; warp=lattice(p/np.array([.03,.03,.10]),31)*2.2; g=np.sin((p[:,1]*330+p[:,0]*260+warp*5.0+p[:,2]*14)); fine=lattice(p/np.array([.0022,.0022,.045]),32)
        val=val+.13*np.sign(g)*np.abs(g)**.6+.20*(fine-.5)
    c=np.where((val<.5)[:,None],mix(dk.repeat(k,0),md.repeat(k,0),np.clip(val/.5,0,1)),mix(md.repeat(k,0),lt.repeat(k,0),np.clip((val-.5)/.62,0,1)))
    if t=='cloth': fib=lattice(P[m]/np.array([.0011,.0011,.0011]),72); c=c*(1+.20*(fib-.5))[:,None]
    if t=='wrap': fib=lattice(P[m]/np.array([.0009,.0009,.006]),71); c=c*(1+.22*(fib-.5))[:,None]
    if t in('glow','amber','violet'): q=P[m]; c=mix(md.repeat(k,0),lt.repeat(k,0),np.clip(br[m]*1.1-.2,0,1))
    if t not in('hole','glow','amber','violet','lens'):
        w0=(.0030 if t in('metal','steel','furn','blade','ivory','brass','bronze','slate','ochre','crimson','poly','navy','rust','chest','khaki') else .0018)*(.35+.65*thin[m])                     # painted edge light, then broken wear along the very edge
        soft=np.clip(1-dE[m]/w0,0,1)**1.4*(.26+.26*n1[m])*(.4+.6*thin[m])*~groove[m]; c=mix(c,lt.repeat(k,0),np.clip(soft,0,1))
        th=(.0003+.0017*np.clip((lattice(P[m]/.016,41)-.42)*2.6,0,1)*(.4+.9*n2_[m]))*thin[m]*~groove[m]; worn=np.clip((th-dE[m])/.0005,0,1)*(.88 if t in('metal','steel','brass','bronze','blade','navy','slate','ochre','rust') else .6)
        c=mix(c,wr.repeat(k,0),worn)
        if t in('metal','steel','navy','rust'): sc=np.clip((lattice(P[m]/np.array([.02,.0011,.03]),61)-.80)*8,0,1)*np.clip((big[m]-.5)*5,0,1); c=mix(c,lt.repeat(k,0),sc*.35)
        c=c*(1-.55*crease[m][:,None]**1.5*np.array([1,.96,.88]))
    col[m]=c; rough[m]={'metal':.52,'steel':.45,'brass':.45}.get(t,.78)
img=np.zeros((S,S,3)); img[M]=np.clip(col,0,1); from scipy.ndimage import distance_transform_edt as edt
j=edt(~M,return_distances=False,return_indices=True); img=img[j[0],j[1]]
im=Image.fromarray((img*255).round().astype(np.uint8)); im.save(out[:-4]+'_paint.png')
sc=trimesh.Scene(); from trimesh.visual.material import PBRMaterial; from trimesh.visual import TextureVisuals
tex=im.resize((1024,1024),Image.LANCZOS) if len(sys.argv)>3 else im
UV=np.stack([uv[:,0],1-uv[:,1]],1); mt=PBRMaterial(name='painted',baseColorTexture=tex,metallicFactor=0,roughnessFactor=.8)
GL={'glow':[.10,.42,.55],'amber':[.55,.30,.06],'violet':[.30,.14,.60]}; gls={t:PBRMaterial(name=t,baseColorTexture=tex,metallicFactor=0,roughnessFactor=.4,emissiveFactor=e) for t,e in GL.items()}
if any(k in src for k in('knife','dagger','machete','hatchet','fireaxe','shockbaton')): v2=v2[:,[0,2,1]]*np.array([1,1,-1]); n2=n2[:,[0,2,1]]*np.array([1,1,-1])      # the game holds hand weapons along their own Y axis
jobs=[(nd,nd,mt,lambda i,nd=nd:nodes[i]==nd and tags[i] not in GL) for nd in dict.fromkeys(nodes)]+[(nd+'_Glow'+('' if t=='glow' else '_'+t),nd,gls[t],lambda i,nd=nd,t=t:nodes[i]==nd and tags[i]==t) for t in GL for nd in dict.fromkeys(nodes)]
for nd,par,mt,pick in jobs:
    s=np.array([pick(i) for i in PT])
    if not s.any(): continue
    u,g=np.unique(fi[s],return_inverse=True); me=trimesh.Trimesh(v2[u],g.reshape(-1,3),vertex_normals=n2[u],process=False); me.visual=TextureVisuals(uv=UV[u],material=mt); sc.add_geometry(me,node_name=nd,geom_name=nd,parent_node_name=par if nd!=par else None)
sc.export(out); print('ok')
