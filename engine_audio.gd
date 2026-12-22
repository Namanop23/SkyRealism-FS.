extends RefCounted
# Submix for engine sources. Air, wheel noise and radio stay on the listener side
# of the cabin wall. All audio is local and all continuous layers are loopable.
const BUS=&"Turbines"
var filt:=AudioEffectLowPassFilter.new()
var layers:={}
var gains:={}
var inside:=0.
var head_on:=.5
var distant:=1.
var doppler:=1.
var duck:=1.
var last_ground:=true
var lit:=[false,false,false,false]
var initialized:=false
var previous_time:=-1.
var selected:=0
var frontness:=.5
var fly_distance:=0.
var pitch_shift:=1.
var touchdown_count:=0
var ignitions:=0
var bus_index:=-1

func attach(host):
    bus_index=AudioServer.get_bus_index(BUS)
    if bus_index==-1:
        AudioServer.add_bus()
        bus_index=AudioServer.bus_count-1
        AudioServer.set_bus_name(bus_index,BUS)
    else:
        while AudioServer.get_bus_effect_count(bus_index)>0:
            AudioServer.remove_bus_effect(bus_index,0)
    filt.cutoff_hz=15200.
    filt.resonance=.08
    filt.db=AudioEffectFilter.FILTER_12DB
    AudioServer.add_bus_effect(bus_index,filt)
    for key in ["plume","duct","blades","core","cabin","slipstream","wheels","touchdown","lightoff","growl","field","partner"]:
        var p:AudioStreamPlayer=host.player()
        if key not in ["cabin","slipstream","wheels","touchdown"]:
            p.bus=BUS
        if key not in ["growl","field"]:
            var name:String="blades" if key=="partner" else key
            p.stream=load("res://audio/plant/"+name+".ogg")
            p.stream.loop=key not in ["touchdown","lightoff"]
        p.max_polyphony=3 if key=="lightoff" else 1
        layers[key]=p
        gains[key]=0.

func reset(recording:String,s):
    previous_time=-1.
    initialized=false
    last_ground=s.ground
    selected=0
    ignitions=0
    touchdown_count=0
    frontness=.5
    fly_distance=0.
    pitch_shift=1.
    lit.fill(s.running)
    var kind:String="narrow" if s.kind<2 else "wide"
    layers.growl.stream=load("res://audio/plant/"+kind+".ogg")
    layers.field.stream=load("res://audio/"+recording+".ogg")
    for key in layers:
        var p:AudioStreamPlayer=layers[key]
        p.stop()
        gains[key]=0.
        p.volume_db=-80.
        if key in ["lightoff","touchdown"]: continue
        p.stream.loop=true
        p.play(2.17 if key=="partner" else 0.)

func listener(sim,camera:Camera3D,plane,unit:int):
    selected=unit
    var to_eye:Vector3=camera.global_position-sim.pos
    fly_distance=to_eye.length()
    var axis:Vector3=-plane.global_transform.basis.z
    var closing:=axis.dot(to_eye.normalized())
    frontness=smoothstep(-.68,.79,closing)
    pitch_shift=1.
    if sim.camera in [5,9]:
        var radial:float=sim.ground_speed*closing+(sim.vz*to_eye.normalized().y)
        pitch_shift=clampf(343./maxf(130.,343.-radial),.633,1.55)

func set_level(key:String,gain:float,pitch:float,k:float):
    var level:=lerpf(gains[key],gain,k)
    gains[key]=level
    var p:AudioStreamPlayer=layers[key]
    p.volume_db=linear_to_db(maxf(.000035,level))
    p.pitch_scale=lerpf(p.pitch_scale,clampf(pitch,.14,2.75),k)

func mix(s,talking:bool):
    var dt:float=clampf(s.time-previous_time,0.,.1)
    previous_time=s.time
    var k:=1.-exp(-dt*14.) if initialized else 1.
    var cabin:float={1:1.,2:.62,3:.62,6:.91,8:1.}.get(s.camera,0.)
    var near_fan:bool=s.camera in [10,11]
    var listener_fixed:bool=s.camera in [5,9]
    var loss:=pow(32./maxf(32.,fly_distance),.79) if listener_fixed else 1.
    inside=lerpf(inside,cabin,k)
    distant=lerpf(distant,loss,k)
    head_on=lerpf(head_on,1. if s.camera==10 else (0. if s.camera==11 else frontness),k)
    doppler=lerpf(doppler,pitch_shift,k)
    duck=lerpf(duck,.48 if talking else 1.,1.-exp(-dt*(17. if talking else 4.)))
    filt.cutoff_hz=clampf(15300.*pow(.086,inside)*(.42+.58*distant),860.,16200.)
    var shafts=s.shafts
    var idx:int=clampi(selected,0,shafts.count-1)
    var rpm:float=shafts.n1[idx] if near_fan else shafts.mean_fan
    var core:float=shafts.n2[idx] if near_fan else shafts.mean_core
    var burn:=smoothstep(.22,.59,core) if s.running else 0.
    var rev:float=shafts.reverser
    var high:=smoothstep(.47,.98,rpm)
    var moving:=smoothstep(.001,.09,rpm)
    var spool:=smoothstep(.009,.225,core)
    var demand:=maxf(0.,rpm-shafts.idle)
    var thrust:=maxf(0.,demand/.80)
    var exterior:float=duck*distant*(1.-inside*.66)
    var intake:float=exterior*(.47+.57*head_on)
    var aft:float=exterior*(1.17-.55*head_on)
    var core_scale:float=shafts.core_pitch
    var family:float=shafts.rpm_ref/(4080. if s.kind<2 else 2040.)
    var passes:float=shafts.rpm_ref*shafts.n_blades/60000.
    var slow_wobble:float=1.+.0013*sin(s.time*2.166)
    for i in shafts.count:
        if s.running and not lit[i] and shafts.n2[i]>=.218:
            var hit:AudioStreamPlayer=layers.lightoff
            hit.volume_db=linear_to_db(maxf(.002,exterior*(.556 if i==idx else .265)))
            hit.pitch_scale=core_scale*(.985+.021*i)
            hit.play()
            lit[i]=true
            ignitions+=1
        if not s.running: lit[i]=false
    if last_ground==false and s.ground:
        var hit:AudioStreamPlayer=layers.touchdown
        hit.volume_db=linear_to_db(duck*clampf(.61+s.sink/1070.,.6,1.22)*distant)
        hit.pitch_scale=.91+.095*core_scale
        hit.play()
        touchdown_count+=1
    last_ground=s.ground
    var partner:float=shafts.n1[(idx+1)%shafts.count]
    var secondary:float=smoothstep(.006,.134,partner)
    var wind:float=clampf(s.speed/167.,0.,1.35)
    # Staggered light-off, variable blade passing frequency, a separated core
    # whistle, broadband inlet roar, and shaft orders at high tip speeds.
    set_level("core",intake*spool*(.187+.158*(1.-high)+.102*(1.-burn)),(.17+.93*core)*core_scale*doppler,k)
    set_level("duct",intake*(moving*(.149+.47*thrust)+.067*spool+.124*rev),(.54+.586*rpm)*core_scale*doppler,k)
    set_level("blades",intake*moving*(.16+.129*thrust),passes*rpm*doppler*slow_wobble,k)
    set_level("partner",intake*secondary*(.126+.069*thrust)*(.22 if near_fan else 1.),passes*partner*doppler*1.0062,k)
    set_level("growl",intake*smoothstep(.565,.936,rpm)*(.532+.117*head_on),family*rpm*doppler,k)
    set_level("plume",aft*(.22*burn+.733*thrust+.198*rev+.059*moving),(.68+.32*rpm)*core_scale*doppler,k)
    # Limit the pitch excursion of the recorded ambience. N1 and N2 layers
    # above supply the fast-changing frequencies without stretching the world.
    set_level("field",exterior*burn*(.12+.30*thrust+.154*rev),(.837+.177*rpm)*doppler,k)
    var ventilation:float=.09 if s.trip.active and s.trip.apu else 0.
    set_level("cabin",duck*inside*(ventilation+.13*burn+.325*rpm+.096*rev),.67+.325*rpm,k)
    var flow:float=(.066+.30*inside)*pow(wind,1.47)+.035*float(s.weather in [2,3])
    set_level("slipstream",duck*(flow+.039+rev*.57)*distant,.63+.54*wind+.37*rev,k)
    var roll:float=smoothstep(1.,82.,s.speed) if s.ground else 0.
    set_level("wheels",duck*distant*sqrt(roll)*(.39+.23*inside),.38+1.008*roll,k)
    initialized=true
