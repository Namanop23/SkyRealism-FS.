extends Node3D
const Geo=preload("res://geometry.gd")
const Trip=preload("res://journey.gd")
const PEARL=Color("e4e6e1")
const CHAR=Color("1b2834")
const STEEL=Color("778995")
const TEAL=Color("227385")
const GOLD=Color("fbb337")
var link:=Node3D.new()
var dock:=Node3D.new()
var tug:=Node3D.new()
var loader:=Node3D.new()
var catering:=Node3D.new()
var lift:=Node3D.new()
var cases:=[]
var vans:=[]
var marker:=Label3D.new()

func vehicle(parent:Node3D,truck:bool,tow:bool):
    var g:=Geo.new()
    var L:=6.5 if truck else 3.66
    g.box(Vector3(0,.58,0),Vector3(L,.64,2.22),PEARL if truck else GOLD)
    g.box(Vector3(0,.335,0),Vector3(L-.14,.25,2.29),CHAR)
    var cab:=Vector3(L*.5-.91,1.31,0)
    g.box(cab,Vector3(1.65,.99,2.1),PEARL)
    g.box(cab+Vector3.UP*.281,Vector3(1.69,.57,2.14),Color("233b49"))
    g.box(cab+Vector3.UP*.59,Vector3(1.73,.135,2.16),PEARL)
    g.box(cab+Vector3.UP*.756,Vector3(.23,.225,.39),GOLD)
    for side in [-1.,1.]:
        for x in [-.32,.32]:
            var p:=Vector3(x*L,.42,side*1.1)
            for i in 12:
                var a:=Vector3(cos(TAU*i/12.),sin(TAU*i/12.),0.)*.414
                var b:=Vector3(cos(TAU*(i+1)/12.),sin(TAU*(i+1)/12.),0.)*.414
                var d:Vector3=Vector3.BACK*side*.17
                g.quad(p+a-d,p+b-d,p+b+d,p+a+d,CHAR)
                g.quad(p+d+a,p+d+b,p+d+.45*b,p+d+.45*a,CHAR,Vector3.BACK*side)
                g.quad(p+d+.45*b,p+d+.45*a,p+d,p+d,STEEL,Vector3.BACK*side)
        g.box(Vector3(L*.5,.81,.88*side),Vector3(.11,.18,.37),Color("fff3ae"))
        g.box(cab+Vector3(.69,.27,side*1.07),Vector3(.09,.63,.083),PEARL)
    if tow:
        g.beam(Vector3(-1.6,.39,0),Vector3(-4.5,.39,0),.158,.158,STEEL)
    g.finish(parent)

func _ready():
    for obj in [link,dock,tug,loader,catering]: add_child(obj)
    var g:=Geo.new()
    g.box(Vector3(.5,0,0),Vector3(1.,2.99,3.25),Color("39566a"))
    for side in [-1.,1.]:
        g.box(Vector3(.5,side*1.44,0),Vector3(1.,.31,3.42),PEARL)
        g.box(Vector3(.5,-.57,side*1.631),Vector3(1.,.24,.06),TEAL)
    for n in 15:
        g.box(Vector3(n/14.,0,0),Vector3(.004,2.84,3.35),PEARL)
    g.finish(link)
    g=Geo.new()
    g.box(Vector3(0,0,0),Vector3(3.56,3.4,3.3),PEARL)
    g.box(Vector3(0,0,-1.72),Vector3(3.1,3.,1.2),CHAR)
    g.box(Vector3(0,-1.48,-1.83),Vector3(2.85,.22,1.35),STEEL)
    for x in [-1.2,1.2]:
        g.box(Vector3(x,-2.22,0),Vector3(.41,2.47,.43),STEEL)
        g.box(Vector3(x,-3.22,0),Vector3(.74,.76,1.18),CHAR)
        g.box(Vector3(x,.31,.05),Vector3(1.22,1.22,3.37),Color("233949"))
    g.finish(dock)
    vehicle(tug,false,true)
    vehicle(catering,true,false)
    catering.add_child(lift)
    g=Geo.new()
    g.box(Vector3(-.85,0,0),Vector3(4.55,2.34,2.22),PEARL)
    g.box(Vector3(-.85,-.39,0),Vector3(4.58,.43,2.25),TEAL)
    for side in [-1.,1.]:
        g.beam(Vector3(-2.5,-1.21,side),Vector3(.7,-3.,side),.1,.1,STEEL)
        g.beam(Vector3(.7,-1.21,side),Vector3(-2.5,-3.,side),.1,.1,STEEL)
    g.finish(lift)
    vehicle(loader,false,false)
    g=Geo.new()
    g.beam(Vector3(-5.,.8,0),Vector3(2.,2.72,0),1.15,.157,CHAR)
    for side in [-1.,1.]:
        g.beam(Vector3(-5.,1.,.58*side),Vector3(2.,2.92,.58*side),.076,.14,GOLD)
    for i in 3:
        var box_x:float=-6.4-i*2.9
        g.box(Vector3(box_x,.58,0),Vector3(2.66,.25,1.86),STEEL)
        for side in [-1.,1.]:
            g.box(Vector3(box_x,.279,side*.844),Vector3(1.9,.53,.18),CHAR)
        for j in 6:
            g.box(Vector3(box_x-.82+(j%3)*.82,.93,(-.46 if j<3 else .46)),Vector3(.69,.52,.84),[CHAR,TEAL,GOLD,STEEL,Color("a93e47")][(j+i)%5])
    g.finish(loader)
    for n in 4:
        g=Geo.new()
        g.box(Vector3.ZERO,Vector3(.62,.47,.73),[TEAL,CHAR,Color("bf4751"),GOLD][n])
        g.box(Vector3(0,.23,0),Vector3(.068,.09,.83),STEEL)
        cases.append(g.finish(loader))
    for n in 4:
        var van:=Node3D.new()
        add_child(van)
        vehicle(van,n%2==0,false)
        vans.append(van)
    marker.font_size=80
    marker.pixel_size=.047
    marker.outline_size=8
    marker.rotation.y=PI*.5
    marker.position=Vector3(-350.73,17.5,0)
    add_child(marker)

func tick(s,plane,clock:float):
    var trip=s.trip
    var active:bool=trip.active
    var phase:int=trip.phase
    var docked:bool=phase in [Trip.BOARDING,Trip.READY,Trip.DOCK,Trip.SHUTDOWN,Trip.EXIT,Trip.DONE]
    var door_x:float=-333.+plane.body_length*.103
    var h:float=plane.wheel_height+.1+plane.door_home.y
    var end:=Vector3(door_x,h,plane.r+2.27)
    var anchor:=Vector3(-373.,h,12.)
    var reach:=Vector3(-353.,h,10.).lerp(end,smoothstep(0.,1.,trip.bridge))
    dock.position=reach
    link.position=anchor
    link.rotation.y=-atan2(reach.z-anchor.z,reach.x-anchor.x)
    link.scale.x=anchor.distance_to(reach)
    marker.text=("EWR" if trip.shift==0. else Trip.CODES[trip.route])+"   /   A09" if active else "MERIDIAN    /    09"
    var service:bool=active and (docked or phase==Trip.PUSH) and not (phase==Trip.PUSH and trip.elapsed>5.)
    loader.visible=service
    catering.visible=service
    if service:
        var move_in:float=smoothstep(0.,4.,trip.elapsed) if phase in [Trip.BOARDING,Trip.DOCK] else 1.
        if phase==Trip.PUSH: move_in=1.-smoothstep(0.,4.,trip.elapsed)
        var gap:float=(1.-move_in)*18.
        loader.position=Vector3(door_x+plane.body_length*.14,0,-plane.r-2.38-gap)
        loader.rotation.y=-PI*.5
        catering.position=Vector3(door_x,0,-plane.r-3.36-gap)
        catering.rotation.y=PI*.5
        lift.position.y=lerpf(2.12,maxf(2.12,h),move_in)
        for i in 4:
            cases[i].visible=phase in [Trip.BOARDING,Trip.EXIT] and s.door_open>.73
            var f:=fposmod(clock*.25+i*.25,1.)
            if phase==Trip.EXIT: f=1.-f
            cases[i].position=Vector3(-5.+6.92*f,1.14+f*1.92,0)
    tug.visible=active and phase in [Trip.READY,Trip.PUSH,Trip.RELEASE]
    if tug.visible:
        var forward:=Vector3(sin(s.hdg),0.,-cos(s.hdg))
        tug.position=Vector3(s.pos.x,0,s.pos.z)+forward*(plane.body_length*.354+4.38)
        tug.rotation.y=PI*.5-s.hdg
    for n in vans.size():
        var direction:=1. if n%2 else -1.
        vans[n].position=Vector3(-247.+direction*2.,0.,fposmod(n*323.+direction*clock*7.,1460.)-730.)
        vans[n].rotation.y=-direction*PI*.5
