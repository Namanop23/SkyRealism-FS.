extends Node2D
# A single live texture atlas for the glass displays and illuminated bezels.
const W := Color("f1f9ff")
const G := Color("5eff8a")
const C := Color("3ad6ff")
const A := Color("ffc967")
const V := Color("ff66f3")
const Y := Color("ffda34")
const BG := Color("03090f")
const TAPE := Color("384958")
var sim
var font:Font
var boeing:=false

func rect(x,y,w,h,col):
    draw_rect(Rect2(x,y,w,h),col)

func bar(x,y,a,b,col=W,t=2.):
    draw_line(Vector2(x,y),Vector2(a,b),col,t,true)

func txt(value,x:float,y:float,px:=19,col:=W):
    var st:=str(value)
    var w:=font.get_string_size(st,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
    draw_string(font,Vector2(roundf(x-w*.5),roundf(y+px*.34)),st,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func polar(p:Vector2,r:float,a:float)->Vector2:
    return p+Vector2(sin(a),-cos(a))*r

func _draw():
    if sim==null: return
    font=ThemeDB.fallback_font
    draw_rect(Rect2(0,0,1152,768),BG)
    if sim.gate_mode and not sim.running and sim.gate_stage in [0,1,8]: return
    primary()
    draw_set_transform(Vector2(384,0))
    navigation()
    draw_set_transform(Vector2(768,0))
    engines()
    draw_set_transform(Vector2(0,384))
    system_page()
    draw_set_transform(Vector2(384,384))
    fms()
    draw_set_transform(Vector2(0,640))
    control_panel()

func primary():
    var bank:float=-sim.bank
    var pitch:float=clampf(rad_to_deg(sim.pitch)*4.45,-98.,98.)
    var p:=Vector2(181,193)
    draw_circle(p,111,Color("277ed0"),true,-1,true)
    var poly:=PackedVector2Array()
    var a:=asin(pitch/111.)
    for j in 65: poly.append(p+Vector2.from_angle(bank+a+(PI-2.*a)*j/64.)*111.)
    draw_colored_polygon(poly,Color("ad5d29"))
    draw_line(poly[0],poly[64],W,2.5,true)
    for j in range(-10,11):
        if j==0:continue
        var dy:=pitch-22.25*j
        if absf(dy)>93.: continue
        var half:=29. if j%2==0 else 13.
        var offset:=p+Vector2(0,dy).rotated(bank)
        var side:=Vector2(half,0).rotated(bank)
        draw_line(offset-side,offset+side,W,1.8,true)
        if j%2==0:
            for signum in [-1,1]:
                var pos:Vector2=offset+side*1.52*signum
                txt(absi(j*5),pos.x,pos.y,14)
    for d in [-45,-30,-20,-10,0,10,20,30,45]:
        draw_line(polar(p,113,deg_to_rad(d)),polar(p,125 if d%30==0 else 120,deg_to_rad(d)),W,2,true)
    var pt:=polar(p,108,bank)
    draw_colored_polygon(PackedVector2Array([pt,pt+Vector2(-6,12),pt+Vector2(6,12)]),Y)
    if sim.ap:
        bar(122,193,240,193,G,3)
        bar(181,141,181,246,G,3)
    for side in [-1,1]:
        bar(181+side*18,193,181+side*76,193,BG,9)
        bar(181+side*18,193,181+side*18,207,BG,9)
        bar(181+side*18,193,181+side*76,193,Y,4)
        bar(181+side*18,193,181+side*18,207,Y,4)
    rect(177,189,8,8,Y)
    for k in 2:
        var x:=3 if k==0 else 293
        rect(x,75,65,233,TAPE)
        var step:=10. if k==0 else 100.
        var reading:float=(sim.speed*1.94384 if k==0 else sim.agl()*3.28084)
        for i in range(-5,6):
            var v:=floorf(reading/step)+i
            var y:=193.-(v-reading/step)*26.
            if v<0 or y<78. or y>302.: continue
            var edge:=x+65 if k==0 else x
            bar(edge,y,edge+(-9 if k==0 else 9),y)
            if int(v)%2==0:txt(int(v*step),x+(29 if k==0 else 37),y,16)
        rect(x-1,175,67,36,Y)
        rect(x+1,177,63,32,BG)
        txt(roundi(reading),x+33,193,22,G)
        txt(roundi(sim.spd_sel if k==0 else sim.alt_sel),x+32,59,19,C)
    bar(369,85,369,302,TAPE,14)
    for i in range(-3,4): bar(361,193+i*31,375,193+i*31,W,2)
    bar(362,193.-clampf(sim.vz*6.,-92.,92.),381,193,G,4)
    rect(74,324,213,39,TAPE)
    var hdg:float=fposmod(rad_to_deg(sim.hdg),360.)
    for n in range(-3,4):
        var u:=floorf(hdg/5.)+n
        var x:=181.+(u-hdg/5.)*33.
        if x<81 or x>282:continue
        bar(x,324,x,332)
        if int(u)%2==0:txt("%02d"%posmod(int(u/2.),36),x,348,17)
    bar(181,313,181,352,Y,3)
    txt("QNH 1013",334,347,16,C)
    txt("GS %03d"%roundi(sim.ground_speed*1.944),36,346,16)
    for x in [83,177,270,323]:bar(x,5,x,42,TAPE)
    txt("THR" if sim.running else "IDLE",40,17,19,G)
    txt("G/S" if sim.ils else ("ALT" if sim.ap else "MAN"),130,17,19,G)
    txt("LOC" if sim.ils else ("HDG" if sim.ap else "TRK"),223,17,19,G)
    txt("AP 1" if sim.ap else "FD",353,17,17)
    txt("A/THR" if sim.ap else "",352,36,13,C)
    if sim.stall:txt("STALL",181,233,25,Color.RED)

func navigation():
    var p:=Vector2(192,290)
    var heading:float=fposmod(rad_to_deg(sim.hdg),360.)
    for n in [55,110,165,220]:
        draw_arc(p,n,PI*1.20,PI*1.80,64,W if n==220 else Color("51848e"),1.45,true)
    for d in range(-11,12):
        var tick:=floorf(heading/5.)+d
        var angle:=deg_to_rad(tick*5.-heading)
        if absf(angle)>.91:continue
        draw_line(polar(p,210 if int(tick)%2==0 else 215,angle),polar(p,220,angle),W,2,true)
        if int(tick)%2==0:
            var pt:=polar(p,238,angle)
            txt("%02d"%posmod(int(tick/2.),36),pt.x,pt.y,17)
    var aim:float=wrapf(sim.course_to_strip()-sim.hdg,-PI,PI)
    var dest:=polar(p,clampf(sim.distance_nm()*22.,22.,204.),clampf(aim,-1.1,1.1))
    bar(192,290,192,78,Color("688394"),1.5)
    draw_line(p,dest,G,3,true)
    draw_arc(dest,8,0,TAU,4,V,2,true)
    txt("RW36",clampf(dest.x+32,34.,350.),dest.y-13,17,V)
    bar(192,269,192,313,Y,4)
    bar(173,290,211,290,Y,4)
    bar(184,306,200,306,Y,4)
    bar(192,60,192,80,Y,4)
    txt("GS %03d  TAS %03d"%[roundi(sim.ground_speed*1.944),roundi(sim.speed*1.944)],90,19,18)
    txt("RW36",334,19,19,G)
    txt("%.1f NM"%sim.distance_nm(),336,43,17,C)
    txt("%03d°"%int(heading),192,34,19,G)
    txt("VOR 1",40,339,16,C)
    txt("SMBY",40,363,18)
    txt("ARC 10",192,359,16,C)
    txt("ILS 36" if sim.ils else "VOR 2",340,339,16,C)
    txt("%03d°"%int(sim.hdg_sel),341,363,18)

func gauge(x:int,y:int,v:float,val:String):
    var p:=Vector2(x,y)
    draw_arc(p,54,-PI,.05,40,W,2.6,true)
    draw_arc(p,54,-.17,.05,10,Color("ff4647"),5.,true)
    for n in 6:
        var angle:float=PI*(n/5.-.5)
        draw_line(polar(p,47,angle),polar(p,53,angle),W,2,true)
    draw_line(p,polar(p,48,PI*(v-.5)),G,3.5,true)
    rect(x-12,y-20,72,29,TAPE)
    rect(x-10,y-18,68,25,BG)
    txt(val,x+24,y-6,21,G)

func engines():
    txt("ENG" if boeing else "CLB",53,19,19,G)
    txt("N1 LIMIT",196,19,15)
    txt("96.0 %",330,19,21,C)
    var n:float=(.04+sim.power*.96) if sim.running else 0.
    for x in [84,295]:
        gauge(x,105,n,"%.1f"%(n*100.))
        gauge(x,192,n,"%.0f"%((320.+n*510.) if sim.running else 0.))
        txt("%.1f"%(n*98.),x,228,22,G)
    txt("N1",192,70,22)
    txt("%",192,95,19,C)
    txt("EGT",192,161,20)
    txt("°C",192,185,18,C)
    txt("N2 %",192,228,18,C)
    bar(15,253,370,253,TAPE)
    txt("GW  %d KG"%int(sim.mass),94,278,18)
    txt("FLAPS  %s"%["0","1","2","FULL"][sim.flap],296,278,18,C)
    bar(192,308,192,370,TAPE)
    txt("SPEED BRK" if sim.spoilers else ("ENG NORMAL" if sim.running else "ENG OFF"),92,322,18,A if sim.spoilers else G)
    txt("PARK BRK" if sim.brakes else "LIGHTS "+("ON" if sim.lights else "OFF"),92,353,18,G)
    txt("GEAR  "+("DOWN" if sim.gear else "UP"),282,320,18,G)
    txt("REV" if sim.reverse else ("TCAS   TA/RA" if sim.running else ""),286,353,16,C)

func system_page():
    txt("WHEEL",192,27,24)
    bar(147,44,237,44)
    for n in [68,192,316]:
        var y:=77 if n==192 else 140
        for d in [-1,1]:
            var center:=Vector2(n+19*d,y)
            draw_arc(center,17,0,TAU,24,W,3,true)
            draw_circle(center,8,G if sim.legs>.95 else (BG if sim.legs<.02 else A))
        txt("DOWN" if sim.gear else "UP",n,y+35,18,G)
    txt("BRAKES  "+("ON" if sim.brakes else "OFF"),192,206,18,C)
    txt("GW  %d KG"%int(sim.mass),192,237,18,G)

func fms():
    txt("FROM    F-PLN     UTC",192,20,21)
    for n in 4:
        txt(["SMBY","RW36","DIST","SPD / ALT"][n],88,64+47*n,22,G)
        txt(["MERIDIAN","360°","%.1f NM"%sim.distance_nm(),"%03d / %05d"%[sim.spd_sel,sim.alt_sel]][n],276,64+47*n,22,C)
    txt("< PERF                  PROG >",192,236,19,W)

func control_panel():
    for i in 4:
        var x:=144+i*288
        txt(["SPD","HDG","ALT","V/S"][i],x,23,29,W)
        txt(["%03d"%sim.spd_sel,"%03d"%sim.hdg_sel,"%05d"%sim.alt_sel,"%+04d"%roundi(sim.vz*196.85)][i],x,81,64,A)

