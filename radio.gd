extends Node
const LINES={
 "delivery": "Coastal two three, Bay Tower. Runway three six is yours. Cleared for takeoff.",
 "wait": "Coastal two three, hold position. Traffic crossing the far end. I'll call you back.",
 "climbing": "Coastal two three, radar contact. Good climb. Contact Bay Departure. Good day.",
 "depart": "Coastal two three, Bay Departure. Turn over the harbour approved. Watch for traffic off the coast.",
 "arrival": "Coastal two three, Bay Approach. Expect runway three six. Report established.",
 "contact": "Coastal two three, Bay Tower. I have you in sight. Say request.",
 "cleared": "Coastal two three, wind steady. Runway three six, cleared to land.",
 "gear": "Coastal two three, check your landing gear. I don't see it down.",
 "landed": "Coastal two three, welcome to the bay. Slow to taxi speed and take the next left.",
 "parked": "Coastal two three, parking approved. Thanks for flying with us today.",
 "missed": "Coastal two three, roger. Go around. Climb straight ahead. I'll bring you back in.",
 "outside": "Coastal two three, continue inbound. Call me again on final.",
 "traffic": "Coastal two three, traffic over the water, a heavy jet passing left to right.",
 "wind": "Coastal two three, light winds. Visibility more than ten miles, runway three six in use.",
 "mist": "Coastal two three, visibility reduced in fog. Approach lights are on.",
 "rain": "Coastal two three, rain over the field. Runway wet. Expect a longer rollout.",
 "storm": "Coastal two three, gusts over the threshold. Expect moderate turbulence on approach.",
 "snow": "Coastal two three, light snow. Braking action reported poor.",
 "cloud": "Coastal two three, broken clouds over the coast. Visibility good below the layer.",
 "repeat": "Coastal two three, read back correct.",
 "jet1": "Bay Departure, Pacific six zero. Passing two thousand, climbing five thousand.",
 "jet2": "Bay Tower, Skyline one five. Runway vacated, switching to ground.",
 "jet3": "Approach, Pacific six zero. We have the traffic in sight.",
 "jet4": "Tower, Skyline one five. Ready at the holding point.",
 "jet5": "Pacific six zero, light chop over the hills. Smooth again now.",
 "other": "Skyline one five, Bay Tower, hold short of runway three six.",
 "other2": "Pacific six zero, Bay Departure, identified. Continue as filed.",
 "pilot1": "Bay Tower, Coastal two three. Ready for departure.",
 "pilot2": "Tower, Coastal two three. Request landing.",
 "pilot3": "Bay Tower, Coastal two three. Request field conditions.",
 "pilot4": "Coastal two three, going around.",
 "pilot5": "Bay Tower, Coastal two three. Request traffic.",
 "pilot6": "Coastal two three, roger.",
 "stall": "Stall. Stall.",
 "pull": "Terrain. Pull up.",
 "alt100": "One hundred.",
 "alt50": "Fifty.",
 "alt30": "Thirty.",
 "alt20": "Twenty.",
 "alt10": "Ten.",
 "boarding": "Coastal two three, Bay Ground. Boarding is under way at Gate Alpha one. Call me when you are ready for pushback.",
 "boarded": "Coastal two three, Bay Ground. Doors closed. Report ready for pushback.",
 "pushback": "Coastal two three, Bay Ground. Pushback approved. Face south on Alpha.",
 "pushback_done": "Coastal two three, Bay Ground. Pushback complete. Start engines and taxi on Alpha to runway three six.",
 "hold_short": "Coastal two three, Bay Ground. Hold short of runway three six. Contact Tower one one eight decimal seven.",
 "pilot_hold": "Tower, Coastal two three. Holding short of runway three six, ready for departure.",
 "takeoff_clearance": "Coastal two three, Bay Tower. Runway three six, cleared for takeoff. Wind calm.",
 "taxi_in": "Coastal two three, Bay Ground. Taxi to Gate Alpha one. Welcome home.",
 "gate_arrived": "Coastal two three, Bay Ground. Chocks on. Engines off. Flight complete.",
 "cabin_board": "Ladies and gentlemen, welcome aboard SkyRealism flight two three to Meridian Bay. Please stow your cabin baggage and fasten your seat belts.",
 "cabin_ready": "Cabin crew, doors for departure. Ladies and gentlemen, this is your captain speaking. We are ready for pushback.",
 "cabin_takeoff": "Cabin crew, take your seats for departure. We are cleared for takeoff.",
 "cabin_climb": "Ladies and gentlemen, we have reached our cruising altitude. You may now use your electronic devices.",
 "cabin_descent": "Ladies and gentlemen, we are beginning our descent into Meridian Bay. Please return to your seats.",
 "cabin_landed": "Ladies and gentlemen, we have landed at Meridian Bay. Please remain seated until the seat belt sign is switched off.",
 "cabin_arrive": "Welcome to Meridian Bay. Please take all personal belongings with you. We hope to see you again soon."
}
const ATC_REPLIES=["delivery","cleared","depart","climbing","arrival","contact","outside","landed","parked","missed","gear","wait","traffic","wind","mist","rain","storm","snow","cloud","boarding","boarded","pushback","pushback_done","hold_short","takeoff_clearance","taxi_in","gate_arrived"]
const GROUND_LINES=["boarding","boarded","pushback","pushback_done","hold_short","taxi_in","gate_arrived"]

const WX=["wind","cloud","rain","storm","mist","snow"]
var engines:AudioStreamPlayer
var rumble:AudioStreamPlayer
var wind:AudioStreamPlayer
var noise:AudioStreamPlayer
var ground:AudioStreamPlayer
var whine:AudioStreamPlayer
var chime:AudioStreamPlayer
var radio:AudioStreamPlayer
var callout:AudioStreamPlayer
var samples:={}
var pending:=[]
var chatter:=0
var due:=0.
var next:=0.
var next_warning:=0.
var next_gear:=0.
var caption:=""
var warning:=""
var speaker:=""
var stamp:=0.
var previous:="contact"
var muted:=false
var enabled:=true

func player():
    var obj:=AudioStreamPlayer.new()
    add_child(obj)
    return obj

const ENGINES=["airbus","boeing","cargo"]
var queued:={}
var loading_total:=0
var loading_done:=0

func ambience(style:int):
    # Pregenerated original loop (see .github/sound/make_ambience.py).
    var obj=player()
    var path:="res://audio/amb_%d.wav"%style
    var stream:AudioStreamWAV=load(path) if ResourceLoader.exists(path) else null
    if stream!=null:
        stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
        stream.loop_begin=0
        stream.loop_end=32000
    else:
        stream=chime_sound()
    obj.stream=stream
    obj.volume_db=-65.
    obj.play()
    return obj

func _ready():
    engines=player()
    radio=player()
    callout=player()
    rumble=ambience(0)
    wind=ambience(1)
    noise=ambience(2)
    ground=ambience(3)
    whine=ambience(4)
    chime=player()
    if ResourceLoader.exists("res://audio/chime.wav"):
        chime.stream=load("res://audio/chime.wav")
    else:
        chime.stream=chime_sound()
    chime.volume_db=-9.
    begin_loading()

func begin_loading():
    # Load dialogue and engine loops on worker threads so the first frame is not blocked.
    for key in LINES.keys()+ENGINES:
        if samples.has(key) or queued.has(key): continue
        var path:="res://audio/"+String(key)+".ogg"
        if not ResourceLoader.exists(path): continue
        var err:=ResourceLoader.load_threaded_request(path)
        if err==OK or err==ERR_BUSY:
            queued[key]=path
            loading_total+=1

func poll_loading():
    for key in queued.keys():
        var path:String=queued[key]
        var st:=ResourceLoader.load_threaded_get_status(path)
        if st==ResourceLoader.THREAD_LOAD_LOADED:
            samples[key]=ResourceLoader.load_threaded_get(path)
            queued.erase(key)
            loading_done+=1
        elif st==ResourceLoader.THREAD_LOAD_FAILED or st==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
            samples[key]=load(path)
            queued.erase(key)
            loading_done+=1

func loading_fraction()->float:
    poll_loading()
    if loading_total<=0: return 1.
    return float(loading_done)/float(loading_total)

func all_loaded()->bool:
    poll_loading()
    return queued.is_empty()

func _get_sample(key:String):
    if samples.has(key): return samples[key]
    var path:="res://audio/"+key+".ogg"
    if ResourceLoader.exists(path):
        samples[key]=load(path)
        return samples[key]
    return null

func chime_sound():
    var sounds:=AudioStreamWAV.new()
    sounds.mix_rate=22050
    sounds.format=AudioStreamWAV.FORMAT_16_BITS
    var total:=int(sounds.mix_rate*1.05)
    var data:=PackedByteArray()
    data.resize(total*2)
    for n in total:
        var t:=float(n)/sounds.mix_rate
        var out:=0.
        if t<.45:
            out=.34*sin(TAU*783.99*t)*exp(-t*5.5)+.11*sin(TAU*1567.98*t)*exp(-t*9.)
        else:
            var u:=t-.45
            out=.34*sin(TAU*659.25*u)*exp(-u*5.)+.11*sin(TAU*1318.5*u)*exp(-u*9.)
        data.encode_s16(n*2,int(clampf(out,-1,1)*32000))
    sounds.data=data
    return sounds

func silence():
    for p in get_children(): p.stream_paused=true

func launch(engine:String):
    for p in get_children(): p.stream_paused=false
    engines.stop()
    engines.stream=samples.get(engine,_get_sample(engine))
    if engines.stream!=null: engines.stream.loop=true
    engines.volume_db=-32.
    engines.play()
    radio.stop()
    callout.stop()
    chime.stop()
    pending.clear()
    next=16.
    due=.57
    next_warning=0.
    next_gear=0.
    caption=""
    warning=""
    previous="contact"
    chatter=0

func request(s,key:String):
    if not enabled: enabled=true
    pending.clear()
    match key:
        "clear":
            if s.ground:
                if s.gate_mode and s.gate_stage==4:
                    s.request_clearance()
                elif s.gate_mode and s.gate_stage==1:
                    s.start_pushback()
                else:
                    pending.append_array(["pilot1","delivery"])
            else:
                var result:="outside"
                if s.final_cone():
                    result="cleared" if s.gear else "gear"
                    s.cleared=s.gear
                pending.append_array(["pilot2",result])
        "wx": pending.append_array(["pilot3",WX[s.weather]])
        "traffic": pending.append_array(["pilot5","traffic"])
        "around":
            if not s.ground:
                pending.append("pilot4")
                s.go_around()
            else: pending.append("contact")
        "ack": pending.append_array(["pilot6","repeat"])
        "say": pending.append(previous)
    next=s.time+24.
    due=s.time+.08

func play_warning(key:String):
    warning=LINES[key]
    callout.stream=_get_sample(key)
    callout.play()

func tick(s):
    var v:float=s.speed/137.
    var outside:bool=s.camera not in [1,2,3]
    var n1:float=clampf(maxf(s.power,.86 if s.reverse else 0.),0.,1.)
    # A shut-down engine still windmills in the airflow, so its note fades in with speed.
    var windmill:float=0. if s.running else clampf(s.speed/150.,0.,.62)
    var quiet:=radio.playing or callout.playing
    var db:float=-12. if quiet else 0.
    if not outside: db-=4.5
    # Fan note tracks N1, brighter from outside and softer through the cabin wall.
    engines.volume_db=db-19.+16.*sqrt(n1)+5.*windmill
    engines.pitch_scale=(.66+.98*pow(n1,.72))*(1.07 if outside else .96)+.2*windmill
    rumble.volume_db=db-26.+14.*n1+6.*windmill
    rumble.pitch_scale=.6+1.15*pow(n1,.8)
    wind.volume_db=db-49.+34.*minf(1.25,v)
    wind.pitch_scale=.65+minf(.63,v*.55)
    noise.volume_db=-15. if s.weather in [2,3] else (-35. if radio.playing else -66.)
    noise.pitch_scale=1.3 if s.weather==2 else .92
    ground.volume_db=db-37.+24.*minf(1.,v*2.) if s.ground and s.speed>2 else -70.
    ground.pitch_scale=clampf(.42+v,.5,1.7)
    whine.volume_db=db-42.+27.*power if s.running else -70.
    whine.pitch_scale=.45+.9*power
    radio.volume_db=-15. if callout.playing else -1.
    for key in s.actions:
        if key.begins_with("alt"): play_warning(key)
        elif enabled: pending.append(key)
    s.actions.clear()
    if not callout.playing: warning=""
    if s.time>next_warning and not s.ground:
        if s.stall:
            play_warning("stall")
            next_warning=s.time+3.3
        elif s.vz< -7. and s.agl()<75.:
            play_warning("pull")
            next_warning=s.time+3.
    if enabled and not s.ground and not s.gear and s.agl()<133. and s.vz< -1. and s.time>next_gear:
        pending.push_front("gear")
        next_gear=s.time+23.
    if not enabled:
        radio.stop()
        caption=""
        pending.clear()
        return
    if s.time>next and pending.is_empty() and not radio.playing and s.agl()>65.:
        var seq:Array=[["jet4","other"],["jet1","other2"],["jet5"],["jet2"],["jet3"]][chatter%5]
        pending.append_array(seq)
        next=s.time+28.
        chatter+=1
    if not radio.playing and s.time>due:
        if s.time>stamp: caption=""
        if pending.is_empty(): return
        var key:String=pending.pop_front()
        var pilot:=key.begins_with("pilot")
        var other:=key.begins_with("jet")
        if pilot:
            speaker="COASTAL 23"
        elif other:
            speaker="TRAFFIC"
        elif key.begins_with("cabin_"):
            speaker="CABIN CREW"
        elif key in GROUND_LINES:
            speaker="BAY GROUND"
        elif key in ["depart","climbing","other2"]:
            speaker="BAY DEPARTURE"
        elif key in ["outside","arrival","missed"]:
            speaker="BAY APPROACH"
        else:
            speaker="BAY TOWER"
        if key in ATC_REPLIES: previous=key
        caption=LINES[key]
        radio.stream=_get_sample(key)
        radio.play()
        if key.begins_with("cabin_"): chime.play()
        due=s.time+radio.stream.get_length()+.31
        stamp=due+.5

func apply_mute(value:bool):
    muted=value
    AudioServer.set_bus_mute(0,muted)

