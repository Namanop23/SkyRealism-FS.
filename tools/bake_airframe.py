"""Build original, indexed glTF airframe and engine parts in metre / Y-up coordinates.
Offline only. Run python tools/bake_airframe.py with numpy and scipy installed.
"""
from pathlib import Path
from math import sin, cos, pi, sqrt
import numpy as np
import json, struct
from scipy.interpolate import PchipInterpolator
ROOT=Path(__file__).resolve().parents[1]/'assets'/'aircraft'
ROOT.mkdir(parents=True,exist_ok=True)
colors={
 'Enamel':('f6f4ed',.13,.28),'Fin':('971428',.11,.30),'Cowling':('ad0d25',.25,.25),
 'Titanium':('949fa9',.74,.32),'Alloy':('c5cfd5',.57,.29),
 'Graphite':('292e38',.57,.43),'Carbon':('111820',.24,.56),
 'Fabric':('c4ccd4',.12,.40),'Nickel':('687381',.6,.38),
 'White':('f8fbff',.1,.35),'Brake':('303638',.25,.67),'Black':('151922',.15,.74)
}
def srgb(hex_):
 return [(int(hex_[i:i+2],16)/255.)**2.2 for i in (0,2,4)]+[1]
def pad(data,fill=b'\0'):return data+fill*((-len(data))%4)
def chunk(tag,data):return struct.pack('<I',len(data))+tag+data
class Model:
 def __init__(self):
  self.groups={}
 def surface(self,name,color,verts,flip=False,wrap=False):
  a=np.array(verts,dtype=float)
  if flip:a=a[::-1]
  r,c,_=a.shape
  v=np.arange(c*r).reshape((r,c))
  i=v[:-1,:-1].reshape(-1)
  ix=np.stack([i,i+c,i+c+1,i,i+c+1,i+1],1).reshape(-1,3)
  tri=a.reshape(-1,3)[ix]
  normals=np.zeros_like(a.reshape(-1,3))
  fn=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
  fn/=np.maximum(np.linalg.norm(fn,axis=1)[:,None],1e-10)
  for col in range(3):np.add.at(normals,ix[:,col],fn)
  if wrap:normals[:c]=normals[-c:]=normals[:c]+normals[-c:]
  nlen=np.linalg.norm(normals,axis=1)[:,None]
  normals/=np.maximum(nlen,1e-10)
  normals[nlen[:,0]<1e-8]=[0,1,0]
  self.groups.setdefault(name,{}).setdefault(color,[]).append((a.reshape(-1,3),normals,ix))
 def save(self,file):
  data=bytearray()
  gltf=dict(asset={'generator':'SkyRealism original airframe modeller','version':'2.0'},scene=0,scenes=[{'nodes':[]}],nodes=[],meshes=[],materials=[],bufferViews=[],accessors=[])
  def emit(a,index=False):
   buf=pad(a.astype('<u2' if index else '<f4').tobytes())
   view=len(gltf['bufferViews'])
   gltf['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=len(buf),target=34963 if index else 34962))
   data.extend(buf)
   acc=dict(bufferView=view,componentType=5123 if index else 5126,count=a.size if index else len(a),type='SCALAR' if index else 'VEC3')
   if not index:acc.update(min=a.min(0).tolist(),max=a.max(0).tolist())
   gltf['accessors'].append(acc)
   return len(gltf['accessors'])-1
  for tag,(hex_,metal,rough) in colors.items():
   gltf['materials'].append(dict(name=tag,doubleSided=True,pbrMetallicRoughness=dict(baseColorFactor=srgb(hex_),metallicFactor=metal,roughnessFactor=rough)))
  for name,parts in self.groups.items():
   prim=[]
   for tag,sets in parts.items():
    coords,norms,triangles=zip(*sets)
    vs=np.vstack(coords)
    counts=np.cumsum([0]+list(map(len,coords)))
    faces=np.vstack([f+o for f,o in zip(triangles,counts)])
    assert len(vs)<65536
    prim.append(dict(attributes=dict(POSITION=emit(vs),NORMAL=emit(np.vstack(norms))),indices=emit(faces,True),material=list(colors).index(tag)))
   gltf['scenes'][0]['nodes'].append(len(gltf['nodes']))
   gltf['nodes'].append(dict(mesh=len(gltf['meshes']),name=name))
   gltf['meshes'].append(dict(name=name,primitives=prim))
  gltf['buffers']=[{'byteLength':len(data)}]
  chunks=chunk(b'JSON',pad(json.dumps(gltf,separators=(',',':')).encode(),b' '))+chunk(b'BIN\0',data)
  (ROOT/file).write_bytes(b'glTF'+struct.pack('<II',2,len(chunks)+12)+chunks)
  print(file,len(chunks)+12,'bytes,',sum(a['count']//3 for a in gltf['accessors'] if a['type']=='SCALAR'),'triangles')
 def lathe(self,node,color,rings,n=48,offset=(0,0,0),flip=False):
  def point(a,k):
   z,r=k[:2]
   y,b=k[2:] if len(k)>2 else (0,r)
   return np.asarray([r*cos(a),y+b*sin(a),z])+offset
  self.surface(node,color,[[point(a,k) for k in rings] for a in np.linspace(0,2*pi,n+1)],flip,True)
def curve(table,stations):
 return PchipInterpolator(np.array(table)[:,0],table,axis=0)(stations)
def foil(u):
 # Rounded leading edge, sharp trailing edge.
 return .2969*sqrt(u)-.126*u-.3516*u*u+.2843*u**3-.1036*u**4
plane=Model()
# Nose, windshield crown, constant-section barrel and upswept APU fairing.
sections=[(-18.80,.012,-.473,.012),(-18.755,.286,-.465,.226),(-18.56,.604,-.423,.489),
 (-18.22,.954,-.359,.728),(-17.8,1.231,-.282,.937),(-17.29,1.46,-.148,1.178),
 (-16.47,1.704,.04,1.56),(-15.72,1.861,.064,1.801),(-14.44,1.955,.012,1.959),
 (-12.94,1.98,0,1.993),(9.79,1.98,0,1.993),(11.1,1.935,.042,1.94),(12.82,1.746,.187,1.761),
 (14.51,1.39,.458,1.443),(16.18,.98,.764,1.026),(17.64,.546,1.013,.539),(18.76,.224,1.164,.231)]
rings=curve(sections,np.r_[np.linspace(-18.8,-18.54,7)[:-1],np.linspace(-18.54,-12.94,22),np.linspace(9.79,18.76,23)])
plane.lathe('Barrel','Enamel',rings,80)
plane.lathe('Details','Titanium',[(18.74,.225,1.164,.232),(18.80,.213,1.164,.22),(18.8,.168,1.164,.176)],28)
plane.lathe('Details','Carbon',[(18.8,.17,1.164,.175),(18.8,.001,1.164,.001)],28)
plane.lathe('Details','Fabric',curve([(-6.3,.01,-1.59,.01),(-4.3,1.61,-1.556,.49),(-1,2.05,-1.412,.786),(3.,1.89,-1.449,.73),(6.6,.01,-1.74,.01)],np.linspace(-6.3,6.6,25)),36)
# Main wings. Stations are span, leading edge, chord, dihedral and thickness ratio.
wing=[(1.19,-5.07,10.8,-1.073,.131),(2.59,-4.39,9.429,-1.028,.128),(6.28,-2.593,6.43,-.776,.113),(10.43,-.48,4.864,-.372,.102),(14.8,1.83,3.19,.074,.101),(17.04,3.026,2.12,.368,.095),(17.45,3.481,1.697,.514,.094)]
stab=[(.63,12.16,5.24,1.059,.096),(2.25,13.167,4.13,1.31,.102),(6.21,15.65,1.72,2.235,.099)]
for side in [-1,1]:
 for is_stab,table in enumerate((wing,stab)):
  stations=curve(table,np.linspace(table[0][0],table[-1][0],9 if is_stab else 25))
  edge=.805 if is_stab else .778
  def surf(u,st,h):
   x,z,ch,y,t=st
   return (side*x,y+ch*(h*5*t*foil(u)+.011*sin(u*pi)),z+ch*u)
  for sign in [-1,1]:
   for f,t,tag in [(0.,.052,'Alloy'),(.052,.164,'Fabric'),(.164,.169,'Nickel'),(.169,.699,'Fabric'),(.699,.705,'Nickel'),(.705,edge,'Fabric')]:
    points=np.linspace(sqrt(f),sqrt(t),8 if f==0 or f==.169 else 3)**2
    plane.surface('Surfaces',tag,[[surf(u,st,sign) for st in stations] for u in points],side*sign<0)
  plane.surface('Surfaces','Graphite',[[surf(edge,st,h) for st in stations] for h in [-1,1]],side>0)
  plane.surface('Surfaces','Fin',[[surf(u,stations[-1],h) for u in np.linspace(0,edge,17)] for h in [-1,1]],side<0)
  if not is_stab:
   for j,x in enumerate([3.48,6.32,8.995,11.412,14.77]):
    st=curve(table,[x])[0]
    z=st[1]+.775*st[2]
    plane.lathe('Details','Fabric',[(-1.91,.01),(-1.35,.173),(-.31,.228),(.56,.213),(1.31,.117),(1.89,.041),(1.95,.01)],14,(side*x,st[3]-.207,z))
   # Sharklets with upturned curved shoulder.
   st=curve([(.34,17.22,3.34,1.81),(.565,17.48,3.47,1.65),(.963,17.63,3.81,1.402),(2.293,17.902,4.793,.66),(2.443,17.925,5.042,.396)],np.linspace(.34,2.443,11))
   for h in [-1,1]:
    plane.surface('Details','Fin',[[(side*(x+h*.052*sin(pi*u)),y,z+ch*u) for u in np.linspace(0,1,11)] for y,x,z,ch in st],h*side<0)
   # Engine pylon, upper and lower fairings.
   pyl=[(-3.83,-.44,.094,.055),(-3.32,-.217,.173,.21),(-2.41,.065,.264,.459),(-.97,.34,.282,.297),(.968,.46,.19,.12),(2.166,.42,.02,.015)]
   prof=curve(pyl,np.linspace(-3.83,2.166,20))
   plane.lathe('Details','Fabric',[(z,w,y,h) for z,y,w,h in prof],20,(side*5.774,-1.349,0))
# Vertical fin.
fin=[(1.,6.4,10.9,.415),(2.,7.45,9.67,.396),(2.5,9.662,7.509,.369),(3.06,10.55,6.788,.324),(8.137,14.835,2.904,.112),(8.267,15.07,2.601,.08)]
for d in [-1,1]:
 for lo,hi,tag in [(0,.023,'Alloy'),(.023,.69,'Fin'),(.69,.695,'Nickel'),(.695,1.,'Fin')]:
  plane.surface('VerticalTail',tag,[[(d*w*10*foil(u),y,z+u*ch) for u in np.linspace(lo,hi,11)] for y,z,ch,w in curve(fin,np.linspace(1.,8.267,25))],d<0)
plane.save('A320.glb')
engine=Model()
# Front lip, nacelle, exhaust sleeve and inlet lining. Normalized to outer radius 1.
engine.lathe('Nacelle','Alloy',[(-1.218,.852),(-1.368,.854),(-1.443,.877),(-1.463,.901),(-1.455,.934),(-1.417,.961),(-1.343,.98),(-1.241,.99)],64)
engine.lathe('Nacelle','Cowling',[(-1.241,.99),(-.932,1.002),(-.603,1.007),(-.049,1.0),(.469,.924),(.641,.875)],64)
engine.lathe('Nacelle','Nickel',[(-.387,1.006),(-.374,1.006)],64)
engine.lathe('Nacelle','Graphite',[(-.21,.966),(.711,.848),(.754,.777),(.714,.723)],48)
engine.lathe('Sleeve','Cowling',[(-.22,1.009),(.26,.978),(.549,.94),(.751,.893),(.755,.851)],56)
engine.lathe('Nacelle','Titanium',[(.642,.71),(.948,.591),(1.41,.399),(1.435,.35)],48)
engine.lathe('Nacelle','Carbon',[(1.435,.35),(1.213,.333),(1.212,.24),(1.258,.21),(1.74,.016)],36)
engine.lathe('Nacelle','Graphite',[(-.866,.823),(-1.117,.845),(-1.218,.853)],64)
engine.lathe('Nacelle','Carbon',[(-.877,.002),(-.873,.833)],56)
engine.lathe('Spinner','Carbon',[(-1.361,.002),(-1.34,.069),(-1.286,.121),(-1.166,.17),(-1.016,.201),(-.908,.215)],40)
def spiral(t,w):
 r=.006+.019*t+w
 depth=np.interp(r,[.002,.069,.121,.17,.201],[-1.361,-1.34,-1.286,-1.166,-1.016])-.004
 return (r*cos(t),r*sin(t),depth)
engine.surface('Spinner','White',[[spiral(t,w) for w in [0,.016]] for t in np.linspace(0,9,81)])
for j in range(36):
 def blade(t,u):
  r=.202+t*.628
  a=2*pi*j/36+t*.113+t*t*.142+(.202-.061*t)*u
  return (r*cos(a),r*sin(a),-1.046+.114*u+.057*t*t-.049*t-.02*sin(pi*u))
 for lo,hi,tag in [(0,.107,'Alloy'),(.107,1,'Nickel' if j%2 else 'Graphite')]:
  engine.surface('Blades',tag,[[blade(t,u) for u in np.linspace(lo,hi,3)] for t in np.linspace(0,1,7)],True)
engine.save('Turbofan.glb')

