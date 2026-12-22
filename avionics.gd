extends Control
# A single render pass feeds captain, first officer, standby and pedestal glass.
const WHITE=Color("eef5ff")
const CYAN=Color("52e7ff")
const GREEN=Color("4bfc7d")
const GOLD=Color("ffd55a")
const PINK=Color("ff64fb")
const PALE=Color("8eabbc")
const DARK=Color("03070c")
const TAPE=Color("35414e")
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
func square(p:Vector2,w:float,h:float,c:Color,edge:=false):
    draw_rect(Rect2(p-Vector2(w,h)*.5,Vector2(w,h)),c,not edge,2. if edge else -1.)
func diamond(p,c,r:=6.):
    var u:=Vector2(r,0.)
    var v:=Vector2(0.,r*1.3)
    draw_colored_polygon(PackedVector2Array([p-u,p-v,p+u,p+v]),c)
func instrument(center:Vector2,r:float,small:=false):
    var a:float=sim.bank
    var off:=asin(clampf(sim.pitch*2.58,-.946,.946))
    draw_circle(center,r,Color("2187d2") if family else Color("1976c7"))
    var ground:=PackedVector2Array()
    for j in 61: ground.append(center+Vector2.from_angle(a+off+(PI-2.*off)*j/60.)*r)
    draw_colored_polygon(ground,Color("a26029") if family else Color("945327"))
    ln(ground[0],ground[60],WHITE,2.7)
    for j in range(-14,15):
        if j==0: continue
        var q:=Vector2(0.,r*(sin(off)+j*.111)).rotated(a)
        var mark:=j%4==0
        var d:float=31. if mark else (16. if j%2==0 else 8.)
        var dx:=Vector2(d,0.).rotated(a)
        if q.length()>r*.796: continue
        ln(center+q-dx,center+q+dx,WHITE,2.45)
        if mark and not small:
            for sign_x in [-1.,1.]: text(abs(j)*2.5,center+q+dx*1.539*sign_x,14)
    for deg in [-60,-45,-30,-20,-10,0,10,20,30,45,60]:
        var unit:=Vector2.UP.rotated(deg_to_rad(deg))
        ln(center+unit*r*.92,center+unit*r*(1.054 if deg%30==0 else 1.003),WHITE,2.5)
    var bug:=center+Vector2.UP.rotated(a)*r*.85
    diamond(bug,GOLD,4.6)
    var ink:=GOLD if family else WHITE
    for d in [-1.,1.]:
        var elbow:=center+Vector2(29*d,0.)
        for width in [8.,3.6]:
            var c:=DARK if width>5. else ink
            ln(elbow,center+Vector2(r*.731*d,0.),c,width)
            ln(elbow,elbow+Vector2(0.,12.),c,width)
    square(center,9.,9.,ink,true)
    if sim.ap and not small:
        var dev:=clampf(wrapf(deg_to_rad(sim.hdg_sel)-sim.hdg,-PI,PI)*160.,-51.,51.)
        var slope:float=sim.agl()-(sim.pos.z-1260.)*.0524
        var err:=clampf(slope*.91 if sim.ils else (sim.agl()*3.28084-sim.alt_sel)*.04,-60.,60.)
        var fd:=GREEN if family else PINK
        ln(center+Vector2(dev,-58),center+Vector2(dev,58),fd,3.1)
        ln(center+Vector2(-59,err),center+Vector2(59,err),fd,3.1)

func primary(s,hdg:float):
    var alt:float=s.agl()*3.28084
    var ias:float=s.speed*1.94384
    var vs:float=s.vz*196.85
    var col:=GREEN if family else WHITE
    var bands:=[("SPEED" if s.ap else ("THR" if s.running else "OFF")),("G/S" if s.ils else ("ALT" if s.ap else "PITCH")),("LOC" if s.ils else ("HDG" if s.ap else "ROLL")),("AP 1" if family else "CMD") if s.ap else "MAN"]
    for i in 4:
        var x:=54.+i*103.
        text(bands[i],Vector2(x,18),19,col)
        if i<3: ln(Vector2(x+52,5),Vector2(x+52,45),PALE,1.4)
    ln(Vector2(6,46),Vector2(410,46),PALE,1.5)
    if s.ap: text("1 FD 2" if family else "F/D",Vector2(363,36),14,WHITE)
    if s.ils: text("CAT  1",Vector2(152,36),14,WHITE)
    instrument(Vector2(193,184),110.)
    for i in 2:
        var x:float=42 if i==0 else 345
        var value:float=ias if i==0 else alt
        var step:=10 if i==0 else 100
        var tick:float=27.5 if i==0 else 23.
        var sign_x:=1 if i==0 else -1
        square(Vector2(x,187),65,233,TAPE)
        var edge:float=x+sign_x*32.
        ln(Vector2(edge,70),Vector2(edge,304))
        var slot:int=floori(value/step)
        for j in range(slot-5,slot+7):
            var yy:=187.-(j-value/step)*tick
            if j<0 or yy<74 or yy>300: continue
            ln(Vector2(edge,yy),Vector2(edge-sign_x*11,yy),WHITE,2.5)
            if j%2==0: text(j*step,Vector2(x-sign_x*4,yy),17)
        var target:float=s.spd_sel if i==0 else s.alt_sel
        var color:=CYAN if family else PINK
        text(roundi(target),Vector2(x,59),19,color)
        diamond(Vector2(edge,clampf(187.-(target-value)/step*tick,73.,301.)),color,6.)
        square(Vector2(x,187),76,36,DARK)
        square(Vector2(x,187),76,36,GOLD if family else WHITE,true)
        text(roundi(value),Vector2(x,187),23,GREEN if i==1 and family else WHITE)
    square(Vector2(397,187),22,225,TAPE)
    for k in range(-3,4):
        ln(Vector2(386,187-k*31),Vector2(395,187-k*31))
    ln(Vector2(408,187),Vector2(386,187-clampf(vs*.031,-108.,108.)),GREEN,3.8)
    if s.ils:
        for j in range(-2,3):
            draw_circle(Vector2(193+j*31,303),3.4,WHITE,false,1.8)
            draw_circle(Vector2(306,187+j*39),3.4,WHITE,false,1.8)
        diamond(Vector2(193+clampf(-s.pos.x,-63.,63.),303),PINK)
        diamond(Vector2(306,187+clampf((s.agl()-(s.pos.z-1260.)*.0524)*1.2,-78.,78.)),PINK)
    square(Vector2(194,337),220,41,TAPE)
    for i in range(-4,5):
        var head:=floori(hdg/5.)*5+i*5
        var tx:=194.+(head-hdg)*5.6
        if tx<92 or tx>296: continue
        ln(Vector2(tx,317),Vector2(tx,327))
        if head%10==0: text("%02d"%int(posmod(head,360)/10.),Vector2(tx,342),17)
    ln(Vector2(194,314),Vector2(194,337),GOLD,4.)
    text("%03d°"%roundi(hdg),Vector2(194,370),18,col)
    text("V/S",Vector2(40,331),16,CYAN)
    text("%+d"%roundi(vs),Vector2(40,355),17,GREEN)
    text("QNH",Vector2(354,331),16,CYAN)
    text("1013",Vector2(354,355),19,GREEN)
    if s.stall: text("STALL",Vector2(193,254),23,Color("ff4745"))

func navigation(s,hdg:float,target:String):
    var p:=Vector2(624,296)
    var speed:float=s.ground_speed*1.944
    var course:=wrapf(s.course_to_strip()-s.hdg,-PI,PI)
    var dist:float=s.distance_nm()
    var scale:float=10. if dist<9. else (40. if dist<38. else 80.)
    text("GS %03d"%roundi(speed),Vector2(470,18),18)
    text("TAS %03d"%roundi(s.speed*1.944),Vector2(476,42),17)
    text("%03d°"%roundi(hdg),Vector2(624,22),21,GREEN)
    square(Vector2(624,22),73,32,WHITE,true)
    text(target,Vector2(774,18),19,GREEN)
    text("%.1f NM"%dist,Vector2(771,42),17)
    for j in range(1,5):
        var radius:=j*47.
        if j==4: draw_arc(p,radius,-PI,0,100,WHITE,2.3,true)
        else:
            for n in 28: draw_arc(p,radius,-PI+n*PI/28.,-PI+(n+.62)*PI/28.,4,PALE,1.53,true)
            text("%.1f"%(scale*j*.25),p+Vector2.RIGHT.rotated(-.47)*radius,14,CYAN)
    for n in range(72):
        var a:=wrapf(deg_to_rad(n*5.-hdg),-PI,PI)
        if absf(a)>1.53: continue
        var u:=Vector2(sin(a),-cos(a))
        ln(p+u*177.,p+u*(193. if n%2==0 else 184.),WHITE,2.3)
        if n%6==0 and absf(a)<1.34: text("%02d"%roundi(n*.5),p+u*211.,18)
    var bug:=wrapf(deg_to_rad(s.hdg_sel-hdg),-PI,PI)
    if absf(bug)<1.5: diamond(p+Vector2.UP.rotated(bug)*187.,CYAN if family else PINK)
    var aim:=p+Vector2(sin(course),-cos(course))*clampf(dist*183./scale,24.,181.)
    aim.y=minf(aim.y,325.)
    var line_color:=GREEN if family else PINK
    if cos(course)>.0:
        ln(p,aim,line_color,3.3)
        diamond(aim,WHITE,5.)
        text(target,aim+Vector2(0,-19),15,line_color)
    else:
        ln(p,aim,PALE)
        diamond(aim,CYAN)
    for pair in [[Vector2(0,-24),Vector2(0,17)],[Vector2(-20,-5),Vector2(20,-5)],[Vector2(-8,13),Vector2(8,13)]]:
        ln(p+pair[0],p+pair[1],GOLD if family else WHITE,4.)
    ln(Vector2(428,339),Vector2(818,339),PALE,1.3)
    text("WIND   %02d KT"%roundi(s.wind.length()*1.944),Vector2(498,361),16,CYAN)
    text("%d NM"%int(scale),Vector2(626,361),16)
    text("ILS 36" if s.ils else "NAV",Vector2(766,361),17,GREEN)

func engine_page(s):
    var used:float=s.trip.fuel_used
    var ink:=GREEN if family else WHITE
    var fuel:="FOB   %d KG"%roundi(s.trip.fuel) if s.trip.active else ("GW   %.1f T"%(s.mass*.001))
    text(fuel,Vector2(936,21),18)
    text("REV" if s.reverse else ("TOGA" if s.gas>.92 else ("IDLE" if s.gas<.08 else "THR")),Vector2(1176,21),20,ink)
    var radius:=minf(65.,165./engines)
    for j in 2:
        text(["N1    %","N2    %"][j],Vector2(1040,46+118*j),17,CYAN)
        for i in engines:
            var q:=Vector2(847.+(i+.5)*386./engines,119.+j*118)
            var v:float=s.shafts.n1[i] if j==0 else s.shafts.n2[i]
            draw_arc(q,radius,PI,TAU,48,WHITE,3.,true)
            draw_arc(q,radius,TAU-.132,TAU,5,Color("ff533d"),4.,true)
            for k in 6:
                var d:=Vector2.from_angle(PI+PI*k/5.)
                ln(q+d*radius,q+d*(radius-7.),WHITE,2.5)
            ln(q,q+Vector2.from_angle(PI+v*PI)*radius,ink,3.6)
            square(q+Vector2(0,12),71,29,DARK)
            square(q+Vector2(0,12),71,29,PALE,true)
            text("%04.1f"%(v*100.),q+Vector2(0,12),21,ink)
    ln(Vector2(843,278),Vector2(1237,278),PALE)
    ln(Vector2(1042,282),Vector2(1042,373),PALE)
    text(("ENG NORM" if s.shafts.ready else "ENG START") if s.running else ("APU ON" if s.trip.apu else "ENG OFF"),Vector2(939,297),19,GREEN if s.running else GOLD)
    text("PARK BRK" if s.brakes else ("SPEED BRK" if s.spoilers else "FLAPS   "+str(s.flap)),Vector2(939,326),17,GREEN)
    text("GEAR DOWN" if s.gear else "GEAR UP",Vector2(939,355),17,GREEN if s.gear else WHITE)
    text(model,Vector2(1137,298),16,CYAN)
    text("GW  %.1f T"%(s.mass*.001) if s.trip.active else "%.2f G"%s.g_force,Vector2(1137,326),17)
    text("USED  %d KG"%roundi(used) if s.trip.active else "THR  %d%%"%roundi(s.gas*100.),Vector2(1137,355),16,CYAN)

func _draw():
    draw_rect(Rect2(Vector2.ZERO,size),DARK)
    if sim==null or not sim.trip.battery: return
    var hdg:=fposmod(rad_to_deg(sim.hdg),360.)
    var dest:String=sim.trip.CODES[sim.trip.route] if sim.trip.active else "RW36"
    primary(sim,hdg)
    navigation(sim,hdg,dest)
    engine_page(sim)
    instrument(Vector2(1341,91),71.,true)
    text("F-PLN     SKY 023",Vector2(1376,206),17)
    text("TO                    "+dest,Vector2(1376,235),17,GREEN)
    text("DIST          %.1f NM"%sim.distance_nm(),Vector2(1376,261),17,GREEN)
    text("SPD                 %03d"%roundi(sim.speed*1.944),Vector2(1376,288),17,CYAN)
    text("ALT              %05d"%roundi(sim.agl()*3.28084),Vector2(1376,315),17,CYAN)
