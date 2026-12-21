extends Node3D
const Geo=preload("res://geometry.gd")
const Instruments=preload("res://avionics.gd")
const Jet=preload("res://jet.gd")
const INK=Color("0e1319")
const PLATE=Color("222c34")
const EDGE=Color("646e72")
const CAP=Color("9da7ac")
const WHITE=Color("dee5e3")
const GOLD=Color("ffbf62")
const GREEN=Color("77ffae")
const FACES=["495f74","71695c","42484c","394c61","574f4a","405464","746251","706258"]
var ports:={}
var knobs:={}
var lamps:={}
var data:=[]
var levers:=[]
var viewport:=SubViewport.new()
var instruments:=Instruments.new()
var stick:Node3D
var airbus:=true
var panel_color:Color
var label_list:=[]
var last_frame:=-1
var trim:=Geo.new()
var camera:Camera3D

func label(t:String,p:Vector3,fs:=.02,c:=WHITE):
    var strut:=Label3D.new()
    strut.text=t
    strut.pixel_size=fs/54.
    strut.font_size=54
    strut.position=p
    strut.modulate=c
    strut.outline_size=0
    strut.no_depth_test=false
    strut.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    strut.double_sided=false
    add_child(strut)
    label_list.append(strut)
    return strut

func box(g,p:Vector3,sz:Vector3,c:Color):
    g.box(p,sz,c)
    g.box(p+Vector3.UP*(sz.y*.5-.001),Vector3(sz.x,.002,sz.z+.001),c.lightened(.22))
    g.box(p-Vector3.UP*(sz.y*.5-.002),Vector3(sz.x,.004,sz.z+.001),c.darkened(.35))

func knob(key:String,p:Vector3):
    var g:=Geo.new()
    for i in 24:
        var a:=TAU*i/24.
        var b:=TAU*(i+1)/24.
        var u:=Vector3(cos(a),sin(a),0)*.031
        var v:=Vector3(cos(b),sin(b),0)*.031
        g.quad(u,v,v+Vector3.FORWARD*.032,u+Vector3.FORWARD*.032,CAP if i%2 else EDGE)
        g.quad(u,v,v*.79,u*.79,Color("788386") if i%2 else CAP,Vector3.BACK)
        g.quad(u*.79,v*.79,Vector3.ZERO,Vector3.ZERO,WHITE,Vector3.BACK)
    g.box(Vector3(0,.018,.003),Vector3(.006,.024,.005),PLATE)
    var obj=g.finish(self,false,false)
    obj.position=p
    knobs[key]=obj
    ports[key]=[obj,.045]

func keycap(key:String,title:String,x:float,y:float,z:float):
    var p:=Vector3(x,y,z)
    box(trim,p,Vector3(.086,.063,.021),INK)
    var face:=Geo.new()
    box(face,Vector3.ZERO,Vector3(.079,.053,.013),PLATE)
    var obj=face.finish(self,false,false)
    obj.position=p+Vector3.BACK*.014
    ports[key]=[obj,.046]
    label(title,p+Vector3(0,-.006,.026),.016)
    var light:=Geo.new()
    light.box(Vector3.ZERO,Vector3(.044,.006,.006),GREEN)
    var lamp=light.finish(self,false,false)
    lamp.position=p+Vector3(0,.016,.026)
    lamps[key]=lamp

func build(index:int,cam:Camera3D):
    camera=cam
    airbus=index in [0,3,5]
    var heavy:=index in [5,7]
    var modern:=index in [2,3,5,4]
    var engines:=4 if heavy else 2
    panel_color=Color(FACES[index])
    var serial:String=Jet.FLEET[index][0].get_slice(" ",1)
    var w:float=[.96,.94,1.17,1.146,1.11,1.22,1.01,1.065][index]
    var post:float=[.78,.705,.84,.82,.764,.87,.741,.80][index]
    # Coaming, sidewalls, visor rail and multi-layer windscreen frames.
    box(trim,Vector3(0,-.46,-1.09),Vector3(2.5,.78,.14),panel_color.darkened(.17))
    box(trim,Vector3(0,-.077,-1.025),Vector3(1.98,.045,.227),INK)
    box(trim,Vector3(0,-.047,-1.11),Vector3(2.58,.038,.143),PLATE)
    box(trim,Vector3(0,.692,-1.026),Vector3(2.73,.26,.32),panel_color)
    box(trim,Vector3(0,.522,-1.016),Vector3(1.91,.095,.2),PLATE)
    for side in [-1.,1.]:
        var a:=Vector3(side*(post+.17),-.09,-1.02)
        var b:=Vector3(side*(post-.105),.555,-.915)
        trim.beam(a,b,.119,.147,INK)
        trim.beam(a+Vector3.BACK*.058,b+Vector3.BACK*.058,.08,.12,panel_color)
        for n in 4:
            trim.oval(a.lerp(b,(n+.42)/4.)+Vector3.BACK*.122,Vector3(.007,.007,.004),CAP,6,3)
        var x:float=side*w
        trim.beam(Vector3(side*.712,-.053,-.987),Vector3(side*1.484,-.28,-.774),.27,.097,PLATE)
        for i in 9:
            trim.box(Vector3(x+i*side*.022,-.154,-1.),Vector3(.013,.089,.056),INK)
        for n in 3:
            box(trim,Vector3((.17+n*.134)*side,.516,-.899),Vector3(.092,.013,.012),EDGE)
    box(trim,Vector3(0,-.151,-.989),Vector3(1.532,.146,.073),panel_color.lightened(.03))
    for i in 3:
        var x:float=(i-1)*.271
        var mode:String=["s","h","a"][i]
        box(trim,Vector3(x-.034,-.141,-.945),Vector3(.164,.094,.018),INK)
        label(["SPD   KT","HDG","ALT   FT"][i],Vector3(x-.036,-.118,-.929),.016,WHITE)
        data.append(label("",Vector3(x-.035,-.161,-.928),.034,GOLD if airbus else WHITE))
        knob(mode,Vector3(x+.086,-.149,-.914))
    keycap("hold","AP 1" if airbus else "CMD",.478,-.144,-.944)
    keycap("ils","APPR" if airbus else "APP",.589,-.144,-.944)
    keycap("lamp","LAND",-.477,-.144,-.944)
    keycap("beacon","NAV",-.59,-.144,-.944)
    keycap("wipe","WIPER",-.698,-.144,-.944)
    keycap("gear","GEAR",.698,-.144,-.944)
    # LCD shrouds share a viewport. Its update frequency is decoupled from physics.
    viewport.size=Vector2i(1080,300)
    viewport.disable_3d=true
    viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
    add_child(viewport)
    viewport.add_child(instruments)
    instruments.size=Vector2(1080,300)
    instruments.model=serial
    instruments.family=airbus
    instruments.engines=engines
    var lcd:=MeshInstance3D.new()
    var mesh:=QuadMesh.new()
    var width:=1.14 if modern else 1.062
    mesh.size=Vector2(width,width/3.6)
    lcd.mesh=mesh
    var glass:=StandardMaterial3D.new()
    glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    glass.albedo_texture=viewport.get_texture()
    lcd.material_override=glass
    lcd.position=Vector3(0,-.396,-.969)
    lcd.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(lcd)
    box(trim,Vector3(0,-.398,-.998),Vector3(width+.083,.363,.051),INK)
    for n in 4:
        var x:float=(n-1.5)*width/3.
        box(trim,Vector3(x,-.394,-.962),Vector3(.024,.336,.022),PLATE)
        for j in 7: box(trim,Vector3(x,-.255-j*.046,-.944),Vector3(.012,.021,.011),EDGE)
    label(serial+"    /    "+("FCU" if airbus else "MCP"),Vector3(-.716,-.258,-.952),.022)
    for side in [-1.,1.]:
        for j in 3:
            for n in 3:
                var p:=Vector3((.637+j*.071)*side,-.327-n*.091,-.975)
                box(trim,p,Vector3(.057,.066,.031),PLATE)
                trim.oval(p+Vector3.BACK*.022,Vector3(.011,.011,.009),CAP,8,4)
                trim.box(p+Vector3(0,.019,.017),Vector3(.019,.004,.007),EDGE)
    # Centre pedestal. The console camera brings the levers into reach.
    box(trim,Vector3(0,-.771,-.806),Vector3(1.48,.415,.264),panel_color.darkened(.21))
    box(trim,Vector3(0,-.781,-.658),Vector3(.48,.372,.037),PLATE)
    label("THRUST",Vector3(0,-.631,-.631),.021)
    for j in engines:
        var x:float=(j-(engines-1)*.5)*.087
        box(trim,Vector3(x,-.809,-.633),Vector3(.027,.264,.018),INK)
        for i in 6: trim.box(Vector3(x+.027,-.919+i*.046,-.616),Vector3(.018,.004,.008),CAP)
        var handle:=Geo.new()
        box(handle,Vector3.ZERO,Vector3(.021,.098,.054),CAP)
        box(handle,Vector3(0,.024,.048),Vector3(.081,.071,.081),INK if airbus else Color("dad5c7"))
        handle.box(Vector3(0,.021,.09),Vector3(.047,.008,.008),WHITE if airbus else INK)
        var lever=handle.finish(self,false,false)
        lever.position=Vector3(x,-.834,-.595)
        levers.append(lever)
        ports["throttle"+str(j)]=[lever,.064]
    keycap("engine","ENG",.335,-.681,-.663)
    keycap("brk","PARK",.463,-.681,-.663)
    keycap("flap","FLAP",.335,-.788,-.663)
    keycap("spoiler","SPLR",.463,-.788,-.663)
    keycap("powerup","BATT",-.335,-.681,-.663)
    keycap("apu","APU",-.463,-.681,-.663)
    keycap("rev","REV",-.335,-.788,-.663)
    keycap("atc","ATC",-.463,-.788,-.663)
    var yoke:=Geo.new()
    if airbus:
        yoke.oval(Vector3.ZERO,Vector3(.044,.126,.056),INK)
        yoke.oval(Vector3(.019,.082,.046),Vector3(.018,.017,.017),Color("dd5853"))
    else:
        for side in [-1.,1.]:
            var end:=Vector3(side*.122,.069,0)
            yoke.beam(Vector3.ZERO,end,.036,.048,INK)
            yoke.beam(end,end+Vector3.UP*.114,.043,.047,PLATE)
            yoke.oval(end+Vector3.UP*.112,Vector3(.022,.019,.026),INK)
        yoke.box(Vector3.ZERO,Vector3(.115,.078,.074),INK)
        yoke.box(Vector3.BACK*.04,Vector3(.058,.009,.008),CAP)
    stick=yoke.finish(self,false,false)
    stick.position=Vector3(-.59 if airbus else -.487,-.521 if airbus else -.596,-.815)
    trim.finish(self,false,false)
    trim=null

func tick(s):
    visible=s.camera in [1,8]
    if not visible: return
    rotation.x=.60 if s.camera==8 else 0.
    var frame:=floori(s.time*20.)
    if frame==last_frame and instruments.sim==s: return
    last_frame=frame
    instruments.sim=s
    instruments.queue_redraw()
    viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
    var on:bool=s.trip.battery
    for i in 3: data[i].text=(["%03d"%s.spd_sel,"%03d"%s.hdg_sel,"%05d"%s.alt_sel][i] if on else "")
    knobs.h.rotation.z=-deg_to_rad(s.hdg_sel)
    knobs.s.rotation.z=-s.spd_sel*.068
    knobs.a.rotation.z=-s.alt_sel*.0016
    var states={"hold":s.ap,"ils":s.ils,"lamp":s.lights,"beacon":s.beacon,"wipe":s.wipers,"gear":s.gear,"engine":s.running,"brk":s.brakes,"flap":s.flap>0,"spoiler":s.spoilers,"apu":s.trip.apu,"powerup":on,"rev":s.reverse,"atc":true}
    for key in lamps: lamps[key].visible=on and states[key]
    for l in levers: l.position.y=-.92+s.gas*.224
    stick.rotation.z=-s.stick.x*(.46 if airbus else 1.12)
    stick.rotation.x=s.stick.y*.37

func pick(p:Vector2)->String:
    var result:=""
    var best:=1.01
    for key in ports:
        var obj:Node3D=ports[key][0]
        if camera.is_position_behind(obj.global_position): continue
        var pt:=camera.unproject_position(obj.global_position)
        var rad:=maxf(25.,pt.distance_to(camera.unproject_position(obj.global_position+global_basis.x*ports[key][1])))
        var e:float=pt.distance_to(p)/rad
        if e<best:
            result=key
            best=e
    return result
