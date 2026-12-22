extends Control
# One shared instrument atlas. All lengths use a 360 x 300 design per screen.
const WHITE=Color("eaf3ff")
const CYAN=Color("41dcff")
const GREEN=Color("42f592")
const GOLD=Color("ffcd46")
const PINK=Color("ff60da")
const PALE=Color("879daa")
const DARK=Color("02060a")
const SCALE=Color("303c49")
var sim
var family:=true
var model:=""
var engines:=2
func text(t,p:Vector2,fs:int,c:=WHITE):
    var font:=ThemeDB.fallback_font
    var tw:=font.get_string_size(str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
    draw_string(font,p+Vector2(-tw*.5,fs*.34),str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)
func ln(a,b,c:=WHITE,d:=2.):
    draw_line(a,b,c,d,true)
func rect(x,y,w,h,c):
    draw_rect(Rect2(x,y,w,h),c)
func tri(p:Vector2,u:Vector2,v:Vector2,c):
    draw_colored_polygon(PackedVector2Array([p,u,v]),c)

func tape(x:float,value:float,target:float,left:bool):
    var step:=10. if left else 100.
    var px:=33./step
    var mid:=150.
    var dir:=1. if left else -1.
    var edge:=x+dir*29.
    rect(x-29,49,58,202,SCALE)
    ln(Vector2(edge,49),Vector2(edge,251),PALE,1.6)
    var base:=floori(value/step)
    for j in range(-4,5):
        var val:float=(base+j)*step
        var y:=mid+(value-val)*px
        if y<53. or y>247. or val<0.: continue
        ln(Vector2(edge-7*dir,y),Vector2(edge,y),WHITE,1.5)
        if y>64.: ln(Vector2(edge-4*dir,y-16.5),Vector2(edge,y-16.5),PALE,1.3)
        if absf(y-150.)>17.: text(roundi(val),Vector2(x-dir*3.,y),14)
    var bug:=clampf(mid+(value-target)*px,54.,246.)
    tri(Vector2(edge,bug),Vector2(edge+dir*10.,bug-6),Vector2(edge+dir*10.,bug+6),CYAN if family else PINK)
    rect(x-31,134,62,32,DARK)
    draw_rect(Rect2(x-31,134,62,32),GOLD if family else WHITE,false,1.75)
    text(roundi(value),Vector2(x,150),20,GREEN if family else WHITE)
    text(roundi(target),Vector2(x,36),15,CYAN if family else PINK)

func primary(s):
    var p:=Vector2(180,150)
    var bank:float=s.bank
    var u:=Vector2.RIGHT.rotated(bank)
    var down:=Vector2.DOWN.rotated(bank)
    var shift:float=clampf(rad_to_deg(s.pitch)*4.7,-165.,165.)
    var mid:=p+down*shift
    # Draw a horizon that extends past the aperture even in a steep bank.
    rect(74,46,212,208,Color("177ad0") if family else Color("1972c9"))
    draw_colored_polygon(PackedVector2Array([mid-u*250.,mid+u*250.,mid+u*250.+down*390.,mid-u*250.+down*390.]),Color("91613d") if family else Color("906746"))
    for i in 6:
        var pt:=mid+down*(i*6.-33.)
        ln(pt-u*195.,pt+u*195.,Color(.58,.85,.99,.032+i*.019),6.)
    ln(mid-u*240.,mid+u*240.,WHITE,2.6)
    for j in range(-16,17):
        if j==0: continue
        var q:=mid-down*j*11.75
        if q.distance_to(p)>89.: continue
        var dx:=u*(33. if j%4==0 else (16. if j%2==0 else 8.))
        ln(q-dx,q+dx,WHITE,1.6)
        if j%4==0:
            text(absi(j)*5/2,q+dx+u*13.,12)
            text(absi(j)*5/2,q-dx-u*13.,12)
    rect(-320,-400,930,446,DARK)
    rect(-320,254,930,580,DARK)
    rect(-320,0,402,300,DARK)
    rect(278,0,455,300,DARK)
    if family:
        for a in [0,1,2,3]:
            var w:=-1. if a%2==0 else 1.
            var h:=-1. if a<2 else 1.
            tri(p+Vector2(w*98.,h*104.),p+Vector2(w*98.,h*67.),p+Vector2(w*61.,h*104.),DARK)
    for a in [-56.,-45.,-30.,-20.,-10.,0.,10.,20.,30.,45.,56.]:
        var ray:=Vector2.UP.rotated(deg_to_rad(a))
        ln(p+ray*91.,p+ray*(100. if fmod(a,30.)==0. else 96.),WHITE,2.)
    var nt:=p-down*89.
    tri(nt,nt+down*11.+u*6.,nt+down*11.-u*6.,GOLD)
    var fd:=GREEN if family else PINK
    if s.ap:
        var goal:float=-3. if s.ils else clampf((s.alt_sel-s.agl()*3.28084)*.012,-8.,8.)
        var pitch_bar:float=clampf((rad_to_deg(s.pitch)-goal)*4.7,-49.,49.)
        var heading_bar:float=clampf(wrapf(deg_to_rad(s.hdg_sel)-s.hdg,-PI,PI)*75.,-50.,50.)
        ln(p+Vector2(-63,pitch_bar),p+Vector2(63,pitch_bar),fd,2.5)
        ln(p+Vector2(heading_bar,-65),p+Vector2(heading_bar,65),fd,2.5)
    var cue:=GOLD if family else WHITE
    for d in [-1.,1.]:
        var a:=p+Vector2(21*d,0)
        var b:=p+Vector2(78*d,0)
        ln(a,b,DARK,8.)
        ln(a,a+Vector2(0,13),DARK,8.)
        ln(a,b,cue,3.)
        ln(a,a+Vector2(0,13),cue,3.)
    rect(175,145,10,10,DARK)
    draw_rect(Rect2(175,145,10,10),cue,false,2.)
    tape(46.,s.speed*1.943844,s.spd_sel,true)
    tape(314.,s.agl()*3.28084,s.alt_sel,false)
    var mode:="LAND" if s.ils else ("ALT" if s.ap else ("GND" if s.ground else "MAN"))
    text("AP 1" if s.ap and family else ("CMD" if s.ap else "MAN"),Vector2(65,15),16,GREEN)
    text("G/S" if s.ils else ("ALT HOLD" if s.ap else mode+"  FLT"),Vector2(177,15),15,GREEN)
    text("LOC" if s.ils else ("HDG" if s.ap else "ROLL"),Vector2(289,15),16,GREEN)
    for k in [114.,242.]: ln(Vector2(k,5),Vector2(k,28),PALE,1.)
    var hdg:=fposmod(rad_to_deg(s.hdg),360.)
    for j in range(-3,4):
        var h:float=floor(hdg/10.)*10.+j*10.
        var x:float=180.+(h-hdg)*4.5
        if x<98 or x>262: continue
        ln(Vector2(x,258),Vector2(x,266),WHITE,1.3)
        text("%02d"%(posmod(roundi(h),360)/10),Vector2(x,277),14)
    tri(Vector2(180,264),Vector2(175,256),Vector2(185,256),GOLD)
    text("KT",Vector2(46,268),13,CYAN)
    text("V/S",Vector2(312,264),12,CYAN)
    text("%+d"%roundi(s.vz*196.85),Vector2(312,281),15,GREEN)
    if s.stall: text("STALL",Vector2(180,219),20,Color("ff4638"))

func navigation(s):
    var p:=Vector2(540,238)
    var hdg:=fposmod(rad_to_deg(s.hdg),360.)
    var dist:float=s.distance_nm()
    var scale:=maxf(5.,pow(2.,ceil(log(maxf(dist,1.)/5.)/log(2.)))*5.)
    var arc_color:=Color("7296ae") if family else Color("84949a")
    for j in range(1,5):
        var r:=j*39.
        draw_arc(p,r,PI*1.023,PI*1.977,68,WHITE if j==4 else arc_color,1.6 if j==4 else 1.15,true)
        if j%2==0: text("%.1f"%(scale*j/4.),p+Vector2(-.825,-.565)*r,13,CYAN)
    for n in 72:
        var a:=wrapf(deg_to_rad(n*5.-hdg),-PI,PI)
        if absf(a)>1.39: continue
        var u:=Vector2(sin(a),-cos(a))
        ln(p+u*156.,p+u*(166. if n%2==0 else 161.),WHITE,1.5)
        if n%6==0: text("%02d"%(n/2),p+u*178.,16)
    var course:=wrapf(s.course_to_strip()-s.hdg,-PI,PI)
    var aim:=p+Vector2(sin(course),-cos(course))*clampf(dist*156./scale,31.,154.)
    if absf(course)<1.58:
        ln(p,aim,GREEN if family else PINK,2.4)
        draw_rect(Rect2(aim-Vector2(5,5),Vector2(10,10)),WHITE,false,2.)
        text(s.trip.CODES[s.trip.route] if s.trip.active else "RW36",aim+Vector2(0,-14),14,CYAN)
    var sel:=wrapf(deg_to_rad(s.hdg_sel-hdg),-PI,PI)
    if absf(sel)<1.46:
        var ray:=Vector2.UP.rotated(sel)
        for i in range(3,15,2):
            ln(p+ray*i*10.,p+ray*(i+1)*10.,CYAN,1.4)
        var tip:=p+ray*157.
        tri(tip,tip+ray*11.+ray.orthogonal()*7.,tip+ray*11.-ray.orthogonal()*7.,CYAN)
    var mark:=GOLD if family else WHITE
    ln(p-Vector2(0,17),p+Vector2(0,13),mark,3.)
    ln(p-Vector2(13,2),p+Vector2(13,-2),mark,3.)
    ln(p-Vector2(6,-10),p+Vector2(6,10),mark,3.)
    text("GS %03d"%roundi(s.ground_speed*1.94384),Vector2(424,18),16,WHITE)
    text("HDG   %03d"%(roundi(hdg)%360),Vector2(540,18),17,GREEN)
    text("TAS %03d"%roundi(s.speed*1.94384),Vector2(656,18),16,WHITE)
    text(("RW36" if not s.trip.active else s.trip.CODES[s.trip.route])+"   /   %.1f NM"%dist,Vector2(540,278),17,CYAN)

func engines_page(s):
    var col:=GREEN if family else WHITE
    var caption:="ECAM" if family else "EICAS"
    text(caption+"    "+model,Vector2(900,16),16,WHITE)
    for j in 2:
        var y:=89. if j==0 else 176.
        var size:=minf(50.,125./engines)
        text("N1  %" if j==0 else "N2  %",Vector2(900,y-54.),13,CYAN)
        for i in engines:
            var x:=744.+(i+.5)*312./engines
            var q:=Vector2(x,y)
            var reading:float=100.*(s.shafts.n1[i] if j==0 else s.shafts.n2[i])
            var a:=PI+.01*reading*PI
            draw_arc(q,size,PI,TAU,38,PALE,2.,true)
            draw_arc(q,size,TAU-.125,TAU,6,Color("ff5156"),3.,true)
            for n in 6:
                var u:=Vector2.from_angle(PI+n*PI/5.)
                ln(q+u*(size-5),q+u*size,WHITE,1.6)
            if reading>0.:
                draw_arc(q,size-3.,PI,a,34,col,2.6,true)
            ln(q,q+Vector2.from_angle(a)*(size-1.),col,2.6)
            draw_rect(Rect2(x-28,y+3,56,23),Color("526d7e"),false,1.)
            text("%.1f"%reading,Vector2(x,y+14.),18,col)
    ln(Vector2(747,213),Vector2(1053,213),PALE,1.)
    text(("GEAR DN" if s.gear else "GEAR UP")+"      FLAPS  "+str(s.flap),Vector2(900,228),16,col)
    text(("FUEL   %d KG"%roundi(s.trip.fuel)) if s.trip.active else "GW    %.1f T      %.1f G"%[s.mass*.001,s.g_force],Vector2(900,252),16,WHITE)
    var state:String=s.shafts.state(0)
    if s.running and not s.shafts.ready: state="START"
    text(("PARK BRK     " if s.brakes else "")+"ENG  "+state,Vector2(900,276),15,GOLD if not s.running else GREEN)

func _draw():
    rect(0,0,1080,300,DARK)
    if sim==null or not sim.trip.battery: return
    primary(sim)
    navigation(sim)
    engines_page(sim)
