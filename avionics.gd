extends Control
# A single viewport drives the three physical instrument screens.
const WHITE=Color("e3eff5")
const CYAN=Color("4ce9ff")
const GREEN=Color("63ff8b")
const GOLD=Color("ffd861")
const PINK=Color("ff79fc")
const PALE=Color("879daa")
const DARK=Color("081018")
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
func _draw():
    draw_rect(Rect2(0,0,1080,300),Color("02060b"))
    if sim==null or not sim.trip.battery: return
    var s=sim
    var col:=GREEN if family else WHITE
    var angle:float=s.bank
    var off:=asin(clampf(s.pitch*2.65,-.896,.896))
    var p:=Vector2(180,148)
    var r:=111.
    draw_circle(p,r,Color("287ec8"))
    var arc:=PackedVector2Array()
    for j in 49: arc.append(p+Vector2.from_angle(angle+off+(PI-2.*off)*j/48.)*r)
    draw_colored_polygon(arc,Color("966331"))
    ln(arc[0],arc[48],WHITE,3.)
    for j in range(-5,6):
        if j==0: continue
        var q:=Vector2(0,sin(off)*r+j*17.).rotated(angle)
        var dx:=Vector2(30 if j%2==0 else 14,0).rotated(angle)
        if q.length()<91:
            ln(p+q-dx,p+q+dx)
            if j%2==0: text(abs(j)*5,p+q+dx*1.43,13)
    for j in range(-6,7):
        var unit:=Vector2.from_angle(-PI*.5+j*.13)
        ln(p+unit*102.,p+unit*110.,WHITE if j else GOLD,2.4)
    for d in [-1.,1.]:
        ln(p+Vector2(21*d,0),p+Vector2(62*d,0),GOLD,5.)
        ln(p+Vector2(21*d,0),p+Vector2(21*d,11),GOLD,5.)
        var x:float=p.x+139.*d
        draw_rect(Rect2(x-34,44,68,210),Color("304354"))
        for j in range(-3,4):
            var val:float=s.speed*1.94384+j*10. if d<0 else s.agl()*3.28084+j*100.
            if val<0: continue
            if j==0: draw_rect(Rect2(x-36,130,72,36),DARK)
            text(roundi(val),Vector2(x,p.y-j*31.),21 if j==0 else 15,GREEN if not j else WHITE)
    text("AP 1" if s.ap and family else ("CMD" if s.ap else "MAN"),Vector2(84,21),19,col)
    text("G/S" if s.ils else ("ALT" if s.ap else "FD"),Vector2(178,21),19,col)
    text("LOC" if s.ils else "HDG",Vector2(276,21),19,col)
    text("V/S   %+05d"%roundi(s.vz*196.85),Vector2(180,274),19,CYAN)
    p=Vector2(540,217)
    for d in [52.,105.,151.]:
        draw_arc(p,d,PI*1.044,PI*1.956,64,PALE,1.84,true)
    var hdg:=fposmod(rad_to_deg(s.hdg),360.)
    for n in range(72):
        var a:=wrapf(deg_to_rad(n*5.-hdg),-PI,PI)
        if absf(a)>1.37: continue
        var u:=Vector2(sin(a),-cos(a))
        ln(p+u*150.,p+u*(161. if n%2==0 else 156.))
        if n%6==0: text("%02d"%(n/2),p+u*133.,16)
    var course:=wrapf(s.course_to_strip()-s.hdg,-PI,PI)
    var aim:=p+Vector2(sin(course),-cos(course))*clampf(s.distance_nm()*8.,40.,136.)
    aim.y=minf(aim.y,245.)
    ln(p,aim,PINK,3.)
    draw_circle(aim,5.,GREEN)
    draw_colored_polygon(PackedVector2Array([p+Vector2(0,-16),p+Vector2(-10,9),p,p+Vector2(10,9)]),WHITE)
    text("TRK  %03d°"%roundi(hdg),Vector2(540,29),23,GREEN)
    text(("RW36" if not s.trip.active else s.trip.CODES[s.trip.route])+"    %.1f NM"%s.distance_nm(),Vector2(540,273),20,CYAN)
    text(("ECAM   " if family else "EICAS   ")+model,Vector2(900,23),18,WHITE)
    for i in engines:
        var x:=744.+(i+.5)*312./engines
        var radius:=minf(58.,137./engines)
        var q:=Vector2(x,124)
        var n1:float=0. if not s.running and s.power<.001 else 16.+s.power*83.
        draw_arc(q,radius,PI,TAU,41,PALE,3.,true)
        draw_arc(q,radius,PI,PI+n1*.01*PI,41,col,5.,true)
        ln(q,q+Vector2.from_angle(PI+n1*.01*PI)*radius,col,3.)
        text("N1 "+str(i+1),q-Vector2(0,radius+15.),15,CYAN)
        text("%.1f"%n1,q+Vector2(0,14.),21,GREEN)
    text(("GEAR  DN" if s.gear else "GEAR  UP")+"     FLAPS  "+str(s.flap),Vector2(900,176),18,col)
    text("GW    %.1f T       %.1f G"%[s.mass*.001,s.g_force],Vector2(900,211),19,WHITE)
    text(("FUEL    %d KG"%roundi(s.trip.fuel)) if s.trip.active else ("SPD BRK" if s.spoilers else "SPEED   %d KT"%roundi(s.ground_speed*1.94384)),Vector2(900,242),17,CYAN)
    text("ENG NORMAL" if s.running else ("APU ON" if s.trip.apu else "ENG OFF"),Vector2(900,273),18,GREEN if s.running else GOLD)
