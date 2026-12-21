extends Node3D
const Geo=preload("res://geometry.gd")
const Trip=preload("res://journey.gd")
const LINER=Color("c3ccd0")
const DARK=Color("182534")
const FABRIC=Color("223854")
const TRIM=Color("63829b")
const GLOW=Color("fff1c9")
var walkers:=[]
var groups:=[]
var stow:=[]
var width:=1.81
var row_count:=0
var lights
var freight:=false
var interior
var fabric
var upholstery:=ShaderMaterial.new()
var last_frame:=-1

func build(plane):
    freight=plane.kind==6 or plane.scheme=="UPS"
    width=clampf(plane.r*.911,1.73,3.08)
    row_count=mini(33,int(plane.body_length*.594/.835))
    var length:=row_count*.835
    var shell:=Geo.new()
    var light:=Geo.new()
    var seats:=Geo.new()
    shell.box(Vector3(0,-.06,length*.5),Vector3(width*2.,.12,length+3.),Color("1a2e45"))
    shell.box(Vector3(0,1.148,-.94),Vector3(width*2.,2.3,.15),LINER)
    shell.box(Vector3(0,1.148,length+.4),Vector3(width*2.,2.3,.15),LINER)
    shell.box(Vector3(0,1.167,-.85),Vector3(.86,2.1,.05),Color("8395a6"))
    shell.box(Vector3(.32,1.11,-.8),Vector3(.17,.036,.047),DARK)
    var count:=clampi(int((width-.26)/.47),3,5)
    var pitch:=(width-.32)/count
    for side in [-1.,1.]:
        var x:float=side*width
        var p:=Vector3(x,0,length*.5)
        shell.box(p+Vector3.UP*.43,Vector3(.09,.86,length+2.),LINER)
        shell.box(p+Vector3.UP*1.535,Vector3(.09,.39,length+2.),LINER)
        shell.box(p+Vector3(-side*.29,1.78,0),Vector3(.733,.235,length+2.),Color("85919a"),Basis(Vector3.BACK,-side*.08))
        shell.box(Vector3(side*.299,.009,length*.5),Vector3(.041,.013,length+1.),TRIM)
        light.box(Vector3(side*(width-.81),2.015,length*.5),Vector3(.151,.036,length+1.76),GLOW)
        for k in 6:
            var a:=PI*.5*k/6.
            var b:=a+PI/12.
            var start:=Vector3(cos(a)*x,1.587+sin(a)*.644,-1.)
            var end:=Vector3(cos(b)*x,1.587+sin(b)*.644,-1.)
            var span:=Vector3.BACK*(length+2.)
            shell.quad(start,end,end+span,start+span,LINER.lightened(k*.04),Vector3(-side*cos(a),-sin(a),0))
        for i in range(-1,row_count+1):
            var z:=i*.835
            var mid:=Vector3(x,1.1,z)
            shell.box(mid+Vector3.BACK*.42,Vector3(.09,.49,.552 if not freight else .84),LINER)
            if not freight:
                for k in 20:
                    var a:=TAU*k/20.
                    var b:=TAU*(k+1)/20.
                    var start:=Vector3(0,.218*cos(a),.134*sin(a))
                    var end:=Vector3(0,.218*cos(b),.134*sin(b))
                    var offset:Vector3=Vector3.RIGHT*side*.072
                    shell.quad(mid+start-offset,mid+end-offset,mid+end*1.38-offset,mid+start*1.38-offset,Color("83939d"),Vector3.LEFT*side)
                    shell.quad(mid+start-offset,mid+end-offset,mid+end-offset*1.76,mid+start-offset*1.76,Color("e1e5e7"),Vector3.LEFT*side)
            if i%2==0:
                var head:=Vector3(x-side*.539,1.94,z)
                shell.box(head,Vector3(.36,.38,1.652),Color("ccd1ce"),Basis(Vector3.BACK,-side*.233))
                shell.box(head-Vector3(side*.212,.07,0),Vector3(.016,.041,.293),TRIM)
                light.box(head+Vector3(-.05*side,-.282,0),Vector3(.18,.038,.272),GLOW)
            if i<0 or i>=row_count: continue
            if freight:
                var cargo:=Geo.new()
                var center:=Vector3(side*width*.507,.703,z)
                cargo.box(center,Vector3(width-.24,1.38,.806),Color("788895") if i%3 else Color("a78a66"))
                for dy in [-.33,.33]:
                    cargo.box(center+Vector3.UP*dy,Vector3(width-.21,.067,.828),GLOW)
                stow.append(cargo.finish(self,false,false))
                continue
            for j in count:
                var place:=Vector3(side*(.314+pitch*(j+.5)),0,z)
                seats.box(place+Vector3.UP*.245,Vector3(.24,.38,.28),DARK)
                seats.box(place+Vector3.UP*.454,Vector3(pitch-.035,.14,.464),FABRIC)
                seats.box(place+Vector3(0,.859,.19),Vector3(pitch-.044,.83,.123),FABRIC,Basis(Vector3.RIGHT,.103))
                seats.box(place+Vector3(0,1.18,.214),Vector3(pitch-.073,.213,.164),TRIM)
                seats.box(place+Vector3(0,1.216,.29),Vector3(pitch-.115,.134,.023),plane.colors[1].lerp(LINER,.19))
                seats.box(place+Vector3(0,.934,.288),Vector3(pitch*.79,.287,.034),Color("131b25"))
                seats.box(place+Vector3(0,.939,.31),Vector3(pitch*.682,.21,.01),Color("42738c") if (i+j)%4 else Color("417389"))
                seats.box(place+Vector3(0,.68,.294),Vector3(.31,.153,.03),TRIM)
                seats.box(place+Vector3(-pitch*.486*side,.676,0),Vector3(.041,.069,.442),TRIM)
    upholstery.shader=preload("res://interior.gdshader")
    upholstery.set_shader_parameter("cabin",true)
    interior=shell.finish(self,false,false,upholstery)
    lights=light.finish(self,false,false)
    if freight: return
    fabric=seats.finish(self,false,false,upholstery)
    # Fill seats in banks and walk passengers along the centre aisle as loading progresses.
    for b in 6:
        var group:=Geo.new()
        for i in range(b,row_count,6):
            for side in [-1.,1.]:
                for j in count:
                    if (i+j)%9==0: continue
                    var p:=Vector3(side*(.314+pitch*(j+.5)),1.298,i*.835-.053)
                    var col:Color=[Color("483128"),Color("2a2522"),Color("a98458"),Color("2c2121")][(i*3+j)%4]
                    group.oval(p,Vector3(.101,.142,.116),col,7,4)
                    group.box(p-Vector3.UP*.232,Vector3(.358,.24,.2),[Color("687d8b"),Color("ac625b"),DARK][(i+j)%3])
        groups.append(group.finish(self,false,false,upholstery))
    for i in 5: passengers(i)

func passengers(i:int):
    var actor:=Node3D.new()
    add_child(actor)
    var coat:Color=[Color("855548"),Color("516b85"),Color("983b52"),Color("29716c"),Color("5e5b70")][i]
    var skin:Color=[Color("b57d5b"),Color("d3a481"),Color("945f43")][i%3]
    var g:=Geo.new()
    g.oval(Vector3(0,1.164,0),Vector3(.213,.365,.143),coat)
    g.oval(Vector3(0,1.598,0),Vector3(.10,.146,.119),skin)
    g.oval(Vector3(0,1.659,-.034),Vector3(.113,.112,.119),Color("30211c"))
    g.oval(Vector3(0,1.603,.114),Vector3(.018,.029,.027),skin,6,4)
    g.box(Vector3(0,1.454,0),Vector3(.107,.158,.104),skin)
    g.box(Vector3(0,1.2,-.137),Vector3(.29,.38,.123),DARK)
    for x in [-.043,.043]: g.box(Vector3(x,1.62,.108),Vector3(.027,.013,.01),DARK)
    g.finish(actor,false,false)
    var limbs:=[]
    for side in [-1.,1.]:
        for arm in [false,true]:
            var limb:=Geo.new()
            if arm:
                limb.oval(Vector3(0,-.279,0),Vector3(.062,.326,.072),coat,7,5)
                limb.oval(Vector3(0,-.598,.02),Vector3(.044,.078,.047),skin,7,4)
            else:
                limb.oval(Vector3(0,-.389,0),Vector3(.093,.45,.11),DARK,8,6)
                limb.oval(Vector3(0,-.814,.069),Vector3(.083,.065,.161),Color("151c23"),8,4)
            var obj=limb.finish(actor,false,false)
            obj.position=Vector3(side*(.221 if arm else .093),1.385 if arm else .875,0.)
            limbs.append(obj)
    actor.scale=Vector3.ONE*(.916+i*.021)
    walkers.append([actor,limbs])

func tick(s):
    if not visible or floori(s.time*30.)==last_frame: return
    last_frame=floori(s.time*30.)
    var f:float=s.trip.service if s.trip.active else 1.
    var powered:bool=s.trip.battery or s.trip.apu or s.running or s.trip.phase in [Trip.EXIT,Trip.DONE]
    lights.visible=powered
    upholstery.set_shader_parameter("power",float(powered))
    upholstery.set_shader_parameter("daylight",smoothstep(-.21,.31,sin((s.hour-6.)*PI/12.)))
    for i in groups.size(): groups[i].visible=f>(i+.5)/6.
    for i in stow.size(): stow[i].visible=f>float(i)/stow.size()
    for k in walkers.size():
        var actor:Node3D=walkers[k][0]
        var limbs:Array=walkers[k][1]
        var disembark:bool=s.trip.phase==Trip.EXIT
        var u:=fposmod(s.trip.elapsed*1.08-k*2.67,13.35)
        actor.visible=s.door_open>.72 and f>.001 and f<.995 and u<12.
        if not actor.visible: continue
        actor.position=Vector3(.026*sin(u*2.1),.023*absf(sin(u*4.2)),11.7-u if disembark else u-.43)
        actor.rotation.y=PI if disembark else 0.
        for j in 4:
            limbs[j].rotation.x=sin(u*4.2)*[.427,-.34,-.427,.34][j]
