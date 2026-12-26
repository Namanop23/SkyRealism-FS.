extends RefCounted
const Fleet=preload("res://jet.gd")
const KT:=1.943844
const FT:=3.28084
const G:=9.81
const WEATHERS:=["Clear","Clouds","Rain","Storm","Fog","Snow"]
const STARTS:=["Takeoff","Final approach","Cruise","Gate departure"]
const VIEWS:=["Chase","Cockpit","Left wing","Right wing","Orbit","Fly-by"]
const STATES:=["Ready","Takeoff roll","Climb","Flying","On final","Rollout","Parked"]
const GATE_STAGES:=["Boarding","Ready for pushback","Pushback","Taxi to runway","Hold short","Cleared for takeoff","Airborne","Taxi to gate","At gate"]
var kind:=0
var mass:=1.0
var area:=1.0
var thrust:=1.0
var height:=3.0
# Airframe aerodynamics, derived from the real span and wing area in the fleet table.
var span:=36.0
var aspect:=10.0
var oswald:=.8
var cl_alpha:=5.2
var cl_max:=1.43
# Propulsion spool and fuel state.
var spool_up:=.63
var spool_down:=.92
var fuel_kg:=0.0
var fuel_capacity:=1.0
var mass_dry:=1.0
var burn_rate:=.4
var fuel_flow:=0.0
var ground_effect:=0.0
var pos:=Vector3.ZERO
var bank:=0.0
var pitch:=0.0
var hdg:=0.0
var roll_rate:=0.0
var speed:=0.0
var ground_speed:=0.0
var vz:=0.0
var aoa:=0.0
var g_force:=1.0
var stick:=Vector2.ZERO
var yaw:=0.0
var gas:=0.0
var power:=0.0
var brakes:=false
var reverse:=false
var gear:=true
var running:=true
var lights:=true
var beacon:=true
var wipers:=false
var legs:=1.0
var flap:=1
var flap_amount:=.3333
var spoilers:=false
var spoiler_amount:=0.0
var ground:=true
var status:=0
var failed:=""
var score:=-1
var sink:=0.0
var time:=0.0
var airborne_time:=0.0
var stall:=false
var notice:=""
var notice_time:=0.
var weather:=0
var hour:=17.35
var wind:=Vector3.ZERO
var wind_limit:=[3.0,5.0,6.4,11.8,1.5,4.0]
var day_rate:=1
var auto_weather:=false
var next_weather:=90.
var ap:=false
var ils:=false
var alt_sel:=2200.0
var hdg_sel:=0.0
var spd_sel:=185.0
var total_distance:=0.0
var camera:=0
var pitch_trim:=0.0
var actions:Array=[]
var approach_speed:=73.
var auto_roll:=false
var cleared:=false
var landed_time:=0.
var view_shake:=0.
var last_call:=1e6
var gate_mode:=false
var gate_stage:=0
var boarding:=0.0
var baggage:=0.0
var services_fast:=false
var pushback_t:=0.0
var taxi_path:Array=[]
var gate_complete:=false
var cruise_speed:=240.0

func configure(k:int,mode:int,w:int,clock:float,wh:float):
    var data:Array=Fleet.FLEET[k]
    kind=k
    height=wh+.13
    mass=data[5]
    area=data[6]
    thrust=data[7]*1000.
    cruise_speed=float(data[10]) if data.size()>10 else 240.
    weather=w
    hour=clock
    # Real span and area give the aspect ratio, which sets the lift slope and the
    # induced drag. A380 and 747 therefore fly like low-aspect-ratio aircraft and
    # the A320, 737 and 787 keep their higher-span efficiency.
    span=data[2]
    aspect=span*span/area
    oswald=.8
    cl_alpha=TAU*aspect/(2.+sqrt(aspect*aspect+4.))
    cl_max=1.43
    # Larger fans accelerate more slowly, so spool time follows engine radius.
    spool_up=clampf(.63*pow(1.16/data[4],.55),.38,.72)
    spool_down=spool_up*1.46
    # Fuel load starts at 60 per cent of tankage, so the configured mass is the
    # ramp mass and burning fuel lightens the aircraft as it flies.
    fuel_capacity=mass*.2
    fuel_kg=fuel_capacity*.6
    mass_dry=mass-fuel_kg
    burn_rate=fuel_capacity/(6.*3600.)
    approach_speed=sqrt(2.*mass*G/(1.225*area*1.616))
    if mode==3:
        gate_mode=true
        gate_stage=0
        boarding=0.
        baggage=0.
        services_fast=false
        pos=Vector3(-285,height,0)
        hdg=-PI*.5
        speed=0.
        gas=0.
        power=0.
        running=false
        lights=false
        beacon=false
        brakes=true
        flap=0
        flap_amount=0.
        gear=true
        legs=1.
        camera=4
        actions.append("boarding")
        actions.append("cabin_board")
        tell("Gate A01 • Boarding and baggage loading",8.)
    elif mode==0:
        pos=Vector3(0,height,1500)
        power=.065
        actions.append("delivery")
    elif mode==1:
        pos=Vector3(0,height+220,5440)
        speed=approach_speed
        vz=-3.69
        status=4
        ground=false
        pitch=.031
        gas=.39
        power=gas
        flap=3
        flap_amount=1.
        airborne_time=8.
        cleared=true
        actions.append("cleared")
        engage(true)
    else:
        pos=Vector3(1150,height+685,3600)
        hdg=deg_to_rad(-12)
        speed=144.
        gas=.29
        power=.29
        status=3
        ground=false
        gear=false
        legs=0.
        flap=0
        flap_amount=0.
        airborne_time=20.
        actions.append("depart")
        engage(false)

func tell(message:String,duration:=3.):
    notice=message
    notice_time=duration

func agl() -> float:
    return maxf(0.,pos.y-height)

func on_strip() -> bool:
    return absf(pos.x)<34 and absf(pos.z)<1650

func distance_nm() -> float:
    return Vector2(pos.x,pos.z-1650).length()/1852.

func course_to_strip() -> float:
    return atan2(-pos.x,pos.z-1270.)

func final_cone() -> bool:
    return pos.z>1230 and pos.z<13200 and absf(pos.x)<maxf(130,(pos.z-1230)*.32) and absf(wrapf(hdg,-PI,PI))<.62

func engage(approach:bool):
    if ground:
        tell("Autopilot available after liftoff")
        return
    if approach and not final_cone():
        tell("Line up south of runway 36 for auto land")
        return
    ap=true
    ils=approach
    if ils:
        spd_sel=round(approach_speed*KT)
        hdg_sel=0
        gear=true
        flap=3
        spoilers=false
        tell("Auto land engaged   /   Move the stick for manual flight")
    else:
        hdg_sel=fposmod(round(rad_to_deg(hdg)),360)
        alt_sel=maxf(500,round(agl()*FT/100)*100)
        spd_sel=clampf(round(speed*KT),175,325)
        tell("Holding altitude, speed and heading")

func manual():
    if ap:
        ap=false
        ils=false
        tell("Manual control",1.5)

func go_around():
    if ground: return
    engage(false)
    spd_sel=188
    hdg_sel=0
    alt_sel=2200
    spoilers=false
    gas=1.
    flap=1
    cleared=false
    actions.append("missed")

func cycle_gear():
    if ground or agl()<1.0: tell("Gear locked on the ground")
    elif not gear and speed*KT>265: tell("Slow below 265 kt to extend gear")
    else:
        manual()
        gear=not gear

func cycle_flap():
    manual()
    flap=(flap+1)%4
    if speed*KT>255 and flap>0:
        flap=0
        tell("Slow down before extending flaps")

func change_weather(w:int):
    weather=w
    next_weather=time+90.

func touchdown():
    var was_auto:=ils
    auto_roll=was_auto
    ground=true
    sink=maxf(0.,-vz)*FT*60
    status=5
    landed_time=time
    ap=false
    ils=false
    if not on_strip(): failed="Touchdown outside the runway"
    elif legs<.97: failed="Landing gear was up"
    elif sink>960 or absf(bank)>.213 or absf(pitch)>.238: failed="Hard landing"
    elif absf(wrapf(hdg,-PI,PI))>.45 and absf(wrapf(hdg+PI,-PI,PI))>.45: failed="Aircraft crossed the runway"
    else:
        score=clampi(roundi(100.-maxf(sink-100.,0.)*.062-absf(pos.x)*1.14-absf(bank)*74.),0,100)
        gas=0
        spoilers=true
        reverse=was_auto
        brakes=was_auto
        view_shake=.15+sink/1300.
        tell("Touchdown   •   %d ft/min   •   %d / 100"%[sink,score],6.)
        actions.append("landed")
        actions.append("cabin_landed")
    vz=0.

func physics(dt:float):
    if failed!="": return
    time+=dt
    hour=fposmod(hour+dt*float([0.,1.,60.,360.][day_rate])/3600.,24.)
    if auto_weather and time>=next_weather:
        change_weather([1,2,3,4,5,0][weather])
        actions.append(["wind","cloud","rain","storm","mist","snow"][weather])
    notice_time=maxf(0.,notice_time-dt)
    view_shake=move_toward(view_shake,0.,dt)
    var target_wind:=Vector3((.69+.12*sin(time*.149))*float(wind_limit[weather]),0.,.65*float(wind_limit[weather]))
    wind=wind.lerp(target_wind,1.-exp(-dt*.78))
    if gate_mode and ground and gate_stage in [0,1,2,7,8]:
        gate_ground(dt)
        return
    var turbulence:float=[.015,.205,.503,1.45,.03,.428][weather]
    var gust:=turbulence*(sin(time*1.81)+.61*sin(time*3.83)+.23*cos(time*7.74))
    var alpha:=clampf(agl()/16.,0.,1.)
    var hdg_err:=wrapf(deg_to_rad(hdg_sel)-hdg,-PI,PI)
    var v_cmd:=0.0
    var pitch_input:=stick.y
    var roll_input:=stick.x
    if absf(pitch_input)>.064 or absf(roll_input)>.064 or absf(yaw)>.12: manual()
    if ap:
        if ils:
            var aim:=maxf(0.,(pos.z-1260.)*.0524)
            alt_sel=round(aim*FT)
            var glide:=speed*.0524
            v_cmd=clampf((aim-agl())*.48-glide,-7.,6.)
            if agl()<12.: v_cmd=-clampf(.45+agl()*.265,.46,3.85)
            var cross:=clampf(-pos.x*.18-wind.x*minf(1.,agl()/10.),-29.,29.)
            hdg_err=wrapf(asin(clampf(cross/maxf(30.,speed),-.42,.42))-hdg,-PI,PI)
            if agl()<10.: hdg=lerp_angle(hdg,0.,dt*1.25)
        else:
            v_cmd=clampf((alt_sel/FT-agl())*.18,-12.,13.)
        var auto_bank:=clampf(hdg_err*2.18,-.46,.46)
        if ils and agl()<9.: auto_bank=0.
        roll_input=auto_bank/.91
        var baseline:=.222+.17*flap_amount+.059*legs+v_cmd*.026
        gas=clampf(baseline+(spd_sel/KT-speed)*.09,0.,1.)
        if ils and agl()<6.: gas=0.
    if not running:
        gas=0.
        reverse=false
    var engine_target:=maxf(.04,gas) if running else 0.
    power=lerpf(power,engine_target,1.-exp(-dt*(spool_up if gas>power else spool_down)))
    # Fuel burn: flow rises with thrust, and the airframe mass falls as fuel is used.
    fuel_flow=burn_rate*(.45+.55*power) if running else 0.
    fuel_kg=maxf(0.,fuel_kg-fuel_flow*dt)
    mass=mass_dry+fuel_kg
    approach_speed=sqrt(2.*mass*G/(1.225*area*1.616))
    # Ground effect: within about one span of the surface the wing sees less
    # induced downwash, so induced drag falls and lift rises slightly.
    # Induced-drag ratio falls from 1 in free air towards 0 as height over span
    # approaches zero, the standard proximity approximation for ground effect.
    var span_agl:=agl()/maxf(span,1.)
    var ground_x:=16.*span_agl
    ground_effect=1.-(ground_x*ground_x)/(1.+ground_x*ground_x)
    var induced:=1./(PI*aspect*oswald)*(1.-.42*ground_effect)
    legs=move_toward(legs,float(gear),dt*.27)
    flap_amount=move_toward(flap_amount,flap/3.,dt*.225)
    spoiler_amount=move_toward(spoiler_amount,float(spoilers),dt*1.62)
    var density:=1.225*exp(-agl()/9300.)
    var q:=.5*density*maxf(speed*speed,1.)*area
    var thrust_acc:=power*(thrust/mass)*pow(density/1.225,.7)*clampf(1.-speed*.00138,.42,1.)
    var drag0:=.021+flap_amount*.046+legs*.017+spoiler_amount*.113
    var heading_vec:=Vector3(sin(hdg),0.,-cos(hdg))
    var rotation_speed:=approach_speed*1.024
    var vmax_cl:=cl_max+flap_amount*.91
    var base_cl:=.355+flap_amount*.922
    var cl:=base_cl
    var drift:=Vector3.ZERO
    if ground:
        var coeff:float=[1.,1.,.777,.711,.88,.55][weather]
        var force:=thrust_acc if not reverse else -1.45
        var brake:=3.9*coeff if brakes else 0.
        var resistance:=(.17 if speed<2. and gas<.075 else .128)+q*(drag0+induced*1.14*cl*cl)/mass
        speed=maxf(0.,speed+(force-brake-resistance)*dt)
        ground_speed=speed
        pos+=heading_vec*speed*dt
        pos.y=height
        total_distance+=speed*dt
        if gate_mode:
            if gate_stage==3 and pos.z>1330. and pos.x<-110. and pos.x>-210.:
                gate_stage=4
                actions.append("hold_short")
                tell("Hold short of runway 36   •   Tap REQUEST TAKEOFF",9.)
            if gate_stage==4 and (pos.x>-62. or (absf(pos.x)<45. and pos.z>1220.)):
                gate_stage=5
                actions.append("takeoff_clearance")
                actions.append("cabin_takeoff")
                tell("Cleared for takeoff   •   Line up on runway 36",7.)
            if gate_stage==5 and on_strip() and speed>.5:
                gate_stage=6
        if speed>.5 and status==0 and (not gate_mode or (gate_stage>=5 and pos.x>-62.)): status=1
        if status==1 and gas<.12 and speed<.15: status=0
        if status==5 and speed<1.:
            speed=0.
            gas=0.
            reverse=false
            status=6
            if gate_mode:
                tell("Rollout complete   •   Tap TAXI TO GATE",10.)
            else:
                actions.append("parked")
                actions.append("cabin_arrive")
        if status==6 and not gate_mode and gas>.3 and not brakes:
            status=1
            score=-1
            spoilers=false
        var turn:=clampf(roll_input+yaw,-1.,1.)
        if absf(turn)>.09 or not brakes: auto_roll=false
        if auto_roll: hdg=lerp_angle(hdg,clampf(-pos.x*.008,-.09,.09),1.-exp(-dt*2.4))
        hdg+=turn*clampf(speed*.043,0.,.42)*clampf(13./maxf(1.,speed),.094,1.)*dt
        bank=lerpf(bank,0.,dt*4.)
        var load:=clampf((speed/rotation_speed-.72)*4.,0.,1.)
        var rot:=maxf(0.,pitch_input)*.215*load
        pitch=move_toward(pitch,rot,.122*dt)
        cl=clampf(base_cl+pitch*cl_alpha*(1.+.10*ground_effect),0.,vmax_cl)
        if speed>rotation_speed*.845 and q*cl>mass*G and pitch>.047 and not brakes and not spoilers:
            ground=false
            vz=1.0
            pos.y+=.07
            status=2
            airborne_time=0.
            actions.append("climbing")
            if gate_mode: gate_stage=6
            last_call=1e6
        elif gate_mode and gate_stage in [3,4,5]:
            if absf(pos.x)>460. or pos.z>1750. or pos.z< -1700.: failed="Left the taxiway"
        elif not on_strip() and (speed>24. or absf(pos.z)>1685. or absf(pos.x)>430.):
            failed="Left the runway"
        return
    airborne_time+=dt
    if status==2 and agl()>145.:
        status=3
        actions.append("depart")
        actions.append("cabin_climb")
    if final_cone() and agl()<700. and status!=4:
        status=4
        actions.append("arrival")
        actions.append("cabin_descent")
    if status==4 and not final_cone() and agl()>55.: status=3
    if agl()>400: last_call=1e6
    var target_bank:=roll_input*.91
    var roll_acc:=clampf((target_bank-bank)*4.85-roll_rate*3.54,-1.23,1.23)
    roll_rate+=roll_acc*dt
    bank=clampf(bank+roll_rate*dt+gust*.011*dt,-1.05,1.05)
    var gamma:=asin(clampf(vz/maxf(speed,1.),-.73,.73))
    if not ap:
        v_cmd=clampf((stick.y*.237+pitch_trim)*speed,-27.,26.)
    var accel:=clampf((v_cmd-vz)*(1.05 if not ils else 1.65),-11.,9.4)
    # Fly-by-wire target: use the lift curve to bias toward trimmed flight.
    var need:float=mass*(G+accel)/(maxf(q,1.)*maxf(.53,cos(bank)))
    var trim:=clampf((need-base_cl)/cl_alpha,-.128,.246)
    var target_pitch:=clampf(gamma+trim,-.32,.381)
    pitch=move_toward(pitch,target_pitch,dt*(.188 if ils else .164))
    aoa=pitch-gamma+gust*.0055*alpha
    stall=(aoa>.268 or (q*vmax_cl<mass*G*.89 and vz<-.6))
    cl=clampf(base_cl+cl_alpha*aoa,-.88,vmax_cl)
    cl*=1.+.05*ground_effect
    if aoa>.262: cl*=clampf(1.-(aoa-.262)*2.2,.415,1.)
    cl*=1.-.48*spoiler_amount
    var lift_acc:=q*cl/mass
    var drag_acc:=q*(drag0+induced*cl*cl+maxf(0.,aoa-.252)*.52)/mass
    g_force=lift_acc/G
    vz=clampf(vz+(lift_acc*cos(bank)-G*cos(gamma)+gust*.66*alpha)*dt,-74.,41.)
    speed=clampf(speed+(thrust_acc-drag_acc-G*sin(gamma))*dt,29.,262.)
    hdg+=(G*tan(bank)/maxf(speed,32.)+yaw*.104+gust*.0011)*dt
    drift=wind*(minf(1.,agl()/10.) if ils else alpha)
    var forward_speed:=sqrt(maxf(speed*speed-vz*vz,0.))
    var vel:=heading_vec*forward_speed+drift
    ground_speed=vel.length()
    total_distance+=ground_speed*dt
    pos+=(vel+Vector3.UP*vz)*dt
    if vz<0 and on_approach():
        for a in [100,50,30,20,10]:
            if last_call>a and agl()*FT<=a:
                actions.append("alt"+str(a))
                last_call=a
                break
    if pos.y<=height and airborne_time>.4:
        pos.y=height
        touchdown()
    if absf(pos.x)>24500. or absf(pos.z)>24500.: failed="Left the bay area"

func on_approach() -> bool:
    return absf(pos.x)<130. and pos.z>-1550. and pos.z<3200.

func start_pushback():
    if not gate_mode: return
    if gate_stage==1:
        gate_stage=2
        pushback_t=0.
        brakes=false
        gas=0.
        speed=0.
        actions.append("pushback")
        tell("Pushback in progress   •   Start engines with SYS",9.)
    elif gate_stage==0:
        tell("Finish boarding and baggage loading first",3.)

func finish_services():
    if gate_mode and gate_stage==0:
        boarding=1.
        baggage=1.

func request_clearance():
    if not gate_mode: return
    if gate_stage!=4:
        tell("Reach the hold short line on Alpha first",3.)
        return
    gate_stage=5
    actions.append("pilot_hold")
    actions.append("takeoff_clearance")
    actions.append("cabin_takeoff")
    tell("Cleared for takeoff   •   Turn left and line up on runway 36",9.)

func taxi_ready() -> bool:
    return gate_mode and status==6 and gate_stage==6 and speed<1.

func start_taxi_in():
    if not taxi_ready(): return
    gate_stage=7
    taxi_path=[]
    var zc:=clampf(round(pos.z/298.)*298.,-1490.,1490.)
    taxi_path.append(Vector2(0.,zc))
    taxi_path.append(Vector2(-151.,zc))
    taxi_path.append(Vector2(-151.,-40.))
    taxi_path.append(Vector2(-222.,-10.))
    taxi_path.append(Vector2(-285.,0.))
    running=true
    lights=true
    beacon=true
    brakes=false
    gas=.12
    speed=0.
    gear=true
    legs=1.
    flap=0
    flap_amount=0.
    spoilers=false
    spoiler_amount=0.
    actions.append("taxi_in")
    tell("Taxiing to Gate A01",8.)

func gate_ground(dt:float):
    ground=true
    bank=0.
    pitch=0.
    vz=0.
    legs=1.
    spoilers=false
    spoiler_amount=0.
    ground_speed=0.
    if gate_stage==0:
        var rate:=8. if services_fast else 1.
        var was:=boarding
        boarding=minf(1.,boarding+dt*rate/32.)
        baggage=minf(1.,baggage+dt*rate/22.)
        speed=0.
        brakes=true
        power=move_toward(power,.04 if running else 0.,dt*.6)
        if boarding>=1. and baggage>=1.:
            gate_stage=1
            actions.append("boarded")
            actions.append("cabin_ready")
            tell("Boarding and baggage complete   •   Tap PUSHBACK",9.)
        elif was<.5 and boarding>=.5:
            tell("Boarding 50%   •   Baggage loading in progress",3.)
    elif gate_stage==1:
        speed=0.
        brakes=true
        power=move_toward(power,.04 if running else 0.,dt*.6)
    elif gate_stage==2:
        pushback(dt)
    elif gate_stage==7:
        taxi_to_gate(dt)
    elif gate_stage==8:
        speed=0.
        brakes=true
        power=move_toward(power,0.,dt*.9)

func pushback(dt:float):
    pushback_t=minf(1.,pushback_t+dt/18.)
    var t:=pushback_t
    var p0:=Vector2(-285.,0.)
    var p1:=Vector2(-232.,0.)
    var p2:=Vector2(-172.,32.)
    var p3:=Vector2(-172.,-40.)
    var b0:=p0.lerp(p1,t)
    var b1:=p1.lerp(p2,t)
    var b2:=p2.lerp(p3,t)
    var c0:=b0.lerp(b1,t)
    var c1:=b1.lerp(b2,t)
    var p:=c0.lerp(c1,t)
    var old:=Vector2(pos.x,pos.z)
    pos.x=p.x
    pos.z=p.y
    pos.y=height
    ground_speed=old.distance_to(p)/maxf(dt,.0001)
    speed=ground_speed
    total_distance+=ground_speed*dt
    hdg=lerp_angle(-PI*.5,PI,smoothstep(0.,1.,t))
    brakes=false
    reverse=false
    gas=0.
    power=move_toward(power,.04 if running else 0.,dt*.8)
    if t>=1.:
        gate_stage=3
        speed=0.
        ground_speed=0.
        brakes=false
        actions.append("pushback_done")
        tell("Pushback complete   •   Start engines and taxi on Alpha to runway 36",9.)

func taxi_to_gate(dt:float):
    speed=0.
    ground_speed=0.
    power=move_toward(power,.16,dt*.6)
    if taxi_path.is_empty():
        gate_stage=8
        return
    var tgt:Vector2=taxi_path[0]
    var delta:=tgt-Vector2(pos.x,pos.z)
    var dist:=delta.length()
    if dist<4.2 and taxi_path.size()==1:
        var err:=wrapf(-PI*.5-hdg,-PI,PI)
        hdg+=clampf(err,-.95*dt,.95*dt)
        if absf(err)<.05:
            taxi_path.clear()
            gate_stage=8
            gate_complete=true
            speed=0.
            gas=0.
            power=0.
            running=false
            brakes=true
            lights=false
            beacon=false
            actions.append("gate_arrived")
            actions.append("cabin_arrive")
            var mins:=int(time/60.)
            var secs:=int(time)%60
            tell("Gate arrival complete   •   Gate to gate %02d:%02d   •   Landing %d / 100"%[mins,secs,maxi(score,0)],16.)
        return
    if dist<3.4 and taxi_path.size()>1:
        taxi_path.pop_front()
        return
    var want:=atan2(delta.x,-delta.y)
    var err2:=wrapf(want-hdg,-PI,PI)
    hdg+=clampf(err2,-.7*dt,.7*dt)
    var v:float=clampf(9.-absf(err2)*7.2,2.6,9.)
    pos.x+=sin(hdg)*v*dt
    pos.z+=-cos(hdg)*v*dt
    pos.y=height
    ground_speed=v
    speed=v
    total_distance+=v*dt

func advice() -> String:
    if notice_time>0: return notice
    if gate_mode and gate_stage!=6:
        match gate_stage:
            0: return "Boarding %d%%   •   Baggage %d%%"%[roundi(boarding*100.),roundi(baggage*100.)]
            1: return "Doors closed   •   Tap PUSHBACK when ready"
            2: return "Pushback in progress   •   Start engines with SYS"
            3: return "Taxi south on Alpha   •   Hold short at runway 36"
            4: return "Hold short   •   Tap REQUEST TAKEOFF"
            5: return "Cleared for takeoff   •   Line up on runway 36"
            7: return "Taxiing to Gate A01"
            8: return "Gate arrival complete   •   Landing %d / 100"%maxi(score,0)
    if gate_mode and gate_stage==6 and status==6:
        return "Rollout complete   •   Tap TAXI TO GATE"
    if not running: return "Engines off   •   Open SYS to restart"
    if status==0: return "Slide THR up to start your takeoff roll"
    if status==1:
        if brakes: return "Release BRAKE to roll"
        if speed>approach_speed*1.024: return "Rotate   •   Pull the stick down to lift off"
        return "Rotate at %d kt   •   Hold the centreline"%roundi(approach_speed*1.024*KT)
    if ground and status==5: return "Touchdown   •   Brake to a stop"
    if ground and status==6: return "Landing complete   •   %d / 100     |     %d ft/min"%[score,sink]
    if stall: return "STALL   •   Lower the nose and increase thrust"
    if agl()<52. and vz<0. and not gear: return "GEAR UP   •   Lower landing gear"
    if agl()>36. and gear and vz>0. and status!=4: return "Positive climb   •   Retract gear"
    if agl()>140. and flap>0 and status!=4: return "Retract flaps for cruise"
    if absf(pos.x)>20800. or absf(pos.z)>20800.: return "Turn back toward Meridian Bay"
    if ils: return "ILS 36   •   Auto land active"
    if status==4: return "Runway 36   •   %0.1f NM to threshold"%distance_nm()
    if ap: return "Autopilot   •   Tap AP to adjust targets"
    return ""
