extends RefCounted
# Game coordinates follow the selected route, -Z towards the destination.
# Airfields use the game's runway 36 layout, not real arrival procedures.
const ORIGIN=[40.6924806,-74.1686878]
const ENDS=[[40.6399281,-73.7786922],[39.8720839,-75.2406631]]
const CODES=["JFK","PHL"]
const NAMES=["New York JFK","Philadelphia"]
const DEG=PI/180.
const R=6371008.8
enum {FREE,COLD,POWER,BOARDING,READY,PUSH,RELEASE,TAXI,LINEUP,FLY,INBOUND,DOCK,SHUTDOWN,EXIT,DONE}
var phase:=FREE
var route:=0
var metres:=0.
var shift:=0.
var active:=false
var battery:=true
var apu:=true
var assisted:=false
var elapsed:=0.
var service:=0.
var bridge:=0.
var stand:=Vector3.ZERO
var path:=[]
var leg:=0
var path_from:Vector3
var angle_from:=0.
var progress:=0.
var base_mass:=0.
var pax:=0
var freight:=false
var payload:=0.
var fuel_used:=0.
var fuel:=0.
var boarded:=0
var realtime:=false
var onload_seconds:=26.
var offload_seconds:=19.
var bags:=0
var bag_count:=0
var bag_progress:=0.
var planned_fuel:=0.
var fuel_progress:=0.
var refuel_active:=false
var service_wait:=0.
var walking:=0.
var fill_duration:=0.
var bag_duration:=0.
var doors:=1
var trip_seconds:=0.
var time_in_air:=0.
var next_chime:=0.
var rotation:=false
var cruise_alt:=0.
var course:=0.
var eta_seconds:=0.
var approach_sent:=false

static func distance_to(index:int)->float:
    var dest:Array=ENDS[index]
    var a:float=sin((dest[0]-ORIGIN[0])*DEG*.5)
    var b:float=sin((dest[1]-ORIGIN[1])*DEG*.5)
    return R*2.*asin(sqrt(a*a+cos(ORIGIN[0]*DEG)*cos(dest[0]*DEG)*b*b))

func begin(s,index:int,length_m:float,cargo:bool,timed:=false):
    route=index
    metres=distance_to(index)
    active=true
    phase=COLD
    battery=false
    apu=false
    var q:Array=ENDS[index]
    var d:float=(q[1]-ORIGIN[1])*DEG
    course=atan2(sin(d)*cos(q[0]*DEG),cos(ORIGIN[0]*DEG)*sin(q[0]*DEG)-sin(ORIGIN[0]*DEG)*cos(q[0]*DEG)*cos(d))
    stand=Vector3(-333.+length_m*.5,s.height,0.)
    s.pos=stand
    s.hdg=-PI*.5
    s.camera=4
    s.running=false
    s.power=0.
    s.lights=false
    s.beacon=false
    s.brakes=true
    s.flap=0
    s.flap_amount=0.
    s.actions.clear()
    base_mass=s.mass
    freight=cargo
    pax=0 if freight else [148,164,247,286,326,493,0,370][s.kind]
    payload=base_mass*.16 if freight else pax*89.+base_mass*.017
    # One metre per scene unit. All clocks here count physics seconds.
    # The rates are gameplay estimates for parallel ground crews.
    realtime=timed
    doors=2 if s.kind in [2,3,4,5,7] else 1
    bag_count=roundi(payload/260.) if freight else roundi(pax*.86)
    planned_fuel=base_mass*(.103 if index==1 else .065)
    fuel=planned_fuel*.28
    if realtime:
        var lanes:=1. if doors==1 else 1.68
        bag_duration=bag_count*(15. if freight else 7.1/lanes)
        fill_duration=(planned_fuel-fuel)/(11. if doors==1 else 20.)
        walking=0. if freight else pax*7.4/lanes
        service_wait=48.
        onload_seconds=service_wait+maxf(walking,maxf(bag_duration,fill_duration))+26.
        offload_seconds=22.+maxf(pax*3.6/lanes,bag_duration*.72)+18.
    else:
        bag_duration=19.
        fill_duration=17.
        walking=19.
        service_wait=5.
    s.mass=base_mass-payload-planned_fuel+fuel
    cruise_alt=2700. if route==0 else 7600.
    eta_seconds=metres/115.

func duration()->float:
    return offload_seconds if phase==EXIT else onload_seconds

func bridge_seconds()->float:
    return 32. if realtime else 4.

func payload_mass()->float:
    if freight: return payload*bag_progress
    var luggage:=minf(payload,bag_count*18.)
    return (payload-luggage)*service+luggage*bag_progress

func update_mass(s):
    s.mass=base_mass-payload-planned_fuel+payload_mass()+fuel

func finish_service(s):
    if phase not in [BOARDING,EXIT]: return
    elapsed=duration()
    tick(s,0.)

func remaining(s)->float:
    return metres-shift+s.pos.z

func location(s)->Vector2:
    # Direct spherical solution, allowing cross-track motion off the route.
    var forward:float=shift-s.pos.z
    var bearing:=course+atan2(s.pos.x,forward)
    var dist:=Vector2(s.pos.x,forward).length()/R
    var lat:float=ORIGIN[0]*DEG
    var phi:=asin(sin(lat)*cos(dist)+cos(lat)*sin(dist)*cos(bearing))
    var lon:=atan2(sin(bearing)*sin(dist)*cos(lat),cos(dist)-sin(lat)*sin(phi))
    return Vector2(phi/DEG,ORIGIN[1]+lon/DEG)

func locked()->bool:
    return active and phase not in [LINEUP,FLY]

func title(s)->String:
    match phase:
        COLD: return "Battery on"
        POWER: return "Start APU"
        BOARDING:
            if realtime and elapsed<service_wait:
                return ("Connecting  " if not freight else "Crew setup  ")+"%d s"%ceili(service_wait-elapsed)
            if realtime and elapsed>onload_seconds-26.: return "Securing doors"
            return ("Loading" if freight else "Boarding")+"   %d%%"%floori(100.*minf(.9999,elapsed/onload_seconds))
        READY: return "Push back"
        PUSH: return "Pushback"
        RELEASE: return "Start engines" if not s.running else "Taxi to runway"
        TAXI: return "Taxi out" if s.shafts.ready else "Starting engines"
        LINEUP: return "Fly route"
        FLY: return ("Take control" if assisted else "Fly route") if not s.ground else ("Taxi to gate" if s.status==6 else "Take control" if assisted else "Fly route")
        INBOUND: return "Taxi in"
        DOCK: return "Connecting"
        SHUTDOWN: return "Engines off" if s.running else "Power off"
        EXIT: return "Unloading"
        DONE: return "Complete"
    return ""

func hint(s)->String:
    match phase:
        COLD: return "Cold and dark   •   Switch on battery power"
        POWER: return "APU supplies power to the cabin and ground crew"
        BOARDING: return "Baggage and catering in progress" if freight else "%d / %d aboard    •    Cabin and ramp cameras available"%[boarded,pax]
        READY: return "Doors closed   •   Request a tug"
        PUSH: return "Ground crew pushing back to the apron"
        RELEASE: return "Start engines before taxi" if not s.running else "Taxi assist ready   •   Runway 36"
        TAXI: return "Taxiway A   •   %.0f kt"%float(s.ground_speed*1.94384)
        LINEUP: return "Fly route for assistance, or release BRAKE and take off"
        FLY:
            if s.ground and s.status==6: return "Stopped   •   Request taxi to the arrival gate"
            if assisted: return "Route assist   •   "+("Auto land" if s.ils else "Move the stick for manual control")
        INBOUND: return "Follow the taxiway to gate A09"
        DOCK: return "Brakes set   •   Connecting the bridge"
        SHUTDOWN: return "Stop the engines and shut down electrical power"
        EXIT: return "Unloading   •   %d%%"%floori(100.*minf(.9999,elapsed/offload_seconds))
        DONE: return "EWR to %s   •   %d min   •   Landing %d / 100"%[CODES[route],int(trip_seconds/60.),s.score]
    return ""

func change(stage:int):
    phase=stage
    elapsed=0.

func route_path(s,points:Array):
    path=points
    leg=0
    progress=0.
    path_from=s.pos
    angle_from=s.hdg

func command(s):
    match phase:
        COLD:
            battery=true
            change(POWER)
        POWER:
            apu=true
            s.actions.append("cargo_start" if freight else "welcome")
            change(BOARDING)
        READY:
            s.actions.append("ground")
            s.beacon=true
            s.brakes=false
            change(PUSH)
            route_path(s,[[-240.,0.,-90.,3.3],[-220.,-8.,-135.,2.8],[-212.,-27.,-180.,2.5]])
        RELEASE:
            if not s.running:
                s.running=true
                s.beacon=true
                s.brakes=true
                s.flap=1
                s.actions.append("taxi")
            else:
                change(TAXI)
                apu=false
                s.brakes=false
                route_path(s,[[-212.,40.,180.,6.],[-204.,60.,140.,7.],[-167.,91.,140.,7.],[-151.,117.,180.,7.],[-151.,1454.,180.,11.],[-140.,1479.,135.,7.],[-115.,1490.,90.,7.],[-43.,1490.,90.,8.],[-13.,1477.,45.,6.],[0.,1447.,0.,5.]])
        LINEUP:
            launch(s)
        FLY:
            if s.status==6 and shift>0.:
                assisted=false
                s.actions.erase("parked")
                s.gas=0.
                s.reverse=false
                s.spoilers=false
                s.flap=0
                s.brakes=false
                s.auto_roll=false
                var exit_z:float=clampf(floor((s.pos.z-45.)/298.)*298.,-1490.,1490.)
                var side:=1. if exit_z>100. else -1.
                if absf(exit_z)<100: exit_z=-298.
                change(INBOUND)
                route_path(s,[[0.,exit_z+35.,0.,7.],[-10.,exit_z+10.,-45.,5.],[-35.,exit_z,-90.,5.],[-116.,exit_z,-90.,9.],[-141.,exit_z-10.*side,-90.+45.*side,6.],[-151.,exit_z-35.*side,-90.+90.*side,6.],[-151.,39.*side,-90.+90.*side,9.],[-163.,12.*side,-90.+45.*side,5.],[-190.,0.,-90.,5.],[stand.x,0.,-90.,2.7]])
            elif assisted:
                manual(s)
            elif s.ground and s.status!=6:
                launch(s)
            elif not s.ground:
                assisted=true
                if not s.ils: s.engage(false)
        SHUTDOWN:
            if s.running:
                s.running=false
                s.lights=false
                s.beacon=false
                apu=true
                s.actions.append("goodbye" if not freight else "cargo_end")
            else:
                battery=false
                apu=false
                change(EXIT)

func launch(s):
    if not s.running:
        s.tell("Start engines in SYS")
        return
    change(FLY)
    assisted=true
    s.brakes=false
    s.reverse=false
    s.gas=1.
    s.flap=1
    s.spoilers=false
    s.lights=true

func manual(s):
    assisted=false
    rotation=false
    s.stick=Vector2.ZERO
    s.manual()

func drive(s,dt:float)->bool:
    var item:Array=path[leg]
    var end:=Vector3(item[0],s.height,item[1])
    var dist:=maxf(.01,path_from.distance_to(end))
    var v:float=item[3]
    if leg==path.size()-1:
        v=minf(v,sqrt(maxf(.4,2.4*dist*(1.-progress))))
    s.speed=move_toward(s.speed,v,1.6*dt)
    s.ground_speed=s.speed
    progress=minf(1.,progress+dt*s.speed/dist)
    s.pos=path_from.lerp(end,progress)
    s.hdg=lerp_angle(angle_from,deg_to_rad(item[2]),smoothstep(0.,1.,progress))
    if progress<1.: return false
    progress=0.
    leg+=1
    path_from=s.pos
    angle_from=s.hdg
    if leg<path.size(): return false
    s.speed=0.
    s.ground_speed=0.
    s.brakes=true
    return true

func tick(s,dt:float):
    elapsed+=dt
    trip_seconds+=dt
    if s.running:
        var burn:float=dt*(.087+.985*s.power)*s.thrust/235000.
        fuel_used+=minf(burn,fuel)
        fuel=maxf(0.,fuel-burn)
        if fuel<=0.:
            s.running=false
            s.tell("Fuel exhausted")
    update_mass(s)
    if not s.ground: time_in_air+=dt
    if locked():
        s.gas=0.
        s.power=move_toward(s.power,.087 if s.running else 0.,dt*.044)
        s.flap_amount=move_toward(s.flap_amount,s.flap/3.,dt*.225)
        s.spoiler_amount=move_toward(s.spoiler_amount,0.,dt*1.62)
        s.reverse=false
    match phase:
        BOARDING:
            var work:=maxf(0.,elapsed-service_wait)
            bridge=clampf(elapsed/bridge_seconds(),0.,1.)
            var close_at:=onload_seconds-(12. if realtime else 2.)
            s.door_open=smoothstep(bridge_seconds()*.8,service_wait,elapsed)*(1.-smoothstep(close_at,onload_seconds,elapsed))
            bag_progress=clampf(work/bag_duration,0.,1.)
            bags=floori(bag_count*bag_progress)
            service=bag_progress if freight else clampf(work/walking,0.,1.)
            fuel_progress=clampf(work/fill_duration,0.,1.)
            fuel=planned_fuel*lerpf(.28,1.,fuel_progress)
            refuel_active=elapsed>=2. and work<fill_duration+10. and elapsed<onload_seconds
            boarded=floori(pax*service)
            update_mass(s)
            if elapsed>=onload_seconds:
                change(READY)
                if not freight: s.actions.append("secure")
        PUSH:
            bridge=1.-clampf(elapsed/bridge_seconds(),0.,1.)
            if elapsed>=bridge_seconds()+1. and drive(s,dt): change(RELEASE)
        TAXI:
            if s.shafts.ready and drive(s,dt):
                change(LINEUP)
                s.actions.append("delivery")
        LINEUP:
            if not s.brakes and s.gas>.1: change(FLY)
        FLY:
            if shift==0. and s.pos.z<=-metres*.5:
                # Rebase from departure-local to arrival-local metres.
                shift=metres
                s.pos.z+=metres
            if s.status==6:
                assisted=false
                s.actions.erase("parked")
                return
            if s.ground and s.status==5: return
            if not assisted: return
            if s.ground:
                if s.speed>s.approach_speed*1.024:
                    s.stick.y=.70
                    rotation=true
                return
            if rotation:
                s.stick.y=.63
                if s.agl()<95.: return
                rotation=false
                s.stick.y=0.
                s.engage(false)
            if not s.ap:
                assisted=false
                return
            if s.ils: return
            if s.agl()>110. and s.vz>0.: s.gear=false
            if s.agl()>195. and s.vz>0.: s.flap=0
            var left:=remaining(s)-1260.
            s.hdg_sel=fposmod(rad_to_deg(asin(clampf((-s.wind.x-s.pos.x*.025)/maxf(50.,s.speed),-.48,.48))),360.)
            s.alt_sel=clampf(left*.047*3.28084,1150.,cruise_alt)
            s.spd_sel=clampf(left*.0078+89.,s.approach_speed*1.944+9.,211. if route==0 else 289.)
            if left<11300.:
                s.gear=true
                s.flap=2
            if left<7500. and shift>0. and s.final_cone():
                s.engage(true)
                if not approach_sent:
                    s.actions.append("cleared")
                    approach_sent=true
        INBOUND:
            if drive(s,dt):
                s.actions.append("parked")
                change(DOCK)
        DOCK:
            bridge=clampf(elapsed/bridge_seconds(),0.,1.)
            if elapsed>=bridge_seconds(): change(SHUTDOWN)
        EXIT:
            var lead:=22. if realtime else 2.
            var work:=maxf(elapsed-lead,0.)
            s.door_open=smoothstep(0.,lead,elapsed)
            bag_progress=1.-clampf(work/(bag_duration*.72 if realtime else 17.),0.,1.)
            bags=ceili(bag_count*bag_progress)
            var exit_flow:float=pax*3.6/(1.68 if doors==2 else 1.) if realtime else 17.
            service=bag_progress if freight else 1.-clampf(work/exit_flow,0.,1.)
            boarded=ceili(pax*service)
            update_mass(s)
            if elapsed>=offload_seconds:
                boarded=0
                bags=0
                bag_progress=0.
                service=0.
                update_mass(s)
                change(DONE)
