extends Node3D
const Fittings=preload("res://fittings.gd")
const Instruments=preload("res://avionics.gd")
const Jet=preload("res://jet.gd")
const DARK=Color("0c1016")
const PAD=Color("1c222a")
const CHARCOAL=Color("262e36")
const ALLOY=Color("707983")
const STEEL=Color("9fabb1")
const IVORY=Color("d2d2c9")
const GOLD=Color("ffbf61")
const GREEN=Color("7bff97")
const FACES=["506173","706359","46505b","455363","564e4a","475665","6a5b4f","63594e"]
const CENTRE=.546
const ATLAS=Vector2i(1504,384)
var finish:=ShaderMaterial.new()
var glass:=ShaderMaterial.new()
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
var trim:=Fittings.new()
var camera:Camera3D
var pedestal:=Node3D.new()
var touch_panels:=[]
var pfd_center:=Vector3.ZERO
var seat:=Vector2.ZERO
var engines:=2
var id_plate:String
var wiper:MeshInstance3D
var flashers:=[]
var altclock:Label3D
var fma_color:Color

func label(t:String,p:Vector3,fs:=.014,c:=IVORY,parent:Node3D=self):
    var l:=Label3D.new()
    l.text=t
    l.pixel_size=fs/44.
    l.font_size=44
    l.position=p
    l.modulate=c
    l.outline_size=0
    l.no_depth_test=false
    l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    l.double_sided=false
    parent.add_child(l)
    if c==IVORY: label_list.append(l)
    return l

func knob(key:String,p:Vector3):
    trim.disc(p,.037,DARK)
    trim.roundel(p+Vector3.BACK*.006,.033,.005,ALLOY)
    var g:=Fittings.new()
    g.roundel(Vector3.FORWARD*.012,.027,.033,Color("8d9397"),36,true)
    g.roundel(Vector3.ZERO,.024,.012,IVORY,36,true)
    g.disc(Vector3.BACK*.005,.016,Color("b4b9ba"))
    g.box(Vector3(0,.012,.006),Vector3(.004,.017,.003),DARK)
    var obj=g.finish(self,false,false,finish)
    obj.position=p+Vector3.BACK*.044
    knobs[key]=obj
    ports[key]=[obj,.044]

func button(g,parent:Node3D,key:String,title:String,p:Vector3,wide:=.066,height:=.045):
    g.plate(p,wide+.007,height+.006,.013,DARK,.005)
    g.plate(p+Vector3.BACK*.006,wide-.003,height-.003,.007,CHARCOAL,.005)
    var spot:=Vector3(0,height*.234,.009)
    g.plate(p+spot,wide*.64,.008,.003,DARK,.002,.0008)
    label(title,p+Vector3(0,-height*.123,.011),minf(.016,height*.33),IVORY,parent)
    var glow:=Fittings.new()
    for i in 3:
        glow.box(Vector3((i-1)*wide*.21,0,0),Vector3(wide*.176,.005,.003),GREEN if key!="rev" else GOLD)
    var lamp=glow.finish(parent,false,false)
    lamp.position=p+spot+Vector3.BACK*.002
    lamps[key]=lamp
    var point:=Node3D.new()
    parent.add_child(point)
    point.position=p+Vector3.BACK*.01
    ports[key]=[point,maxf(.038,wide*.54)]

func surround(i:int):
    var shell:=panel_color.darkened(.32)
    var brow:=panel_color.darkened(.08)
    # A continuous instrument shelf joins both seats. The captain's eye line
    # sits left of the windscreen centre post.
    trim.box(Vector3(.48,-1.19,-.54),Vector3(4.3,.08,2.),DARK)
    trim.box(Vector3(.46,-.75,-1.087),Vector3(4.6,.89,.115),PAD)
    trim.box(Vector3(.46,-.51,-1.052),Vector3(3.56,.84,.165),shell)
    trim.box(Vector3(.5,-.304,-.961),Vector3(2.68,.392,.081),panel_color)
    trim.box(Vector3(.5,-.716,-.972),Vector3(2.77,.39,.128),shell)
    trim.box(Vector3(CENTRE,.827,-.9),Vector3(4.5,.42,2.0),shell)
    trim.box(Vector3(CENTRE,.596,-1.06),Vector3(3.64,.128,.424),DARK)
    trim.box(Vector3(CENTRE,.598,-.833),Vector3(3.7,.114,.047),brow)
    trim.box(Vector3(CENTRE,.541,-.796),Vector3(3.7,.022,.053),PAD)
    # Moulded header, rubber seals, a narrow centre post and the side panes.
    var span:float=[.887,.795,.904,.942,.903,.98,.864,.916][i]
    for side in [-1.,1.]:
        var a:=Vector3(CENTRE+side*(span+.636),-.085,-1.211)
        var b:=Vector3(CENTRE+side*(span+.24),.572,-.906)
        trim.beam(a,b,.145,.198,DARK)
        trim.beam(a+Vector3.BACK*.048,b+Vector3.BACK*.048,.12,.163,brow)
        trim.beam(a+Vector3.BACK*.078,b+Vector3.BACK*.078,.096,.153,shell)
        for j in 5:
            trim.oval(a.lerp(b,(j+.5)/5.)+Vector3.BACK*.102,Vector3(.006,.006,.006),STEEL,8,4)
        var edge:=Vector3(CENTRE+side*1.595,-.167,-.147)
        trim.beam(a,edge,.282,.173,PAD)
        trim.beam(a+Vector3.UP*.066,edge+Vector3.UP*.066,.24,.103,shell)
        trim.beam(b,Vector3(CENTRE+side*1.525,.51,-.101),.186,.172,shell)
        trim.box(Vector3(CENTRE+side*1.614,-.73,-.51),Vector3(.239,1.1,1.28),shell)
        trim.box(Vector3(CENTRE+side*1.328,-.765,-.481),Vector3(.492,.59,1.08),CHARCOAL)
        trim.box(Vector3(CENTRE+side*1.36,-.451,-.492),Vector3(.498,.042,1.07),panel_color)
        trim.beam(Vector3(CENTRE+side*.77,-.032,-.902),Vector3(CENTRE+side*1.498,-.162,-.762),.26,.134,PAD)
        for j in 2:
            var x:float=CENTRE+side*(.424+j*.224)
            trim.plate(Vector3(x,-.914,-.866),.155,.21,.062,ALLOY,.017)
            for n in 7:
                trim.box(Vector3(x,-.84-n*.024,-.858),Vector3(.136,.012,.009),CHARCOAL)
        for j in 12:
            trim.box(Vector3(CENTRE+side*1.312,-.42,-.73+j*.021),Vector3(.18,.014,.013),PAD)
    var foot:=Vector3(CENTRE,-.046,-1.29)
    var top:=Vector3(CENTRE,.574,-.927)
    for j in 3:
        var dz:=Vector3.BACK*j*.029
        trim.beam(foot+dz,top+dz,[.122,.102,.083][j],.09,[DARK,CHARCOAL,brow][j])
    for j in 3:
        var pt:=foot.lerp(top,.204+.277*j)+Vector3.BACK*.114
        trim.oval(pt,Vector3(.006,.006,.003),STEEL,8,4)
    trim.plate(Vector3(CENTRE,.47,-.847),.115,.103,.123,PAD,.015)
    trim.plate(Vector3(CENTRE,.47,-.84),.099,.047,.018,DARK)
    for n in 13:
        trim.box(Vector3(CENTRE+(n-6)*.007,.469,-.835),Vector3(.0014,.009 if n%3 else .018,.002),IVORY)
    trim.box(Vector3(CENTRE,.469,-.833),Vector3(.0024,.029,.003),Color("cc7936"))
    # Wiper geometry stays on the windscreen during head movements.
    var arm:=Fittings.new()
    arm.beam(Vector3.ZERO,Vector3(.355,.034,0),.012,.009,PAD)
    arm.beam(Vector3(.133,.024,0),Vector3(.604,.024,0),.012,.011,DARK)
    arm.oval(Vector3(.355,.03,0),Vector3(.012,.011,.007),ALLOY,10,4)
    wiper=arm.finish(self,false,false,finish)
    wiper.position=Vector3(-.693,.018,-1.2)
    # Segmented glare shield with leather roll and a recessed strip along the edge.
    trim.box(Vector3(.494,.008,-1.081),Vector3(2.565,.063,.503),PAD)
    trim.plate(Vector3(.502,-.005,-.798),2.56,.053,.06,DARK,.019,.007)
    trim.plate(Vector3(.502,.009,-.793),2.515,.018,.013,CHARCOAL,.007,.003)
    trim.box(Vector3(.52,-.095,-.884),Vector3(2.5,.151,.073),CHARCOAL)
    trim.box(Vector3(.49,-.163,-.85),Vector3(2.475,.021,.073),DARK)
    for j in 2:
        var side:=1. if j else -1.
        var x:float=CENTRE+side*.716
        trim.plate(Vector3(x,.047,-.983),.408,.013,.106,DARK,.004)
        for k in 26: trim.box(Vector3(x+(k-12)*.014,.056,-1.02),Vector3(.008,.008,.071),ALLOY.darkened(.32))
        trim.plate(Vector3(x,.006,-.776),.133,.04,.02,DARK,.012)
        trim.bolts(Vector3(x,.006,-.775),.109,0.,.003)
        label("CAPT" if not j else "F/O",Vector3(x,.006,-.771),.012)

func glareshield():
    var z:=-.829
    var p:=Vector3(CENTRE,-.093,z)
    trim.plate(p,.658,.123,.036,panel_color,.011)
    trim.bolts(p,.636,.105,.0042)
    # Mode selectors and illuminated windows have distinct faceplates.
    for j in 3:
        var x:float=CENTRE+[-.255,-.122,.124][j]
        var width:float=.121 if j==2 else .098
        var cap:=Vector3(x,-.073,z+.006)
        trim.plate(cap,width,.042,.01,DARK,.006)
        label(["SPD   MACH","HDG   TRK","ALTITUDE"][j],cap+Vector3(0,.029,.005),.013)
        data.append(label("",cap+Vector3.BACK*.005,.029,fma_color))
        knob(["s","h","a"][j],Vector3(x,-.123,z+.006))
        for n in [-1.,1.]:
            var xx:float=x+n*.044
            trim.box(Vector3(xx,-.116,z+.003),Vector3(.009,.002,.002),IVORY)
    button(trim,self,"hold","AP 1" if airbus else "CMD",Vector3(CENTRE-.011,-.068,z+.006),.078,.047)
    button(trim,self,"ils","APPR" if airbus else "APP",Vector3(CENTRE-.011,-.126,z+.006),.078,.046)
    trim.plate(Vector3(CENTRE+.246,-.075,z+.006),.11,.041,.01,DARK)
    label("V/S    FT/M",Vector3(CENTRE+.246,-.045,z+.009),.013)
    data.append(label("",Vector3(CENTRE+.246,-.075,z+.012),.023,fma_color))
    button(trim,self,"gear","GEAR",Vector3(CENTRE+.246,-.125,z+.006),.083,.042)
    for j in 2:
        var x:float=CENTRE+(-.519 if j==0 else .519)
        var c:=Vector3(x,-.093,z)
        trim.plate(c,.366,.123,.04,panel_color.darkened(.08))
        trim.bolts(c,.345,.103,.0035)
        trim.plate(c+Vector3(-.11,.016,.005),.09,.042,.008,DARK)
        label("BARO",c+Vector3(-.11,.045,.012),.011)
        label("1013",c+Vector3(-.11,.016,.012),.024,fma_color)
        trim.roundel(c+Vector3(-.11,-.028,.026),.022,.023,IVORY,28,true)
        for n in 2:
            var pt:=c+Vector3(-.012+.114*n,-.019,.004)
            trim.dial(pt,.022,7,n*.85-.39)
            label("MODE" if n==0 else "RANGE",pt+Vector3(0,.058,.002),.012)
        for n in 4: trim.plate(c+Vector3(-.04+n*.054,.021,.008),.038,.012,.006,CHARCOAL,.002)
    var led:=Vector3(-.368,-.095,z+.018)
    trim.plate(led,.401,.127,.056,PAD,.014,.003)
    trim.bolts(led,.38,.106,.004)
    for j in 2:
        var q:=led+Vector3(-.149,.023-j*.047,.008)
        trim.plate(q,.069,.043,.012,DARK)
        trim.plate(q+Vector3.BACK*.004,.06,.033,.007,Color("732e24") if j==0 else Color("80552b"))
        label("WARN" if j==0 else "CAUT",q+Vector3.BACK*.009,.012)
        var light:=Fittings.new()
        light.box(Vector3.ZERO,Vector3(.061,.035,.004),Color("ff3614") if j==0 else GOLD)
        var bulb=light.finish(self,false,false)
        bulb.position=q+Vector3.BACK*.006
        flashers.append(bulb)
    for j in 3:
        var q:=led+Vector3(-.059+j*.096,-.01,.007)
        button(trim,self,["wipe","beacon","lamp"][j],["WIPER","NAV","LAND"][j],q,.074,.058)
    label("EXT LT",led+Vector3(.089,.038,.011),.012)
    trim.plate(Vector3(-.653,-.093,z),.15,.128,.026,CHARCOAL)
    trim.vent(Vector3(-.653,-.087,z+.006),.125,.063,7)
    trim.bolts(Vector3(-.653,-.093,z),.128,.106,.004)

func lcd(parent:Node3D,p:Vector3,w:float,h:float,region:Rect2):
    var mesh:=ArrayMesh.new()
    var buffers:=[]
    buffers.resize(Mesh.ARRAY_MAX)
    var v:=PackedVector3Array()
    var uv:=PackedVector2Array()
    var corners:=PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
    for pt in corners:
        v.append(Vector3((pt.x-.5)*w,(.5-pt.y)*h,0))
        uv.append((region.position+region.size*pt)/Vector2(ATLAS))
    buffers[Mesh.ARRAY_VERTEX]=v
    buffers[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,0,2,3])
    buffers[Mesh.ARRAY_TEX_UV]=uv
    buffers[Mesh.ARRAY_TEX_UV2]=corners
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
    var screen:=MeshInstance3D.new()
    screen.mesh=mesh
    screen.material_override=glass
    screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(screen)
    screen.position=p

func panel(i:int):
    viewport.size=ATLAS
    viewport.disable_3d=true
    viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
    add_child(viewport)
    viewport.add_child(instruments)
    instruments.size=Vector2(ATLAS)
    instruments.model=id_plate
    instruments.family=airbus
    instruments.engines=engines
    glass.shader=preload("res://optic.gdshader")
    glass.set_shader_parameter("feed",viewport.get_texture())
    var m:float=.338 if i in [2,3,4,5] else .321
    var dx:=.021 if airbus else .0
    for j in 5:
        var x:float=[-.266+dx,.076+dx,.869,1.21,.546][j]
        var feed:int=[0,1,1,0,2][j]
        var w:=minf(m,.312) if j==4 else m
        var p:=Vector3(x,-.332,-.898)
        var h:=.292
        if j==0: pfd_center=p
        trim.plate(p+Vector3.FORWARD*.011,w,.324,.028,PAD,.016,.0035)
        trim.plate(p,w-.012,.311,.019,Color("141920"),.013,.003)
        trim.plate(p+Vector3.BACK*.004,w-.026,h+.008,.01,Color("0a0d11"),.011,.003)
        trim.bolts(p+Vector3.BACK*.002,w-.022,.29,.0038)
        for edge in [-1.,1.]:
            var y:float=p.y+edge*.154
            trim.box(Vector3(x,y,p.z+.001),Vector3(w*.535,.003,.003),ALLOY.darkened(.2))
            for k in 4: trim.box(Vector3(x+edge*(w*.5-.008),p.y-.091+k*.061,p.z+.003),Vector3(.008,.027,.005),CHARCOAL)
        touch_panels.append([p+Vector3.BACK*.009,Vector2(w-.036,h-.006),feed])
        lcd(self,p+Vector3.BACK*.009,w-.036,h-.006,Rect2(feed*416+1,1,414,382))
        var q:=Vector3(x,-.526,-.908)
        trim.plate(q,w-.008,.053,.027,panel_color.darkened(.1))
        trim.bolts(q,w-.027,.033,.003)
        for n in 7: trim.plate(q+Vector3((n-3)*.032,.0,.004),.024,.022,.007,CHARCOAL,.003)
        trim.roundel(q+Vector3(.129,0,.017),.014,.02,STEEL,18,true)
        trim.roundel(q+Vector3(-.129,0,.017),.014,.02,STEEL,18,true)
    var mid:=.327 if airbus else .318
    var p:=Vector3(mid,-.257,-.892)
    trim.plate(p,.131,.139,.044,PAD,.011)
    trim.bolts(p,.115,.122,.0034)
    lcd(self,p+Vector3.BACK*.005,.107,.105,Rect2(1249,1,185,181))
    var chrono:=Vector3(mid,-.407,-.89)
    trim.plate(chrono,.13,.132,.044,CHARCOAL,.008)
    trim.bolts(chrono,.114,.117,.004)
    trim.roundel(chrono+Vector3.BACK*.004,.056,.007,DARK,40)
    for j in 36:
        var a:=TAU*j/36.
        var arm:=Vector3(sin(a),cos(a),0)
        trim.box(chrono+arm*.048+Vector3.BACK*.016,Vector3(.002,.008 if j%3==0 else .003,.003),IVORY,Basis(Vector3.BACK,-a))
    altclock=label("",chrono+Vector3.BACK*.019,.022,GOLD)
    label("TIME",chrono+Vector3(0,.024,.02),.01)
    label(id_plate,Vector3(mid,-.504,-.897),.016)
    var aux:=Vector3(-.529,-.342,-.9)
    trim.plate(aux,.192,.34,.038,panel_color.darkened(.08),.009)
    trim.bolts(aux,.169,.318)
    trim.vent(aux+Vector3(0,.099,.009),.151,.075,8)
    trim.plate(aux+Vector3(0,.019,.006),.14,.043,.013,PAD)
    label("SKY   /   023",aux+Vector3(0,.019,.01),.017)
    for j in 2:
        for k in 2:
            trim.dial(aux+Vector3((k-.5)*.076,-.05-j*.071,.003),.018,9,1.-.7*k+j)
    trim.plate(Vector3(-.704,-.329,-.91),.14,.329,.024,CHARCOAL)
    for n in 12:
        for j in 3: trim.roundel(Vector3(-.74+j*.037,-.463+n*.024,-.898),.0088,.013,PAD,10)
    for j in 4:
        trim.plate(Vector3(.78,-.232-j*.065,-.902),.083,.049,.017,CHARCOAL)
    trim.vent(Vector3(1.5,-.317,-.917),.19,.213,16)

func centre_stack():
    add_child(pedestal)
    pedestal.position=Vector3(CENTRE,-.681,-.65)
    pedestal.rotation.x=-.986
    var g:=Fittings.new()
    g.box(Vector3(0,0,-.216),Vector3(1.075,.669,.378),CHARCOAL)
    g.plate(Vector3.ZERO,1.046,.609,.037,panel_color.darkened(.2),.015)
    g.plate(Vector3(0,0,.008),.355,.597,.018,PAD,.013)
    g.plate(Vector3(0,0,.019),.336,.582,.022,panel_color.darkened(.375))
    g.bolts(Vector3(0,0,.02),.308,.547)
    label("THRUST",Vector3(0,.253,.027),.018,IVORY,pedestal)
    for side in [-1.,1.]:
        var x:float=side*.346
        var p:=Vector3(x,.126,.012)
        g.plate(p,.302,.33,.021,CHARCOAL,.012)
        g.bolts(p,.279,.304)
        g.plate(p+Vector3(0,.082,.009),.232,.137,.015,DARK,.008)
        lcd(pedestal,p+Vector3(0,.082,.014),.221,.122,Rect2(1249,191,254,152))
        for j in 5:
            for n in 7:
                var pt:=p+Vector3((n-3)*.04,-.009-j*.03,.016)
                g.plate(pt,.033,.023,.009,ALLOY if n in [4,5,6] and j>0 else PAD,.004)
                g.box(pt+Vector3.BACK*.003,Vector3(.01 if n<4 else .005,.003,.002),IVORY)
            for sign_x in [-1.,1.]:
                g.plate(p+Vector3(sign_x*.13,.133-j*.025,.016),.016,.015,.009,PAD,.003)
        g.plate(Vector3(x,-.162,.012),.301,.225,.02,panel_color.darkened(.12))
        g.bolts(Vector3(x,-.162,.012),.281,.207)
        for n in 4:
            var key:String=["powerup","apu","rev","atc"][n] if side<0 else ["engine","brk","flap","spoiler"][n]
            var title:String=["BATT","APU","REV","ATC"][n] if side<0 else ["ENG","PARK","FLAP","SPLR"][n]
            var q:=Vector3(x+(n%2-.5)*.139,-.114-.095*floorf(n/2.),.022)
            button(g,pedestal,key,title,q+Vector3(.019,0,0),.076,.062)
            var pt:=q+Vector3(-.043,0,.007)
            g.roundel(pt,.016,.013,DARK,12)
            var toggle:=Fittings.new()
            toggle.roundel(Vector3(0,0,.031),.006,.035,STEEL,12)
            toggle.roundel(Vector3(0,0,.042),.012,.018,IVORY,12)
            var handle=toggle.finish(pedestal,false,false,finish)
            handle.position=pt
            if key!="atc": switches[key]=handle
        for j in 8: g.box(Vector3(.139*side,.166-j*.049,.022),Vector3(.02,.005,.003),IVORY)
        g.plate(Vector3(.174*side,-.02,.043),.029,.318,.052,DARK)
        for j in 19:
            g.box(Vector3(.174*side,.115-.015*j,.047),Vector3(.024,.01,.011),IVORY if j%6==1 else CHARCOAL)
    var spacing:=.059 if engines==4 else .086
    for j in engines:
        var x:float=(j-(engines-1)*.5)*spacing
        g.plate(Vector3(x,-.013,.025),.035,.389,.019,DARK,.012)
        g.plate(Vector3(x,-.013,.028),.017,.37,.012,Color("06080b"))
        var lever:=Fittings.new()
        lever.plate(Vector3(0,0,-.044),.023,.072,.072,STEEL,.008)
        lever.plate(Vector3(0,0,-.026),.038,.061,.028,PAD)
        lever.plate(Vector3.ZERO,spacing-.004,.084,.034,Color("191b1f") if airbus else IVORY,.016,.006)
        lever.plate(Vector3(0,.026,.005),spacing-.012,.018,.019,CHARCOAL,.006)
        lever.box(Vector3(0,-.013,.003),Vector3(.033,.006,.002),IVORY if airbus else PAD)
        var obj=lever.finish(pedestal,false,false,finish)
        obj.position=Vector3(x,-.139,.129)
        levers.append(obj)
        ports["throttle"+str(j)]=[obj,.054]
    g.finish(pedestal,false,false,finish)

func steering():
    var g:=Fittings.new()
    if airbus:
        g.oval(Vector3(0,.038,0),Vector3(.038,.106,.039),DARK,18,12)
        g.oval(Vector3(.006,.119,.007),Vector3(.046,.058,.052),PAD,18,12)
        g.roundel(Vector3(.024,.128,.055),.015,.022,Color("bf3e29"))
        g.roundel(Vector3(-.012,.146,.05),.012,.011,DARK)
        for i in 4: g.roundel(Vector3(0,.005+i*.02,.037),.006,.004,CHARCOAL)
        for i in 5:
            trim.oval(Vector3(-.665,-.54+i*.01,-.659),Vector3(.09-i*.008,.021,.083-i*.008),PAD,18,6)
    else:
        var at:=Vector3(-.174,-.532,-.642)
        trim.beam(at-Vector3.UP*.55,at,.072,.081,CHARCOAL)
        for d in [-1.,1.]:
            var p:=Vector3(d*.122,.039,.018)
            g.beam(Vector3.ZERO,p,.04,.043,PAD)
            g.oval(p+Vector3.UP*.055,Vector3(.026,.081,.029),DARK,14,10)
            g.plate(p+Vector3(0,.099,.023),.065,.052,.041,PAD,.016)
            g.roundel(p+Vector3(0,.097,.034),.012,.012,ALLOY,14,true)
        g.plate(Vector3.BACK*.036,.136,.091,.084,PAD,.024,.009)
        g.plate(Vector3.BACK*.042,.106,.057,.012,DARK)
        for n in 4: g.box(Vector3(0,.019-n*.012,.044),Vector3(.065,.002,.002),STEEL)
    stick=g.finish(self,false,false,finish)
    stick.position=Vector3(-.665,-.508,-.659) if airbus else Vector3(-.174,-.532,-.642)

func build(index:int,cam:Camera3D):
    camera=cam
    airbus=index in [0,3,5]
    engines=4 if index in [5,7] else 2
    panel_color=Color(FACES[index])
    fma_color=GOLD if airbus else Color("ebe7de")
    id_plate=Jet.FLEET[index][0].get_slice(" ",1)
    finish.shader=preload("res://cockpit.gdshader")
    surround(index)
    glareshield()
    panel(index)
    centre_stack()
    steering()
    trim.finish(self,false,false,finish)
    trim=null

func head(console:bool)->Basis:
    var look:=Basis(Vector3.UP,-seat.x)*Basis(Vector3.RIGHT,seat.y) if not console else Basis(Vector3.RIGHT,-.495)
    basis=look.inverse()
    position=basis*Vector3(-CENTRE if console else 0.,0.,0.)
    finish.set_shader_parameter("shell_from_view",transform.affine_inverse())
    return look

func tick(s):
    if not visible or instruments.sim!=s or last_power!=s.trip.battery:
        visible=s.camera in [1,8]
        prime_frames=3
        last_power=s.trip.battery
    if not visible: return
    var frame:=floori(s.time*24.)
    if prime_frames==0 and frame==last_frame: return
    prime_frames=maxi(0,prime_frames-1)
    last_frame=frame
    instruments.sim=s
    instruments.queue_redraw()
    viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
    var on:bool=s.trip.battery
    var sun:float=sin((s.hour-6.)*PI/12.)
    var day:=smoothstep(-.19,.32,sun)
    var dusk:=smoothstep(-.06,.092,sun)*(1.-smoothstep(.18,.56,sun))
    finish.set_shader_parameter("daylight",day)
    finish.set_shader_parameter("dusk",dusk)
    finish.set_shader_parameter("side",cos((s.hour-6.)*PI/12.+s.hdg))
    var solar:float=(s.hour-6.)*PI/12.
    var toward:=Vector3(.807*cos(solar),sin(solar),-.59*cos(solar)+.115*sin(solar)).normalized()
    var basis_flight:=Basis.from_euler(Vector3(s.pitch,-s.hdg,-s.bank),EULER_ORDER_YXZ)*Basis(Vector3.RIGHT,-.145)
    finish.set_shader_parameter("sunlight",basis_flight.inverse()*toward)
    finish.set_shader_parameter("cloud",float([.03,.23,.72,.91,.88,.79][s.weather]))
    finish.set_shader_parameter("power",float(on))
    finish.set_shader_parameter("flood",float(on and s.lights)*.46)
    glass.set_shader_parameter("daylight",day)
    var ink:=IVORY.lerp(Color("ffb866") if on else Color("414650"),1.-day)
    for l in label_list: l.modulate=ink
    var modes:=["%03d"%s.spd_sel,"%03d"%s.hdg_sel,"%05d"%s.alt_sel,"%+05d"%clampi(roundi(s.vz*196.85),-9999,9999)]
    for i in 4: data[i].text=modes[i] if on else ""
    altclock.text=("%02d:%02d"%[int(s.hour),int(s.hour*60.)%60]) if on else ""
    flashers[0].visible=on and s.stall and int(s.time*4.)%2==0
    flashers[1].visible=on and not s.shafts.ready and s.running
    knobs.h.rotation.z=-deg_to_rad(s.hdg_sel)
    knobs.s.rotation.z=-s.spd_sel*.068
    knobs.a.rotation.z=-s.alt_sel*.0016
    var states={"hold":s.ap,"ils":s.ils,"lamp":s.lights,"beacon":s.beacon,"wipe":s.wipers,"gear":s.gear,"engine":s.running,"brk":s.brakes,"flap":s.flap>0,"spoiler":s.spoilers,"apu":s.trip.apu,"powerup":on,"rev":s.reverse,"atc":true}
    for key in lamps: lamps[key].visible=on and states[key]
    for key in switches: switches[key].rotation.x=-.76 if states[key] else .76
    for l in levers:
        l.position.y=-.14+s.gas*.272
        l.rotation.x=.31-.6*s.gas
    wiper.rotation.z=.016+(.91*(.5-.5*cos(s.time*4.87)) if s.wipers else 0.)
    stick.rotation.z=-s.stick.x*(.46 if airbus else 1.12)
    stick.rotation.x=s.stick.y*.37

func pick(p:Vector2)->String:
    var result:=""
    var best:=1.01
    for key in ports:
        var obj:Node3D=ports[key][0]
        if camera.is_position_behind(obj.global_position): continue
        var pt:=camera.unproject_position(obj.global_position)
        var rad:=maxf(24.,pt.distance_to(camera.unproject_position(obj.global_position+global_basis.x*ports[key][1])))
        var e:float=pt.distance_to(p)/rad
        if e<best:
            result=key
            best=e
    return result

# Intersect the finger ray and the local instrument plane. This follows
# camera pitch, console offset and head movement on any display ratio.
func screen_at(point:Vector2)->int:
    var inv:=global_transform.affine_inverse()
    var eye:=inv*camera.project_ray_origin(point)
    var ray:=inv.basis*camera.project_ray_normal(point)
    if ray.z>=-.0001: return -1
    for panel_area in touch_panels:
        var centre:Vector3=panel_area[0]
        var extent:Vector2=panel_area[1]*.5
        var rel:=eye+ray*((centre.z-eye.z)/ray.z)-centre
        if absf(rel.x)<extent.x and absf(rel.y)<extent.y: return panel_area[2]
    return -1
