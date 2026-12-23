extends Node3D
const Geo=preload("res://geometry.gd")
const Glass=preload("res://avionics.gd")
const BLUE=Color("52657b")
const GRAY=Color("47556a")
const EDGE=Color("788a9c")
const BLACK=Color("11161f")
const RIM=Color("242d39")
const KNOB=Color("a9b2ba")
const LINE=Color("dee4de")
const INK=Color("08121d")
const RED=Color("b73235")
const EYE=Vector3(-.465,0,0)
var static_parts:=Geo.new()
var screens:=Geo.new()
var glass:=Glass.new()
var canvas:=SubViewport.new()
var lit:=ShaderMaterial.new()
var eye_pan:=Vector2.ZERO
var zoomed:=false
var atlas_uv:=PackedVector2Array()
var gear:MeshInstance3D
var throttles:MeshInstance3D
var flap:MeshInstance3D
var stick:MeshInstance3D
var yoke:MeshInstance3D
var dials:Array=[]
var lightbars:Array=[]
var needles:Array=[]
var overhead_leds:Array=[]
var spoiler_handle:MeshInstance3D
var hot:Array=[]
var timer:=0.
var live:=false

func setup():
    name="FlightDeck"
    visible=false
    canvas.name="InstrumentAtlas"
    canvas.size=Vector2i(1152,768)
    canvas.disable_3d=true
    canvas.render_target_update_mode=SubViewport.UPDATE_DISABLED
    add_child(canvas)
    canvas.add_child(glass)
    build_shell()
    instrument_panel()
    pedestal()
    overhead()
    var static_mesh:=static_parts.finish(self,true,false)
    static_mesh.name="Frame and controls"
    static_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    lit.shader=preload("res://flightdeck.gdshader")
    static_mesh.material_override=lit
    for child in get_children():
        if child is GeometryInstance3D:child.layers=2
    static_parts=null
    var arrays:=screens.arrays().surface_get_arrays(0)
    arrays[Mesh.ARRAY_TEX_UV]=atlas_uv
    var plates:=ArrayMesh.new()
    plates.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var active:=MeshInstance3D.new()
    active.mesh=plates
    active.name="PFD ND ECAM FCU"
    var mat:=StandardMaterial3D.new()
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_texture=canvas.get_texture()
    mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    active.material_override=mat
    active.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(active)
    screens=null

func box(x:float,y:float,z:float,w:float,h:float,d:float,c:Color):
    static_parts.box(Vector3(x,y,z),Vector3(w,h,d),c)

func rod(g, p:Vector3,rad:float,deep:float,c:Color,axis:=Basis.IDENTITY,n:=16):
    var z:=axis.z*.5*deep
    for j in n:
        var a:=axis*Vector3(cos(TAU*j/n),sin(TAU*j/n),0.)*rad
        var b:=axis*Vector3(cos(TAU*(j+1)/n),sin(TAU*(j+1)/n),0.)*rad
        g.quad(p+a-z,p+b-z,p+b+z,p+a+z,c,(a+b).normalized())
        g.quad(p+z,p+a+z,p+b+z,p+z,c.lightened(.08),axis.z)

func display(p:Vector3,w:float,h:float,col:int,row:int,basis:=Basis.IDENTITY):
    var dx:=basis.x*w*.5
    var dy:=basis.y*h*.5
    screens.quad(p-dx-dy,p+dx-dy,p+dx+dy,p-dx+dy,LINE,basis.z)
    var src:=Rect2(col*384,row*384,384,384 if row==0 else 256)
    if row==2:src=Rect2(col*288,640,288,128)
    src=src.grow(-1.5)
    for uv in [Vector2(src.position.x,src.end.y),src.end,Vector2(src.end.x,src.position.y),src.position]:
        atlas_uv.append(uv/Vector2(1152,768))

func mark(key:String,pt:Vector3,width:float,h:float):
    hot.append([key,pt,width,h])

func label3(text:String,pt:Vector3,size:float,axis:=Basis.IDENTITY):
    var node:=Label3D.new()
    node.text=text
    node.font_size=46
    node.outline_size=0
    node.pixel_size=size/46.
    node.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    node.modulate=Color("d7dcd4")
    node.double_sided=false
    node.no_depth_test=false
    node.transform=Transform3D(axis,pt)
    add_child(node)

func build_shell():
    # The pilot looks through separate raked windscreens and quarter windows.
    box(0,-.635,-1.18,2.36,.95,.54,GRAY)
    box(0,-.42,-.965,2.19,.66,.2,BLUE)
    box(0,-.99,-.03,3.1,.086,3.12,RIM)
    for side in [-1.,1.]:
        var base:=Vector3(side*1.098,-.247,-1.039)
        var top:=Vector3(side*.966,.49,-.667)
        var end:=Vector3(side*1.286,.45,-.1)
        var ledge:=Vector3(side*1.453,-.205,-.252)
        static_parts.beam(top,end,.151,.156,GRAY)
        static_parts.beam(base,ledge,.123,.16,GRAY)
        static_parts.beam(base,top,.11,.142,BLUE)
        static_parts.beam(base+Vector3(0,0,.065),top+Vector3(0,0,.065),.055,.048,EDGE)
        static_parts.beam(end,ledge,.079,.077,BLUE)
        static_parts.beam(top,Vector3(0,.494,-.852),.16,.105,BLACK)
        static_parts.beam(base,Vector3(0,-.215,-1.361),.116,.134,RIM)
        for d in [-1.,1.]:
            var off:=Vector3(d*.061,0,0)
            static_parts.beam(base+off,top+off,.013,.132,BLACK)
        for t in [.18,.42,.67,.9]:
            rod(static_parts,base.lerp(top,t)+Vector3(0,0,.095),.007,.006,BLACK,Basis.IDENTITY,8)
        static_parts.quad(base,ledge,ledge+Vector3.DOWN*.9,base+Vector3.DOWN*.9,BLUE,Vector3.LEFT*side)
        box(1.263*side,-.536,-.15,.443,.25,1.29,GRAY)
        box(1.221*side,-.381,-.21,.303,.061,.79,BLACK)
        box(1.135*side,-.238,-.53,.312,.114,.754,BLUE)
        for j in 9:box(side*(1.061+.021*j),-.178,-.559,.013,.013,.144,BLACK)
        # Seats including bolsters and headrests, visible on a side glance.
        box(.51*side,-.664,.179,.469,.18,.501,RIM)
        box(.51*side,-.385,.387,.5,.681,.184,GRAY)
        box(.51*side,.011,.38,.312,.186,.158,RIM)
        for d in [-1.,1.]:
            box(.51*side+d*.232,-.422,.195,.065,.075,.361,RIM)
    box(0,.741,.192,3.,.247,2.,GRAY)
    for x in [0.,-.043,.043]:
        static_parts.beam(Vector3(x,-.221,-1.366),Vector3(x,.497,-.836),.052 if x==0 else .033,.105,BLUE if x==0 else BLACK)
    for y in [.08,.141]:
        rod(static_parts,Vector3(0,y,-1.081+y*.71),.017,.019,BLACK)
    # Glare shield, layered rubber lips and coaming.
    box(0,-.19,-1.013,2.045,.12,.53,BLACK)
    box(0,-.168,-.766,1.95,.084,.117,RIM)
    box(0,-.132,-.745,1.934,.022,.084,BLACK)
    box(0,-.128,-.691,1.84,.014,.025,RIM)
    for d in [-1.,1.]:
        for x in [.387,.777,.936]:
            rod(static_parts,Vector3(x*d,-.143,-.661),.0048,.005,EDGE,Basis.IDENTITY,10)
        for j in 16:
            box(d*(.36+j*.022),-.122,-.927,.011,.005,.123,INK)
    box(0,-.121,-.846,.23,.011,.219,INK)
    box(0,-.118,-.812,.199,.009,.15,RIM)
    box(0,-.144,-.686,1.86,.021,.039,BLACK)
    box(0,-.261,-.741,1.897,.021,.114,BLACK)
    for d in [-1.,1.]:
        static_parts.beam(Vector3(d*.916,-.159,-.7),Vector3(d*1.125,-.233,-1.01),.082,.117,BLACK)
        box(d*.954,-.403,-.876,.129,.35,.129,GRAY)
        for k in 9:box(d*.949,-.495+.014*k,-.802,.081,.006,.018,BLACK)
        for k in 3:rod(static_parts,Vector3(d*(.724+.074*k),-.587,-.813),.022,.038,BLACK)
    box(0,-.738,-.845,2.031,.37,.116,RIM)

func instrument_panel():
    for i in 5:
        var x:float=[-.715,-.433,0.,.433,.715][i]
        var channel:int=[0,1,2,1,0][i]
        var p:=Vector3(x,-.415,-.792)
        box(x,-.415,-.842,.28,.294,.106,BLACK)
        box(x,-.415,-.788,.273,.283,.016,GRAY)
        box(x,-.415,-.776,.257,.259,.014,RIM)
        box(x,-.415,-.765,.239,.244,.013,BLACK)
        display(p+Vector3(0,0,.035),.226,.226,channel,0)
        for dx in [-1.,1.]:
            for dy in [-1.,1.]:
                rod(static_parts,p+Vector3(.125*dx,.128*dy,.011),.005,.01,KNOB,Basis.IDENTITY,8)
            for j in 5:box(x+.126*dx,-.49+j*.036,-.764,.009,.017,.012,EDGE)
        if channel==1:mark("map",p,.21,.2)
        elif channel==2:mark("systems",p,.215,.21)
        else:mark("focus",p,.202,.192)
    # Central flight control unit with raised, rotating selectors.
    box(0,-.205,-.714,.799,.101,.041,BLUE)
    for i in 4:
        var px:float=-.295+.194*i
        box(px,-.178,-.687,.094,.04,.017,BLACK)
        display(Vector3(px,-.178,-.677),.092,.039,i,2)
        var center:=Vector3(px,-.231,-.677)
        rod(static_parts,center,.024,.026,BLACK)
        var part:=Geo.new()
        rod(part,Vector3.ZERO,.016,.035,KNOB)
        for n in 12:
            var a:=n*TAU/12.
            part.box(Vector3(.016*cos(a),.016*sin(a),0),Vector3(.0024,.0024,.027),GRAY)
        part.box(Vector3(0,.008,.019),Vector3(.003,.015,.003),INK)
        var dial:=part.finish(self,true,false)
        dial.position=center+Vector3(0,0,.02)
        dials.append(dial)
        for side in [-1,1]:
            box(px+side*.052,-.226,-.685,.03,.022,.021,BLACK)
            box(px+side*.052,-.226,-.673,.021,.003,.003,LINE)
            if side>0:box(px+side*.052,-.226,-.673,.003,.015,.003,LINE)
            if i<3:mark(["s","h","a"][i]+("+" if side>0 else "-"),Vector3(px+side*.052,-.214,-.665),.067,.074)
        mark("ap",center,.039,.089)
    for d in [-1.,1.]:
        box(.597*d,-.203,-.71,.396,.095,.041,GRAY)
        label3("QNH        RANGE        MODE        BARO",Vector3(.603*d,-.169,-.682),.012)
        for j in 4:
            var x:float=(.448+j*.094)*d
            rod(static_parts,Vector3(x,-.216,-.683),.026,.025,INK)
            rod(static_parts,Vector3(x,-.216,-.661),.019,.026,KNOB)
            static_parts.box(Vector3(x,-.211,-.645),Vector3(.003,.019,.004),BLACK,Basis(Vector3.BACK,.63*j))
        box(.857*d,-.205,-.702,.117,.087,.055,BLACK)
        for i in 2:
            box((.833+.046*i)*d,-.186,-.672,.04,.02,.013,RED if i==0 else Color("c88746"))
            box((.833+.046*i)*d,-.224,-.67,.034,.026,.018,GRAY)
        mark("ap",Vector3(.697*d,-.204,-.674),.439,.1)
    label3("MASTER",Vector3(-.858,-.205,-.661),.01)
    box(.215,-.414,-.827,.147,.275,.116,GRAY)
    box(.215,-.448,-.763,.027,.141,.014,BLACK)
    label3("LDG GEAR",Vector3(.215,-.295,-.762),.014)
    for dx in [-1.,0.,1.]:
        box(.215+.031*dx,-.328+(.021 if dx==0 else 0.),-.756,.025,.017,.014,BLACK)
        var led:=Geo.new()
        led.box(Vector3.ZERO,Vector3(.017,.009,.004),Color("5afd97"))
        var light:=led.finish(self,false,false)
        light.position=Vector3(.215+.031*dx,-.328+(.021 if dx==0 else 0.),-.747)
        lightbars.append(light)
    var g:=Geo.new()
    g.box(Vector3(0,0,.03),Vector3(.014,.012,.071),KNOB)
    rod(g,Vector3(0,0,.069),.026,.039,BLACK,Basis(Vector3.UP,PI*.5))
    gear=g.finish(self,true,false)
    mark("gear",Vector3(.215,-.433,-.712),.125,.163)
    box(-.216,-.415,-.822,.136,.284,.109,RIM)
    for n in 2:
        var y:float=-.353-.127*n
        rod(static_parts,Vector3(-.216,y,-.76),.056,.024,BLACK)
        rod(static_parts,Vector3(-.216,y,-.745),.046,.012,Color("1f394c"))
        for j in 16:
            var a:float=TAU*j/16
            static_parts.box(Vector3(-.216+.04*sin(a),y+.04*cos(a),-.738),Vector3(.002,.007,.003),LINE,Basis(Vector3.BACK,-a))
        var pointer:=Geo.new()
        pointer.box(Vector3(0,.013,0),Vector3(.003,.051,.002),LINE)
        rod(pointer,Vector3.ZERO,.006,.004,KNOB,Basis.IDENTITY,10)
        var needle:=pointer.finish(self,true,false)
        needle.position=Vector3(-.216,y,-.73)
        needles.append(needle)
        label3("KTS" if n==0 else "FT",Vector3(-.216,y-.018,-.733),.011)
    for j in 2:
        for n in 6:
            var x:float=-.785+n*.084
            var yy:float=-.589-j*.063
            box(x,yy,-.798,.081,.06,.06,BLUE)
            if j==0:
                box(x,yy,-.761,.04,.039,.019,BLACK)
                box(x,yy-.011,-.749,.027,.005,.002,EDGE)
            else:
                rod(static_parts,Vector3(x,yy,-.761),.019,.021,BLACK)
                rod(static_parts,Vector3(x,yy,-.745),.014,.013,KNOB)
    label3("LOUD SPKR       PFD          ND         ECAM       XFR         BRT",Vector3(-.574,-.621,-.747),.010)
    box(-.919,-.615,-.762,.105,.041,.002,BLACK)
    label3("SKYREALISM",Vector3(-.919,-.615,-.757),.011)
    box(0,-.664,-.796,.27,.202,.072,BLACK)
    display(Vector3(0,-.663,-.758),.238,.171,0,1)

func pedestal():
    var horizontal:=Basis(Vector3.RIGHT,-PI*.5)
    box(0,-.838,-.008,.486,.39,.77,RIM)
    box(0,-.644,-.23,.452,.014,.304,GRAY)
    box(0,-.661,-.404,.455,.043,.071,BLUE)
    var plate_basis:=Basis(Vector3.RIGHT,-1.113)
    static_parts.box(Vector3(0,-.835,-.554),Vector3(.612,.377,.082),RIM,plate_basis)
    for d in [-1.,1.]:
        box(.106*d,-.637,-.237,.045,.02,.275,BLACK)
        for j in 10:
            box(.106*d,-.619,-.333+.022*j,.024,.012,.014,KNOB if j%3==0 else GRAY)
        box(.164*d,-.634,-.22,.022,.013,.178,INK)
        for j in 5:box(.194*d,-.628,-.286+j*.036,.016,.003,.003,LINE)
        box(.185*d,-.644,.051,.087,.018,.237,BLUE)
        for j in 5:
            for k in 2:
                box((.163+k*.041)*d,-.629,-.02+.038*j,.032,.013,.026,BLACK)
                box((.163+k*.041)*d,-.621,-.02+.038*j,.015,.003,.004,EDGE)
    label3("SPEED BRK",Vector3(-.164,-.622,-.349),.014,horizontal)
    label3("FLAPS",Vector3(.164,-.622,-.349),.014,horizontal)
    box(0,-.64,.027,.24,.021,.161,BLUE)
    for d in [-1.,1.]:
        box(d*.079,-.619,.013,.044,.026,.084,BLACK)
        box(d*.079,-.603,.017,.044,.009,.029,EDGE)
        mark("engine",Vector3(d*.079,-.608,.016),.051,.081)
        label3("ENG "+("1" if d<0 else "2"),Vector3(d*.078,-.616,-.041),.012,horizontal)
    rod(static_parts,Vector3(0,-.616,0),.03,.034,KNOB,horizontal)
    for j in 6:
        for k in 3:
            var x:float=.071*(k-1)
            var z:float=-.693+j*.045
            var pos:=Vector3(x,-.774-j*.021,z)
            static_parts.box(pos,Vector3(.067,.041,.044),GRAY,plate_basis)
            static_parts.box(pos+plate_basis.z*.026,Vector3(.046,.032,.014),BLACK,plate_basis)
            static_parts.box(pos+plate_basis.z*.035,Vector3(.027,.004,.003),EDGE,plate_basis)
    var lever:=Geo.new()
    lever.box(Vector3(0,.039,0),Vector3(.011,.078,.015),KNOB)
    lever.box(Vector3(0,.08,0),Vector3(.061,.03,.035),BLACK)
    spoiler_handle=lever.finish(self,true,false)
    spoiler_handle.position=Vector3(-.164,-.63,-.234)
    mark("spoiler",Vector3(-.164,-.55,-.234),.071,.138)
    box(0,-.93,-.631,.612,.163,.479,GRAY)
    var face:=Basis(Vector3.RIGHT,-1.113)
    for d in [-1.,1.]:
        var p:=Vector3(d*.218,-.801,-.569)
        static_parts.box(p,Vector3(.15,.338,.039),BLUE,face)
        static_parts.box(p+face*Vector3(0,.072,.022),Vector3(.151,.125,.011),BLACK,face)
        display(p+face*Vector3(0,.074,.03),.132,.097,1,1,face)
        for j in 6:
            for k in 6:
                static_parts.box(p+face*Vector3((k-2.5)*.022,-.023-j*.023,.026),Vector3(.018,.019,.015),BLACK,face)
                static_parts.box(p+face*Vector3((k-2.5)*.022,-.023-j*.023,.034),Vector3(.008,.002,.002),LINE,face)
        mark("map",p,.133,.22)
    var g:=Geo.new()
    for d in [-1.,1.]:
        box(.037*d,-.638,-.218,.017,.024,.314,INK)
        g.beam(Vector3(.033*d,0,0),Vector3(.033*d,.132,-.022),.021,.039,EDGE)
        rod(g,Vector3(.038*d,.136,-.022),.033,.071,BLACK,Basis(Vector3.UP,PI/2))
        g.box(Vector3(.037*d,.16,-.022),Vector3(.068,.009,.022),GRAY)
        for i in 9:box(.069*d,-.629,-.338+i*.035,.011,.004,.004,LINE)
    throttles=g.finish(self,true,false)
    throttles.position=Vector3(0,-.65,-.255)
    g=Geo.new()
    g.box(Vector3(0,.038,0),Vector3(.01,.084,.012),EDGE)
    g.box(Vector3(0,.083,0),Vector3(.058,.023,.026),KNOB)
    flap=g.finish(self,true,false)
    flap.position=Vector3(.16,-.627,-.242)
    mark("flap",Vector3(.158,-.541,-.219),.076,.164)
    g=Geo.new()
    g.beam(Vector3.ZERO,Vector3(0,.151,.008),.052,.051,BLACK)
    g.box(Vector3(0,.159,.009),Vector3(.077,.047,.052),BLACK)
    rod(g,Vector3(.02,.162,.04),.012,.014,RED)
    stick=g.finish(self,true,false)
    stick.position=Vector3(-1.092,-.389,-.247)
    g=Geo.new()
    g.beam(Vector3.ZERO,Vector3(0,.318,.031),.052,.055,BLACK)
    for d in [-1.,1.]:
        g.beam(Vector3(0,.32,.03),Vector3(.142*d,.367,.051),.028,.031,RIM)
        g.beam(Vector3(.142*d,.367,.051),Vector3(.138*d,.462,.064),.032,.041,BLACK)
        g.box(Vector3(.137*d,.462,.08),Vector3(.019,.013,.012),RED)
    yoke=g.finish(self,true,false)
    yoke.position=Vector3(-.477,-.931,-.434)

func overhead():
    var tilt:=Basis(Vector3.RIGHT,1.152)
    var p:=Vector3(0,.432,-.326)
    static_parts.box(p,Vector3(.666,.853,.057),RIM,tilt)
    for i in 3:
        for j in 5:
            var mid:=p+tilt*Vector3((i-1)*.214,(j-2)*.161,.034)
            static_parts.box(mid,Vector3(.205,.155,.01),BLUE,tilt)
            for col in 4:
                for row in 2:
                    var pos:=mid+tilt*Vector3((col-1.5)*.047,(row-.5)*.06,.017)
                    static_parts.box(pos,Vector3(.033,.038,.019),BLACK,tilt)
                    static_parts.box(pos+tilt.z*.012,Vector3(.022,.003,.002),EDGE,tilt)
            if j==0:
                var leds:=Geo.new()
                for k in 4:leds.box(Vector3((k-1.5)*.047,-.04,.029),Vector3(.018,.008,.002),Color("65fee2"))
                var led:=leds.finish(self,false,false)
                led.transform=Transform3D(tilt,mid)
                overhead_leds.append(led)
                label3(["LIGHTS","BEACON","WIPER"][i],mid+tilt*Vector3(0,-.062,.011),.015,tilt)
                mark(["lamp","beacon","wipe"][i],mid,.199,.134)
    for d in [-1.,1.]:
        static_parts.beam(Vector3(d*.352,.287,-.733),Vector3(d*.352,.619,.111),.028,.038,KNOB)

func reset_look():
    eye_pan=Vector2.ZERO
    zoomed=false

func update_view(sim,cam:Camera3D,orientation:Basis,dt:float,day:float):
    visible=true
    var focus:=zoomed
    cam.fov=(38. if focus else 65.)
    cam.near=.062
    cam.basis=orientation*Basis.from_euler(Vector3(-.476 if focus else -.164+eye_pan.y,.115 if focus else eye_pan.x,0),EULER_ORDER_YXZ)
    global_transform=Transform3D(orientation,cam.global_position-orientation*EYE)
    lit.set_shader_parameter("daytime",day)
    for i in needles.size():
        needles[i].rotation.z=-TAU*(sim.speed*1.944/440. if i==0 else fposmod(sim.agl()*3.28084,1000.)/1000.)
    glass.sim=sim
    glass.boeing=sim.kind in [1,2,4,6,7]
    stick.visible=not glass.boeing
    yoke.visible=glass.boeing
    stick.rotation=Vector3(sim.stick.y*.31,0.,-sim.stick.x*.29)
    yoke.rotation=Vector3(sim.stick.y*.17,0.,-sim.stick.x*.31)
    gear.position=Vector3(.215,-.389-.097*sim.legs,-.759)
    throttles.rotation.x=.73-1.44*sim.gas
    flap.rotation.x=-.65+.43*sim.flap
    spoiler_handle.rotation.x=-.54+1.2*sim.spoiler_amount
    overhead_leds[0].visible=sim.lights
    overhead_leds[1].visible=sim.beacon
    overhead_leds[2].visible=sim.wipers
    for lamp in lightbars: lamp.visible=sim.legs>.975 and sim.running
    for i in 4:dials[i].rotation.z=-float([sim.spd_sel*.0628,deg_to_rad(sim.hdg_sel),sim.alt_sel*.001,sim.vz*.15][i])
    timer-=dt
    if timer<=0 or not live or dt==0.:
        timer=1./24.
        glass.queue_redraw()
        canvas.render_target_update_mode=SubViewport.UPDATE_ONCE
        live=true

func hide_deck():
    if not live:return
    live=false
    visible=false
    canvas.render_target_update_mode=SubViewport.UPDATE_DISABLED

func add_targets(ui,cam:Camera3D):
    for i in hot.size():
        var row:Array=hot[i]
        var world_pt:Vector3=to_global(row[1])
        if cam.is_position_behind(world_pt):continue
        var p:=cam.unproject_position(world_pt)
        var clip:Vector3=cam.to_local(world_pt)
        var pixels:float=ui.h/(2.*maxf(-clip.z,.12)*tan(deg_to_rad(cam.fov)*.5))
        var size:=Vector2(row[2],row[3])*pixels
        size.x=maxf(size.x,28.)
        size.y=maxf(size.y,31.)
        if Rect2(Vector2.ZERO,ui.size).has_point(p):
            ui.hit(row[0]+"@"+str(i),p.x-size.x*.5,p.y-size.y*.5,size.x,size.y)
