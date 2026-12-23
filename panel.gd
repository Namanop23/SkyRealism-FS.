extends Control
const Flight=preload("res://flight.gd")
const Jet=preload("res://jet.gd")
const Trip=preload("res://journey.gd")
const INK=Color("081521")
const BASE=Color("0c2032")
const MIST=Color("b2c8d7")
const WHITE=Color("f2f8fc")
const LIME=Color("8ef2c6")
const AQUA=Color("96d4f0")
const AMBER=Color("ffb868")
const RED=Color("ff755d")
const GREY=Color("24394b")
const SHADE=Color("071525db")
var root
var focus_display:=-1
var atlas=preload("res://atlas.gd").new()
var s
var w:=1280.
var h:=720.
var mid:=640.
var pad:=40.
var font:Font
var buttons:={}
var held:={}
var startpos:={}
var drag_origin:=Vector2.ZERO
var styles:={}
var stick:=Vector2.ZERO
var power:=Vector2.ZERO
var blink:=0.
var gradient:=GradientTexture1D.new()
var lower:=GradientTexture2D.new()

func _ready():
    add_child(atlas)
    font=ThemeDB.fallback_font
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    var shade:=Gradient.new()
    shade.colors=PackedColorArray([Color("05111dfb"),Color("071625e5"),Color("091a2c00")])
    shade.offsets=PackedFloat32Array([0,.525,1])
    gradient.gradient=shade
    var down:=Gradient.new()
    down.colors=PackedColorArray([Color("04101e00"),Color("061324dd")])
    lower.gradient=down
    lower.fill_from=Vector2(.5,0)
    lower.fill_to=Vector2(.5,1)
    lower.width=4
    lower.height=128

func box(x:float,y:float,bw:float,bh:float,c:Color,r:=10,edge:=Color.TRANSPARENT):
    var k:=str(c)+str(r)+str(edge)
    if not styles.has(k):
        var style:=StyleBoxFlat.new()
        style.bg_color=c
        style.set_corner_radius_all(r)
        if edge.a>.01:
            style.border_color=edge
            style.set_border_width_all(1)
        styles[k]=style
    draw_style_box(styles[k],Rect2(x,y,bw,bh))

func label(value,x:float,y:float,fs:=20,c:=WHITE,bw:=0.,align:=0,bold:=false):
    var txt:=str(value)
    if bw>0:
        var full:=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
        if full>bw: fs=maxi(10,floori(fs*bw/full))
        if align!=0: x+=(bw-font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)*(.5 if align==1 else 1.)
    var p:=Vector2(roundf(x),roundf(y+.324*fs))
    draw_string(font,p,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)
    if bold: draw_string(font,p+Vector2(.73,0),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)

func centre(value,x:float,y:float,fs:=20,c:=WHITE,bw:=225.,strong:=false):
    label(value,x-bw*.5,y,fs,c,bw,1,strong)

func line(a:Vector2,b:Vector2,c:=WHITE,width:=2.):
    draw_line(a,b,c,width,true)

func poly(points:Array,c:Color):
    draw_colored_polygon(PackedVector2Array(points),c)

func hit(k:String,x:float,y:float,bw:float,bh:float):
    buttons[k]=Rect2(x,y,bw,bh)

func button(k:String,v,x:float,y:float,bw:float,bh:float,active:=false,fs:=19):
    hit(k,x,y,bw,bh)
    var down:=held.values().has(k)
    box(x,y,bw,bh,LIME if active else (GREY if down else SHADE),10,Color("abcde53c") if not active else Color.TRANSPARENT)
    label(v,x+7,y+.5*bh,fs,INK if active else WHITE,bw-14,1,true)

func arrow(at:Vector2,dir:float,col:=WHITE,scale_f:=1.):
    line(at+Vector2(-5*dir,-8)*scale_f,at+Vector2(3*dir,0)*scale_f,col,2.6)
    line(at+Vector2(3*dir,0)*scale_f,at+Vector2(-5*dir,8)*scale_f,col,2.6)

func icon(at:Vector2,sz:float,c:Color):
    poly([at+Vector2(-.52,.12)*sz,at+Vector2(.53,-.47)*sz,at+Vector2(.047,.396)*sz,at+Vector2(-.037,.038)*sz],c)
    poly([at+Vector2(-.047,.038)*sz,at+Vector2(.53,-.47)*sz,at+Vector2(.047,.396)*sz],AQUA)
    line(at+Vector2(-.45,.32)*sz,at+Vector2(-.22,.163)*sz,c,sz*.065)

func _draw():
    s=root.s
    w=size.x
    h=size.y
    mid=w*.5
    pad=clampf(w*.034,38.,86.)
    buttons.clear()
    atlas.visible=root.atlas_open and root.in_flight and root.screen==""
    if atlas.visible:
        atlas.paint(self)
        return
    if not root.in_flight: desk()
    else:
        precipitation()
        if s.camera in [2,3]: window_frame()
        if root.show_hud: hud()
        if s.camera not in [1,8] or root.screen!="": focus_display=-1
        if focus_display>=0 and root.deck: expanded_screen()
        elif not root.show_hud and root.screen=="": button("hud","HUD",pad,18,75,44)
    if root.screen not in ["desk",""]:
        var page:String=root.screen
        buttons.clear()
        if page in ["cam","ap","atc","systems"]:
            hit("back",0,0,w,h)
            popover(page)
        else:
            draw_rect(Rect2(0,0,w,h),Color("03101cc7"))
            sheet(page)

func expanded_screen():
    var bw:=minf(w-500.,(h-225.)*1.08333)
    var bh:=bw/1.08333
    var area:=Rect2(mid-bw*.5,(h-bh)*.5+10.,bw,bh)
    var page:int=focus_display
    var atlas:Texture2D=root.deck.viewport.get_texture()
    var cell:=Vector2(416.,384.)
    buttons.clear()
    box(area.position.x-10,area.position.y-10,bw+20,bh+20,Color("0c1118"),10,Color("667687"))
    draw_texture_rect_region(atlas,area,Rect2(page*cell.x,0.,cell.x,cell.y))
    hit("collapse",area.position.x-10,area.position.y-10,bw+20,bh+20)
    button("collapsebody","Close",area.end.x+14.,area.position.y-10,83,45,false,16)

func desk():
    draw_texture_rect(gradient,Rect2(0,0,maxf(w*.595,750.),h),false)
    draw_texture_rect(lower,Rect2(0,h-237,w,237),false)
    var x:=pad+20.
    var y:float=(h-720.)*.5
    var cw:=405.
    icon(Vector2(x+19,55+y),39,LIME)
    label("SkyRealism",x+52,54+y,31,WHITE,191,0,true)
    label("A T L A S     /     0.11",x+239,55+y,14,AQUA,182,0,true)
    var gate:bool=root.mode==3
    label(("E W R     /     "+Trip.CODES[root.route]) if gate else "M E R I D I A N    B A Y",x,133+y,17,LIME,399,0,true)
    var right:=w-pad-313.
    button("route",("EWR   →   "+Trip.CODES[root.route]+"     •     Change route") if gate else "Gate to gate    →    EWR to "+Trip.CODES[root.route],right,98+y,313,52,gate,17)
    if gate: button("quick","Quick flight",right,30+y,164,49,false,16)
    else: button("quality",["Balanced","High detail","Battery saver"][root.fps_mode],right,30+y,164,49,false,16)
    if gate:
        button("timing","Ground time    /    "+("1×" if root.real_time else "Quick"),right,162+y,313,48,false,17)
    label("Departure" if gate else "Flight deck",x-3,190+y,52,WHITE,421,0,true)
    selector("prev","next","AIRCRAFT    /    %02d  OF  08"%(root.airframe+1),Jet.FLEET[root.airframe][0],x,246+y,cw)
    selector("paint-","paint+","AIRLINE",root.plane.scheme,x,336+y,cw)
    var choices:=[["mode","START",Flight.STARTS[root.mode],177.],["wx","WEATHER",Flight.WEATHERS[root.weather],115.],["time","TIME",root.TIMES[root.hour],103.]]
    var px:=x
    for row in choices:
        var ww:float=row[3]
        hit(row[0],px,433+y,ww,74)
        box(px,433+y,ww,74,Color("192e40c8"),11,Color("adcde239"))
        label(row[1],px+12,452+y,13,MIST,ww-24,0,true)
        label(row[2],px+12,481+y,19,WHITE,ww-22,0,true)
        px+=ww+5.
    var desc:String=["Runway 36   /   Ready for departure","Runway 36   /   Auto land engaged","Over the coast   /   Autopilot engaged","Newark    →    "+Trip.NAMES[root.route]+"    •    %.1f km"%(Trip.distance_to(root.route)/1000.)][root.mode]
    label(desc,x+2,537+y,17,MIST,cw)
    hit("start",x,566+y,cw,70)
    box(x,566+y,cw,70,LIME,13)
    label("Start at gate" if gate else "Start flight",x+24,601+y,25,INK,260,0,true)
    arrow(Vector2(x+cw-34,601+y),1.,INK,1.21)
    hit("help",x-5,650+y,196,57)
    label("How to fly",x+2,675+y,18,WHITE,174,0,true)
    hit("credits",x+224,650+y,cw-216,57)
    label("Credits",x+227,675+y,18,MIST,cw-227,2)
    button("sound","Sound off" if root.radio.muted else "Sound on",w-pad-130.,30+y,130,49)
    button("runup","Engine test",w-pad-211.,519+y,211,58,false,21)
    var posx:=w-pad-401.
    var stats:=[["SPAN","%.1f m"%root.plane.span],["LENGTH","%.1f m"%root.plane.body_length],["ENGINES","4" if root.airframe in [5,7] else "2"]]
    for row in stats:
        label(row[0],posx,615+y,14,MIST,116,2,true)
        label(row[1],posx,647+y,26,WHITE,116,2,true)
        posx+=140.

func selector(pk:String,nk:String,tag:String,value:String,x:float,y:float,bw:float):
    box(x,y,bw,80,Color("172d41cc"),11,Color("b7dbfc43"))
    label(tag,x+17,y+22,14,MIST,bw-145,0,true)
    label(value,x+16,y+53,25,WHITE,bw-134,0,true)
    hit(pk,x+bw-115,y,55,80)
    hit(nk,x+bw-60,y,60,80)
    hit(nk+"body",x,y,bw-115,80)
    for sign_x in [-1,1]:
        var p:=Vector2(x+bw-58+sign_x*26.,y+40)
        box(p.x-22,p.y-23,44,46,Color("abcde113"),10)
        arrow(p,sign_x)

func precipitation():
    if s.weather not in [2,3,5] or s.camera in [6,8]: return
    var flakes:bool=s.weather==5
    var t:float=s.time
    for n in (197 if s.weather==3 else 117):
        var d:float=.4+fmod(n*.674,1.)
        var y:=fposmod(n*173.47+t*d*(103. if flakes else 927.),h+39.)-26.
        var x:=fposmod(n*371.6-t*(53. if flakes else 263.)+cos(n*38.+t)*9.,w)
        if s.camera==1 and (y<.045*h or y>h*.444+root.deck.seat.y*545. or absf(x-mid)>446.+y*.43): continue
        if flakes: draw_circle(Vector2(x,y),1.95*d,Color(1.,1.,1.,.42))
        else: line(Vector2(x,y),Vector2(x-5*d,y+23*d),Color(.81,.93,1.,.256),1.24)
    if s.camera==1 and not flakes:
        var pivot:=Vector2(mid-328,h*.476)
        for n in 61:
            var p:=Vector2(mid-319+fmod(n*137.9,638.),.153*h+fposmod(n*79.14+t*17,h*.337))
            if p.y>h*.437+root.deck.seat.y*545.: continue
            if s.wipers and p.distance_to(pivot)<440 and p.x>mid-423: continue
            draw_circle(p,2.55,Color("96b7cb88"))
            draw_arc(p,2.15,-PI*.93,-PI*.22,7,WHITE,1.,true)

    if root.world.flash>0: draw_rect(Rect2(0,0,w,h),Color(.87,.92,1.,.48*root.world.flash))

func moving_map():
    var p:=Vector2(pad+103,h-438)
    if s.trip.active:
        var fraction:=clampf(1.-s.trip.remaining(s)/s.trip.metres,0.,1.)
        var coords:Vector2=s.trip.location(s)
        box(p.x-105,p.y-117,210,232,Color("051420ef"),16,Color("82b8d866"))
        centre("EWR   →   "+Trip.CODES[s.trip.route],p.x,p.y-92,17,AQUA)
        line(p+Vector2(-77,-43),p+Vector2(77,-43),GREY,4.)
        line(p+Vector2(-77,-43),p+Vector2(-77+154*fraction,-43),LIME,4.)
        draw_circle(p+Vector2(-77+154*fraction,-43),6.,WHITE)
        centre("%.2f km left"%(maxf(0.,s.trip.remaining(s))/1000.),p.x,p.y-6,18,LIME)
        centre("%.4f° N   %.4f° W"%[coords.x,-coords.y],p.x,p.y+23,14,WHITE)
        centre("Fuel   %.0f kg"%s.trip.fuel,p.x,p.y+53,15,MIST)
        centre("Mass   %.1f t"%(s.mass/1000.),p.x,p.y+82,15,MIST)
        return
    var pos:=Vector2(s.pos.x,s.pos.z)
    var scale_f:=84./maxf(6400.,pos.length()+1100.)
    box(p.x-105,p.y-117,210,232,Color("051420e9"),16,Color("82b8d866"))
    centre("N",p.x,p.y-102,11,AQUA)
    for radius in [47,91]:
        draw_arc(p,radius,0,TAU,68,Color("699baa77"),1.26,true)
    line(p+Vector2(-90,0),p+Vector2(90,0),Color("699baa66"),1.25)
    line(p+Vector2(0,-90),p+Vector2(0,90),Color("699baa66"),1.25)
    var aim:=p+Vector2(0,1650*scale_f)
    line(p-Vector2(0,1650*scale_f),aim,WHITE,4.)
    line(aim,p+Vector2(0,5900*scale_f),LIME,1.8)
    for d in [-1,1]:
        line(aim,p+Vector2(d*1070.,5900.)*scale_f,Color("c1fd764e"),1.3)
    label("36",aim.x+7,aim.y+6,12,LIME)
    for jet in root.world.traffic:
        var a:Vector2=Vector2(jet.position.x,jet.position.z)*scale_f
        if a.length()>91: continue
        var forward:Vector3=-jet.basis.z
        draw_circle(p+a,2.8,AMBER)
        line(p+a,p+a+Vector2(forward.x,forward.z)*9.,AMBER,1.6)
    var own:=p+pos*scale_f
    var b:=Vector2.from_angle(s.hdg-PI*.5)
    var r:=b.orthogonal()
    poly([own+b*10.,own-b*6.+r*6.,own-b*3.,own-b*6.-r*6.],AQUA)
    var bearing:=roundi(fposmod(rad_to_deg(s.course_to_strip()),360))%360
    centre("%03d°     •     %.1f NM"%( [bearing,s.distance_nm()] ),p.x,p.y+101,13,WHITE,191,true)

func window_frame():
    for i in 3:
        var c:Color=[Color("818c9b"),GREY,INK][i]
        var n:float=16+i*24
        for sign_x in [-1,1]:
            var p:=Vector2(0 if sign_x==-1 else w,h*.5)
            draw_arc(p-Vector2(sign_x*430,0),506.-n,(-.83 if sign_x==1 else PI-.83),(.83 if sign_x==1 else PI+.83),64,c,26.,true)

func engine_scope():
    var unit:int=root.unit_index
    var shafts=s.shafts
    var tag:String=shafts.state(unit)
    var ix:float=pad+16
    var iy:float=185.
    box(pad,iy,189.,167.,SHADE,12,Color("b7deef45"))
    label("ENGINE   %02d"%(unit+1),ix,iy+20.,14,AQUA,122,0,true)
    label(tag,ix,iy+51.,23,LIME if s.running else AMBER,157,0,true)
    for i in 3:
        var data:Array=["%.1f %%"%(shafts.n1[unit]*100.),"%.1f %%"%(shafts.n2[unit]*100.),"%d"%roundi(shafts.rpm(unit))]
        label(["N1","N2","RPM"][i],ix,iy+85.+30*i,15,MIST,54)
        label(data[i],ix+53,iy+85.+30*i,18,WHITE,103,2,true)
    button("nextunit","Switch engine",pad,iy+178,189,49,false,17)

func test_controls():
    button("testback","Flight deck",pad,20,147,52,false,18)
    button("sound","Sound off" if root.radio.muted else "Sound on",w-pad-131,20,131,52,false,17)
    button("hud","Hide HUD",w-pad-131,83,131,47,false,17)
    box(mid-238,16,476,51,SHADE,10)
    centre(Jet.FLEET[root.airframe][0]+"     /     ENGINE TEST",mid,41,19,WHITE,447,true)
    if root.screen!="": return
    engine_scope()
    for i in 3:
        var index:int=[10,11,1][i]
        button("view"+str(index),["Intake","Exhaust","Cockpit"][i],mid-233+i*158,83,148,47,s.camera==index,17)
    button("engine","Shut down" if s.running else "Start engines",pad,h-86,194,61,not s.running,19)
    button("idle","Idle",mid-166,h-86,139,61,s.running and s.gas<.01)
    button("full","Full thrust",mid-19,h-86,185,61,s.running and s.gas>.99)
    button("release","Take off" if s.shafts.ready and s.running else "Brakes held",w-pad-193,h-86,193,61,s.shafts.ready and s.running)
    if not s.shafts.ready or not s.running: buttons.erase("release")
    if not s.running: buttons.erase("full")
    if s.camera in [10,11]:
        var hint:="Drag across the engine to look around" if s.running else "Tap Start engines to begin"
        box(mid-204,h-139,408,37,SHADE,10)
        centre(hint,mid,h-121,16,WHITE,392)
    throttle()
    if not s.running: buttons.erase("power")

func hud():
    if s.runup:
        test_controls()
        return
    var speed:float=s.speed*1.943844
    var hdg:=roundi(fposmod(rad_to_deg(s.hdg),360.))%360
    var top:=15.
    var sp:bool=s.stall or speed>400. if not s.ground else false
    button("pause","II",pad,top,60,55,false,24)
    button("conditions",Flight.WEATHERS[s.weather]+"  "+clock_text(),pad+69,top,146,55,false,17)
    var inside:bool=s.camera in [1,8]
    if not inside:
        var metrics:=[["KNOTS","%03d"%roundi(speed)],["ALT  FT","%d"%roundi(s.agl()*3.28084)],["HDG","%03d°"%hdg],["FT / MIN","%+d"%roundi(s.vz*196.85)],["G LOAD","%.2f"%s.g_force]]
        box(mid-304,top,608,63,SHADE,14,Color("b7deef45"))
        for i in metrics.size():
            var x:=mid+(i-2)*117.
            centre(metrics[i][0],x,top+15,13,AQUA,110,true)
            centre(metrics[i][1],x,top+41,25,RED if sp and i==0 else WHITE,110,true)
            if i!=4: line(Vector2(x+58,top+15),Vector2(x+58,top+49),Color("bddbeb32"),1)
    button("atc","ATC",w-pad-217,top,75,55,root.screen=="atc")
    button("cam",Flight.VIEWS[s.camera],w-pad-134,top,134,55,root.screen=="cam",18)
    if root.screen!="": return
    if root.radio.caption!="":
        var text:String=root.radio.caption
        var wide:=clampf(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+193,608.,w-2*pad-326.)
        box(mid-wide*.5,89,wide,43,Color("061624db"),8)
        label(root.radio.speaker,mid-wide*.5+12,110,14,LIME,139,0,true)
        label(text,mid-wide*.5+159,110,17,WHITE,wide-174)
    var py:=15 if inside else 83
    var px:=pad+224 if inside else pad
    button("map","MAP",px,py,74,55 if inside else 44,root.map_visible,16)
    button("systems","SYS",px+81,py,74,55 if inside else 44,false,16)
    if inside:
        button("console","Windshield" if s.camera==8 else "Console",px+163,py,116,55,false,16)
        if s.camera==1 and root.deck.seat.length()>.017:
            button("forward","Recenter",mid-63,py,126,55,false,16)
    if s.trip.active:
        var task:String=s.trip.title(s)
        var ready:bool=s.trip.phase in [Trip.COLD,Trip.POWER,Trip.READY,Trip.RELEASE,Trip.LINEUP,Trip.FLY,Trip.SHUTDOWN]
        var bw:=213.
        button("journey",task,w-pad-bw,83,bw,50,ready,18)
        label("EWR  /  "+Trip.CODES[s.trip.route]+"       %d%%"%roundi(100.*clampf(1.-s.trip.remaining(s)/s.trip.metres,0.,1.)),w-pad-bw,156,16,WHITE,bw,2,true)
        if s.trip.phase in [Trip.BOARDING,Trip.EXIT]:
            var left:int=ceili(maxf(0.,s.trip.duration()-s.trip.elapsed))
            box(w-pad-bw,174,bw,67,SHADE,10)
            centre("%02d:%02d left   •   %s"%[left/60,left%60,"1×" if s.trip.realtime else "Quick"],w-pad-bw*.5,191,16,AQUA,bw)
            centre("%d bags   /   %d kg fuel"%[s.trip.bags,roundi(s.trip.fuel)],w-pad-bw*.5,221,15,WHITE,bw)
            if s.trip.realtime: button("finish_service","Finish service",w-pad-bw,248,bw,44,false,16)
    if root.map_visible:
        moving_map()
        button("mini_close","×",pad+172,h-554,39,37,false,22)
    if s.camera==8:
        if root.help:
            box(pad,h-63,268,45,SHADE,10)
            centre("Drag a knob or lever up or down",pad+134,h-41,14,WHITE,255,true)
        return
    if s.camera==0:
        var p:=Vector2(mid,h*.345)
        for d in [-1,1]:
            line(p+Vector2(13*d,0),p+Vector2(41*d,0),Color("172b4391"),4.7)
            line(p+Vector2(13*d,0),p+Vector2(41*d,0),WHITE,2.1)
            line(p+Vector2(13*d,0),p+Vector2(13*d,7),WHITE,2.)
        draw_circle(p,3.,LIME)
    if s.camera in [10,11] and not root.map_visible: engine_scope()
    if s.camera==4: centre("Drag to orbit",mid,160,17,WHITE)
    if s.status==4 and s.camera==0 and not s.ground:
        var p:=Vector2(mid,h*.386)
        var glideslope:=clampf((s.agl()-(s.pos.z-1260.)*.0524)*1.2,-59.,59.)
        for j in range(-2,3):
            draw_circle(p+Vector2(123,30*j),2.6,WHITE)
            draw_circle(p+Vector2(30*j,75),2.6,WHITE)
        draw_circle(p+Vector2(123,glideslope),6.,Color("ef81ff"))
        draw_circle(p+Vector2(clampf(-s.pos.x,-60.,60.),75),6.,Color("ef81ff"))
    stick=Vector2(pad+99,h-190)
    throttle()
    if inside:
        draw_circle(stick,87,Color("03080e42"))
        draw_arc(stick,86,0,TAU,68,Color("d8eafa78"),1.5,true)
        for j in 4:
            var dir:=Vector2.from_angle(j*PI*.5)
            line(stick+dir*57.,stick+dir*85.,Color("ebf4ff82"),2.)
        draw_circle(stick+s.stick*74.,21.,Color("d2e9f283"))
        draw_circle(stick+s.stick*74.,8.,WHITE)
    else:
        draw_circle(stick,97,Color("00152866"))
        draw_arc(stick,96,0,TAU,68,Color("d3f7ff91"),2.,true)
        line(stick-Vector2(0,79),stick+Vector2(0,79),Color("ffeedd69"),1.65)
        line(stick-Vector2(79,0),stick+Vector2(79,0),Color("ffeedd69"),1.65)
        draw_circle(stick+s.stick*74.,32,Color("bcd6e685"))
        draw_circle(stick+s.stick*74.,23,Color("ecf9ffdb"))
        centre("PULL UP",stick.x,stick.y+73,12,WHITE,103,true)
    hit("stick",stick.x-114,stick.y-112,228,222)
    button("left","RUD  L",pad,h-74,91,58,false,16)
    button("right","RUD  R",pad+99,h-74,91,58,false,16)
    button("rev","REV",w-pad-241,h-74,108,58,s.reverse,18)
    button("brk","BRAKE",w-pad-125,h-74,125,58,s.brakes,18)
    var controls:=[["gear","Gear "+("↓" if s.gear else "↑"),s.gear],["flap","Flaps "+["0","1","2","FULL"][s.flap],s.flap>0],["spoiler","Spoilers",s.spoilers],["ap","AP  •  ILS" if s.ils else "AP",s.ap]]
    for i in 4:
        var row:Array=controls[i]
        if inside:
            var xx:=mid-262.+132*i
            box(xx,h-51,125,45,Color("0a111cdc"),8,Color("c9e1fc4d"))
            if row[2]: box(xx+22,h-12,81,3,LIME,1)
            centre(row[1],xx+62.5,h-30,16,LIME if row[2] else WHITE,118,true)
            hit(row[0],xx,h-54,125,53)
        else: button(row[0],row[1],mid-285+144*i,h-72,136,55,row[2],18)
    var note:String=s.advice()
    if (root.help or s.notice_time>0 or s.stall or s.status==6) and note!="":
        var bw:=clampf(font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+44,230,641)
        var y:float=(140 if root.radio.caption!="" else 84) if s.camera==1 else h-130
        box(mid-bw*.5,y,bw,41,SHADE,13)
        centre(note,mid,y+20,17,RED if s.stall else WHITE,bw-22,true)

func clock_text():
    return "%02d:%02d"%[int(root.s.hour),int(root.s.hour*60)%60]

func popover(page:String):
    var x:=w-pad-420
    var y:=88.
    var bh:=526 if page=="cam" else (464 if page in ["ap","systems"] else 334)
    box(x,y,420,bh,Color("071522f8"),16,GREY)
    label({"cam":"Camera","ap":"Autopilot","atc":"Bay radio","systems":"Systems"}[page],x+20,y+36,24,WHITE,251,0,true)
    button("back","Close",x+308,y+12,96,46)
    if page=="systems":
        var options:=[["engine","Engines",s.running],["lamp","Landing lights",s.lights],["beacon","Nav lights",s.beacon],["wipe","Wipers",s.wipers],["spoiler","Spoilers",s.spoilers],["brk","Brakes",s.brakes]]
        for i in 6:
            button(options[i][0],options[i][1],x+16+(i%2)*197,y+78+floori(i/2.)*62.,189,54,options[i][2],17)
        button("flap-","−",x+17,y+269,81,58,false,24)
        centre("FLAPS  "+["0","1","2","FULL"][s.flap],x+209,y+297,18,WHITE,196,true)
        button("flap+","+",x+321,y+269,81,58,false,24)
        centre("Stop before switching engines on or off.",x+210,y+359,16,AQUA,388.)
        centre("Wipers work in the cockpit during rain.",x+210,y+391,16,MIST,388.)
        centre("Active switches are green.",x+210,y+426,16,MIST,388.)
    elif page=="ap":
        button("hold","Hold targets",x+16,y+76,187,52,s.ap and not s.ils)
        button("ils","Auto land",x+213,y+76,190,52,s.ils)
        var rows:=[["h","HEADING","%03d°"%s.hdg_sel],["s","SPEED","%d kt"%s.spd_sel],["a","ALTITUDE","%d ft"%s.alt_sel],["trim","PITCH TRIM","%+.1f°"%rad_to_deg(s.pitch_trim)]]
        for i in 4:
            var row:Array=rows[i]
            var yy:=y+144+i*64
            label(row[1],x+21,yy+26,14,MIST,105,0,true)
            button(row[0]+"-","−",x+133,yy,58,52,false,26)
            centre(row[2],x+264,yy+26,20,WHITE,134,true)
            button(row[0]+"+","+",x+339,yy,60,52,false,26)
        centre("Auto land uses the runway 36 approach.",x+210,y+429,16,AQUA,385.)
    elif page=="cam":
        for i in Flight.VIEWS.size():
            button("view"+str(i),Flight.VIEWS[i],x+16+(i%2)*197,y+78+floori(i/2.)*62.,189,54,s.camera==i)
        button("hud","Hide controls",x+16,y+458,386,50)
    elif page=="atc":
        var choices:=[["clear","Takeoff" if s.ground else "Landing"],["wx","Weather"],["traffic","Traffic"],["ack","Read back"],["around","Go around"],["say","Say again"]]
        for i in 6:
            button("radio"+choices[i][0],choices[i][1],x+16+(i%2)*197,y+78+floori(i/2.)*62.,189,54,false)
        label("118.70   /   COASTAL 23",x+21,y+289,17,AQUA,235)
        button("voices","On" if root.radio.enabled else "Off",x+296,y+266,101,47,root.radio.enabled)

func sheet(page:String):
    var x:=mid-384
    var y:=h*.5-273
    box(x,y,768,546,Color("0b1d2dfb"),23,Color("adcde238"))
    var title:String={"pause":"Flight paused","failed":"Flight ended","conditions":"Weather & time","help":"How to fly","credits":"Credits"}[page]
    label(title,x+32,y+51,33,WHITE,505,0,true)
    if page!="failed": button("back","Back" if page!="pause" else "Resume",x+587,y+24,149,53,true)
    line(Vector2(x+31,y+96),Vector2(x+736,y+96),GREY)
    if page=="pause":
        label(Jet.FLEET[s.kind][0]+"   /   "+root.plane.scheme,x+32,y+137,25,WHITE,680,0,true)
        label(Flight.STATES[s.status]+"      •      "+Flight.WEATHERS[s.weather]+"      •      "+clock_text()+"      •      %.1f NM flown"%(s.total_distance/1852.),x+32,y+177,18,MIST)
        var opts:=[["sound","Sound",not root.radio.muted],["guides","Hints",root.help],["tilt","Tilt control",root.tilt],["help","How to fly",false],["credits","Credits",false],["conditions","Weather & time",false]]
        for i in 6:
            button(opts[i][0],opts[i][1],x+31+(i%3)*238,y+222+floori(i/3.)*70,228,60,opts[i][2])
        button("quality","Graphics    /    "+["Balanced","High detail","Battery saver"][root.fps_mode],x+31,y+366,327,60,false,17)
        label("Resume at a comfortable angle to set tilt.",x+377,y+397,16,MIST,325)
        button("menu","Flight deck",x+31,y+450,347,64)
        button("runup" if s.runup else "start","Restart test" if s.runup else "Restart flight",x+390,y+450,347,64)
    elif page=="failed":
        centre(s.failed,mid,y+188,32,AMBER,690,true)
        centre("%.1f NM flown     •     %d kt     •     %d ft/min"%[s.total_distance/1852.,s.speed*1.94,s.sink if s.sink>0 else absf(s.vz)*196.85],mid,y+241,21,WHITE,710)
        centre("Choose Final approach on the flight deck to practice a landing.",mid,y+333,18,MIST,679)
        button("menu","Flight deck",x+31,y+428,347,72)
        button("start","Try again",x+390,y+428,347,72,true)
    elif page=="conditions":
        for i in 6:
            button("weather"+str(i),Flight.WEATHERS[i],x+32+(i%3)*237,y+123+floori(i/3.)*61,226,52,s.weather==i)
        button("dynamic","Changing weather   /   "+("On" if s.auto_weather else "Off"),x+32,y+252,700,52,s.auto_weather)
        for i in 4:
            button("hour"+str(i),root.TIMES[i],x+32+i*177,y+323,169,53,absf(s.hour-root.HOURS[i])<.88)
        button("rate","Sun & sky    /    "+["Frozen","1×","60×","360×"][s.day_rate],x+32,y+393,700,56)
        centre("Local time   "+clock_text()+"         Wind   %d kt         Runway   36"%roundi(s.wind.length()*1.94),mid,y+493,18,AQUA,701)
    elif page=="help":
        var lines:=[
            ["01   TAKEOFF","Raise THR to 100%. At the shown speed, pull the left stick down."],
            ["02   CLIMB","Release gently. Tap Gear once, then cycle Flaps to 0 as you climb."],
            ["03   TURN","Move the stick left or right to bank. RUD steers the nose."],
            ["04   AUTOPILOT","Select AP and Hold targets. Move the stick to take manual control."],
            ["05   LANDING","Start on Final approach to watch auto land. Take over when ready."],
            ["06   ROLLOUT","Touch down gently with gear down. Use BRAKE and REV to stop."],
            ["07   GATE FLIGHTS","1× uses timed services. Tap Finish service to skip the wait at the gate."]]
        for i in 7:
            label(lines[i][0],x+32,y+128+i*57,14,AQUA,666,0,true)
            label(lines[i][1],x+32,y+152+i*57,19,WHITE,700)
    elif page=="credits":
        var entries:=[
            ["SkyRealism Apron   /   0.10.0","Original models and simulated airfields. For entertainment only."],
            ["Start einer Airbus A320 (Air Berlin)   •   Frank Schwichtenberg (Huhu Uet)","CC BY 3.0    /    creativecommons.org/licenses/by/3.0/"],
            ["Boeing 737, stationair, taxiën en vliegen   •   Beeld en Geluid","737 loop licensed CC BY-SA 3.0    /    creativecommons.org/licenses/by-sa/3.0/"],
            ["UPS N309UP 767-300ER Takeoff Portland Airport (PDX)   •   PDX Aviation","CC BY 3.0    /    creativecommons.org/licenses/by/3.0/"],
            ["Wikimedia Commons audio   •   Source links in the project README","Edited, filtered, looped and pitched in flight. Piper voices John and LJSpeech."],
            ["Godot Engine   •   godotengine.org/license/","Aircraft and airline names belong to their owners. No affiliation or endorsement."]]
        for i in entries.size():
            label(entries[i][0],x+32,y+137+i*67,18,WHITE,700,0,true)
            label(entries[i][1],x+32,y+163+i*67,16,MIST,700)

func stick_active():
    return "stick" in held.values()

func release_all():
    focus_display=-1
    atlas.held.clear()
    held.clear()
    startpos.clear()
    if root and root.s:
        root.s.stick=Vector2.ZERO
        root.s.yaw=0.

func press(id:int,p:Vector2):
    var keys:=buttons.keys()
    keys.reverse()
    for k in keys:
        if buttons[k].has_point(p):
            held[id]=k
            startpos[id]=p
            if k in ["power","stick","left","right"]: drag(id,p)
            queue_redraw()
            return
    if root.atlas_open:
        held[id]="pan_world"
        atlas.held[id]=p
        return
    if focus_display>=0: return
    if root.in_flight and root.screen=="" and root.s.camera in [1,8] and root.deck and focus_display<0:
        var page:int=root.deck.screen_at(p)
        if page>=0:
            held[id]="display"+str(page)
            startpos[id]=p
            return
    if root.in_flight and not root.s.runup and root.screen=="" and root.s.camera in [1,8] and root.deck:
        var key:String=root.deck.pick(p)
        if key!="":
            held[id]="deck/"+key
            startpos[id]=p
            return
        if root.s.camera==1:
            held[id]="look"
            startpos[id]=p
            return
    if root.in_flight and root.screen=="" and root.s.camera in [10,11]:
        held[id]="engine_look"
        startpos[id]=p
    if root.in_flight and root.screen=="" and root.s.camera==4:
        held[id]="orbit"
        startpos[id]=p

func drag(id:int,p:Vector2):
    if not held.has(id): return
    var sim=root.s
    var key:String=held[id]
    if key=="pan_world":
        atlas.drag(id,p)
        queue_redraw()
        return
    if key.begins_with("deck/"):
        var action=key.substr(5).trim_suffix("*")
        var dy:float=startpos[id].y-p.y
        if action in ["s","h","a"] and absf(dy)>13.:
            root.act(action+("+" if dy>0. else "-"))
            startpos[id]=p
            held[id]="deck/"+action+"*"
        if action.begins_with("throttle") and not sim.trip.locked():
            sim.trip.manual(sim)
            sim.gas=clampf(sim.gas+dy/151.,0.,1.)
            if sim.gas>.12: sim.reverse=false
            startpos[id]=p
        return
    if sim.trip.locked() and key in ["power","left","right","stick"]: return
    if sim.trip.assisted and key in ["power","stick","right","left"]: sim.trip.manual(sim)
    match held[id]:
        "stick":
            var input:=((p-stick)/74.).limit_length(1.)
            sim.stick=Vector2(0. if absf(input.x)<.087 else input.x,0. if absf(input.y)<.078 else input.y)
        "power":
            sim.manual()
            sim.gas=clampf((power.y+90.-p.y)/182.,0.,1.)
            if sim.gas>.12: sim.reverse=false
        "left","right": sim.yaw=-1. if held[id]=="left" else 1.
        "look":
            var delta:Vector2=p-startpos[id]
            root.deck.seat.x=clampf(root.deck.seat.x-delta.x*.00156,-.24,.42)
            root.deck.seat.y=clampf(root.deck.seat.y+delta.y*.00151,-.33,.136)
            startpos[id]=p
        "engine_look":
            root.intake_angle=clampf(root.intake_angle+(p.x-startpos[id].x)*.0028,-.38,1.54)
            startpos[id]=p
        "orbit":
            root.orbit.x-=(p.x-startpos[id].x)*.006
            root.orbit.y=clampf(root.orbit.y+(p.y-startpos[id].y)*.006,-1.13,1.27)
            startpos[id]=p

func release(id:int,p:Vector2):
    if not held.has(id): return
    var key:String=held[id]
    held.erase(id)
    atlas.held.erase(id)
    startpos.erase(id)
    if key in ["collapse","collapsebody"]:
        focus_display=-1
        queue_redraw()
        return
    if key.begins_with("display"):
        if root.deck and root.deck.screen_at(p)==int(key.right(1)):
            focus_display=int(key.right(1))
        queue_redraw()
        return
    if key.begins_with("deck/"):
        var action:=key.substr(5)
        if action.ends_with("*") or action.begins_with("throttle"): return
        if root.deck.pick(p)==action:
            root.act(action+"+" if action in ["s","h","a"] else action)
        return
    match key:
        "stick": root.s.stick=Vector2.ZERO
        "left","right": root.s.yaw=0.
        "power","orbit","look","engine_look": pass
        _:
            if buttons.has(key) and buttons[key].grow(10.).has_point(p):
                root.act(key.trim_suffix("body"))
    queue_redraw()

func _input(event):
    if event is InputEventScreenTouch:
        if event.pressed: press(event.index,event.position)
        else: release(event.index,event.position)
    elif event is InputEventScreenDrag: drag(event.index,event.position)
    elif root.atlas_open and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
        root.act("atlas_in" if event.button_index==MOUSE_BUTTON_WHEEL_UP else "atlas_out")
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.pressed: press(-1,event.position)
        else: release(-1,event.position)
    elif event is InputEventMouseMotion and held.has(-1): drag(-1,event.position)
    elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
        root._notification(NOTIFICATION_WM_GO_BACK_REQUEST)


func throttle():
    power=Vector2(w-pad-58.,h-(270 if s.runup else 242))
    if s.camera==1:
        box(power.x-34,power.y-136,68,274,Color("04090f83"),13,Color("c2d7e655"))
        centre("THR",power.x,power.y-114,14,WHITE,60,true)
        line(power-Vector2(0,92),power+Vector2(0,90),Color("ccdef35c"),4.)
        var tick:float=power.y+90.-182.*s.gas
        line(Vector2(power.x,power.y+90),Vector2(power.x,tick),LIME,4.)
        box(power.x-24,tick-9,48,18,WHITE,4)
        centre("%d%%"%roundi(s.gas*100.),power.x,power.y+116,16,WHITE,64,true)
        hit("power",power.x-53,power.y-122,106,243)
        return
    box(power.x-49,power.y-147,98,297,Color("081a29b4"),21,Color("aad9ee66"))
    centre("THR",power.x,power.y-121,16,MIST,70,true)
    line(power-Vector2(0,92),power+Vector2(0,90),Color("ccdef368"),6.)
    var yy:float=power.y+90.-182.*s.gas
    line(Vector2(power.x,power.y+90),Vector2(power.x,yy),LIME,6.)
    for k in 6:
        var pos:=power+Vector2(23,90.-k*36.4)
        line(pos,pos+Vector2(7,0),MIST,1.)
    box(power.x-35,yy-16,70,32,WHITE,8)
    line(Vector2(power.x-18,yy),Vector2(power.x+18,yy),GREY,3.)
    centre("%d%%"%roundi(s.gas*100.),power.x,power.y+124,21,WHITE,96,true)
    hit("power",power.x-62,power.y-120,124,240)
