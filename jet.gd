extends Node3D
const Geo=preload("res://geometry.gd")
# Approximate airframe proportions in metres, followed by gameplay tuning.
# name, length, span, diameter, engine radius, flight mass, wing area, total thrust kN, schemes, sound
const FLEET=[
    ["Airbus A320-200",37.6,35.8,3.96,1.16,64000.,123.,235.,["Air India","IndiGo","British Airways","Lufthansa","Air France","Delta","AirAsia","United"],"airbus"],
    ["Boeing 737-800",39.5,35.8,3.76,1.11,66000.,125.,242.,["United","Ryanair","Southwest","American","KLM","Delta","Air India Express"],"boeing"],
    ["Boeing 787-9",62.8,60.1,5.77,1.8,201000.,377.,605.,["Air India","Qatar Airways","United","British Airways","KLM","American","ANA"],"boeing"],
    ["Airbus A350-900",66.8,64.8,5.96,1.92,220000.,443.,745.,["Qatar Airways","Singapore Airlines","Air India","Delta","Lufthansa","Air France","Emirates"],"airbus"],
    ["Boeing 777-300ER",73.9,64.8,6.2,2.04,285000.,437.,1025.,["Emirates","Air India","Singapore Airlines","United","British Airways","American","Qatar Airways"],"cargo"],
    ["Airbus A380-800",72.7,79.75,7.14,1.86,445000.,845.,1260.,["Emirates","British Airways","Singapore Airlines","Lufthansa","Qatar Airways"],"airbus"],
    ["Boeing 767-300F",54.9,47.6,5.03,1.48,149000.,283.,550.,["UPS","FedEx"],"cargo"],
    ["Boeing 747-400",70.7,64.4,6.50,1.55,329000.,541.,1120.,["Lufthansa","UPS","British Airways","KLM","United"],"cargo"]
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
var elevators:Array=[]
var ailerons:Array=[]
var nav:Array=[]
var steady:Array=[]
var fine:=true
var airframe:MeshInstance3D
var letters: Array=[]
var body:=Geo.new()
var lacquer:=ShaderMaterial.new()
var rudder:Node3D
var door:Node3D
var door_home:=Vector3.ZERO
var fin_height:float

func finish_light(zenith:Color,horizon:Color,dir:Vector3,sun:Color,day:float,wet:bool):
    lacquer.set_shader_parameter("sky_top",zenith)
    lacquer.set_shader_parameter("sky_rim",horizon)
    lacquer.set_shader_parameter("sun_dir",dir)
    lacquer.set_shader_parameter("sun_tint",sun)
    lacquer.set_shader_parameter("day",day)
    lacquer.set_shader_parameter("night",1.-day)
    lacquer.set_shader_parameter("wet",float(wet))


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
    fuselage()
    tail()
    for side in [-1,1]:
        wings(side)
        turbine(side,.302 if k in [5,7] else .355,-.072)
        if k in [5,7]: turbine(side,.608,.038)
    lacquer.shader=preload("res://aircraft.gdshader")
    lacquer.set_shader_parameter("radius",r)
    lacquer.set_shader_parameter("length_m",body_length)
    airframe=body.finish(self,true,true,lacquer)
    body=null
    if fine:
        undercarriage()
        # Split rudder tab, articulated on its own hinge.
        var fin:=Geo.new()
        var base:=Vector3(0,r*.67,body_length*.465)
        var tip:=Vector3(0,fin_height*.985,body_length*.455)
        fin.quad(Vector3.ZERO,tip-base,tip-base+Vector3.BACK*body_length*.014,Vector3.BACK*body_length*.027,colors[1])
        rudder=fin.finish(self)
        rudder.position=base

func loft(origin:Vector3,profile:Array,slices:int,paints:Array,plane:=false):
    # Each station supplies its own normals, keeping the metal smooth across
    # paint seams. The intake is traced from the exhaust in towards the fan.
    var prev:=PackedVector3Array()
    var prev_norm:=PackedVector3Array()
    var handed:=1. if plane else -1.
    for j in profile.size():
        var row:Array=profile[j]
        var front:Array=profile[maxi(0,j-1)]
        var aft:Array=profile[mini(profile.size()-1,j+1)]
        var ring:=PackedVector3Array()
        var normals:=PackedVector3Array()
        for u in slices+1:
            var t:=TAU*u/slices
            var h:=sin(t)
            var v:=cos(t)
            var a:=Vector3(v*row[1],row[2]+h*row[3],row[0])
            var tangent:=Vector3(-h*row[1],v*row[3],0.)
            var slope:=Vector3(v*(aft[1]-front[1]),aft[2]-front[2]+h*(aft[3]-front[3]),aft[0]-front[0])
            var normal:=tangent.cross(slope).normalized()*handed
            if j==0: normal=Vector3.FORWARD*handed
            if j==profile.size()-1: normal=Vector3.BACK*handed
            ring.append(origin+a)
            normals.append(normal)
            if j==0 or u==0: continue
            var c:Color=paints[(j-1)%paints.size()]
            if plane:
                var latitude:=sin(t-PI/slices)
                var fraction:float=front[0]/body_length
                c=colors[0]
                if latitude<-.50: c=colors[4]
                if latitude<-.396 and latitude>-.515 and scheme in ["IndiGo","Ryanair","Singapore Airlines","United","Southwest","ANA","UPS","British Airways"]: c=colors[2]
                if scheme=="Singapore Airlines" and latitude<-.18 and latitude>-.4: c=colors[1]
                if fraction>=.305 and scheme in ["UPS","Air India","IndiGo","Southwest","FedEx"]: c=colors[1]
                if fraction>.47: c=Color("91989d")
            var n:=body.normals.size()
            if plane:
                body.quad(prev[u-1],prev[u],ring[u],ring[u-1],c,normal)
                body.normals[n]=prev_norm[u-1]
                body.normals[n+1]=prev_norm[u]
                body.normals[n+3]=normals[u-1]
            else:
                body.quad(prev[u],prev[u-1],ring[u-1],ring[u],c,normal)
                body.normals[n]=prev_norm[u]
                body.normals[n+1]=prev_norm[u-1]
                body.normals[n+2]=normals[u-1]
        prev=ring
        prev_norm=normals

func fuselage():
    var L:=body_length
    var high:=1.21 if kind==5 else 1.0
    var hump:=1.35 if kind==7 else high
    var blunt:float=[1.,.90,.88,.89,.94,1.08,.96,1.0][kind]
    var rings:=[]
    # Non-uniform station spacing retains the curvature at the radome and APU.
    for row in [[-.5,.002,-.15,.002],[-.499,.115,-.15,.098],[-.496,.246,-.15,.212],[-.489,.423,-.142,.35],[-.478,.605,-.123,.48],[-.465,.744,-.117,.59],[-.455,.83,-.082,.725],[-.441,.908,-.027,.87],[-.429,.953,.016,.937],[-.413,.984,.02,.974],[-.396,.998,0.,1.],[-.331,1.,0.,1.],[-.243,1.,0.,1.],[-.21,1.,0.,1.],[-.155,1.,0.,1.],[-.07,1.,0.,1.],[.11,1.,0.,1.],[.244,1.,0.,1.],[.275,1.,0.,1.],[.305,.994,.008,.99],[.328,.972,.035,.943],[.354,.914,.103,.859],[.384,.802,.198,.739],[.41,.671,.276,.64],[.45,.438,.408,.434],[.48,.25,.494,.264],[.495,.117,.547,.131],[.5,.073,.55,.071],[.5,.005,.55,.005]]:
        var z:float=row[0]
        var correction:float=lerpf(blunt,1.,smoothstep(-.49,-.426,z))
        var deck:float=(hump-high)*smoothstep(-.483,-.394,z)*(1.-smoothstep(-.246,-.14,z))
        rings.append([z*L,row[1]*r*correction,(row[2]+deck*.91)*r,r*row[3]*(lerpf(1.,high,smoothstep(-.48,-.412,z))+deck)*correction])
    loft(Vector3.ZERO,rings,64 if fine else 16,[WHITE],true)
    for s in [-1,1]:
        var side:=float(s)
        # Follow the nose contour with framed, swept cockpit glazing.
        var foot:=[[.023,.236,-.479],[.442,.225,-.471],[.662,.214,-.454],[.855,.20,-.433],[.926,.20,-.416]]
        var top:=[[.02,.496,-.459],[.401,.497,-.454],[.587,.477,-.443],[.775,.449,-.428],[.87,.433,-.415]]
        var extra:=.61 if kind==7 else (.125 if kind==5 else 0.)
        for i in 4:
            var pts:=[]
            for pair in [foot[i],foot[i+1],top[i+1],top[i]]:
                var y:float=(pair[1]+extra)*r
                var z:float=pair[2]*L+(L*.025 if kind==7 else 0.)
                var x:float=pair[0]*r
                # Intersect the window corners with the loft along the radial direction.
                for n in range(1,13):
                    var a:Array=rings[n-1]
                    var b:Array=rings[n]
                    if a[0]<=z and z<=b[0]:
                        var f:float=(z-a[0])/(b[0]-a[0])
                        var ry:=lerpf(a[3],b[3],f)
                        var cy:=lerpf(a[2],b[2],f)
                        var rx:=lerpf(a[1],b[1],f)
                        var q:=maxf(.05,Vector2(x/rx,(y-cy)/ry).length())
                        x=x/q*1.026
                        y=cy+(y-cy)/q*1.026
                        break
                pts.append(Vector3(x*side,y,z-.012))
            var normal:=Vector3(side*(.17+i*.29),.38,-.89+i*.242).normalized()
            var center:Vector3=(pts[0]+pts[1]+pts[2]+pts[3])*.25+normal*r*.022
            for j in 4:
                var a:Vector3=pts[j]
                var b:Vector3=pts[(j+1)%4]
                body.quad(a,b,center,center,Color("172a38") if kind!=3 else BLACK,normal)
                body.beam(a,b,.014*r,.012*r,Color("26333a") if kind==3 else colors[0])
        if not fine:
            # Low-cost glass and door silhouettes for aircraft parked on the apron.
            for j in range(int(.713*L/.89)):
                var z:float=-.379*L+.89*j
                var p:=Vector3(side*r*1.003,.112*r,z)
                if j%17==0:
                    body.quad(p+Vector3(0,-.92,-.404),p+Vector3(0,-.92,.404),p+Vector3(0,.64,.404),p+Vector3(0,.64,-.404),Color("bac6cb"),Vector3.RIGHT*side)
                elif kind!=6 and scheme!="UPS":
                    body.quad(p+Vector3(0,-.183,-.146),p+Vector3(0,-.183,.146),p+Vector3(0,.183,.146),p+Vector3(0,.183,-.146),GLASS,Vector3.RIGHT*side)
            continue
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
                    var opening:=side<0 and deck==0 and i==0
                    var panel_geo=Geo.new() if opening else body
                    var home:=Vector3(px-side*.041,y-.24,z)
                    body.box(home,Vector3(.125,1.89,.949),BLACK if opening else STEEL,tilt)
                    var center:=home+Vector3.RIGHT*side*.018
                    if opening: center=Vector3.ZERO
                    panel_geo.box(center,Vector3(.123,1.81,.875),colors[0],tilt)
                    panel_geo.box(center+Vector3(side*.067,.32,0),Vector3(.055,.235,.176),GLASS,tilt)
                    panel_geo.box(center+Vector3(side*.08,-.14,.147),Vector3(.036,.046,.215),STEEL)
                    if opening:
                        door=panel_geo.finish(self)
                        door_home=home+Vector3.RIGHT*side*.018
                        door.position=door_home
                elif kind!=6 and scheme!="UPS":
                    var col:=Color("44617a") if i%7==0 else GLASS
                    var p:=Vector3(px,y,z)
                    var norm:=tilt.x*side
                    for u in 10:
                        var a:=TAU*u/10.
                        var b:=TAU*(u+1)/10.
                        var f:=tilt.y*cos(a)*.196+Vector3.BACK*sin(a)*.146
                        var t:=tilt.y*cos(b)*.196+Vector3.BACK*sin(b)*.146
                        body.quad(p+f,p+t,p+t*.82,p+f*.82,STEEL,norm)
                        body.quad(p+f*.82,p+t*.82,p,p,col,norm)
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
    var high:float=[11.76,12.55,17.02,17.05,18.52,24.09,15.85,19.41][kind]-wheel_height
    fin_height=high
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
        if fine:
            var root_hinge:=a.lerp(d,.781)
            var tip_hinge:=b.lerp(c,.72)
            body.beam(root_hinge+edge,tip_hinge+top,.016,.021,STEEL)
            body.beam(a+edge,b+top,.053,.074,WHITE)
            body.beam(d+edge,c+top,.045,.058,colors[1])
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
            var stripe:=edge.lerp(top,ratio)+n*.014
            var end:=edge.lerp(top,ratio+f)+n*.014
            body.quad(a.lerp(b,ratio)+stripe,d.lerp(c,ratio+f)+end,d.lerp(c,ratio+f+.095)+end,a.lerp(b,ratio+.095)+stripe,color,n)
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
    var rake:float=[.186,.18,.218,.221,.216,.21,.198,.24][kind]
    var c:=Vector3(s*half*(.941 if kind in [2,4,6] else .979),(.79 if kind in [2,3] else .465)*r,rake*L)
    var te:=Vector3.BACK*L
    var d:=a+te*.283
    var e:=b+te*.129
    var f:=c+te*.032
    # Tapered cambered sections, slat gaps and access strips on each wing.
    for half_panel in 2:
        var lead0:=a if half_panel==0 else b
        var lead1:=b if half_panel==0 else c
        var rear0:=d if half_panel==0 else e
        var rear1:=e if half_panel==0 else f
        var cuts:=[0.,.036,.13,.14,.259,.56,.73,.86,.872,1.]
        var top_normal:Vector3=(lead1-lead0).cross(rear0-lead0).normalized()*-s
        var chord0:=rear0.z-lead0.z
        var chord1:=rear1.z-lead1.z
        for j in cuts.size()-1:
            var u:float=cuts[j]
            var v:float=cuts[j+1]
            var y0:=sin(pow(u,.64)*PI)*.038
            var y1:=sin(pow(v,.64)*PI)*.038
            var aa:=lead0.lerp(rear0,u)
            var bb:=lead1.lerp(rear1,u)
            var cc:=lead1.lerp(rear1,v)
            var dd:=lead0.lerp(rear0,v)
            var col:Color=[Color("98a5ac"),Color("bac4ca"),Color("647282"),WHITE,Color("c8d2d7"),Color("ced8df"),WHITE,Color("747e8a"),WHITE][j]
            body.quad(aa+Vector3.UP*chord0*y0,bb+Vector3.UP*chord1*y0,cc+Vector3.UP*chord1*y1,dd+Vector3.UP*chord0*y1,col,top_normal)
            body.quad(aa-Vector3.UP*chord0*y0,dd-Vector3.UP*chord0*y1,cc-Vector3.UP*chord1*y1,bb-Vector3.UP*chord1*y0,Color("aab7c1"),-top_normal)
        if fine:
            for j in range(1,6):
                var t:=j/6.
                var lead:=lead0.lerp(lead1,t)
                var rear:=rear0.lerp(rear1,t)
                var chord:=rear.z-lead.z
                for n in range(1,8):
                    var u:float=cuts[n]
                    var v:float=cuts[n+1]
                    body.beam(lead.lerp(rear,u)+Vector3.UP*(.004+chord*.038*sin(pow(u,.64)*PI)),lead.lerp(rear,v)+Vector3.UP*(.004+chord*.038*sin(pow(v,.64)*PI)),.013,.012,Color("637383"))
                if half_panel==0 and j in [2,5]:
                    body.oval(rear+Vector3(0,-.134,-.008*L),Vector3(.164,.166,.047*L),Color("a5aeb7"),10,5)
    var high:=c+Vector3(s*half*.021,r*(.47 if kind==5 else .986),L*.039)
    if kind in [2,4,6]:
        panel(c,c+Vector3(s*half*.059,.44,.045*L),c+Vector3(s*half*.059,.43,.056*L),f,.047,WHITE)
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
    for t in [.136,.382,.59]:
        var start:=b.lerp(c,t)
        var end:=e.lerp(f,t)
        body.beam(start,end,.031,.026,STEEL)
        body.oval(end+Vector3(0,-.104,-.006*L),Vector3(.133,.132,.034*L),Color("b3bdc7"),10,5)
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
    var sections:=[[1.62,.055],[1.34,.274],[1.06,.383],[1.07,.675],[.7,.705],[.665,.898],[.24,.972],[-1.385,1.],[-1.55,.917],[-1.546,.867],[-1.14,.825],[-1.13,.10],[-1.51,.018]]
    var rings:=[]
    for v in sections: rings.append([v[0]*u,v[1]*u,0.,v[1]*u])
    loft(P,rings,48 if fine else 12,[STEEL,BLACK,BLACK,Color("455267"),GLASS,colors[5],colors[5],STEEL,WHITE,BLACK,GLASS,STEEL])
    body.beam(P+Vector3(0,.62*u,-.69*u),P+Vector3(0,u*1.45,u*1.28),u*.4,u*.62,STEEL)
    if fine:
        for j in 40:
            var v:=Vector3(cos(TAU*j/40.),sin(TAU*j/40.),0.)
            var w:=Vector3(cos(TAU*(j+1)/40.),sin(TAU*(j+1)/40.),0.)
            var radius:=.995*u
            var f:=P+Vector3.FORWARD*.88*u
            body.quad(f+v*radius,f+w*radius,f+w*radius+Vector3.BACK*.022,f+v*radius+Vector3.BACK*.022,Color("697277"),v)
            if kind==2:
                var end:=P+Vector3.BACK*.66*u
                var tip:=end+(v+w)*.423*u+Vector3.BACK*.204*u
                body.quad(end+v*u*.9,end+w*u*.9,tip,tip,colors[5],v)

    if fine:
        var g:=Geo.new()
        for i in 20:
            var a:=TAU*i/20.
            var root_v:=Vector3(cos(a),sin(a),0)*u*.155
            var tip:=Vector3(cos(a+.33),sin(a+.33),0)*u*.82
            var trailing:=Vector3(cos(a+.585),sin(a+.585),.044)*u*.817
            var base:=Vector3(cos(a+.275),sin(a+.275),.02)*u*.154
            g.quad(root_v,tip,trailing,base,Color("38414a"),Vector3(0.,.35,-.9))
            g.beam(root_v,tip,u*.014,u*.011,Color("93a3ac"))
        var fan:=g.finish(self)
        fan.position=P+Vector3.FORWARD*1.202*u
        fans.append(fan)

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
                var hub:Vector3=axle+Vector3.RIGHT*side*h*.58
                var prev:=Vector3.ZERO
                for k in 21:
                    var y:=Vector3(0,cos(TAU*k/20.),sin(TAU*k/20.))*h
                    if k>0:
                        var x:=Vector3.RIGHT*.34*h
                        trunks.quad(hub-x+y,hub+x+y,hub+x+prev,hub-x+prev,Color("1a2027"),(prev+y).normalized())
                        for sign_x in [-1.,1.]:
                            var face:Vector3=hub+x*sign_x
                            var normal:Vector3=Vector3.RIGHT*sign_x
                            trunks.quad(face+y,face+prev,face+prev*.53,face+y*.53,Color("141920"),normal)
                            trunks.quad(face+y*.53,face+prev*.53,face,face,STEEL if k%2 else Color("515867"),normal)
                    prev=y
    trunks.finish(wheels)

func animate(dt:float,sim):
    if rudder: rudder.rotation.y=sim.yaw*.47-sim.stick.x*.066
    if door: door.position=door_home+Vector3(-.165,0,1.06)*float(sim.get("door_open") if "door_open" in sim else 0.)
    wheels.visible=sim.legs>.035
    wheels.scale.y=maxf(.025,sim.legs)
    for f in flaps: f.rotation.x=sim.flap_amount*.626
    for f in spoilers: f.rotation.x=-sim.spoiler_amount*.84
    for f in elevators: f.rotation.x=-sim.stick.y*.38
    for f in ailerons: f.rotation.x=signf(f.position.x)*sim.stick.x*-.38
    for f in fans: f.rotate_z(dt*((3. if sim.running else 0.)+sim.power*90.))
    for f in nav: f.visible=sim.beacon and fmod(sim.time,1.29)<.114
    for f in steady: f.visible=sim.beacon
