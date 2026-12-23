extends Control
const Flight=preload("res://flight.gd")
const Jet=preload("res://jet.gd")
const INK=Color("081521")
const BASE=Color("0c2032")
const MIST=Color("b2c8d7")
const WHITE=Color("f2f8fc")
const LIME=Color("cefc72")
const AQUA=Color("70e1e4")
const AMBER=Color("ffb868")
const RED=Color("ff755d")
const GREY=Color("24394b")
const SHADE=Color("071525db")
var root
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
    if not root.booted or root.loading:
        draw_loading()
        return
    if not root.in_flight: desk()
    else:
        precipitation()
        if s.camera==1: cockpit()
        elif s.camera in [2,3]: window_frame()
        if root.show_hud: hud()
        elif root.screen=="": button("hud","HUD",pad,18,75,44)
    if root.screen not in ["desk",""]:
        var page:String=root.screen
        buttons.clear()
        if page in ["cam","ap","atc","systems"]:
            hit("back",0,0,w,h)
            popover(page)
        else:
            draw_rect(Rect2(0,0,w,h),Color("03101cc7"))
            sheet(page)

func draw_loading():
    draw_rect(Rect2(0,0,w,h),Color("061421"))
    draw_circle(Vector2(mid,h*.34),maxf(w,h)*.46,Color("12314a"))
    draw_rect(Rect2(0,h*.72,w,h*.28),Color("0a1d2e"))
    icon(Vector2(mid-120,h*.30),42,LIME)
    label("SkyRealism",mid-68,h*.30,34,WHITE,260,0,true)
    centre("M E R I D I A N   B A Y",mid,h*.385,16,AQUA,420,true)
    centre("Preparing your flight",mid,h*.465,30,WHITE,640,true)
    var bw:=minf(520.,w*.56)
    var bx:=mid-bw*.5
    var by:=h*.575
    box(bx,by,bw,14,Color("11293c"),7,Color("adcde240"))
    var fill:=clampf(root.loading_progress,0.,1.)
    if fill>0.01:
        box(bx,by,maxf(14.,bw*fill),14,LIME,7)
    centre("%d%%   %s"%[roundi(fill*100.),root.loading_step],mid,by+48,18,MIST,640,false)
    centre("Scenery, aircraft and audio load in stages. The game stays responsive.",mid,h*.80,14,AQUA,minf(700.,w*.8),false)
    centre("SkyRealism Bay  0.7.1",mid,h-40,13,MIST,300,false)

func desk():
    draw_texture_rect(gradient,Rect2(0,0,maxf(w*.595,750.),h),false)
    draw_texture_rect(lower,Rect2(0,h-237,w,237),false)
    var x:=pad+20.
    var y:float=(h-720.)*.5
    var cw:=405.
    icon(Vector2(x+19,55+y),39,LIME)
    label("SkyRealism",x+52,54+y,31,WHITE,191,0,true)
    label("F S    /    0 7",x+250,55+y,14,AQUA,151)
    label("M E R I D I A N    B A Y",x,140+y,18,LIME,399,0,true)
    label("Flight deck",x-3,193+y,54,WHITE,421,0,true)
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
    var desc:String=["Runway 36   /   Ready for departure","Runway 36   /   Auto land engaged","Over the coast   /   Autopilot engaged","Gate A01   /   Cold and dark"][root.mode]
    label(desc,x+2,537+y,17,MIST,cw)
    hit("start",x,566+y,cw,70)
    box(x,566+y,cw,70,LIME,13)
    label("Start flight",x+24,601+y,25,INK,260,0,true)
    arrow(Vector2(x+cw-34,601+y),1.,INK,1.21)
    hit("locations",x-5,650+y,146,57)
    label("Locations",x+1,675+y,17,WHITE,138,0,true)
    hit("help",x+148,650+y,130,57)
    label("How to fly",x+152,675+y,15,MIST,124,0,true)
    hit("credits",x+282,650+y,cw-273,57)
    label("Credits",x+286,675+y,15,MIST,cw-285,2)
    button("sound","Sound off" if root.radio.muted else "Sound on",w-pad-130.,30+y,130,49)
    var posx:=w-pad-401.
    var stats:=[["SPAN","%.1f m"%root.plane.span],["LENGTH","%.1f m"%root.plane.body_length],["ENGINES","4" if root.airframe in [5,7] else "2"]]
    for row in stats:
        label(row[0],posx,615+y,14,MIST,116,2,true)
        label(row[1],posx,647+y,26,WHITE,116,2,true)
        posx+=140.
    var info:Dictionary=root.globe.route_info(root.airframe)
    hit("globe_route",w-pad-401.,664+y,420,38)
    label("ROUTE   SMBY  >  %s   •   %s NM   •   %s"%[info.code,nm_text(info.nm),time_text(info.minutes)],w-pad-441.,678+y,14,WHITE,462,2,true)

func nm_text(value:float)->String:
    var txt:=str(roundi(value))
    var out:=""
    while txt.length()>3:
        out=","+txt.right(3)+out
        txt=txt.left(txt.length()-3)
    return txt+out

func time_text(minutes:float)->String:
    var m:=roundi(minutes)
    if m>=60: return "%d h %02d m"%[m/60,m%60]
    return "%d m"%m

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
    if s.weather not in [2,3,5]: return
    var flakes:bool=s.weather==5
    var t:float=s.time
    for n in (197 if s.weather==3 else 117):
        var d:float=.4+fmod(n*.674,1.)
        var y:=fposmod(n*173.47+t*d*(103. if flakes else 927.),h+39.)-26.
        var x:=fposmod(n*371.6-t*(53. if flakes else 263.)+cos(n*38.+t)*9.,w)
        if flakes: draw_circle(Vector2(x,y),1.95*d,Color(1.,1.,1.,.42))
        else: line(Vector2(x,y),Vector2(x-5*d,y+23*d),Color(.81,.93,1.,.256),1.24)
    if s.camera==1 and not flakes:
        var pivot:=Vector2(mid-281,h-300)
        var ang:float=-1.2+.883*sin(t*4.87) if s.wipers else -.17
        var b:=Vector2.from_angle(ang)
        for n in 61:
            var p:=Vector2(mid-410+fmod(n*137.9,811.),fposmod(n*79.14+t*17,h-304))
            if s.wipers and p.distance_to(pivot)<440 and p.x>mid-423: continue
            draw_circle(p,2.55,Color("96b7cb88"))
            draw_arc(p,2.15,-PI*.93,-PI*.22,7,WHITE,1.,true)
        line(pivot,pivot+b*247.,Color("182838"),5.)
        line(pivot+b*112.,pivot+b*440.,INK,6.)
        draw_circle(pivot+b*245,6.,MIST)
    if root.world.flash>0: draw_rect(Rect2(0,0,w,h),Color(.87,.92,1.,.48*root.world.flash))

func bar(x:float,y:float,bw:float,bh:float,frac:float,col:Color):
    box(x,y,bw,bh,Color("112334"),bh*.5)
    var fill:=clampf(frac,0.,1.)
    if fill>.02: box(x,y,maxf(bh,bw*fill),bh,col,bh*.5)

func gate_panel():
    if not s.gate_mode or root.screen!="" or not root.show_hud: return
    var gx:=pad+(226. if root.map_visible else 0.)
    var gy:=139.
    var bw:=272.
    var stage:int=s.gate_stage
    var tall:=stage<=2
    var stage_name:String=Flight.GATE_STAGES[stage]
    if stage==6: stage_name="Rollout complete" if s.status==6 else "Gate to gate"
    box(gx,gy,bw,190. if tall else 98.,SHADE,13,Color("b7deef45"))
    label("GATE A01   •   "+stage_name.to_upper(),gx+12,gy+20,13,AQUA,bw-24,0,true)
    if tall:
        bar(gx+12,gy+34,bw-24,9,s.boarding,LIME)
        label("BOARDING  %d%%"%roundi(s.boarding*100.),gx+12,gy+58,12,WHITE,bw-24)
        bar(gx+12,gy+68,bw-24,9,s.baggage,AQUA)
        label("BAGGAGE  %d%%"%roundi(s.baggage*100.),gx+12,gy+92,12,WHITE,bw-24)
        if stage==0:
            button("fast","FAST x8" if not s.services_fast else "FAST x1",gx+12,gy+132,132,44,s.services_fast,15)
            button("finish","COMPLETE",gx+152,gy+132,bw-164,44,false,15)
        elif stage==1:
            button("pushback","PUSHBACK",gx+12,gy+134,bw-24,42,true,17)
            if not s.running: label("Start engines with SYS during pushback",gx+12,gy+118,12,MIST,bw-24)
        else:
            bar(gx+12,gy+106,bw-24,9,s.pushback_t,LIME)
            label("PUSHBACK IN PROGRESS  %d%%"%roundi(s.pushback_t*100.),gx+12,gy+132,12,WHITE,bw-24)
    else:
        match stage:
            3:
                label("Taxi south on Alpha to runway 36",gx+12,gy+48,15,WHITE,bw-24)
                label("Steer with the stick or RUD. Keep speed low.",gx+12,gy+72,12,MIST,bw-24)
            4:
                button("clearance","REQUEST TAKEOFF",gx+12,gy+50,bw-24,40,true,15)
            5:
                label("Cleared for takeoff   •   Line up on runway 36",gx+12,gy+52,14,WHITE,bw-24)
            6:
                if s.status==6:
                    button("taxi_in","TAXI TO GATE A01",gx+12,gy+50,bw-24,40,true,15)
                else:
                    label("Climb, cruise and return to Meridian Bay",gx+12,gy+52,13,MIST,bw-24)
            7:
                label("Taxiing to Gate A01",gx+12,gy+50,15,WHITE,bw-24)
            8:
                label("Gate arrival complete   •   Landing %d / 100"%maxi(s.score,0),gx+12,gy+50,14,LIME,bw-24)
                label("Gate to gate  %02d:%02d"%[int(s.time/60.),int(s.time)%60],gx+12,gy+76,13,WHITE,bw-24)

func globe_map():
    var p:=Vector2(pad+103,h-438)
    box(p.x-105,p.y-117,210,232,Color("051420e9"),16,Color("82b8d866"))
    draw_texture_rect(root.globe.texture(),Rect2(p.x-99,p.y-111,198,198),false)
    hit("globe_drag",p.x-105,p.y-93,210,176)
    button("globe","PLAN",p.x-99,p.y-111,58,26,false,12)
    button("globe_search","SEARCH",p.x-38,p.y-111,66,26,false,11)
    button("globe_route","ROUTE",p.x+31,p.y-111,68,26,false,12)
    var info:Dictionary=root.globe.route_info(s.kind)
    centre("SMBY > %s   •   %s NM   •   %s"%[info.code,nm_text(info.nm),time_text(info.minutes)],p.x,p.y+101,11,WHITE,200,true)

func moving_map():
    var p:=Vector2(pad+103,h-438)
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
    button("globe","GLOBE",p.x-99,p.y-112,66,26,false,12)

func window_frame():
    for i in 3:
        var c:Color=[Color("818c9b"),GREY,INK][i]
        var n:float=16+i*24
        for sign_x in [-1,1]:
            var p:=Vector2(0 if sign_x==-1 else w,h*.5)
            draw_arc(p-Vector2(sign_x*430,0),506.-n,(-.83 if sign_x==1 else PI-.83),(.83 if sign_x==1 else PI+.83),64,c,26.,true)

func cockpit():
    var y:=h-324.
    var steel:=Color("414e5e")
    var edge:=Color("18232e")
    for d in [-1,1]:
        var x:float=mid+d*.356*w
        poly([Vector2(x-d*128,0),Vector2(x-d*72,0),Vector2(x+d*70,y+65),Vector2(x+d*19,y+65)],edge)
        poly([Vector2(x-d*125,0),Vector2(x-d*109,0),Vector2(x+d*31,y+65),Vector2(x+d*18,y+65)],steel)
        var end:float=mid+d*w*.5
        poly([Vector2(end,y-29),Vector2(x+d*16,y+18),Vector2(x,y+68),Vector2(end,h)],edge)
    poly([Vector2(0,y+64),Vector2(mid-429,y+6),Vector2(mid+429,y+6),Vector2(w,y+64),Vector2(w,h),Vector2(0,h)],Color("192330"))
    box(mid-431,y+5,862,320,Color("293746"),35)
    box(mid-464,y,928,65,Color("0c151f"),22,Color("526476"))
    var settings:=[["SPD","%03d"%s.spd_sel],["HDG","%03d"%s.hdg_sel],["ALT","%05d"%s.alt_sel],["V/S","%+04d"%roundi(s.vz*196.85)]]
    for i in 4:
        var x:=mid-301.+i*155.
        box(x,y+10,113,44,Color("182332"),4)
        label(settings[i][0],x+6,y+22,11,MIST)
        label(settings[i][1],x+7,y+37,19,AMBER,94,2,true)
        draw_circle(Vector2(x+132,y+33),14,steel)
        draw_circle(Vector2(x+132,y+32),9,Color("8291a1"))
        line(Vector2(x+132,y+32),Vector2(x+137,y+25),WHITE,2)
    for i in [-1,1]:
        var x:float=mid+i*384
        for j in 4:
            draw_circle(Vector2(x-36+j*24,y+36),9,steel)
            line(Vector2(x-36+j*24,y+36),Vector2(x-39+j*24,y+29),WHITE,1.4)
        centre("LIGHTS" if i==-1 else "RADIO",x,y+16,11,MIST)
    for i in 3:
        var x:=mid-303.+i*207
        box(x-5,y+74,200,163,Color("0e1721"),8,Color("657488"))
        box(x+2,y+82,186,145,Color("030a10"),3)
        for j in 6:
            draw_circle(Vector2(x-1,y+95+19*j),1.45,MIST)
        if i==0:
            var p:=Vector2(x+95,y+155)
            var r:=62.
            draw_circle(p,r,Color("2377ac"))
            var angle:float=s.bank
            var off:=asin(clampf(s.pitch*2.32,-.91,.91))
            var arc:=PackedVector2Array()
            for j in 33: arc.append(p+Vector2.from_angle(angle+off+(PI-2.*off)*j/32.)*r)
            draw_colored_polygon(arc,Color("9a5433"))
            line(arc[0],arc[32],WHITE,1.8)
            for j in range(-3,4):
                var mark:=Vector2(0,sin(off)*r+j*11.).rotated(angle)
                var dx:=Vector2(14 if j%2==0 else 7,0).rotated(angle)
                if mark.length()<53: line(p+mark-dx,p+mark+dx,WHITE,1.27)
            for d in [-1,1]:
                line(p+Vector2(9*d,0),p+Vector2(d*36,0),LIME,3.)
                line(p+Vector2(9*d,0),p+Vector2(d*9,7),LIME,3.)
                box(x+(5 if d<0 else 144),y+104,40,106,Color("233547ea"),2)
                for j in 5:
                    var reading:float=s.speed*1.94384+j*10.-20. if d<0 else s.agl()*3.281+j*100.-200.
                    if reading>=0:
                        centre(roundi(reading),p.x+d*69,p.y+42-j*21,14 if j==2 else 10,LIME if j==2 else WHITE,38.,j==2)
            centre("ILS" if s.ils else ("AP 1" if s.ap else "MAN"),p.x,y+93,12,LIME)
            centre("GW %.0f t   FUEL %d%%"%[s.mass/1000.,roundi(100.-minf(95.,s.time*(.02+.16*s.power)))],p.x,y+215,11,AQUA,186)
        if i==1:
            var p:=Vector2(x+95,y+175)
            for n in [39,70,88]:
                draw_arc(p,n,PI*1.05,PI*1.95,45,Color("4d7479"),1.2,true)
            for j in range(-6,7):
                var unit:=Vector2.from_angle(-PI*.5+j*.195)
                line(p+unit*81.,p+unit*88.,WHITE,1.4)
            line(p,p+Vector2(0,-78),Color("52737b"),1.)
            var aim:float=wrapf(s.course_to_strip()-s.hdg,-PI,PI)
            var end:=p+Vector2(sin(aim),-cos(aim))*clampf(s.distance_nm()*16.,15.,64.)
            end.y=minf(y+215,end.y)
            line(p,end,Color("e48cff"),2.)
            draw_circle(end,3.,LIME)
            poly([p+Vector2(0,-10),p+Vector2(-5,6),p,p+Vector2(5,6)],WHITE)
            centre("%03d"%roundi(fposmod(rad_to_deg(s.hdg),360.)),p.x,y+103,16,LIME)
            centre("GS %03d   TAS %03d"%[roundi(s.ground_speed*1.94384),roundi(s.speed*1.94384)],p.x,y+86,10,AQUA,160)
            centre("RW36     %.1f NM"%s.distance_nm(),p.x,y+215,14,AQUA)
        if i==2:
            for j in 2:
                var p:=Vector2(x+52+85*j,y+139)
                draw_arc(p,27,-PI*.98,.043,32,GREY,4.,true)
                draw_arc(p,27,-PI*.98,-PI*.98+PI*float(s.power),32,LIME,4.,true)
                centre("%02.1f"%(s.power*96.+4. if s.running else 0.),p.x,p.y,16,LIME)
                centre("N1  •  %d"%(j+1),p.x,p.y-40,11,MIST)
            label("GEAR",x+15,y+170,13,MIST)
            label("DOWN" if s.gear else "UP",x+93,y+170,14,LIME)
            label("FLAPS",x+15,y+190,13,MIST)
            label(["0","1","2","FULL"][s.flap],x+93,y+190,14,LIME)
            centre("SPEED BRAKE" if s.spoilers else ("ENG NORMAL" if s.running else "ENG OFF"),x+96,y+214,12,AMBER if s.spoilers else LIME)
    hit("ap",mid-464,y,928,65)
    hit("map",mid-98,y+72,200,165)
    hit("systems",mid+109,y+72,200,165)
    for j in [-1,1]:
        var px:float=mid+j*355
        for n in 4:
            box(px-15,y+92+n*33,30,18,edge,3,steel)
            line(Vector2(px-7,y+101+n*33),Vector2(px+7,y+101+n*33),AMBER if n==0 else MIST,1.6)
        hit("gear" if j==-1 else "flap",px-24,y+86,48,110)

func hud():
    var speed:float=s.speed*1.943844
    var hdg:=roundi(fposmod(rad_to_deg(s.hdg),360.))%360
    var top:=15.
    var sp:bool=s.stall or speed>400. if not s.ground else false
    button("pause","II",pad,top,60,55,false,24)
    button("conditions",Flight.WEATHERS[s.weather]+"  "+clock_text(),pad+69,top,146,55,false,17)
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
    button("map","MAP",pad,83,74,44,root.map_visible,16)
    button("systems","SYS",pad+81,83,74,44,false,16)
    if root.map_visible:
        if root.globe_visible: globe_map()
        else: moving_map()
    gate_panel()
    if s.camera==0:
        var p:=Vector2(mid,h*.345)
        for d in [-1,1]:
            line(p+Vector2(13*d,0),p+Vector2(41*d,0),Color("172b4391"),4.7)
            line(p+Vector2(13*d,0),p+Vector2(41*d,0),WHITE,2.1)
            line(p+Vector2(13*d,0),p+Vector2(13*d,7),WHITE,2.)
        draw_circle(p,3.,LIME)
    if s.camera==4: centre("Drag to orbit",mid,160,17,WHITE)
    if s.status==4 and s.camera in [0,1] and not s.ground:
        var p:=Vector2(mid,h*.386)
        var glideslope:=clampf((s.agl()-(s.pos.z-1260.)*.0524)*1.2,-59.,59.)
        for j in range(-2,3):
            draw_circle(p+Vector2(123,30*j),2.6,WHITE)
            draw_circle(p+Vector2(30*j,75),2.6,WHITE)
        draw_circle(p+Vector2(123,glideslope),6.,Color("ef81ff"))
        draw_circle(p+Vector2(clampf(-s.pos.x,-60.,60.),75),6.,Color("ef81ff"))
    stick=Vector2(pad+99,h-190)
    power=Vector2(w-pad-58.,h-222)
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
        button(row[0],row[1],mid-285+144*i,h-72,136,55,row[2],18)
    var note:String=s.advice()
    if (root.help or s.notice_time>0 or s.stall or s.status==6) and note!="":
        var bw:=clampf(font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+44,230,641)
        var y:float=142 if s.camera==1 else h-130
        box(mid-bw*.5,y,bw,41,SHADE,13)
        centre(note,mid,y+20,17,RED if s.stall else WHITE,bw-22,true)

func clock_text():
    return "%02d:%02d"%[int(root.s.hour),int(root.s.hour*60)%60]

func popover(page:String):
    var x:=w-pad-420
    var y:=88.
    var bh:=464 if page in ["ap","systems"] else 334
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
        for i in 6:
            button("view"+str(i),Flight.VIEWS[i],x+16+(i%2)*197,y+78+floori(i/2.)*62.,189,54,s.camera==i)
        button("hud","Hide controls",x+16,y+264,386,50)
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
    var title:String={"pause":"Flight paused","failed":"Flight ended","conditions":"Weather & time","help":"How to fly","credits":"Credits","search":"Find airport by ICAO code","location":"Choose your starting location"}[page]
    label(title,x+32,y+51,33,WHITE,505,0,true)
    if page!="failed": button("back","Back" if page!="pause" else "Resume",x+587,y+24,149,53,true)
    line(Vector2(x+31,y+96),Vector2(x+736,y+96),GREY)
    if page=="pause":
        label(Jet.FLEET[s.kind][0]+"   /   "+root.plane.scheme,x+32,y+137,25,WHITE,680,0,true)
        label(Flight.STATES[s.status]+"      •      "+Flight.WEATHERS[s.weather]+"      •      "+clock_text()+"      •      %.1f NM flown"%(s.total_distance/1852.),x+32,y+177,18,MIST)
        var opts:=[
            ["quality","Graphics: "+root.QUALITY_NAMES[root.quality],false],
            ["adaptive","Adaptive: "+("On" if root.adaptive else "Off"),root.adaptive],
            ["fps","FPS target: "+str(root.target_fps),false],
            ["sound","Sound: "+("Off" if root.radio.muted else "On"),not root.radio.muted],
            ["guides","Hints: "+("On" if root.help else "Off"),root.help],
            ["tilt","Tilt: "+("On" if root.tilt else "Off"),root.tilt],
            ["conditions","Weather & time",false],
            ["locations","Start location",false],
            ["help","How to fly",false],
            ["credits","Credits",false]]
        for i in opts.size():
            button(opts[i][0],opts[i][1],x+31+(i%4)*176,y+222+floori(i/4.)*58,168,50,opts[i][2],15)
        label("Tilt calibrates when you resume.",x+31+176*2,y+222+2*58+25,13,MIST,348)
        button("menu","Flight deck",x+31,y+450,347,64)
        button("start","Restart flight",x+390,y+450,347,64)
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
        button("rate","Time speed    /    "+["Frozen","1×","60×","360×"][s.day_rate],x+32,y+393,700,56)
        centre("Local time   "+clock_text()+"         Wind   %d kt         Runway   36"%roundi(s.wind.length()*1.94),mid,y+493,18,AQUA,701)
    elif page=="help":
        var lines:=[
            ["01   GATE DEPARTURE","Choose Gate departure. Finish boarding, push back, start engines and taxi."],
            ["02   TAKEOFF","At the hold short line tap REQUEST TAKEOFF. Raise THR and pull the stick."],
            ["03   CLIMB AND TURN","Release gently. Retract Gear and Flaps. Move the stick to bank."],
            ["04   AUTOPILOT","Select AP and Hold targets. Move the stick to take manual control."],
            ["05   LANDING","Start on Final approach to watch auto land. Take over when ready."],
            ["06   GATE ARRIVAL","Brake to a stop after touchdown, then tap TAXI TO GATE to park."],
            ["07   EXTRAS","ATC opens the radio. MAP opens plan and globe; SEARCH finds airports by ICAO."]]
        for i in 7:
            label(lines[i][0],x+32,y+128+i*57,14,AQUA,666,0,true)
            label(lines[i][1],x+32,y+152+i*57,19,WHITE,700)
    elif page=="search":
        var fx:=x+32.
        var fy:=y+118.
        box(fx,fy,420,54,Color("10293cf4"),12,Color("abcde560"))
        label(root.search_text if root.search_text!="" else "ICAO code",fx+16,fy+27,26,WHITE if root.search_text!="" else MIST,330,0,true)
        if root.search_text.length()<4:
            var cw2:float=0.
            if root.search_text!="":
                cw2=ThemeDB.fallback_font.get_string_size(root.search_text,0,-1,26).x
            draw_line(Vector2(fx+18+cw2,fy+11),Vector2(fx+18+cw2,fy+43),LIME,2.)
        button("icao_ok","FIND",fx,fy+60,196,42,true,17)
        button("icao_clear","CLEAR",fx+202,fy+60,108,42,false,13)
        button("icao_del","DEL",fx+316,fy+60,104,42,false,14)
        label("Featured airports" if root.search_text=="" else "Matches",fx,fy+126,14,AQUA,420,0,true)
        for i in mini(6,root.search_results.size()):
            var a:Dictionary=root.search_results[i]
            var ry:=fy+144+i*40
            var k:="pick_"+str(i)
            hit(k,fx,ry,420,38)
            box(fx,ry,420,38,Color("16344bf0") if not held.values().has(k) else Color("234e6c"),8,Color("456f8c70"))
            label(String(a.code),fx+10,ry+19,16,LIME,52,0,true)
            label(String(a.name),fx+66,ry+19,14,WHITE,258,0,false)
            label(String(a.city),fx+328,ry+19,13,MIST,84,2,false)
        if root.search_results.is_empty():
            label("No airport found",fx,fy+190,18,MIST,420,1)
            label("Try KSFO, EGLL, OMDB or KJFK",fx,fy+220,15,AQUA,420,1)
        label("Tap a result, or type more letters, then OK.",fx,fy+396,14,MIST,420,0,false)
        var kx:=x+480.
        var ky:=y+118.
        for i in 25:
            var letter:String=String.chr(65+i)
            button("icao_"+letter,letter,kx+(i%5)*50,ky+floori(i/5.)*47,46,42,false,17)
        var ly:=ky+5*47.
        button("icao_Z","Z",kx,ly,46,42,false,17)
        button("icao_del","DEL",kx+50,ly,62,42,false,13)
        button("icao_clear","CLR",kx+116,ly,64,42,false,13)
        button("icao_ok","OK",kx+183,ly,65,42,true,15)
        label("Route starts at Meridian Bay (SMBY).",kx,ky+302,14,MIST,248,0,false)
        label("Airport data: OurAirports. %d airports."%root.globe.airports.size(),kx,ky+340,13,AQUA,248,0,false)
    elif page=="location":
        var home:Dictionary=root.globe.airport_info("SMBY")
        var mx:=x+32.
        var my:=y+118.
        box(mx,my,432,392,Color("0a2233"),14,Color("adcde240"))
        poly([Vector2(mx+20,my+20),Vector2(mx+300,my+20),Vector2(mx+340,my+90),Vector2(mx+320,my+170),Vector2(mx+360,my+260),Vector2(mx+330,my+372),Vector2(mx+20,my+372)],Color("2d4d40"))
        poly([Vector2(mx+260,my+112),Vector2(mx+420,my+112),Vector2(mx+420,my+250),Vector2(mx+310,my+230),Vector2(mx+270,my+170)],Color("0f3a54"))
        for i in 42:
            var hx:=mx+28+(i*53)%380
            var hy2:=my+34+((i*97)%330)
            draw_rect(Rect2(hx,hy2,16+(i%3)*6,9+(i%2)*5),Color(0.36,0.48,0.42,.35))
        var cx:=mx+184.
        draw_rect(Rect2(cx-66,my+48,9,300),Color("4a5560"))
        for i in 7: draw_rect(Rect2(cx-62,my+58+i*44,62,6),Color("4a5560"))
        draw_rect(Rect2(cx-146,my+186,82,116),Color("3f4c58"))
        draw_rect(Rect2(cx-186,my+182,40,132),Color("9fb3c4"))
        draw_rect(Rect2(cx-186,my+182,40,12),Color("d7e3ec"))
        draw_rect(Rect2(cx-11,my+30,22,330),Color("3b4650"))
        draw_rect(Rect2(cx-11,my+30,22,11),Color("dfe9ef"))
        draw_rect(Rect2(cx-11,my+349,22,11),Color("dfe9ef"))
        for i in 15: draw_rect(Rect2(cx-1.5,my+56+i*19,3,9),Color("e8eef2"))
        for i in 17:
            draw_circle(Vector2(cx-16,my+42+i*19),1.7,Color("ffe08a"))
            draw_circle(Vector2(cx+16,my+42+i*19),1.7,Color("ffe08a"))
        label("36",cx+22,my+48,13,WHITE,30,0,true)
        label("18",cx+22,my+338,13,WHITE,30,0,true)
        label("Terminal",cx-186,my+322,12,MIST,150,1,false)
        var acol:=Color("9ff06b")
        poly([Vector2(cx-26,my+6),Vector2(cx-26,my+30),Vector2(cx+26,my+30),Vector2(cx+26,my+6)],Color(acol.r,acol.g,acol.b,.22))
        draw_line(Vector2(cx,my+10),Vector2(cx,my+30),acol,2.)
        draw_circle(Vector2(cx-92,my+64),4,acol)
        draw_circle(Vector2(mx+362,my+286),4,Color("cefc72"))
        hit("loc_gate",cx-144,my+270,96,32)
        box(cx-144,my+270,96,32,Color("16344bf0") if not held.values().has("loc_gate") else GREY,8,Color("abcde53c"))
        label("GATE A01",cx-143,my+286,12,WHITE,94,1,true)
        hit("loc_runway",cx+28,my+66,86,32)
        box(cx+28,my+66,86,32,Color("16344bf0") if not held.values().has("loc_runway") else GREY,8,Color("abcde53c"))
        label("RWY 36",cx+29,my+82,12,WHITE,84,1,true)
        hit("loc_final",cx-144,my+48,78,32)
        box(cx-144,my+48,78,32,Color("16344bf0") if not held.values().has("loc_final") else GREY,8,Color("abcde53c"))
        label("FINAL",cx-143,my+64,12,WHITE,76,1,true)
        hit("loc_cruise",mx+318,my+300,96,32)
        box(mx+318,my+300,96,32,Color("16344bf0") if not held.values().has("loc_cruise") else GREY,8,Color("abcde53c"))
        label("CRUISE",mx+319,my+316,12,WHITE,94,1,true)
        var ix:=x+486.
        label(String(home.get("name","Meridian Bay International")),ix,y+134,20,WHITE,250,0,true)
        label("SMBY  •  Meridian Bay",ix,y+162,15,AQUA,250,0,true)
        label("N 36.5000°   E 014.0000°",ix,y+189,14,MIST,250,0,false)
        label("Elevation 10 ft / 3 m",ix,y+211,14,MIST,250,0,false)
        label("Runway 36 / 18",ix,y+239,15,WHITE,250,0,true)
        label("Heading 360° / 180°",ix,y+263,14,MIST,250,0,false)
        label("Length 10,827 ft / 3,300 m",ix,y+285,14,MIST,250,0,false)
        label("Width 223 ft / 68 m",ix,y+307,14,MIST,250,0,false)
        var starts=[["loc_gate","Gate A01","Cold and dark"],["loc_runway","Runway 36","Ready for takeoff"],["loc_final","Final approach","Auto land practice"],["loc_cruise","Cruise","Over the coast"]]
        for i in 4:
            var by:=y+326+i*43
            var sk:String=starts[i][0]
            hit(sk,ix,by,250,37)
            box(ix,by,250,37,Color("16344bf0") if not held.values().has(sk) else Color("234e6c"),9,Color("abcde53c"))
            label(starts[i][1],ix+10,by+19,14,WHITE,112,0,true)
            label(starts[i][2],ix+120,by+19,12,MIST,122,2,false)
    elif page=="credits":
        var entries:=[
            ["SkyRealism Bay   /   0.7.1","CC0 aircraft and airport models, CC0 PBR textures and Earth globe. For entertainment only."],["Aircraft / airfield models   •   3dassets.dev (CC0); textures   •   Poly Haven (CC0)","Earth map   •   Natural Earth 1:110m; airport data   •   OurAirports","Public domain    /    naturalearthdata.com    /    ourairports.com"],
            ["Start einer Airbus A320 (Air Berlin)   •   Frank Schwichtenberg (Huhu Uet)","CC BY 3.0    /    creativecommons.org/licenses/by/3.0/"],
            ["Boeing 737, stationair, taxiën en vliegen   •   Beeld en Geluid","737 loop licensed CC BY-SA 3.0    /    creativecommons.org/licenses/by-sa/3.0/"],
            ["UPS N309UP 767-300ER Takeoff Portland Airport (PDX)   •   PDX Aviation","CC BY 3.0    /    creativecommons.org/licenses/by/3.0/"],
            ["Godot Engine   •   godotengine.org/license/","ATC and cabin voices: Piper John and LJSpeech. Names belong to their owners."]]
        for i in entries.size():
            label(entries[i][0],x+32,y+137+i*67,18,WHITE,700,0,true)
            label(entries[i][1],x+32,y+163+i*67,16,MIST,700)

func stick_active():
    return "stick" in held.values()

func release_all():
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
    if root.in_flight and root.screen=="" and root.s.camera==4:
        held[id]="orbit"
        startpos[id]=p

func drag(id:int,p:Vector2):
    if not held.has(id): return
    var sim=root.s
    match held[id]:
        "stick":
            var input:=((p-stick)/74.).limit_length(1.)
            sim.stick=Vector2(0. if absf(input.x)<.087 else input.x,0. if absf(input.y)<.078 else input.y)
        "power":
            sim.manual()
            sim.gas=clampf((power.y+90.-p.y)/182.,0.,1.)
            if sim.gas>.12: sim.reverse=false
        "left","right": sim.yaw=-1. if held[id]=="left" else 1.
        "orbit":
            root.orbit.x-=(p.x-startpos[id].x)*.006
            root.orbit.y=clampf(root.orbit.y+(p.y-startpos[id].y)*.006,-1.13,1.27)
            startpos[id]=p
        "globe_drag":
            root.globe.rotate_by(p.x-startpos[id].x,p.y-startpos[id].y)
            startpos[id]=p

func release(id:int,p:Vector2):
    if not held.has(id): return
    var key:String=held[id]
    held.erase(id)
    startpos.erase(id)
    match key:
        "stick": root.s.stick=Vector2.ZERO
        "left","right": root.s.yaw=0.
        "power","orbit","globe_drag": pass
        _:
            if buttons.has(key) and buttons[key].grow(10.).has_point(p):
                root.act(key.trim_suffix("body"))
    queue_redraw()

func _input(event):
    if event is InputEventScreenTouch:
        if event.pressed: press(event.index,event.position)
        else: release(event.index,event.position)
    elif event is InputEventScreenDrag: drag(event.index,event.position)
    elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if event.pressed: press(-1,event.position)
        else: release(-1,event.position)
    elif event is InputEventMouseMotion and held.has(-1): drag(-1,event.position)
    elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
        root._notification(NOTIFICATION_WM_GO_BACK_REQUEST)

