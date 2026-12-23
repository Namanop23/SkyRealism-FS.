extends RefCounted
# Normalized shaft speeds. Approximate profiles for entertainment, in fleet order.
# Blade count, reference rpm, idle N1, time scale, relative core pitch.
const TYPES=[
    [36,5160.,.199,1.00,1.04], [24,5200.,.205,.94,1.10],
    [18,2810.,.216,1.13,.91], [22,2670.,.221,1.16,.88],
    [22,2460.,.205,1.26,.84], [24,2830.,.218,1.17,.89],
    [38,3560.,.209,1.07,.96], [38,3490.,.215,1.12,.97]
]
var n1:=[0.,0.,0.,0.]
var n2:=[0.,0.,0.,0.]
var phase:=[0.,0.,0.,0.]
var turns:=[0.,0.,0.,0.]
var run_time:=-1.
var count:=2
var kind:=0
var rpm_ref:=0.
var idle:=0.
var inertia:=1.
var core_pitch:=1.
var n_blades:=0
var reverser:=0.
var ready:=false
var mean_fan:=0.
var mean_core:=0.

func setup(k:int,running:bool,power:float):
    kind=k
    var profile:Array=TYPES[k]
    n_blades=profile[0]
    rpm_ref=profile[1]
    idle=profile[2]
    inertia=profile[3]
    core_pitch=profile[4]
    count=4 if k in [5,7] else 2
    run_time=60. if running else -1.
    ready=running
    mean_fan=power_speed(power) if running else 0.
    mean_core=.58+.411*mean_fan if running else 0.
    reverser=0.
    for i in count:
        n1[i]=mean_fan
        n2[i]=mean_core
        turns[i]=0.
        phase[i]=fposmod(.8+2.072*i,TAU)

func power_speed(power:float)->float:
    var load:=clampf((power-.04)/.96,0.,1.)
    return idle+(.986-idle)*pow(load,.685)

func rpm(i:int)->float:
    return n1[i]*rpm_ref

func state(i:int)->String:
    if run_time<0.: return "COAST" if n1[i]>.001 else "OFF"
    if n2[i]<.205: return "STARTER"
    if n2[i]<.601: return "IGNITION"
    if reverser>.45: return "REVERSE"
    return "IDLE" if n1[i]<idle+.065 else "RUN"

func step(s,dt:float):
    run_time=maxf(0.,run_time)+dt if s.running else -1.
    reverser=move_toward(reverser,float(s.ground and s.reverse and s.running),dt*.84)
    mean_core=0.
    mean_fan=0.
    ready=s.running
    var demand:=power_speed(maxf(s.power,.74*reverser))
    var air:float=clampf((s.speed-4.)/215.,0.,1.)*.19
    for i in count:
        var clock:float=run_time/inertia-i*.86
        if s.trip.active and s.trip.realtime:
            # Stagger starts while the ground crew holds the aircraft.
            clock=(run_time/inertia-i*24.)*.205
        var fan:float=n1[i]
        var core:float=n2[i]
        if s.running and clock>0.:
            var burn:=smoothstep(1.65,6.72,clock)
            var target:float=demand*(.998-.0017*i+.0018*sin(s.time*1.2+2.03*i))
            var drive:float=lerpf(idle,target,smoothstep(5.,7.5,clock))
            var goal:float=maxf(air,drive*(.072*smoothstep(.48,2.37,clock)+.928*burn))
            var core_goal:=.225*smoothstep(0.,1.85,clock)+(.58+drive*.411-.225)*burn
            # A relight with the disk still spinning should never reset it to rest.
            if goal>fan or clock>6.5:
                fan=lerpf(fan,goal,1.-exp(-dt*3.13/inertia))
            else: fan=maxf(goal,fan-dt*(.013+fan*.24)/inertia)
            core=lerpf(core,core_goal,1.-exp(-dt*4.64/inertia))
        else:
            fan=move_toward(fan,air,dt*(.0061+fan*.147+fan*fan*.39)/inertia)
            core=move_toward(core,0.,dt*(.035+.224*core)/inertia)
        # Store unwrapped turns too. A single rendered frame can include several
        # whole rotations, especially in battery saver or during a frame drop.
        var advance:float=.5*(n1[i]+fan)*rpm_ref*dt/60.
        turns[i]+=advance
        phase[i]=fposmod(phase[i]+advance*TAU,TAU)
        n1[i]=fan
        n2[i]=core
        ready=ready and core>=.601
        mean_core+=core
        mean_fan+=fan
    mean_core/=count
    mean_fan/=count
