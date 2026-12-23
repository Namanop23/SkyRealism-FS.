extends Node3D
const Geo=preload("res://geometry.gd")
# Approximate airframe proportions in metres, followed by gameplay tuning.
# name, length, span, diameter, engine radius, flight mass, wing area, total thrust kN, schemes, sound
const FLEET=[
    ["Airbus A320-200",37.6,35.8,3.96,1.16,64000.,123.,235.,["Air India","IndiGo","British Airways","Lufthansa","Air France","Delta","AirAsia","United"],"airbus",447.],
    ["Boeing 737-800",39.5,35.8,3.76,1.11,66000.,125.,242.,["United","Ryanair","Southwest","American","KLM","Delta","Air India Express"],"boeing",453.],
    ["Boeing 787-9",62.8,60.1,5.77,1.8,201000.,377.,605.,["Air India","Qatar Airways","United","British Airways","KLM","American","ANA"],"boeing",488.],
    ["Airbus A350-900",66.8,64.8,5.96,1.92,220000.,443.,745.,["Qatar Airways","Singapore Airlines","Air India","Delta","Lufthansa","Air France","Emirates"],"airbus",488.],
    ["Boeing 777-300ER",73.9,64.8,6.2,2.04,285000.,437.,1025.,["Emirates","Air India","Singapore Airlines","United","British Airways","American","Qatar Airways"],"cargo",490.],
    ["Airbus A380-800",72.7,79.75,7.14,1.86,445000.,845.,1260.,["Emirates","British Airways","Singapore Airlines","Lufthansa","Qatar Airways"],"airbus",490.],
    ["Boeing 767-300F",54.9,47.6,5.03,1.48,149000.,283.,550.,["UPS","FedEx"],"cargo",459.],
    ["Boeing 747-400",70.7,64.4,6.50,1.55,329000.,541.,1120.,["Lufthansa","UPS","British Airways","KLM","United"],"cargo",495.]
]
# Body, tail, ribbon, title, lower fuselage, nacelles
const PAINT={
    "Air India":["fff9f0","a50729","eeae48","a10828","dcd8cb","be1336"],
    "Air India Express":["fff9f0","ff6621","eb1543","e1581e","ff6718","fb5419"],
    "IndiGo":["ffffff","252786","479ede","2737ab","242386","212f97"],
    "British Airways":["ffffff","142152","ec2442","0e2854","142965","162869"],
    "Lufthansa":["f6faff","192347","fefefe","132744","d7dce5","f5fafc"],
    "Air France":["ffffff","ffffff","dc1630","12254c","e0e7ef","f5fafc"],
    "Delta":["ffffff","15234c","e72245","102449","10244a","172f59"],
    "AirAsia":["dd1525","bf1325","ffffff","ffffff","c70d22","c90819"],
    "United":["f4f6f7","143b95","56bafa","164298","a9b4bd","2551ae"],
    "Ryanair":["ffffff","19285d","f8cf31","19275e","1d2d5c","143483"],
    "Southwest":["2542a3","cb2246","ffca16","ffffff","d62f32","2442a0"],
    "American":["d8dfe3","2361a3","c31432","384758","b8c4cf","c5ced5"],
    "KLM":["4cb6df","ebf5ff","2883c1","ffffff","f5f7f8","82cbeb"],
    "Qatar Airways":["dae1e3","d8dde0","731439","731439","f6f7f9","e4e9ee"],
    "Singapore Airlines":["f7f9fa","102550","ffbe40","112856","d6dfe4","e9edf2"],
    "ANA":["f5fafc","1c409e","3faee6","1d459a","cddce9","e6eff7"],
    "Emirates":["fffcf4","faf9f2","d21a29","ae812b","d1d7db","f6f5ee"],
    "UPS":["fafafa","42261d","f3ac31","42261d","d2d5d6","faf9f7"],
    "FedEx":["fafafa","4c1588","fa6723","531387","d1d9dd","4d1683"]
}
const WHITE=Color("e5edf2")
const STEEL=Color("8796a1")
const GLASS=Color("14293e")
const BLACK=Color("101a26")
var kind:int
var scheme:String
var body_length:float
var span:float
var r:float
var wheel_height:float
var eng:float
var colors: Array[Color]=[]
var wheels:Node3D
var flaps:Array=[]
var spoilers:Array=[]
var fans:Array=[]
var fans_blur:Array=[]
var reversers:Array=[]
var hubs:Array=[]
var hub_radius:Array=[]
var reverse_amount:=0.0
var elevators:Array=[]
var ailerons:Array=[]
var nav:Array=[]
var steady:Array=[]
var fine:=true
var airframe:MeshInstance3D
var letters: Array=[]
var body:=Geo.new()
const CUSTOM=preload("res://assets/aircraft/A320.glb")
const ENGINE=preload("res://assets/aircraft/Turbofan.glb")
const TRAFFIC={
    0:preload("res://assets/traffic/A320_nologo.glb"),
    1:preload("res://assets/traffic/B737_nologo.glb"),
    2:preload("res://assets/traffic/B787_nologo.glb"),
    3:preload("res://assets/traffic/A350_nologo.glb"),
    5:preload("res://assets/traffic/A380_nologo.glb")
}
var engine_mount:=Vector3.ZERO
var disc:ShaderMaterial
var shaft_speed:=0.
var nacelle:StandardMaterial3D
var rotors:Array=[]


func build(k:int,paint:int,detail:=true):
    kind=k
    fine=detail
    var data:Array=FLEET[k]
    scheme=data[8][paint%data[8].size()]
    body_length=data[1]
    span=data[2]
    r=data[3]*.5
    eng=data[4]
    wheel_height=maxf(r*1.66,eng*2.12+.92)
    for c in PAINT[scheme]: colors.append(Color(c))
    if not fine and TRAFFIC.has(k):
        parked()
        return
    if fine:
        nacelle=StandardMaterial3D.new()
        nacelle.albedo_color=colors[5]
        nacelle.roughness=.25
        nacelle.metallic=.25
        nacelle.cull_mode=BaseMaterial3D.CULL_DISABLED
        disc=ShaderMaterial.new()
        disc.shader=preload("res://fan.gdshader")
    if k==0:
        build_a320()
        undercarriage()
        body=null
        return
    fuselage()
    tail()
    for side in [-1,1]:
        wings(side)
        turbine(side,.302 if k in [5,7] else .355,-.072)
        if k in [5,7]: turbine(side,.608,.038)
    airframe=body.finish(self)
    airframe.material_override.roughness=.24
    airframe.material_override.metallic=.12
    airframe.material_override.clearcoat_enabled=true
    airframe.material_override.clearcoat=.65
    airframe.material_override.clearcoat_roughness=.18
    body=null
    if fine: undercarriage()

func parked():
    # Reuse the imported mesh and its texture for every occurrence of a given type.
    var model:Node3D=TRAFFIC[kind].instantiate()
    var mesh:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
    var bounds:AABB=mesh.transform*mesh.mesh.get_aabb()
    model.rotation.y=PI*.5
    var y_scale:float=[11.76,12.54,17.03,17.05,18.5,24.1][kind]/bounds.size.y
    model.scale=Vector3(body_length/bounds.size.x,y_scale,span/bounds.size.z)
    var center:=bounds.get_center()
    center.y=bounds.position.y+[2.81,2.70,4.32,4.1,4.2,4.31][kind]/y_scale
    model.position=-(model.basis*center)
    add_child(model)
    airframe=mesh
    body=null

func enamel(is_fin:bool)->ShaderMaterial:
    var m:=ShaderMaterial.new()
    m.shader=preload("res://enamel.gdshader")
    for prop in [["paint",colors[0]],["belly",colors[4]],["tail",colors[1]],["accent",colors[2]],["fin",is_fin],["aft",scheme in ["Air India","IndiGo","Southwest","UPS"]],["trim",scheme in ["IndiGo","United","British Airways","Ryanair"]]]:
        m.set_shader_parameter(prop[0],prop[1])
    return m

func build_a320():
    var shell:Node3D=CUSTOM.instantiate()
    add_child(shell)
    var fin:=enamel(true)
    var white:=enamel(false)
    for part in shell.find_children("*","MeshInstance3D",true,false):
        for i in part.mesh.get_surface_count():
            var matname:String=part.mesh.surface_get_material(i).resource_name
            if matname=="Fin": part.set_surface_override_material(i,fin)
            if matname=="Enamel":
                airframe=part
                part.set_surface_override_material(i,white)
    var detail:=Geo.new()
    for side in [-1.,1.]:
        var title:=Label3D.new()
        title.text=scheme.to_upper()
        title.font_size=105
        title.outline_size=0
        title.pixel_size=minf(.0081,6.17/(title.text.length()*61.))
        title.modulate=colors[3]
        title.shaded=true
        title.double_sided=false
        title.position=Vector3(side*1.756,.954,-9.334)
        title.rotation.y=side*PI*.5
        title.rotate_object_local(Vector3.RIGHT,-.49)
        add_child(title)
        letters.append(title)
        var reg:=Label3D.new()
        reg.text="VT-SRB" if scheme=="Air India" else "SK-320"
        reg.font_size=52
        reg.pixel_size=.00376
        reg.outline_size=0
        reg.shaded=true
        reg.modulate=colors[3]
        reg.double_sided=false
        reg.position=Vector3(side*1.883,.682,10.026)
        reg.rotation.y=side*PI*.5
        reg.rotate_object_local(Vector3.RIGHT,-.345)
        add_child(reg)
        marker(Vector3(side*17.53,.779,3.83),Color("24ff87") if side>0 else Color("ff2137"),false)
        marker(Vector3(side*17.49,.668,5.12),WHITE,true)
        turbo(Vector3(side*5.774,-1.657,-3.003),eng)
        var stations:=[[1.96,-.99,3.278,2.24],[6.28,-.71,2.409,1.419],[12.4,-.10,3.421,.891],[17.12,.398,4.704,.457]]
        for j in 3:
            var a:Array=stations[j]
            var b:Array=stations[j+1]
            var v1:=Vector3(a[0]*side,a[1],a[2])
            var v2:=Vector3(b[0]*side,b[1],b[2])
            movable(v1,v2,a[3],b[3],ailerons if j==2 else flaps)
            if j<2:
                var offset:=Vector3(0,.18,-.743)
                movable(v1+offset,v2+offset,.689,.661,spoilers)
        movable(Vector3(1.08*side,1.152,16.394),Vector3(6.183*side,2.26,17.021),.998,.351,elevators)
    for z in [-7.21,1.71,6.72]:
        detail.beam(Vector3(0,1.96,z),Vector3(0,2.272,z+.152),.052,.212,WHITE)
    detail.finish(self)
    marker(Vector3(0,2.021,-1.63),Color("ff3434"),true)
    marker(Vector3(0,-2.183,.148),Color("ff3434"),true)
    marker(Vector3(0,8.23,16.73),Color("fffcdd"),true)

func turbo(p:Vector3,u:float):
    if p.x<0. and engine_mount.is_zero_approx(): engine_mount=p
    var engine:Node3D=ENGINE.instantiate()
    engine.scale=Vector3.ONE*u
    engine.position=p
    add_child(engine)
    for part in engine.find_children("*","MeshInstance3D",true,false):
        for i in part.mesh.get_surface_count():
            if part.mesh.surface_get_material(i).resource_name=="Cowling":part.set_surface_override_material(i,nacelle)
        if part.name=="Blades":
            fans.append(part)
        if part.name=="Spinner": rotors.append(part)
        if part.name=="Sleeve": reversers.append({"node":part,"base":0.,"u":.68})
    var blur:=MeshInstance3D.new()
    var face:=QuadMesh.new()
    face.size=Vector2(1.69,1.69)
    blur.mesh=face
    blur.material_override=disc
    blur.position.z=-1.103
    blur.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    engine.add_child(blur)
    fans_blur.append(blur)

func loft(origin:Vector3,profile:Array,slices:int,paints:Array,plane:=false):
    # profile rows are z, horizontal radius, centre y, vertical radius
    for j in range(profile.size()-1):
        var a: Array=profile[j]
        var b: Array=profile[j+1]
        for u in slices:
            var t:=TAU*u/slices
            var e:=TAU*(u+1)/slices
            var h:=sin((t+e)*.5)
            var c:Color=paints[j%paints.size()]
            if plane:
                c=colors[0]
                if h<-.5: c=colors[4]
                if h<-.41 and h>-.54 and scheme in ["IndiGo","Ryanair","Singapore Airlines","United","Southwest","ANA","UPS","British Airways"]: c=colors[2]
                if scheme=="Singapore Airlines" and h<-.23 and h>-.41: c=colors[1]
                if (float(a[0])>=body_length*.305) and scheme in ["UPS","Air India","IndiGo","Southwest","FedEx"]: c=colors[1]
            var p:=origin+Vector3(cos(t)*a[1],a[2]+sin(t)*a[3],a[0])
            var q:=origin+Vector3(cos(e)*a[1],a[2]+sin(e)*a[3],a[0])
            var v:=origin+Vector3(cos(e)*b[1],b[2]+sin(e)*b[3],b[0])
            var w:=origin+Vector3(cos(t)*b[1],b[2]+sin(t)*b[3],b[0])
            var n:Vector3=(q-p).cross(w-p).normalized()
            if n.is_zero_approx(): n=(v-p).cross(w-p).normalized()
            var mid:float=(t+e)*.5
            var radial:=Vector3(cos(mid),sin(mid),0.)
            if n.dot(radial)<0.:
                n=-n
            body.quad(p,q,v,w,c,n)

func fuselage():
    var L:=body_length
    var high:=1.21 if kind==5 else 1.0
    var hump:=1.35 if kind==7 else high
    var rings=[
        [-.5*L,.009*r,-.16*r,.008*r],[-.494*L,.31*r,-.16*r,.26*r],
        [-.478*L,.58*r,-.13*r,.48*r],[-.455*L,.83*r,-.085*r,.715*r],
        [-.429*L,.949*r,.01*r,.952*r*high],[-.397*L,.994*r,(hump-high)*r*.9,r*hump],
        [-.333*L,r,(hump-high)*r*.9,r*hump],[-.232*L,r,(hump-high)*r*.87,r*hump],
        [-.15*L,r,0.,r*high],[.275*L,r,0.,r*high],[.313*L,.986*r,.018*r,.972*r*high],
        [.354*L,.904*r,.105*r,.86*r*high],[.41*L,.657*r,.28*r,.64*r*high],
        [.48*L,.25*r,.494*r,.264*r],[.5*L,.067*r,.55*r,.065*r],[.501*L,.005,.55*r,.005]]
    loft(Vector3.ZERO,rings,96 if fine else 24,[WHITE],true)
    for s in [-1,1]:
        var side:=float(s)
        var front:=-.48*L
        var offset:=.59*r if kind==7 else 0.
        var base:=Vector3(0,offset,0)
        if kind==7: front+=L*.031
        # Faceted windshield and side windows
        for i in 3:
            var ax:float=[.02,.456,.75,.899][i]
            var bx:float=[.442,.731,.901,.966][i]
            var za:float=[0.,.012,.028][i]
            var zb:float=[.011,.027,.049][i]
            var glass:=GLASS if kind!=3 else BLACK
            body.quad(base+Vector3(side*ax*r,.285*r,front+L*za),
                base+Vector3(side*bx*r,.277*r,front+L*zb),
                base+Vector3(side*(bx-.03)*r,.55*r,front+L*(zb+.012)),
                base+Vector3(side*ax*.92*r,.575*r,front+L*(za+.015)),glass,Vector3(side*.55,.4,-.7).normalized())
        if not fine: continue
        var decks:=2 if kind in [5,7] else 1
        for deck in decks:
            var y:=r*(.12 if decks==1 else (-.127 if deck==0 else .587))
            if kind==7: y=r*(.125 if deck==0 else .96)
            var window_x:=sqrt(1.-pow(y/(r*high),2.)) if kind!=7 or deck==0 else .884
            var space:=.81
            var count:=int(.729*L/space)
            var stops:=[0,int(count*.43),int(count*.56),count-1]
            if L>46.: stops=[0,int(count*.27),int(count*.56),int(count*.805),count-1]
            if kind==7 and deck==1: count=int(.176*L/space)
            for i in count:
                var z:=-.397*L+i*space
                var px:float=side*(r*window_x+.006-maxf(0,absf(z/L+.042)-.35)*r*.355)
                var tilt:=Basis(Vector3.BACK,side*y/r*.8)
                if i in stops:
                    body.box(Vector3(px-side*.086,y-.27,z),Vector3(.226,1.82,.91),STEEL,tilt)
                    body.box(Vector3(px-side*.074,y-.27,z),Vector3(.22,1.73,.837),colors[0],tilt)
                    body.box(Vector3(px+side*.012,y+.083,z),Vector3(.12,.21,.172),GLASS,tilt)
                elif kind!=6 and scheme!="UPS":
                    var col:=Color("44617a") if i%7==0 else GLASS
                    body.box(Vector3(px,y,z),Vector3(.052,.35,.276),col,tilt)
                    body.box(Vector3(px+.008*side,y,z),Vector3(.047,.425,.202),col,tilt)
        # Recessed cargo hatches and belly fairing
        for z in [-.24,.215]:
            body.box(Vector3(side*.901*r,-.394*r,L*z),Vector3(.068,.036,2.15),STEEL)
        var label:=Label3D.new()
        label.text=scheme.to_upper()
        label.font_size=80
        label.outline_size=0
        label.modulate=colors[3]
        label.shaded=true
        label.double_sided=false
        label.pixel_size=minf(r*.0047,.228*L/(label.text.length()*55.))
        label.rotation.y=side*PI*.5
        label.position=Vector3(side*r*.925,r*.444,-L*.239)
        label.rotate_object_local(Vector3.RIGHT,-.439)
        if kind==7:
            label.position=Vector3(side*r*1.017,r*.45,-L*.241)
        if kind==5:
            label.position.y=.21*r
        if kind==5: label.position.x=side*r*1.01
        add_child(label)
        letters.append(label)
    if fine:
        body.box(Vector3(0,r*high,.048*L),Vector3(.105,.58,.53),WHITE)
        body.beam(Vector3(0,r*high,-.155*L),Vector3(0,r*high+.3,-.155*L+.2),.065,.26,WHITE)
        marker(Vector3(0,r*high+.09,-.045*L),Color("ff3434"),true)
        marker(Vector3(0,-r*high-.06,0),Color("ff3825"),true)

func panel(a:Vector3,b:Vector3,c:Vector3,d:Vector3,h:float,col:Color):
    var t:=Vector3(0,h,0)
    body.quad(a,b,c,d,col,Vector3.UP)
    body.quad(a-t,b-t,c-t,d-t,col.darkened(.07),Vector3.DOWN)
    body.quad(a,b,b-t,a-t,STEEL)
    body.quad(b,c,c-t,b-t,col)
    body.quad(c,d,d-t,c-t,STEEL)

func tail():
    var L:=body_length
    var high:=r*3.94
    var a:=Vector3(0,r*.55,.206*L)
    var b:=Vector3(0,high,.388*L)
    var c:=Vector3(0,high*.985,.455*L)
    var d:=Vector3(0,.66*r,.465*L)
    for signum in [-1,1]:
        var s:=float(signum)
        var n:=Vector3.RIGHT*s
        var edge:=n*.19
        var top:=n*.066
        body.quad(a+edge,b+top,c+top,d+edge,colors[1],n)
        body.quad(a+edge,b+top,b,a,STEEL)
        body.quad(c+top,d+edge,d,c,colors[1])
        body.quad(b+top,c+top,c,b,colors[1])
        # Colour sweeps across the fin
        for i in 3:
            var ratio:=float(i)*.103+.38
            var color:Color=colors[2]
            if scheme=="Emirates": color=[Color("15202b"),Color("ffffff"),Color("008853")][i]
            elif scheme=="British Airways": color=[Color("df2938"),WHITE,Color("d41f3d")][i]
            elif scheme=="Air France": color=[Color("1b3b82"),Color("274993"),Color("ed2345")][i]
            elif scheme=="Air India": color=[Color("ff623f"),Color("7a0b3f"),Color("ffc65c")][i]
            elif i==1: color=colors[1]
            var f:=.262 if kind!=6 else .17
            body.quad(a.lerp(b,ratio)+edge,d.lerp(c,ratio+f)+edge,d.lerp(c,ratio+f+.099)+edge,a.lerp(b,ratio+.099)+edge,color,n)
        var mid:=Vector3(s*r*.6,r*.67,.327*L)
        var end:=Vector3(s*span*.204,r*1.07,.427*L)
        var te:=Vector3.BACK*L
        panel(mid,end,end+te*.043,mid+te*.091,r*.076,WHITE)
        if fine:
            movable(mid+te*.09,end+te*.042,L*.022,L*.01,elevators)
    if fine: marker(Vector3(0,high+.06,L*.424),Color("fffde7"),true)

func wings(s:float):
    var L:=body_length
    var half:=span*.5
    var a:=Vector3(s*r*.67,-r*.437,-.143*L)
    var b:=Vector3(s*half*.405,-r*.29,-.027*L)
    var c:=Vector3(s*half,.465*r,.194*L)
    var te:=Vector3.BACK*L
    var d:=a+te*.283
    var e:=b+te*.129
    var f:=c+te*.032
    panel(a,b,e,d,r*.18,WHITE)
    panel(b,c,f,e,r*.074,WHITE)
    var high:=c+Vector3(s*.4,r*.83,L*.039)
    if kind in [2,4,6]:
        panel(c,c+Vector3(s*r*.64,.44,.045*L),c+Vector3(s*r*.62,.43,.056*L),f,.047,WHITE)
        high=c
    else:
        body.quad(c,high,high+te*.018,f,colors[1],Vector3.RIGHT*s)
        body.quad(c,high,high+te*.018,f,colors[1],Vector3.LEFT*s)
        body.beam(c,high,.084,.097,STEEL)
        if kind==1:
            body.quad(c,c+Vector3(s*.6,-1.,1.),c+Vector3(s*.6,-1.,1.38),f,colors[1],Vector3.RIGHT*s)
    if not fine: return
    marker(high,Color("24ff87") if s>0 else Color("ff2137"),false)
    marker(f,WHITE,true)
    for p in [Vector2(.10,.98),Vector2(.05,.62),Vector2(.64,.965)]:
        var inner:bool=p.x>.08 and p.y>.97
        var v0:=d if inner else e
        var v1:=e if inner else f
        var setlist:=ailerons if p.x>.63 else flaps
        movable(v0.lerp(v1,p.x),v0.lerp(v1,p.y),L*(.037 if inner else (.021 if p.x<.6 else .014)),L*(.033 if inner else .012),setlist)
    for t in [.09,.245,.395,.55]:
        var start:=b.lerp(c,t)
        var end:=e.lerp(f,t)
        body.beam(start,end,.031,.026,STEEL)
        body.beam(start.lerp(end,.65)+Vector3.DOWN*.254,end+Vector3(0,-.24,.046*L),.26,.226,STEEL)
    movable(e+Vector3(0,.061,-.047*L),e.lerp(f,.56)+Vector3(0,.062,-.02*L),L*.031,L*.014,spoilers)
    body.beam(b,c,.102,.086,Color("b3c3cc"))
    body.beam(b.lerp(e,.21),c.lerp(f,.21),.025,.025,STEEL)
    body.beam(b.lerp(e,.76),c.lerp(f,.76),.025,.025,STEEL)

func movable(a:Vector3,b:Vector3,w:float,h:float,collection:Array):
    var m:=Geo.new()
    m.quad(Vector3.ZERO,b-a,b-a+Vector3.BACK*h,Vector3.BACK*w,Color("aabac9"),Vector3.UP)
    var node:=m.finish(self)
    node.position=a
    collection.append(node)

func turbine(side:float,ratio:float,z:float):
    var P:=Vector3(side*span*.5*ratio,-wheel_height+eng+.73 + (r*.45 if ratio>.5 else 0.),body_length*z)
    var u:=eng
    if fine:
        turbo(P,u)
        body.beam(P+Vector3(0,.719*u,-.69*u),P+Vector3(0,u*1.45,u*1.28),u*.4,u*.62,STEEL)
        return
    var sections:=[[1.62,.055],[1.34,.274],[1.06,.383],[1.07,.675],[.7,.705],[.665,.898],[.24,.972],[-1.385,1.],[-1.55,.917],[-1.546,.867],[-1.14,.825],[-1.13,.10],[-1.51,.018]]
    var rings:=[]
    for v in sections: rings.append([v[0]*u,v[1]*u,0.,v[1]*u])
    loft(P,rings,64 if fine else 16,[STEEL,BLACK,BLACK,Color("455267"),GLASS,colors[5],colors[5],STEEL,WHITE,BLACK,GLASS,STEEL])
    body.beam(P+Vector3(0,.62*u,-.69*u),P+Vector3(0,u*1.45,u*1.28),u*.4,u*.62,STEEL)

func marker(pos:Vector3,c:Color,flash:bool):
    var light:=MeshInstance3D.new()
    var ball:=SphereMesh.new()
    ball.radius=.123
    ball.height=.246
    ball.radial_segments=8
    ball.rings=4
    light.mesh=ball
    var mat:=StandardMaterial3D.new()
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color=c
    light.material_override=mat
    light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(light)
    light.position=pos
    if flash: nav.append(light)
    else: steady.append(light)

func undercarriage():
    wheels=Node3D.new()
    add_child(wheels)
    var trunks:=Geo.new()
    for i in (5 if kind in [5,7] else 3):
        var s:=(-1 if i%2 else 1)
        var xx:=0. if i==0 else (r*(1.83 if i<3 else .758)*s)
        var zz:=body_length*(-.354 if i==0 else (.065 if i<3 else .129))
        var h:=.378 if i==0 else (.512 if kind<2 else .65)
        var pos:=Vector3(xx,-wheel_height+h,zz)
        trunks.beam(Vector3(xx,-r*.37,zz),pos,.20,.20,STEEL)
        trunks.beam(Vector3(xx*.61,-r*.496,zz+.83),pos+Vector3.UP*.25,.126,.126,STEEL)
        var count:=1 if i==0 or kind<2 else (3 if kind==4 or i>2 else 2)
        for j in count:
            var axle:=pos+Vector3.BACK*(j-(count-1)*.5)*h*2.27
            trunks.beam(pos,axle+Vector3.UP*.02,.24,.21,STEEL)
            for side in [-1,1]:
                for rim in 2:
                    var tire:=MeshInstance3D.new()
                    var c:=CylinderMesh.new()
                    c.radial_segments=32
                    c.rings=1
                    c.top_radius=h*(.55 if rim else 1.)
                    c.bottom_radius=c.top_radius
                    c.height=h*(.775 if rim else .72)
                    tire.mesh=c
                    var mat:=StandardMaterial3D.new()
                    mat.albedo_color=STEEL if rim else Color("161b22")
                    mat.metallic=.72 if rim else 0.
                    mat.roughness=.28 if rim else .89
                    tire.material_override=mat
                    var hub_node:=Node3D.new()
                    wheels.add_child(hub_node)
                    hub_node.position=axle+Vector3.RIGHT*side*h*.58
                    hub_node.add_child(tire)
                    tire.position=Vector3.ZERO
                    tire.rotation.z=PI*.5
                    hubs.append(hub_node)
                    hub_radius.append(h)
    trunks.finish(wheels)

func animate(dt:float,sim):
    wheels.visible=sim.legs>.035
    wheels.scale.y=maxf(.025,sim.legs)
    for f in flaps: f.rotation.x=sim.flap_amount*.626
    for f in spoilers: f.rotation.x=-sim.spoiler_amount*.84
    for f in elevators: f.rotation.x=-sim.stick.y*.38
    for f in ailerons: f.rotation.x=signf(f.position.x)*sim.stick.x*-.38
    var rpm:float=(.076+.924*sim.power) if sim.running else 0.
    shaft_speed=move_toward(shaft_speed,rpm,dt*(.48 if sim.running else .201))
    if dt==0. and (sim.time<=0. or not sim.running): shaft_speed=rpm
    for f in fans:
        f.visible=shaft_speed<.295
        if f.visible:f.rotate_z(dt*shaft_speed*241.)
    for f in rotors:f.rotate_z(dt*shaft_speed*241.)
    disc.set_shader_parameter("power",shaft_speed)
    for b in fans_blur:b.visible=shaft_speed>.014
    reverse_amount=move_toward(reverse_amount,1. if sim.ground and sim.reverse and sim.running else 0.,dt*1.6)
    for r in reversers:
        var node:MeshInstance3D=r.node
        node.position.z=float(r.base)+reverse_amount*float(r.u)*.82
    if sim.ground:
        for i in hubs.size():
            hubs[i].rotate_x(-dt*sim.speed/maxf(.22,float(hub_radius[i])))
    for f in nav: f.visible=sim.beacon and fmod(sim.time,1.29)<.114
    for f in steady: f.visible=sim.beacon
