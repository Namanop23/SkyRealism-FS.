#!/usr/bin/env python3
"""Convert KHR_mesh_quantization attributes in a GLB to plain float32 and drop
unused buffers. Godot 4.4 cannot import the KHR_mesh_quantization extension.
Nodes, materials and animations are kept.
Usage: glb_dequantize.py in.glb out.glb
"""
import json, struct, sys

CT={5120:('b',1),5121:('B',1),5122:('h',2),5123:('H',2),5125:('I',4),5126:('f',4)}
CN={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}

def convert(src,dst):
    d=open(src,'rb').read()
    magic,ver,total=struct.unpack('<III',d[:12])
    assert magic==0x46546C67
    off=12; chunks=[]
    while off<total:
        ln,ty=struct.unpack('<II',d[off:off+8]); off+=8
        chunks.append((ty,d[off:off+ln])); off+=ln
    j=json.loads(chunks[0][1]); blob=bytearray(chunks[1][1])
    while len(blob)%4: blob.append(0)
    pos={p['attributes']['POSITION'] for m in j.get('meshes',[]) for p in m['primitives'] if 'POSITION' in p.get('attributes',{})}
    newviews=[]; newblob=bytearray()
    def put(data):
        while len(newblob)%4: newblob.append(0)
        v={'buffer':0,'byteOffset':len(newblob),'byteLength':len(data)}
        newblob.extend(data)
        newviews.append(v)
        return len(newviews)-1
    converted=0; view_map={}
    for ai,a in enumerate(j.get('accessors',[])):
        if 'bufferView' not in a: continue
        bv=j['bufferViews'][a['bufferView']]
        raw=bytes(blob[bv.get('byteOffset',0):bv.get('byteOffset',0)+bv['byteLength']])
        if a['componentType']==5126 or (a['type']=='SCALAR' and a['componentType'] in (5121,5123,5125)):
            key=a['bufferView']
            if key not in view_map:
                nv=put(raw)
                if 'byteStride' in bv: newviews[nv]['byteStride']=bv['byteStride']
                view_map[key]=nv
            a['bufferView']=view_map[key]
            continue
        fmt,size=CT[a['componentType']]; n=CN[a['type']]
        stride=bv.get('byteStride') or size*n
        start=a.get('byteOffset',0)
        count=a['count']; norm=a.get('normalized',False)
        out=bytearray()
        for i in range(count):
            vals=struct.unpack_from('<'+fmt*n,raw,start+i*stride)
            if norm:
                div={5120:127.,5121:255.,5122:32767.,5123:65535.}[a['componentType']]
                vals=tuple(max(-1.,v/div) for v in vals)
            out+=struct.pack('<'+'f'*n,*vals)
        a['bufferView']=put(out)
        a['componentType']=5126
        a.pop('normalized',None)
        a.pop('byteOffset',None)
        if a['type']=='VEC3' and ai in pos:
            xs=[struct.unpack_from('<3f',out,i*12) for i in range(count)]
            a['min']=[min(v[k] for v in xs) for k in range(3)]
            a['max']=[max(v[k] for v in xs) for k in range(3)]
        converted+=1
    for img in j.get('images',[]):
        if 'bufferView' in img:
            bv=j['bufferViews'][img['bufferView']]
            img['bufferView']=put(bytes(blob[bv.get('byteOffset',0):bv.get('byteOffset',0)+bv['byteLength']]))
    j['bufferViews']=newviews
    j['buffers']=[{'byteLength':len(newblob)}]
    for key in ('extensionsUsed','extensionsRequired'):
        if key in j:
            j[key]=[e for e in j[key] if e!='KHR_mesh_quantization']
            if not j[key]: del j[key]
    jb=json.dumps(j,separators=(',',':')).encode()
    while len(jb)%4: jb+=b' '
    out=b'glTF'+struct.pack('<II',2,12+8+len(jb)+8+len(newblob))
    out+=struct.pack('<II',len(jb),0x4E4F534A)+jb
    out+=struct.pack('<II',len(newblob),0x004E4942)+bytes(newblob)
    open(dst,'wb').write(out)
    return converted,len(d),len(out)

if __name__=='__main__':
    a,da,db=convert(sys.argv[1],sys.argv[2])
    print(f"{sys.argv[1]}: converted {a} accessors, {da} -> {db} bytes")
