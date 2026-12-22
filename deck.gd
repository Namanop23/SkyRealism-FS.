extends Node3D
const Geo=preload("res://geometry.gd")
const Instruments=preload("res://avionics.gd")
const Jet=preload("res://jet.gd")
const INK=Color("11161d")
const PLATE=Color("30393e")
const EDGE=Color("646e72")
const CAP=Color("b2b5ad")
const WHITE=Color("dee5e3")
const GOLD=Color("ffbf62")
const GREEN=Color("77ffae")
const FACES=["495f74","71695c","42484c","394c61","574f4a","405464","746251","706258"]
var finish:=ShaderMaterial.new()
var switches:={}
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
var prime_frames:=3
var last_power:=false
var trim:=Geo.new()
var camera:Camera3D
var clock_label:Label3D
var flight_label:Label3D
var status:=[]
var lcd:MeshInstance3D
var screen_width:=0.

func screw(x:float,y:float,z:float):
    var p:=Vector3(x,y,z)
    trim.oval(p,Vector3(.0055,.0055,.0022),Color("889298"),8,3)
    trim.box(p+Vector3.BACK*.0022,Vector3(.0075,.00165,.0007),INK,Basis(Vector3.BACK,x*59.+y*131.))

func vent(x:float,y:float,z:float,w:float):
    box(trim,Vector3(x,y,z),Vector3(w,.062,.018),INK)
    for n in 6:
        trim.box(Vector3(x,y-.022+n*.009,z+.013),Vector3(w-.014,.003,.008),Color("41494b"))

func plate(x:float,y:float,z:float,w:float,h:float,paint:Color):
    trim.box(Vector3(x,y,z-.006),Vector3(w+.006,h+.006,.009),INK)
    trim.box(Vector3(x,y,z),Vector3(w,h,.012),paint)
    for sx in [-1.,1.]:
        for sy in [-1.,1.]: screw(x+sx*(w*.5-.0095),y+sy*(h*.5-.0095),z+.0065)

func status_bank(x:float,y:float):
    plate(x,y,-.964,.196,.258,panel_color.darkened(.26))
    label("LDG GEAR",Vector3(x,y+.102,-.952),.015)
    for k in 3:
        var p:=Vector3(x+(k-1)*.051,y+.057+(.024 if k==1 else 0.),-.954)
        box(trim,p,Vector3(.045,.028,.009),INK)
        var light=label(["L","N","R"][k],p+Vector3.BACK*.008,.018,GREEN)
        status.append(light)
    label("SPEED BRK     PARK",Vector3(x,y+.007,-.952),.013)
    for k in 2:
        var p:=Vector3(x+(k-.5)*.086,y-.022,-.954)
        box(trim,p,Vector3(.074,.026,.009),INK)
        status.append(label("SPLR" if not k else "BRK",p+Vector3.BACK*.008,.016,GOLD))
    vent(x,y-.076,-.953,.14)

func build_clock(x:float,y:float):
    plate(x,y,-.964,.195,.258,panel_color.darkened(.18))
    box(trim,Vector3(x,y+.021,-.951),Vector3(.159,.151,.014),INK)
    label("LOCAL   TIME",Vector3(x,y+.075,-.94),.013)
    clock_label=label("",Vector3(x,y+.047,-.94),.026,Color("dff7ff"))
    label("ELAPSED",Vector3(x,y+.011,-.94),.013)
    flight_label=label("",Vector3(x,y-.023,-.94),.025,GREEN)
    for k in 3:
        var pt:=Vector3(x+(k-1)*.051,y-.082,-.95)
        trim.oval(pt,Vector3(.016,.016,.007),INK,16,4)
        trim.oval(pt+Vector3.BACK*.006,Vector3(.011,.011,.003),Color("555c60"),16,4)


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
    # A recessed ring, fixed scale and three bands of knurling.
    trim.oval(p-Vector3.BACK*.027,Vector3(.041,.041,.008),INK,32,6)
    for i in 17:
        var angle:=(-.78+i*.0975)*PI
        var base:=Vector3(sin(angle),cos(angle),0.)
        var mark:=p+base*.045-Vector3.BACK*.024
        trim.box(mark,Vector3(.00155,.004+.004*float(i%4==0),.001),WHITE,Basis(Vector3.BACK,-angle))
    for i in 48:
        var a:=TAU*i/48.
        var b:=TAU*(i+1)/48.
        var u:=Vector3(cos(a),sin(a),0)*.03
        var v:=Vector3(cos(b),sin(b),0)*.03
        var shade:=.62+.30*(.5+.5*sin(a))
        var rim_color:=CAP*shade if i%2 else EDGE*shade
        g.quad(u,v,v+Vector3.FORWARD*.032,u+Vector3.FORWARD*.032,rim_color)
        var uf:=u*.82+Vector3.BACK*.003
        var vf:=v*.82+Vector3.BACK*.003
        g.quad(u,v,vf,uf,CAP*shade,Vector3.BACK)
        g.quad(uf,vf,Vector3.BACK*.003,Vector3.BACK*.003,Color("c8c7bc") if airbus else Color("aaa89f"),Vector3.BACK)
    g.box(Vector3(0,.015,.005),Vector3(.004,.018,.003),INK)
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
    if key in ["powerup","apu","engine","brk","flap","spoiler","rev","atc"]:
        var lever:=Geo.new()
        lever.oval(Vector3.ZERO,Vector3(.018,.017,.01),INK,10,5)
        lever.box(Vector3(0,0,.016),Vector3(.009,.009,.039),EDGE)
        lever.oval(Vector3(0,0,.036),Vector3(.012,.012,.019),CAP,10,5)
        var toggle=lever.finish(self,false,false)
        toggle.position=p+Vector3(-.041 if x<0 else .041,0,.019)
        if key!="atc": switches[key]=toggle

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
    # Enclose the footwell and pedestal on both sides of the console view.
    trim.box(Vector3(0,-1.144,-.57),Vector3(4.,.06,1.78),INK)
    trim.box(Vector3(0,-.79,-1.153),Vector3(3.75,.77,.128),PLATE)
    trim.box(Vector3(0,-1.044,-.674),Vector3(.55,.22,.292),PLATE)
    for side in [-1.,1.]:
        var sidewall:Color=panel_color.darkened(.44)
        trim.box(Vector3(side*1.17,-.683,-.506),Vector3(.128,1.06,1.21),sidewall)
        box(trim,Vector3(side*1.046,-.64,-.522),Vector3(.26,.84,.92),sidewall)
        box(trim,Vector3(side*.846,-.77,-.679),Vector3(.19,.43,.533),INK)
        for j in 11:
            trim.box(Vector3(side*.842,-.56,-.91+.037*j),Vector3(.145,.014,.014),EDGE)
        for k in 2:
            var z:=.376+.213*k
            box(trim,Vector3(side*z,-1.044,-.75),Vector3(.148,.16,.043),EDGE)
            for j in 4: trim.box(Vector3(side*z,-1.095+j*.033,-.72),Vector3(.117,.016,.018),INK)
        for j in 8:
            trim.box(Vector3(side*(.411+j*.061),-.525,-1.007),Vector3(.02,.023,.028),INK)
    box(trim,Vector3(0,-.46,-1.09),Vector3(2.5,.78,.14),panel_color.darkened(.17))
    # Padded glare shield, rolled lip and recessed brow.
    box(trim,Vector3(0,-.079,-1.025),Vector3(1.98,.039,.227),INK)
    for j in 7:
        var a:=float(j)/6.*PI*.87-.27
        trim.box(Vector3(0,-.077+cos(a)*.019,-.908+sin(a)*.019),Vector3(1.735,.007,.013),Color("222932").lightened(.016*cos(a)),Basis(Vector3.RIGHT,a))
    for side in [-1.,1.]:
        var near:=Vector3(side*.877,-.078,-.899)
        var far:=Vector3(side*1.474,-.211,-.736)
        trim.beam(near,far,.082,.061,Color("1a2027"))
        trim.beam(near+Vector3.UP*.022,far+Vector3.UP*.022,.088,.009,Color("44494a"))
        # Parked wiper arms follow the bottom edge of the windshield.
        var pivot:=Vector3(side*.61,-.017,-1.206)
        var elbow:=Vector3(side*.378,.032,-1.19)
        trim.beam(pivot,elbow,.009,.01,INK)
        trim.oval(pivot,Vector3(.022,.018,.016),PLATE)
        trim.beam(elbow+Vector3.LEFT*.168,elbow+Vector3.RIGHT*.168,.013,.006,INK)
        trim.beam(elbow+Vector3.LEFT*.105+Vector3.UP*.012,elbow+Vector3.RIGHT*.105+Vector3.UP*.012,.007,.004,PLATE)
        trim.beam(elbow+Vector3.LEFT*.097,elbow+Vector3.UP*.012,.004,.004,INK)
        trim.beam(elbow+Vector3.RIGHT*.097,elbow+Vector3.UP*.012,.004,.004,INK)

    box(trim,Vector3(0,-.047,-1.11),Vector3(2.58,.038,.143),PLATE)
    box(trim,Vector3(0,.692,-1.026),Vector3(2.73,.26,.32),panel_color)
    box(trim,Vector3(0,.522,-1.016),Vector3(1.91,.095,.2),PLATE)
    for side in [-1.,1.]:
        var a:=Vector3(side*(post+.17),-.09,-1.02)
        var b:=Vector3(side*(post-.105),.555,-.915)
        trim.beam(a,b,.119,.147,INK)
        trim.beam(a+Vector3.BACK*.058,b+Vector3.BACK*.058,.08,.12,panel_color)
        for offset in [-1.,1.]:
            var edge:=Vector3(side*.046*offset,0,.119)
            trim.beam(a+edge,b+edge,.009,.012,Color("242931"))
            edge+=Vector3(side*.011*offset,0,-.016)
            trim.beam(a+edge,b+edge,.012,.018,Color("0e171c"))
        for n in 4:
            trim.oval(a.lerp(b,(n+.42)/4.)+Vector3.BACK*.122,Vector3(.007,.007,.004),CAP,6,3)
        var x:float=side*w
        trim.beam(Vector3(side*.712,-.053,-.987),Vector3(side*1.484,-.28,-.774),.27,.097,PLATE)
        for i in 9:
            trim.box(Vector3(x+i*side*.022,-.154,-1.),Vector3(.013,.089,.056),INK)
        for n in 3:
            box(trim,Vector3((.17+n*.134)*side,.516,-.899),Vector3(.092,.013,.012),EDGE)
    box(trim,Vector3(0,-.151,-.989),Vector3(1.697,.146,.073),panel_color.darkened(.34))
    for h in [-1.,1.]:
        plate(h*.609,-.151,-.956,.398,.125,panel_color.darkened(.08))
        vent(.90*h,-.165,-.927,.132)
        label("EFIS" if h<0. else ("AUTO FLT" if airbus else "AFDS"),Vector3(h*.58,-.192,-.943),.012)
    for idx in 3: plate((idx-1)*.271,-.15,-.958,.265,.13,panel_color)
    for side in [-1.,1.]:
        for j in 4:
            var pos:=Vector3(side*(.814+j*.062),-.143,-.988)
            box(trim,pos,Vector3(.047,.046,.024),INK)
            trim.box(pos+Vector3(0,.008,.014),Vector3(.029,.005,.004),EDGE)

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
    viewport.size=Vector2i(1620,450)
    viewport.disable_3d=true
    viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
    add_child(viewport)
    viewport.add_child(instruments)
    instruments.size=Vector2(1080,300)
    instruments.scale=Vector2(1.5,1.5)
    instruments.model=serial
    instruments.family=airbus
    instruments.engines=engines
    lcd=MeshInstance3D.new()
    var mesh:=QuadMesh.new()
    var width:=1.14 if modern else 1.062
    screen_width=width
    mesh.size=Vector2(width,width/3.6)
    lcd.mesh=mesh
    var glass:=StandardMaterial3D.new()
    glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    glass.albedo_texture=viewport.get_texture()
    lcd.material_override=glass
    # Keep more than two centimetres of depth clearance to the backing plate.
    # Millimetre gaps round away near the middle of the Philadelphia route.
    lcd.position=Vector3(0,-.396,-.963)
    lcd.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(lcd)
    box(trim,Vector3(0,-.398,-1.009),Vector3(width+.083,.363,.033),INK)
    # Recessed flight displays with separate rails and cover glass.
    for n in 4:
        var x:float=(n-1.5)*width/3.
        box(trim,Vector3(x,-.394,-.963),Vector3(.026,.343,.033),INK)
        for side in [-1.,1.]:
            trim.box(Vector3(x+side*.012,-.396,-.951),Vector3(.003,.329,.006),Color("484f52"))
            screw(x,-.396+side*.150,-.943)
        for j in 5:
            var p:=Vector3(x,-.29-j*.054,-.941)
            trim.box(p,Vector3(.012,.023,.007),Color("32393c"))
            trim.box(p+Vector3.BACK*.004,Vector3(.007,.0018,.0012),Color("737778"))
    for n in 3:
        var x:float=(n-1)*width/3.
        for side in [-1.,1.]:
            var y:float=-.396+side*(width/7.2+.003)
            box(trim,Vector3(x,y,-.956),Vector3(width/3.-.021,.014,.026),INK)
        for k in 4: screw(x+float(k-1.5)*.074,-.224,-.951)
    var outboard:=width*.5+.13
    build_clock(-outboard,-.408)
    status_bank(outboard,-.408)
    label(serial+"    /    "+("FCU" if airbus else "MCP"),Vector3(-outboard,-.253,-.946),.019)
    label("LDG     /     BRAKES",Vector3(outboard,-.253,-.946),.016)
    for side in [-1.,1.]:
        for n in 2:
            vent(side*(outboard+.217),-.32-.104*n,-.947,.171)
    # Centre pedestal. The console camera brings the levers into reach.
    box(trim,Vector3(0,-.771,-.806),Vector3(1.48,.415,.264),panel_color.darkened(.21))
    # Recessed throttle detents, panel seams and screw heads.
    for side in [-1.,1.]:
        box(trim,Vector3(.426*side,-.776,-.674),Vector3(.333,.328,.021),panel_color.darkened(.35))
        for i in 4:
            trim.oval(Vector3(side*(.278+(i%2)*.284),-.625-(.296 if i>=2 else 0.),-.661),Vector3(.007,.007,.004),CAP,7,4)
        box(trim,Vector3(side*.652,-.76,-.671),Vector3(.089,.244,.019),INK)
        for i in 8:
            trim.box(Vector3(.652*side,-.665-.025*i,-.656),Vector3(.061,.009,.015),EDGE)
        trim.box(Vector3(side*.49,-.561,-.795),Vector3(.424,.012,.214),PLATE)
        for j in 3:
            for i in 6:
                trim.box(Vector3(side*(.351+.056*i),-.549,-.857+.06*j),Vector3(.042,.018,.038),EDGE)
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
    finish.shader=preload("res://interior.gdshader")
    trim.finish(self,false,false,finish)
    trim=null

func tick(s):
    if not visible or instruments.sim!=s or last_power!=s.trip.battery:
        visible=s.camera in [1,8]
        prime_frames=3
        last_power=s.trip.battery
    if not visible: return
    rotation.x=.60 if s.camera==8 else 0.
    var frame:=floori(s.time*20.)
    # On a view swap the new SubViewport can be registered a frame after _draw.
    # Refresh the first few frames even when the simulation is paused.
    if prime_frames==0 and frame==last_frame: return
    prime_frames=maxi(0,prime_frames-1)
    last_frame=frame
    instruments.sim=s
    instruments.queue_redraw()
    viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
    var on:bool=s.trip.battery
    var day:=smoothstep(-.21,.31,sin((s.hour-6.)*PI/12.))
    finish.set_shader_parameter("daylight",day)
    finish.set_shader_parameter("azimuth",(s.hour-12.)*PI/12.+s.hdg)
    clock_label.text="%02d:%02d:%02d"%[int(s.hour),int(s.hour*60.)%60,int(s.hour*3600.)%60] if on else ""
    flight_label.text="%02d:%02d"%[int(s.time/60.)%100,int(s.time)%60] if on else ""
    for i in 3:
        status[i].visible=on and s.legs>.01
        status[i].modulate=GREEN if s.legs>.99 else GOLD
    status[3].visible=on and s.spoilers
    status[4].visible=on and s.brakes
    finish.set_shader_parameter("power",float(on))
    for i in 3: data[i].text=(["%03d"%s.spd_sel,"%03d"%s.hdg_sel,"%05d"%s.alt_sel][i] if on else "")
    knobs.h.rotation.z=-deg_to_rad(s.hdg_sel)
    knobs.s.rotation.z=-s.spd_sel*.068
    knobs.a.rotation.z=-s.alt_sel*.0016
    var states={"hold":s.ap,"ils":s.ils,"lamp":s.lights,"beacon":s.beacon,"wipe":s.wipers,"gear":s.gear,"engine":s.running,"brk":s.brakes,"flap":s.flap>0,"spoiler":s.spoilers,"apu":s.trip.apu,"powerup":on,"rev":s.reverse,"atc":true}
    for key in lamps: lamps[key].visible=on and states[key]
    for key in switches:
        switches[key].rotation.x=-.76 if states[key] else .76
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

func screen_at(point:Vector2)->int:
    if not visible or not lcd: return -1
    var local_origin:=lcd.to_local(camera.global_position)
    var local_ray:=lcd.global_basis.inverse()*camera.project_ray_normal(point)
    if local_ray.z>=-.0001: return -1
    var hit:=local_origin-local_ray*(local_origin.z/local_ray.z)
    if absf(hit.y)>screen_width/7.2 or absf(hit.x)>=screen_width*.5: return -1
    return clampi(floori((hit.x/screen_width+.5)*3.),0,2)
