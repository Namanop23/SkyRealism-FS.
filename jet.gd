extends Node3D
const Geo=preload("res://geometry.gd")
# Approximate airframe proportions in metres, followed by gameplay tuning.
# name, length, span, diameter, engine radius, flight mass, wing area, total thrust kN, schemes, sound
const FLEET=[
    ["Airbus A320-200",37.57,35.8,3.96,1.16,64000.,123.,235.,["Air India","IndiGo","British Airways","Lufthansa","Air France","Delta","AirAsia","United"],"airbus"],
    ["Boeing 737-800",39.5,35.8,3.76,1.11,66000.,125.,242.,["United","Ryanair","Southwest","American","KLM","Delta","Air India Express"],"boeing"],
    ["Boeing 787-9",62.8,60.1,5.77,1.8,201000.,377.,605.,["Air India","Qatar Airways","United","British Airways","KLM","American","ANA"],"boeing"],
    ["Airbus A350-900",66.80,64.75,5.96,1.92,220000.,443.,745.,["Qatar Airways","Singapore Airlines","Air India","Delta","Lufthansa","Air France","Emirates"],"airbus"],
    ["Boeing 777-300ER",73.9,64.8,6.2,2.04,285000.,437.,1025.,["Emirates","Air India","Singapore Airlines","United","British Airways","American","Qatar Airways"],"cargo"],
    ["Airbus A380-800",72.73,79.75,7.14,1.86,445000.,845.,1260.,["Emirates","British Airways","Singapore Airlines","Lufthansa","Qatar Airways"],"airbus"],
    ["Boeing 767-300F",54.9,47.6,5.03,1.48,149000.,283.,550.,["UPS","FedEx"],"cargo"],
    ["Boeing 747-400",70.66,64.44,6.50,1.55,329000.,541.,1120.,["Lufthansa","UPS","British Airways","KLM","United"],"cargo"]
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
const HEIGHT=[11.76,12.50,17.0,17.05,18.52,24.09,15.80,19.41]
var contours:=[]

# Interpolate a ring at a real station along the body. Surface details share
# the loft profile so they follow the curved skin even on the upper deck.
func station(z:float)->Vector3:
    for j in range(1,contours.size()):
        var a:Array=contours[j-1]
        var b:Array=contours[j]
        if b[0]>=z:
            var t:=clampf((z-float(a[0]))/maxf(.0001,float(b[0])-float(a[0])),0.,1.)
            return Vector3(a[1],a[2],a[3]).lerp(Vector3(b[1],b[2],b[3]),t)
    return Vector3(.05*r,.55*r,.05*r)

func skin(y:float,z:float,side:float,lift:=.009)->Vector3:
    var q:=station(z)
    var v:=clampf((y-q.y)/q.z,-.996,.996)
    return Vector3(side*(q.x*sqrt(1.-v*v)+lift),y,z)

func normal_at(p:Vector3)->Vector3:
    var side:=signf(p.x)
    var a:=skin(p.y+.009,p.z,side)-skin(p.y-.009,p.z,side)
    var b:=skin(p.y,p.z+.01,side)-skin(p.y,p.z-.01,side)
    return a.cross(b).normalized()*side

func polish(rings:Array)->Array:
    # Cubic Hermite sections in length space avoid kinks between stations.
    var out:=[]
    for j in rings.size()-1:
        var a:Array=rings[j]
        var b:Array=rings[j+1]
        var before:Array=rings[maxi(0,j-1)]
        var after:Array=rings[mini(rings.size()-1,j+2)]
        out.append(a)
        var dz:=float(b[0])-float(a[0])
        if dz<.001 or (absf(a[0]/body_length)<.28 and kind!=7): continue
        for t in [.333333,.666667]:
            var item:=[lerpf(a[0],b[0],t)]
            for n in range(1,4):
                var u:=float(b[n]-before[n])/float(b[0]-before[0])*dz
                var v:=float(after[n]-a[n])/float(after[0]-a[0])*dz
                var y:float=lerpf(a[n],b[n],t*t*(3.-2.*t))+t*(1.-t)*(u*(1.-t)-v*t)
                item.append(clampf(y,minf(a[n],b[n]),maxf(a[n],b[n])))
            out.append(item)
    out.append(rings[-1])
    return out

func glasshouse(side:float):
    # Sweep each pane along the nose in (height, longitudinal station).
    # The main panes meet at the centre post. Side panes are narrower.
    var long_nose:=kind in [1,2,4,6,7]
    var extra:=.67 if kind==7 else (.119 if kind==5 else 0.)
    var setback:=.027 if kind==7 else 0.
    var stations:=[-.479,-.469,-.451,-.431,-.421] if long_nose else [-.478,-.465,-.448,-.43,-.421]
    var top:=[-.458,-.451,-.44,-.426,-.419]
    var outer:=Color("0b171f") if kind in [2,3] else Color("52616a")
    for j in 4:
        var cols:=6 if fine else 2
        var rows:=4 if fine else 1
        var prev:=[]
        for i in range(cols+1):
            var t:=float(i)/cols
            var low:float=lerpf(stations[j],stations[j+1],t)+setback
            var high:float=lerpf(top[j],top[j+1],t)+setback
            var row:=[]
            for k in rows+1:
                var v:=float(k)/rows
                var z:=lerpf(low,high,v)*body_length
                var a:=station(z)
                var fraction:=float(j)+t
                var angle:=lerpf(1.537,lerpf(.14,.438,v),1.-pow(1.-fraction*.25,1.63))
                # Use a steeper windshield on the forward two panes.
                var cy:=lerpf(.18,.487,v)+extra
                var target:=clampf((r*cy-a.y)/a.z,.045,.99)
                var window_angle:=lerpf(angle,asin(target),smoothstep(.22,1.65,fraction))
                var pt:=Vector3(side*(a.x+.018)*cos(window_angle),a.y+(a.z+.018)*sin(window_angle),z-.007)
                row.append(pt)
                if k>0 and i>0:
                    var base:=body.normals.size()
                    var points:=[prev[k-1],prev[k],pt,row[k-1]]
                    if side<0: points.reverse()
                    body.quad(points[0],points[1],points[2],points[3],Color("102331"),Vector3.FORWARD)
                    for m in 4: body.normals[base+m]=normal_at(points[m])
                if fine:
                    if i>0 and (k==0 or k==rows): body.beam(prev[k],pt,.026*r,.025*r,outer)
                    if k>0 and (i==0 or i==cols): body.beam(row[k-1],pt,.03*r,.03*r,outer if j>0 or i!=0 else colors[0])
            prev=row
    if fine:
        var front:=skin(.094*r+extra*r,(-.453+setback)*body_length,side,.023)
        var rear:=skin(.147*r+extra*r,(-.431+setback)*body_length,side,.019)
        body.beam(front,rear,.029,.025,BLACK)
        for h in [-.23,-.31]:
            var pitot:=skin(r*h,body_length*(-.441+h*.019),side,.011)
            body.beam(pitot,pitot+Vector3(.126*side,.025,-.038),.041,.049,STEEL)
            body.beam(pitot+Vector3(.126*side,.025,-.038),pitot+Vector3(.13*side,.025,-.225),.024,.024,STEEL)

func port(y:float,z:float,side:float,shade:int):
    var centre:=skin(y,z,side,.011)
    var nx:=normal_at(centre)
    var sz:=1.19 if kind==2 else 1.
    var up:=(Vector3.UP-nx*nx.y).normalized()
    var aft:=nx.cross(up)*side
    var last:=Vector3.ZERO
    var seal:=Color("848f95")
    var cabin_glass:=Color("152e42") if shade%8!=1 else Color("253849")
    if shade%17==4: cabin_glass=Color("74818a")
    for n in 17:
        var a:=TAU*n/16.
        var c:=cos(a)
        var d:=sin(a)
        var cur:=(up*.19*signf(c)*pow(absf(c),.82)+aft*.143*signf(d)*pow(absf(d),.82))*sz
        if n>0:
            var a0:=centre+last
            var a1:=centre+cur
            var b0:=centre+last*.85+nx*.003
            var b1:=centre+cur*.85+nx*.003
            body.quad(a0,a1,b1,b0,seal,nx)
            body.quad(b0,b1,centre,centre,cabin_glass,nx)
        last=cur

func access(y:float,z:float,side:float,opening:bool):
    var door_geo=Geo.new() if opening else body
    var home:=skin(y-.226,z,side,.014)
    var offset:=home if opening else Vector3.ZERO
    var border:=Color("6c7781")
    var seal:=Color("141c24")
    # Curved door, recessed jamb and radiused corner seals.
    for i in 16:
        var y0:=home.y+(float(i)/16.-.5)*1.84
        var y1:=y0+1.84/16.
        var w0:=.461-.107*pow(absf((y0-home.y)/.92),14.)
        var w1:=.461-.107*pow(absf((y1-home.y)/.92),14.)
        var a:=skin(y0,z-w0,side,.021)
        var b:=skin(y1,z-w1,side,.021)
        var c:=skin(y1,z+w1,side,.021)
        var d:=skin(y0,z+w0,side,.021)
        var n:=normal_at(a.lerp(b,.5))
        if opening: body.quad(a,b,c,d,seal,n)
        var shim:=Vector3.RIGHT*side*.008-offset
        door_geo.quad(a+shim,b+shim,c+shim,d+shim,colors[0],n)
        body.beam(a,b,.019,.019,border)
        body.beam(c,d,.019,.019,border)
        if i==0: body.beam(d,a,.024,.024,border)
        if i==15: body.beam(b,c,.024,.024,border)
    door_geo.oval(skin(home.y+.372,z,side,.046)-offset,Vector3(.026,.123,.097),GLASS,12,6)
    var handle:=skin(home.y+.071,z-.18,side,.045)-offset
    door_geo.box(handle,Vector3(.034,.059,.232),STEEL)
    door_geo.box(handle+Vector3(.019*side,0,0),Vector3(.024,.018,.169),BLACK)
    if opening:
        door=door_geo.finish(self,true,true)
        door_home=home
        door.position=home


func finish_light(zenith:Color,horizon:Color,dir:Vector3,sun:Color,day:float,wet:bool):
    for unit in fans: unit.illuminate(day,zenith,horizon,dir,sun)
    lacquer.set_shader_parameter("sky_top",zenith)
    lacquer.set_shader_parameter("sky_rim",horizon)
    lacquer.set_shader_parameter("sun_dir",dir)
    lacquer.set_shader_parameter("sun_tint",sun)
    lacquer.set_shader_parameter("day",day)
    lacquer.set_shader_parameter("night",1.-day)
    lacquer.set_shader_parameter("wet",float(wet))
    if door:
        for param in ["sky_top","sky_rim","sun_dir","sun_tint","day","night","wet"]:
            door.material_override.set_shader_parameter(param,lacquer.get_shader_parameter(param))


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
    lacquer.set_shader_parameter("fin_h",fin_height)
    lacquer.set_shader_parameter("accent",colors[2])
    lacquer.set_shader_parameter("flag_color",colors[1])
    lacquer.set_shader_parameter("scheme",PAINT.keys().find(scheme))
    if door:
        door.material_override=lacquer.duplicate()
        door.material_override.set_shader_parameter("local_origin",door_home)
    airframe=body.finish(self,true,true,lacquer)
    body=null
    if fine:
        undercarriage()
        # Split rudder tab, articulated on its own hinge.
        var fin:=Geo.new()
        var base:=Vector3(0,r*.67,body_length*.464)
        var tip:=Vector3(0,fin_height*.985,body_length*.455)
        fin.quad(Vector3.ZERO,tip-base,tip-base+Vector3.BACK*body_length*.004,Vector3.BACK*body_length*.009,colors[1])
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
    contours=polish(rings) if fine else rings
    loft(Vector3.ZERO,contours,88 if fine else 24,[WHITE],true)
    for s in [-1,1]:
        var side:=float(s)
        glasshouse(side)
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
                if i in stops:
                    access(y,z,side,side<0 and deck==0 and i==0)
                elif kind!=6 and scheme!="UPS":
                    port(y,z,side,i+deck)
        # Recessed cargo hatches and belly fairing
        for z in [-.24,.215]:
            body.box(Vector3(side*.901*r,-.394*r,L*z),Vector3(.068,.036,2.15),STEEL)
        if kind in [6] or scheme=="UPS":
            for k in range(4):
                var y:float=(k/3.-.5)*2.48
                var p0:=skin(y,-.345*L,side,.018)
                var p1:=skin(y,-.285*L,side,.018)
                if k in [0,3]: body.beam(p0,p1,.026,.026,STEEL)
                if k<3:
                    body.beam(p0,skin(y+.827,-.345*L,side,.024),.028,.028,STEEL)
                    body.beam(p1,skin(y+.827,-.285*L,side,.024),.028,.028,STEEL)
        var label:=Label3D.new()
        label.text=scheme.to_upper()
        label.font_size=80
        label.outline_size=0
        label.modulate=colors[3]
        label.shaded=true
        label.double_sided=false
        label.pixel_size=minf(r*.0056,.265*L/(label.text.length()*53.))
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
        var reg:=Label3D.new()
        reg.text="SR-%03d"%(321+kind*33)
        reg.font_size=44
        reg.outline_size=0
        reg.pixel_size=.0038 if kind<2 else .0048
        reg.modulate=Color("26303a")
        reg.rotation.y=side*PI*.5
        reg.position=skin(-r*.065,.244*L,side,.026)
        reg.shaded=true
        reg.double_sided=false
        add_child(reg)
        letters.append(reg)
    if fine:
        body.oval(Vector3(0,r*high,.048*L),Vector3(.32,.159,.747),WHITE,20,8)
        body.oval(Vector3(0,-r*.67,.009*L),Vector3(1.076*r,.42*r,.171*L),colors[4],32,16)
        for longitudinal in [-.313,.129,.225]:
            var foot:=Vector3(0,r*high-.02,longitudinal*L)
            body.beam(foot,foot+Vector3(0,.261,.12),.04,.137,WHITE)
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
    var high:float=HEIGHT[kind]-wheel_height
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
        # A rounded leading edge and a tapered rudder with continuous
        # normals across the fin. Paint occupies the fin's own UV space.
        var ulist:=[0.,.004,.016,.045,.099,.188,.34,.53,.68,.739,.75,.86,.976,1.]
        var hlist:=[0.,.032,.115,.28,.49,.76,.93,.971,.988,1.]
        if not fine:
            ulist=[0.,.08,.4,.75,1.]
            hlist=[0.,.35,.92,1.]
        for j in hlist.size()-1:
            for i in ulist.size()-1:
                var pts:=[]
                var norm:=[]
                for corner in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(1,0)]:
                    var t:float=hlist[j+corner.y]
                    var u:float=ulist[i+corner.x]
                    var front:=a.lerp(b,t)+Vector3.BACK*L*(.027*sin(t*PI)*exp(-t*11.)+.004*smoothstep(.962,1.,t))
                    var back:=d.lerp(c,t)-Vector3.BACK*.117*smoothstep(.97,1.,t)
                    var thick:=lerpf(.158*r,.043*r,t)
                    var bump:=sqrt(u)*(1.-u)*(1.-.25*u)
                    var x:=thick*(.039+2.67*bump)
                    var gradient:=thick*2.67*(.5/sqrt(maxf(.00002,u))-1.875*sqrt(u)+.625*u*sqrt(u))
                    var normal:=Vector3(s,.026,-gradient/(back.z-front.z)).normalized()
                    pts.append(front.lerp(back,u)+n*x)
                    norm.append(normal)
                if s<0:
                    pts.reverse()
                    norm.reverse()
                var k:=body.normals.size()
                var paint:Color=colors[1]
                if i==0: paint=STEEL
                if fine and i==9: paint=colors[1].darkened(.23)
                if fine and j==hlist.size()-2: paint=colors[1].darkened(.13)
                body.quad(pts[0],pts[1],pts[2],pts[3],paint,n)
                for m in 4: body.normals[k+m]=norm[m]
        if fine:
            body.oval(Vector3(0,.79*r,L*.353),Vector3(.259*r,.322*r,.087*L),colors[1],24,8)
            var rim_start:=body.verts.size()
            body.beam(a,b,.048,.041,STEEL)
            body.beam(b,c,.098,.037,colors[1])
            body.beam(d,c,.038,.035,colors[1])
            # Terminate the metal cap flush with the fin height.
            for index in range(rim_start,body.verts.size()):
                body.verts[index].y=minf(body.verts[index].y,high)
        var mid:=Vector3(s*r*.6,r*.67,.327*L)
        var end:=Vector3(s*span*.204,r*1.07,.427*L)
        var te:=Vector3.BACK*L
        panel(mid,end,end+te*.043,mid+te*.091,r*.076,WHITE)
        if fine:
            movable(mid+te*.09,end+te*.042,L*.022,L*.01,elevators)
    if fine: marker(Vector3(0,high+.06,L*.424),Color("fffde7"),true)

func normal_chord(up:Vector3,x:float,facing:float)->Vector3:
    var t:=maxf(.000005,x)
    var slope:=.041*.529*PI*pow(t,-.471)*cos(pow(t,.529)*PI)
    return (up*facing+Vector3.FORWARD*slope).normalized()

func wings(s:float):
    var L:=body_length
    var half:=span*.5
    var a:=Vector3(s*r*.67,-r*.437,-.143*L)
    var b:=Vector3(s*half*.405,-r*.29,-.027*L)
    var rake:float=[.186,.18,.218,.221,.216,.21,.198,.24][kind]
    var swept:=kind in [2,4,6]
    var tip_factor:float=[.971,.963,.897,.919,.911,.991,.986,.978][kind]
    var c:=Vector3(s*half*tip_factor,(.605 if kind in [2,3] else .388)*r,rake*L)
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
        var cuts:=[0.,.004,.013,.035,.078,.115,.122,.214,.345,.51,.62,.71,.732,.739,.86,.972,1.]
        if not fine: cuts=[0.,.042,.22,.63,1.]
        var top_normal:Vector3=(lead1-lead0).cross(rear0-lead0).normalized()*-s
        var chord0:=rear0.z-lead0.z
        var chord1:=rear1.z-lead1.z
        for j in cuts.size()-1:
            var u:float=cuts[j]
            var v:float=cuts[j+1]
            var y0:=sin(pow(u,.529)*PI)*.041
            var y1:=sin(pow(v,.529)*PI)*.041
            var aa:=lead0.lerp(rear0,u)
            var bb:=lead1.lerp(rear1,u)
            var cc:=lead1.lerp(rear1,v)
            var dd:=lead0.lerp(rear0,v)
            var col:=Color("d6dce0")
            if v<=.078: col=Color("a8b2b9")
            elif u>.12 and u<.73: col=Color("b7c0c7")
            if fine and j in [5,12]: col=Color("636f78")
            for facing in [1.,-1.]:
                var raised:Vector3=Vector3.UP*facing
                var first:=body.normals.size()
                var a0:=aa+raised*chord0*y0
                var b0:=bb+raised*chord1*y0
                var b1:=cc+raised*chord1*y1
                var a1:=dd+raised*chord0*y1
                var edge0:=normal_chord(top_normal,u,facing)
                var edge1:=normal_chord(top_normal,v,facing)
                var skin_color:=col if facing>0 else col.darkened(.12)
                if s*facing>0:
                    body.quad(b0,a0,a1,b1,skin_color,edge1)
                else:
                    body.quad(a0,b0,b1,a1,skin_color,edge1)
                body.normals[first]=edge0
                body.normals[first+1]=edge0
        if fine:
            for j in range(1,6):
                var t:=j/6.
                var lead:=lead0.lerp(lead1,t)
                var rear:=rear0.lerp(rear1,t)
                var chord:=rear.z-lead.z
                for n in range(1,cuts.size()-1):
                    var u:float=cuts[n]
                    var v:float=cuts[n+1]
                    body.beam(lead.lerp(rear,u)+Vector3.UP*(.004+chord*.041*sin(pow(u,.529)*PI)),lead.lerp(rear,v)+Vector3.UP*(.004+chord*.041*sin(pow(v,.529)*PI)),.007,.006,Color("879098"))
                if half_panel==0 and j in [2,5]:
                    body.oval(rear+Vector3(0,-.134,-.008*L),Vector3(.164,.166,.047*L),Color("a5aeb7"),10,5)
    var high:=c
    var last_lead:=c
    var last_rear:=f
    var steps:=16 if fine else 4
    for j in range(1,steps+1):
        var t:=float(j)/steps
        var x0:float=t if swept else sin(t*PI*.5)
        var z0:=t*(.049 if swept else .035)*L
        var rise:float=(.32 if swept else (.41 if kind==5 else 1.02))*r
        var y0:=t*rise if swept else rise*(1.-cos(t*PI*.5))
        high=Vector3(lerpf(c.x,s*half,x0),c.y+y0,c.z+z0)
        var trailing:=high+te*lerpf(.032,.006 if swept else .013,t)
        var col:Color=WHITE if swept else colors[1]
        var n:Vector3=(high-last_lead).cross(trailing-high).normalized()*-s
        body.quad(last_lead,high,trailing,last_rear,col,n)
        var back:=Vector3(0,-.022,0)
        body.quad(last_rear+back,trailing+back,high+back,last_lead+back,col.darkened(.123),-n)
        if fine:
            var seam_start:=body.verts.size()
            body.beam(last_lead,high,.035,.028,STEEL)
            if not swept and j>4:
                body.quad(last_lead.lerp(last_rear,.371)+n*.009,high.lerp(trailing,.371)+n*.009,high.lerp(trailing,.513)+n*.009,last_lead.lerp(last_rear,.513)+n*.009,colors[2],n)
            for index in range(seam_start,body.verts.size()):
                body.verts[index].x=clampf(body.verts[index].x,-half,half)
        last_lead=high
        last_rear=trailing
    if kind in [1,5]:
        var low:=c+Vector3(s*half*(1.-tip_factor),-.91,L*.029)
        body.quad(c,low,low+te*.009,f,colors[1],Vector3.RIGHT*s)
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
    # Keep a lightweight sealed nacelle for traffic and parked aircraft.
    if fine:
        var assembly=preload("res://turbofan.gd").new()
        add_child(assembly)
        assembly.build(self,P)
        fans.append(assembly)
    else:
        var rings:=[]
        for v in [[1.62,.055],[1.06,.383],[.665,.898],[.24,.972],[-1.385,1.],[-1.55,.917],[-1.546,.867],[-1.14,.825],[-1.13,.001]]:
            rings.append([v[0]*u,v[1]*u,0.,v[1]*u])
        loft(P,rings,16,[STEEL,BLACK,colors[5],colors[5],STEEL,WHITE,BLACK,BLACK])
    body.beam(P+Vector3(0,.69*u,-.62*u),P+Vector3(0,u*1.45,u*1.28),u*.35,u*.49,STEEL)
    if fine:
        body.oval(P+Vector3(0,1.003*u,.014),Vector3(.197*u,.245*u,.85*u),Color("a2aab1"),20,10)
        body.beam(P+Vector3(0,.89*u,-.4*u),Vector3(P.x,-r*.24,P.z+1.24*u),u*.275,u*.39,WHITE)

func marker(pos:Vector3,c:Color,flash:bool):
    var light:=MeshInstance3D.new()
    var ball:=SphereMesh.new()
    ball.radius=.071
    ball.height=.142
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
        var pos:=Vector3(xx,-wheel_height+h-.017,zz)
        trunks.beam(Vector3(xx,-r*.37,zz),pos,.20,.20,STEEL)
        trunks.beam(Vector3(xx*.61,-r*.496,zz+.83),pos+Vector3.UP*.25,.126,.126,STEEL)
        var count:=1 if i==0 or kind<2 else (3 if kind==4 or i>2 else 2)
        for j in count:
            var axle:=pos+Vector3.BACK*(j-(count-1)*.5)*h*2.27
            trunks.beam(pos,axle+Vector3.UP*.02,.24,.21,STEEL)
            for side in [-1,1]:
                var hub:Vector3=axle+Vector3.RIGHT*side*h*.58
                var prev:=Vector3.ZERO
                for k in 33:
                    var y:=Vector3(0,cos(TAU*k/32.),sin(TAU*k/32.))*h
                    if k>0:
                        var x:=Vector3.RIGHT*.34*h
                        trunks.quad(hub-x+y,hub+x+y,hub+x+prev,hub-x+prev,Color("1a2027"),(prev+y).normalized())
                        for sign_x in [-1.,1.]:
                            var face:Vector3=hub+x*sign_x
                            var normal:Vector3=Vector3.RIGHT*sign_x
                            var raised:=face+normal*.06*h
                            trunks.quad(face+y,face+prev,raised+prev*.895,raised+y*.895,Color("232429"),(normal+(y+prev).normalized()).normalized())
                            trunks.quad(raised+y*.895,raised+prev*.895,face+prev*.531,face+y*.531,Color("15171b"),normal)
                            trunks.quad(face+y*.531,face+prev*.531,face+prev*.465,face+y*.465,Color("b2b8b5"),normal)
                            trunks.quad(face+y*.465,face+prev*.465,face+prev*.284,face+y*.284,Color("39404a") if k%4 in [0,1] else Color("757d82"),normal)
                            trunks.quad(face+y*.284,face+prev*.284,raised,raised,Color("959c9d"),normal)
                            if k%4==0 and sign_x==side:
                                trunks.oval(raised+y*.213,Vector3.ONE*.028*h,Color("393e43"),5,3)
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
    for i in fans.size(): fans[i].update(sim.shafts,i,dt)
    for f in nav: f.visible=sim.beacon and fmod(sim.time,1.29)<.114
    for f in steady: f.visible=sim.beacon
