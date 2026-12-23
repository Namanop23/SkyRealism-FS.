extends RefCounted
const Geo=preload("res://geometry.gd")
const METAL=Color("939fa5")
const DARK=Color("28333b")
const TRIM=Color("c1cacf")
const WHITE=Color("e2e7e6")
const YELLOW=Color("e8ad24")
const RED=Color("c43431")
const GREEN=Color("268575")

# Reuse the same framed glass module at each stand. Only the gate occupied
# by the player needs the service equipment and dense geometry up close.
static func build(parent):
    var frame:=Geo.new()
    var emit:=Geo.new()
    var guide:=Geo.new()
    for i in range(-6,7):
        var z:=i*6.5
        var base:=Vector3(-372.4,0,z)
        frame.box(base+Vector3.UP*10,Vector3(.57,20,.17),DARK)
        frame.box(base+Vector3(.33,10,0),Vector3(.13,19.9,.23),METAL)
        for h in [4.2,9.6,15.65]:
            frame.box(base+Vector3(1.,h,0),Vector3(2.,.32,6.5),TRIM)
            frame.box(base+Vector3(2.,h-.145,0),Vector3(.13,.40,6.48),DARK)
            emit.box(base+Vector3(2.072,h-.112,0),Vector3(.043,.054,5.97),Color("ffe2af"))
        # A deep cantilever truss carries the arch above the gate.
        var tip:=Vector3(-352.1,20.+cos(z*PI/91.)*5.7,z)
        var heel:=base+Vector3.UP*18.
        var low:=tip-Vector3.UP*1.3
        frame.beam(heel,low,.14,.21,METAL)
        frame.beam(heel,tip,.117,.16,WHITE)
        frame.beam(heel-Vector3.UP*4.,heel.lerp(low,.62),.18,.18,DARK)
        for j in 6:
            var a:=heel.lerp(low,j/6.)
            var b:=heel.lerp(tip,(j+1.)/6.)
            frame.beam(a,b,.087,.093,TRIM)
        if i%2==0:
            frame.box(tip-Vector3.UP*.89,Vector3(.27,1.82,.28),WHITE)
            frame.box(tip-Vector3.UP*1.85,Vector3(.78,.33,1.2),DARK)
            emit.box(tip-Vector3.UP*2.03,Vector3(.71,.065,1.03),Color("ffedbf"))
    for side in [-1.,1.]:
        var p:=Vector3(-368.,1.95,side*24.)
        frame.box(p,Vector3(5.32,4.2,14.5),METAL)
        frame.box(p+Vector3(2.72,.0,0),Vector3(.2,3.72,12.),DARK)
        frame.box(p+Vector3(-.1,2.5,0),Vector3(8.6,.31,16.),TRIM)
        for i in 5:
            frame.box(p+Vector3(2.89,-.32,2.33*(i-2)),Vector3(.16,3.36,.095),YELLOW)
        for j in 3:
            frame.box(p+Vector3(2.83,.1+j*.4,0),Vector3(.11,.039,11.94),STEEL_GREY)
    for i in range(-9,10):
        frame.box(Vector3(-399.,25.5-abs(i)*.39,i*4.5),Vector3(72,.13,.28),METAL)
    parent_instance(parent,frame,true)
    parent_instance(parent,emit,false,true)
    # Apron paint at the nose stand and taxi hold lines, at metre scale.
    for j in range(-8,9):
        var z:=j*91.
        stripe(guide,Vector2(-337.,z),Vector2(-209.,z),.48,DARK,.046)
        stripe(guide,Vector2(-337.,z),Vector2(-209.,z),.24,YELLOW,.057)
        for n in 4:
            var x:float=-328.+n*2.85
            stripe(guide,Vector2(x,z-1.4),Vector2(x,z+1.4),.235,YELLOW,.069)
        for side in [-1.,1.]:
            var a:=Vector2(-355.,z+side*17.)
            var b:=Vector2(-311.,z+side*42.)
            var c:=Vector2(-247.,z+side*42.)
            stripe(guide,a,b,.59,WHITE,.048)
            stripe(guide,a,b,.32,RED,.063)
            stripe(guide,b,c,.59,WHITE,.048)
            stripe(guide,b,c,.32,RED,.063)
            stripe(guide,c,Vector2(-247.,z+side*6.),.17,WHITE,.063)
            for n in 14:
                var x:float=-335.+n*1.58
                stripe(guide,Vector2(x,z+side*30.),Vector2(x-4.7,z+side*36.),.21,RED,.051)
            for n in 8:
                var u:=Vector2(-341,z+side*(26.+n*1.8))
                stripe(guide,u,u+Vector2(-10.,0),.154,WHITE,.046)
        for jx in [-241.,-231.]:
            stripe(guide,Vector2(jx,z-45.5),Vector2(jx,z+45.5),.183,WHITE,.036)
        for i in 15:
            stripe(guide,Vector2(-236.,z+i*6.-42.),Vector2(-236.,z+i*6.-39.),.168,WHITE,.039)
    for z in range(-1490,1491,298):
        for x in [-85.,-84.,-82.,-81.]:
            if x< -83:
                stripe(guide,Vector2(x,z-15.),Vector2(x,z+15.),.33,YELLOW,.088)
            else:
                for n in 10: stripe(guide,Vector2(x,z-15.+3*n),Vector2(x,z-13.5+3*n),.33,YELLOW,.088)
    for side in [-1.,1.]:
        var corner:=Vector2(-116.,1455.*side)
        for n in 25:
            var a:=PI-.5*PI*n/25.
            var b:=PI-.5*PI*(n+1)/25.
            stripe(guide,corner+Vector2(cos(a),side*sin(a))*35.,corner+Vector2(cos(b),side*sin(b))*35.,.39,YELLOW,.088)
    guide.finish(parent,true,false)
    equipment(parent)

const STEEL_GREY=Color("5e717e")
static func parent_instance(parent,g,cast:bool,lit:=false):
    var poses:=[]
    for j in range(-8,9): poses.append(Transform3D(Basis.IDENTITY,Vector3(0.,0.,91.*j)))
    var mesh=g.arrays()
    var mat:=StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo=true
    mat.vertex_color_is_srgb=true
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    mat.roughness=.48
    mat.metallic=.27
    if lit: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mesh.surface_set_material(0,mat)
    return Geo.instances(parent,mesh,poses,cast)

static func stripe(g,a:Vector2,b:Vector2,w:float,c:Color,y:float):
    var d:=(b-a).normalized().orthogonal()*w*.5
    g.quad(Vector3(a.x+d.x,y,a.y+d.y),Vector3(a.x-d.x,y,a.y-d.y),Vector3(b.x-d.x,y,b.y-d.y),Vector3(b.x+d.x,y,b.y+d.y),c,Vector3.UP)

static func equipment(parent):
    var g:=Geo.new()
    for i in 4:
        var p:=Vector3(-344.+i*3.35,.59,-24.)
        g.box(p,Vector3(3.17,.21,1.95),DARK)
        g.box(p+Vector3.UP*.85,Vector3(2.91,1.55,1.86),METAL)
        for side in [-1.,1.]:
            var edge:Vector3=p+Vector3.BACK*side*.943
            g.box(edge+Vector3.UP*.83,Vector3(2.65,1.28,.057),Color("68717a") if i%2 else TRIM)
            g.box(edge+Vector3.UP*.64,Vector3(2.83,.125,.08),GREEN)
            for sign_x in [-1.,1.]:
                g.oval(edge+Vector3(sign_x*.97,-.283,0),Vector3(.28,.28,.148),DARK,8,4)
                g.box(edge+Vector3(sign_x*1.31,.81,0),Vector3(.064,1.43,.11),WHITE)
        g.box(p+Vector3.UP*1.67,Vector3(2.97,.084,1.93),WHITE)
    # Light aluminium stairs docked outside the active gate.
    var pt:=Vector3(-323.,.262,30.)
    for n in 17:
        var step:=pt+Vector3(.29,.191,0)*n
        g.box(step,Vector3(.31,.19,1.65),TRIM)
        for side in [-1.,1.]:
            if n%4==0: g.beam(step+Vector3.BACK*side*.81,step+Vector3(0,.97,side*.81),.05,.05,METAL)
    for side in [-1.,1.]:
        var low:=pt+Vector3(0,.98,.81*side)
        g.beam(low,low+Vector3(.29,.191,0)*16.,.059,.062,YELLOW)
        g.beam(low-Vector3.UP*1.1,low-Vector3.UP*1.1+Vector3(.29,.191,0)*16.,.15,.18,METAL)
        g.beam(low+Vector3(4.48,-1.,0),low+Vector3(4.48,2.03,0),.13,.14,METAL)
    # Parked airport cart. Avoid multiplying wheel geometry for distant bays.
    var sat:=g.finish(parent)
    sat.visibility_range_end=340.
    var cones:=Geo.new()
    for j in 4:
        var r:float=[.201,.125,.091,.04][j]
        var y:float=[0.,.225,.335,.55][j]
        var r1:float=[.125,.091,.04,.028][j]
        var y1:float=[.225,.335,.55,.598][j]
        for i in 10:
            var a:=Vector3(cos(i*.2*PI),0,sin(i*.2*PI))
            var b:=Vector3(cos((i+1)*.2*PI),0,sin((i+1)*.2*PI))
            cones.quad(a*r+Vector3.UP*y,a*r1+Vector3.UP*y1,b*r1+Vector3.UP*y1,b*r+Vector3.UP*y,WHITE if j==1 else Color("fa6629"))
    cones.box(Vector3(0,.023,0),Vector3(.52,.05,.52),DARK)
    var poses:=[]
    for j in range(-3,4):
        for side in [-1.,1.]:
            for i in 6: poses.append(Transform3D(Basis.IDENTITY,Vector3(-333.+i*13.5,.027,j*91.+side*(18.+i*3.6))))
    var mesh:=cones.arrays()
    var paint:=StandardMaterial3D.new()
    paint.vertex_color_use_as_albedo=true
    paint.vertex_color_is_srgb=true
    paint.cull_mode=BaseMaterial3D.CULL_DISABLED
    mesh.surface_set_material(0,paint)
    Geo.instances(parent,mesh,poses,true).visibility_range_end=450.
