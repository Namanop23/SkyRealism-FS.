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
var bowser:=Node3D.new()
var hose:=Node3D.new()
var support:=Node3D.new()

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
    # Rubber bumpers, door seams, fenders and tread plates.
    g.box(Vector3(L*.5+.012,.406,0),Vector3(.14,.22,2.36),CHAR)
    g.box(cab+Vector3(.85,-.228,.0),Vector3(.08,.218,1.02),CHAR)
    for j in 4: g.box(cab+Vector3(.90,-.3+j*.047,.0),Vector3(.025,.021,1.),STEEL)
    for side in [-1.,1.]:
        g.box(cab+Vector3(0,-.094,1.066*side),Vector3(1.61,.116,.095),TEAL)
        for j in [-.73,-.51,.34,.743]:
            g.box(cab+Vector3(j,.32,1.073*side),Vector3(.058,.585,.054),PEARL)
        g.box(cab+Vector3(-.37,-.197,1.086*side),Vector3(.174,.041,.064),CHAR)
        g.box(cab+Vector3(.55,.385,1.154*side),Vector3(.043,.27,.197),CHAR)
        g.box(Vector3(-L*.5,.67,.91*side),Vector3(.085,.18,.29),Color("cf2f20"))
        g.box(Vector3(-.6,.607,side*1.138),Vector3(1.059,.21,.064),STEEL)
    if tow:
        g.beam(Vector3(-1.6,.39,0),Vector3(-4.5,.39,0),.158,.158,STEEL)
    g.finish(parent)

func fuel_truck():
    vehicle(bowser,true,false)
    var tank:=Geo.new()
    # A horizontal oval tanker body, bands, top rail and equipment locker.
    for j in 32:
        var u:=Vector3(0.,cos(TAU*j/32.)*.902,sin(TAU*j/32.)*1.063)
        var v:=Vector3(0.,cos(TAU*(j+1)/32.)*.902,sin(TAU*(j+1)/32.)*1.063)
        var a:=Vector3(-3.11,1.82,0)
        var b:=Vector3(1.39,1.82,0)
        tank.quad(a+u,b+u,b+v,a+v,TEAL if j in [6,7,8,22,23,24] else PEARL,(u+v).normalized())
        tank.quad(a+v,a+u,a,a,PEARL,Vector3.LEFT)
        tank.quad(b+u,b+v,b,b,PEARL,Vector3.RIGHT)
        for n in 4:
            var p:=a+Vector3.RIGHT*(.229+1.309*n)
            var q:=p+Vector3.RIGHT*.048
            tank.quad(p+u*1.01,q+u*1.01,q+v*1.01,p+v*1.01,STEEL,(u+v).normalized())
    tank.box(Vector3(-.85,2.745,0),Vector3(4.32,.085,.565),STEEL)
    for n in 6:
        tank.box(Vector3(-3.16,1.13+n*.268,0),Vector3(.116,.038,.566),STEEL)
        tank.box(Vector3(-2.91+n*.769,2.946,0),Vector3(.047,.429,.046),STEEL)
    tank.box(Vector3(-.85,3.159,0),Vector3(4.23,.036,.054),STEEL)
    tank.finish(bowser)
    var cable:=Geo.new()
    for i in 16:
        var a:=i/16.
        var b:=(i+1.)/16.
        var low:=Vector3(a,a-.37*sin(PI*a),.06*sin(PI*a))
        var high:=Vector3(b,b-.37*sin(PI*b),.06*sin(PI*b))
        cable.beam(low,high,.036,.032,CHAR)
    cable.finish(hose)

func suitcase(g,p:Vector3,col:Color):
    # Curved hard shell with a raised seam, handle, runners and casters.
    var last:=Vector3.ZERO
    var center:=p+Vector3.UP*.014
    for n in 21:
        var angle:=n*PI*.1
        var x:=cos(angle)
        var y:=sin(angle)
        var edge:=Vector3(signf(x)*pow(absf(x),.38)*.314,signf(y)*pow(absf(y),.38)*.226,0)
        if n>0:
            var normal:=(last+edge).normalized()
            var back:=Vector3.BACK*.373
            var zip:=Vector3.BACK*.021
            g.quad(center+last-back,center+edge-back,center+edge+back,center+last+back,col,normal)
            g.quad(center+last*1.029-zip,center+edge*1.029-zip,center+edge*1.029+zip,center+last*1.029+zip,CHAR,normal)
            for side in [-1.,1.]:
                var cap:Vector3=center+side*back
                g.quad(cap+last,cap+edge,cap,cap,col.darkened(.08),Vector3.BACK*side)
        last=edge
    g.box(p+Vector3(0,.264,0),Vector3(.243,.054,.067),CHAR)
    g.box(p+Vector3(.077,.264,0),Vector3(.046,.055,.113),PEARL)
    for dz in [-.23,.23]:
        g.box(p+Vector3(.0,.226,dz),Vector3(.388,.026,.031),col.lightened(.19))
        for dx in [-.234,.234]:
            g.box(p+Vector3(dx,-.208,dz),Vector3(.08,.092,.072),CHAR)

func _ready():
    for obj in [link,dock,tug,loader,catering,bowser,hose,support]: add_child(obj)
    fuel_truck()
    var g:=Geo.new()
    g.box(Vector3(.5,0,0),Vector3(1.,2.99,3.25),Color("39566a"))
    for side in [-1.,1.]:
        g.box(Vector3(.5,side*1.44,0),Vector3(1.,.31,3.42),PEARL)
        g.box(Vector3(.5,-.57,side*1.631),Vector3(1.,.24,.06),TEAL)
    for n in 15:
        g.box(Vector3(n/14.,0,0),Vector3(.004,2.84,3.35),PEARL)
    for side in [-1.,1.]:
        for j in 14:
            var from:=Vector3(j/14.,-1.26 if j%2==0 else 1.26,1.684*side)
            var to:=Vector3((j+1)/14.,-from.y,from.z)
            g.beam(from,to,.062,.002,STEEL)
        for h in [-1.31,1.305,-.49,.93]:
            g.box(Vector3(.5,h,side*1.679),Vector3(1.,.05,.07),PEARL)
        g.box(Vector3(.5,1.67,side*1.57),Vector3(1.,.052,.055),STEEL)
        g.box(Vector3(.5,-1.625,side*1.29),Vector3(.99,.17,.22),CHAR)
    g.finish(link)
    g=Geo.new()
    g.box(Vector3(0,0,0),Vector3(3.56,3.4,3.3),PEARL)
    g.box(Vector3(0,0,-1.72),Vector3(3.1,3.,1.2),CHAR)
    g.box(Vector3(0,-1.48,-1.83),Vector3(2.85,.22,1.35),STEEL)
    for x in [-1.2,1.2]:
        g.box(Vector3(x,-1.51,0),Vector3(.47,.34,.52),STEEL)
        g.box(Vector3(x,.31,.05),Vector3(1.22,1.22,3.37),Color("233949"))
    for i in 8:
        g.box(Vector3(0.,0.,-1.51-.114*i),Vector3(3.17+.064*(i%2),3.02+.065*(i%2),.081),Color("30363d") if i%2 else Color("4b5157"))
    for side in [-1.,1.]:
        g.box(Vector3(1.786*side,.16,0.),Vector3(.055,1.22,2.83),Color("2a414e"))
        for i in 5: g.box(Vector3(1.823*side,.16,-1.4+i*.7),Vector3(.092,1.29,.069),PEARL)
    g.box(Vector3(.0,1.877,.22),Vector3(1.78,.36,1.28),STEEL)
    for j in 6: g.box(Vector3(-.715+j*.286,2.064,.22),Vector3(.091,.045,1.18),CHAR)
    g.finish(dock)
    var base:=Geo.new()
    for side in [-1.,1.]:
        base.box(Vector3(side*1.14,.52,0),Vector3(.38,.887,.448),STEEL)
        base.box(Vector3(side*1.14,.193,0),Vector3(.55,.26,.641),CHAR)
        for dz in [-.347,.347]:
            base.oval(Vector3(side*1.14,.093,dz),Vector3(.337,.091,.375),CHAR,14,6)
    base.finish(support)
    var signs:=Geo.new()
    signs.box(Vector3(-371.9,13.08,0),Vector3(1.37,4.7,16.55),CHAR)
    signs.box(Vector3(-371.13,11.,0),Vector3(.24,.26,16.48),GOLD)
    signs.box(Vector3(-371.087,13.08,-8.02),Vector3(.211,4.32,.306),GOLD)
    signs.finish(self)
    vehicle(tug,false,true)
    vehicle(catering,true,false)
    catering.add_child(lift)
    g=Geo.new()
    g.box(Vector3(-.85,0,0),Vector3(4.55,2.34,2.22),PEARL)
    g.box(Vector3(-.85,-.39,0),Vector3(4.58,.43,2.25),TEAL)
    for side in [-1.,1.]:
        g.beam(Vector3(-2.5,-1.21,side),Vector3(.7,-3.,side),.1,.1,STEEL)
        g.beam(Vector3(.7,-1.21,side),Vector3(-2.5,-3.,side),.1,.1,STEEL)
    for i in 11:
        g.box(Vector3(-2.896+i*.409,.031,0),Vector3(.019,2.25,2.24),STEEL)
    for side in [-1.,1.]:
        for x in [-3.114,1.41]:
            g.box(Vector3(x,0,1.11*side),Vector3(.106,2.39,.067),CHAR)
        g.box(Vector3(-.831,.54,1.124*side),Vector3(1.81,.374,.029),TEAL)
        g.box(Vector3(2.24,-.96,side),Vector3(1.85,.09,.084),GOLD)
        for i in 5:
            g.box(Vector3(1.37+i*.4,-.43,side),Vector3(.062,.998,.042),STEEL)
        g.box(Vector3(2.24,.056,side),Vector3(1.85,.076,.061),GOLD)
    g.box(Vector3(2.331,-1.,0),Vector3(1.977,.082,2.),CHAR)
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
            for x in [-.901,.901]:
                g.oval(Vector3(box_x+x,.27,side*.811),Vector3(.254,.254,.113),CHAR,10,4)
                g.oval(Vector3(box_x+x,.27,side*.89),Vector3(.135,.135,.061),STEEL,10,4)
            for x in [-1.28,1.28]:
                g.box(Vector3(box_x+x,.919,side*.927),Vector3(.064,.69,.069),STEEL)
                g.box(Vector3(box_x+x,1.12,0),Vector3(.048,.046,1.891),STEEL)
            g.box(Vector3(box_x,.842,.923*side),Vector3(2.656,.329,.039),TEAL)
            g.box(Vector3(box_x,1.275,.923*side),Vector3(2.66,.049,.053),STEEL)
        g.box(Vector3(box_x+1.477,.41,0),Vector3(.53,.075,.11),CHAR)
        for j in 6:
            suitcase(g,Vector3(box_x-.82+(j%3)*.82,.966,(-.46 if j<3 else .46)),[CHAR,TEAL,Color("72523c"),STEEL,Color("7a3546")][(j+i)%5])
    g.finish(loader)
    for n in 4:
        g=Geo.new()
        suitcase(g,Vector3.ZERO,[TEAL,CHAR,Color("893644"),Color("824837")][n])
        cases.append(g.finish(loader))
    for n in 4:
        var van:=Node3D.new()
        add_child(van)
        vehicle(van,n%2==0,false)
        vans.append(van)
    marker.font_size=80
    marker.pixel_size=.030
    marker.outline_size=1
    marker.modulate=Color("ffdc74")
    marker.rotation.y=PI*.5
    marker.position=Vector3(-370.91,13.2,0)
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
    support.position=Vector3(reach.x,0.,reach.z)
    support.scale.y=h-1.28
    var s1:float=trip.elapsed
    var target:=Vector3(-333.+plane.body_length*.436,0.,-plane.span*.341)
    var distance_fraction:=smoothstep(.1,trip.service_wait,s1)*(1.-smoothstep(trip.service_wait+trip.fill_duration-2.,trip.service_wait+trip.fill_duration+10.,s1))
    bowser.visible=active and trip.refuel_active
    hose.visible=bowser.visible and distance_fraction>.975
    if bowser.visible:
        bowser.rotation.y=PI
        bowser.position=target+Vector3(2.,0.,-1.)*(1.-distance_fraction)*8.
        hose.position=target+Vector3(1.,1.1,.98)
        hose.scale=Vector3(maxf(1.,plane.body_length*.034),maxf(1.,plane.wheel_height-plane.r*.32-1.1),1.)
    
    link.position=anchor
    link.rotation.y=-atan2(reach.z-anchor.z,reach.x-anchor.x)
    link.scale.x=anchor.distance_to(reach)
    marker.text=("EWR" if trip.shift==0. else Trip.CODES[trip.route])+"   /   A09" if active else "MERIDIAN    /    09"
    var service:bool=active and ((docked and phase!=Trip.DONE) or phase==Trip.PUSH) and not (phase==Trip.PUSH and trip.elapsed>5.)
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
            cases[i].visible=phase in [Trip.BOARDING,Trip.EXIT] and s.door_open>.73 and trip.bag_progress>.0 and trip.bag_progress<1.
            var f:=fposmod((trip.bag_progress*trip.bag_count*.25 if trip.realtime else clock*.25)+i*.25,1.)
            if phase==Trip.EXIT and not trip.realtime: f=1.-f
            cases[i].position=Vector3(-5.+6.92*f,1.14+f*1.92,0)
            cases[i].rotation.z=.268
    tug.visible=active and phase in [Trip.READY,Trip.PUSH,Trip.RELEASE]
    if tug.visible:
        var forward:=Vector3(sin(s.hdg),0.,-cos(s.hdg))
        tug.position=Vector3(s.pos.x,0,s.pos.z)+forward*(plane.body_length*.354+4.38)
        tug.rotation.y=PI*.5-s.hdg
    for n in vans.size():
        var direction:=1. if n%2 else -1.
        vans[n].position=Vector3(-247.+direction*2.,0.,fposmod(n*323.+direction*clock*7.,1460.)-730.)
        vans[n].rotation.y=-direction*PI*.5
