extends RefCounted
const Fleet=preload("res://jet.gd")
const Journey=preload("res://journey.gd")
var trip=Journey.new()
var shafts=preload("res://spools.gd").new()
var runup:=false
var door_open:=0.
const KT:=1.943844
const FT:=3.28084
const G:=9.81
const WEATHERS:=["Clear","Clouds","Rain","Storm","Fog","Snow"]
const STARTS:=["Takeoff","Final approach","Cruise","Cold at gate"]
const VIEWS:=["Chase","Cockpit","Left wing","Right wing","Orbit","Fly-by","Cabin","Ramp","Console","Tower","Intake","Exhaust"]
const STATES:=["Ready","Takeoff roll","Climb","Flying","On final","Rollout","Parked"]
var kind:=0
var mass:=1.0
var area:=1.0
var thrust:=1.0
var height:=3.0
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

func configure(k:int,mode:int,w:int,clock:float,wh:float):
    var data:Array=Fleet.FLEET[k]
    kind=k
    height=wh+.055
    mass=data[5]
    area=data[6]
    thrust=data[7]*1000.
    weather=w
    hour=clock
    approach_speed=sqrt(2.*mass*G/(1.225*area*1.616))
    if mode==3:
        shafts.setup(k,false,0.)
        return
    if mode==0:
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
    shafts.setup(k,true,power)

func tell(message:String,duration:=3.):
    notice=message
    notice_time=duration

func agl() -> float:
    return maxf(0.,pos.y-height)

func on_strip() -> bool:
    return absf(pos.x)<34 and absf(pos.z)<1650

func distance_nm() -> float:
    return Vector2(pos.x,(trip.remaining(self) if trip.active else pos.z)-1650).length()/1852.

func course_to_strip() -> float:
    return atan2(-pos.x,(trip.remaining(self) if trip.active else pos.z)-1270.)

func final_cone() -> bool:
    if trip.active and trip.shift==0.: return false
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
    if trip.active:
        trip.tick(self,dt)
        if trip.locked():
            shafts.step(self,dt)
            return
    if runup:
        brakes=true
        gas=gas if running else 0.
        power=lerpf(power,maxf(.04,gas) if running else 0.,1.-exp(-dt*(.63 if gas>power else .92)))
        shafts.step(self,dt)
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
    power=lerpf(power,engine_target,1.-exp(-dt*(.63 if gas>power else .92)))
    shafts.step(self,dt)
    legs=move_toward(legs,float(gear),dt*.27)
    flap_amount=move_toward(flap_amount,flap/3.,dt*.225)
    spoiler_amount=move_toward(spoiler_amount,float(spoilers),dt*1.62)
    var density:=1.225*exp(-agl()/9300.)
    var q:=.5*density*maxf(speed*speed,1.)*area
    var thrust_acc:=power*(thrust/mass)*pow(density/1.225,.7)*clampf(1.-speed*.00138,.42,1.)
    if not shafts.ready:
        thrust_acc*=smoothstep(.06,.61,shafts.mean_core) if running else 0.
    var drag0:=.021+flap_amount*.046+legs*.017+spoiler_amount*.113
    var heading_vec:=Vector3(sin(hdg),0.,-cos(hdg))
    var rotation_speed:=approach_speed*1.024
    var vmax_cl:=1.43+flap_amount*.91
    var base_cl:=.355+flap_amount*.922
    var cl:=base_cl
    var drift:=Vector3.ZERO
    if ground:
        var coeff:float=[1.,1.,.777,.711,.88,.55][weather]
        var force:=thrust_acc if not reverse else -1.45
        var brake:=3.9*coeff if brakes else 0.
        var resistance:=(.17 if speed<2. and gas<.075 else .128)+q*(drag0+.048*cl*cl)/mass
        speed=maxf(0.,speed+(force-brake-resistance)*dt)
        ground_speed=speed
        pos+=heading_vec*speed*dt
        pos.y=height
        total_distance+=speed*dt
        if speed>.5 and status==0: status=1
        if status==1 and gas<.12 and speed<.15: status=0
        if status==5 and speed<1.:
            speed=0.
            gas=0.
            reverse=false
            status=6
            actions.append("parked")
        if status==6 and gas>.3 and not brakes:
            status=1
            score=-1
            spoilers=false
        var turn:=clampf(roll_input+yaw,-1.,1.)
        if absf(turn)>.09 or not brakes: auto_roll=false
        if auto_roll: hdg=lerp_angle(hdg,clampf(-pos.x*.008,-.09,.09),1.-exp(-dt*2.4))
        if trip.active and trip.assisted and status<3: hdg=lerp_angle(hdg,clampf(-pos.x*.008,-.09,.09),1.-exp(-dt*2.4))
        hdg+=turn*clampf(speed*.043,0.,.42)*clampf(13./maxf(1.,speed),.094,1.)*dt
        bank=lerpf(bank,0.,dt*4.)
        var load:=clampf((speed/rotation_speed-.72)*4.,0.,1.)
        var rot:=maxf(0.,pitch_input)*.215*load
        pitch=move_toward(pitch,rot,.122*dt)
        cl=clampf(base_cl+pitch*5.6,0.,vmax_cl)
        if speed>rotation_speed*.845 and q*cl>mass*G and pitch>.047 and not brakes and not spoilers:
            ground=false
            vz=1.0
            pos.y+=.07
            status=2
            airborne_time=0.
            actions.append("climbing")
            last_call=1e6
        elif not on_strip() and (speed>24. or absf(pos.z)>1685. or absf(pos.x)>430.):
            failed="Left the runway"
        return
    airborne_time+=dt
    if status==2 and agl()>145.:
        status=3
        actions.append("depart")
    if final_cone() and agl()<700. and status!=4:
        status=4
        actions.append("arrival")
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
    var trim:=clampf((need-base_cl)/5.6,-.128,.246)
    var target_pitch:=clampf(gamma+trim,-.32,.381)
    pitch=move_toward(pitch,target_pitch,dt*(.188 if ils else .164))
    aoa=pitch-gamma+gust*.0055*alpha
    stall=(aoa>.268 or (q*vmax_cl<mass*G*.89 and vz<-.6))
    cl=clampf(base_cl+5.6*aoa,-.88,vmax_cl)
    if aoa>.262: cl*=clampf(1.-(aoa-.262)*2.2,.415,1.)
    cl*=1.-.48*spoiler_amount
    var lift_acc:=q*cl/mass
    var drag_acc:=q*(drag0+.042*cl*cl+maxf(0.,aoa-.252)*.52)/mass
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
    if trip.active:
        if absf(pos.x)>23000. or trip.remaining(self)<-22000. or trip.remaining(self)>trip.metres+22000.: failed="Left the flight corridor"
    elif absf(pos.x)>24500. or absf(pos.z)>24500.: failed="Left the bay area"

func on_approach() -> bool:
    return absf(pos.x)<130. and pos.z>-1550. and pos.z<3200.

func advice() -> String:
    if notice_time>0: return notice
    if trip.active:
        var guidance:String=trip.hint(self)
        if not guidance.is_empty(): return guidance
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
    if not trip.active and (absf(pos.x)>20800. or absf(pos.z)>20800.): return "Turn back toward Meridian Bay"
    if ils: return "ILS 36   •   Auto land active"
    if status==4: return "Runway 36   •   %0.1f NM to threshold"%distance_nm()
    if ap: return "Autopilot   •   Tap AP to adjust targets"
    return ""
