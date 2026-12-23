extends "res://geometry.gd"
# All rectangular parts use the centre of the front face as the datum.
const RUBBER=Color("101319")
const WASHER=Color("343b40")
const STEEL=Color("979d9f")
const PEARL=Color("bcbeb9")
func rim(p:Vector3,w:float,h:float,r:float)->PackedVector3Array:
    var ring:=PackedVector3Array()
    for j in 4:
        var a:=PI*.5*j
        var axis:=Vector3(1 if j in [0,3] else -1,1 if j<2 else -1,0)
        var base:=p+axis*Vector3(w*.5-r,h*.5-r,0.)
        for i in 4:
            var angle:=a+PI*i/6.
            ring.append(base+Vector3(cos(angle),sin(angle),0)*r)
    return ring
func plate(p:Vector3,w:float,h:float,d:float,c:Color,r:=.007,b:=.002):
    b=minf(b,minf(w,h)*.15)
    r=clampf(r,b,minf(w,h)*.49)
    var a:=rim(p,w-2*b,h-2*b,r-b*.78)
    var e:=rim(p-Vector3.BACK*b,w,h,r)
    var back:=Vector3.FORWARD*maxf(.0001,d-b)
    for i in 16:
        var j:=(i+1)%16
        quad(p,a[i],a[j],p,c,Vector3.BACK)
        quad(a[i],e[i],e[j],a[j],c.lightened(.062))
        quad(e[i],e[i]+back,e[j]+back,e[j],c.darkened(.19))
func disc(p:Vector3,rad:float,c:Color,segments:=20):
    for i in segments:
        var a:=TAU*i/segments
        var b:=TAU*(i+1)/segments
        quad(p,p+Vector3(cos(a),sin(a),0)*rad,p+Vector3(cos(b),sin(b),0)*rad,p,c,Vector3.BACK)
func roundel(p:Vector3,r:float,d:float,c:Color,steps:=24,rib:=false):
    for i in steps:
        var a:=TAU*i/steps
        var b:=TAU*(i+1)/steps
        var u:=Vector3(cos(a),sin(a),0)
        var v:=Vector3(cos(b),sin(b),0)
        var l:=p+u*r
        var m:=p+v*r
        var back:=Vector3.FORWARD*d
        var hi:=p+u*r*.84-Vector3.FORWARD*r*.167
        var hj:=p+v*r*.84-Vector3.FORWARD*r*.167
        var side:=c.darkened(.32 if rib and i%2 else .049)
        quad(l,l+back,m+back,m,side,(u+v).normalized())
        quad(l,m,hj,hi,c.lightened(.09),(u+v+Vector3.BACK*1.8).normalized())
        var cap:=p+Vector3.BACK*r*.167
        quad(hi,hj,cap,cap,c,Vector3.BACK)
func bolts(p:Vector3,w:float,h:float,r:=.005):
    for sign_x in [-1.,1.]:
        for sign_y in [-1.,1.]:
            var q:=p+Vector3(sign_x*w*.5,sign_y*h*.5,.0017)
            disc(q,r*1.43,RUBBER,8)
            roundel(q+Vector3.BACK*.001,r,.001,STEEL,8)
            box(q+Vector3.BACK*.0028,Vector3(r*1.41,r*.33,.0016),WASHER,Basis(Vector3.BACK,q.x*32.+q.y*7.))
func dial(p:Vector3,r:float,stops:int,phase:float):
    disc(p,r*1.27,RUBBER)
    roundel(p+Vector3.BACK*.007,r,.009,STEEL,24,true)
    box(p+Vector3.BACK*(.01+.166*r)+Vector3(sin(phase),cos(phase),0)*r*.4,Vector3(.003,r*.9,.003),RUBBER,Basis(Vector3.BACK,-phase))
    for j in stops:
        var a:float=lerpf(-2.21,2.21,j/float(stops-1))
        var u:=Vector3(sin(a),cos(a),0)
        box(p+u*r*1.63,Vector3(.0028,r*.4,.002),PEARL,Basis(Vector3.BACK,-a))
func vent(p:Vector3,w:float,h:float,count:int):
    plate(p,w,h,.012,RUBBER,.012,.001)
    for i in count:
        box(p+Vector3(0,h*((i+.5)/count-.5)*.88,.002),Vector3(w*.896,h*.38/count,.004),WASHER,Basis(Vector3.RIGHT,-.34))
