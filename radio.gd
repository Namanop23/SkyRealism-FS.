extends Node
const LINES={
 "cargo_end":"Ground crew standing by to unload freight.",
 "cargo_start":"Ramp to flight deck. Loading freight now.",
 "goodbye":"We have arrived at the gate. Thank you for flying with us.",
 "taxi":"Coastal two three, taxi via Alpha. Hold short of runway three six.",
 "ground":"Coastal two three, ground. Cleared to push. Stand by for disconnect.",
 "secure":"Cabin crew, prepare for departure.",
 "welcome":"Welcome aboard. Please stow your bags and take your seat.",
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
 "alt10": "Ten."
}

const WX=["wind","cloud","rain","storm","mist","snow"]
var plant=preload("res://engine_audio.gd").new()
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
var last_mix:=-1.

func player():
    var obj:=AudioStreamPlayer.new()
    add_child(obj)
    return obj

func _ready():
    for key in LINES:
        samples[key]=load("res://audio/"+key+".ogg")
    plant.attach(self)
    radio=player()
    callout=player()

func silence():
    for p in get_children(): p.stream_paused=true

func launch(engine:String,s):
    for p in get_children(): p.stream_paused=false
    last_mix=-1.
    plant.reset(engine,s)
    radio.stop()
    callout.stop()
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
    if s.trip.active and s.trip.locked() and key=="clear":
        s.tell("Use the highlighted gate action to continue")
        return
    pending.clear()
    match key:
        "clear":
            if s.ground:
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
    callout.stream=samples[key]
    callout.play()

func mix_output(s):
    plant.mix(s,radio.playing or callout.playing)
    radio.volume_db=-15. if callout.playing else -1.

func tick(s):
    # Dispatch flight events every tick and update gains at 30 Hz.
    if s.time<last_mix or s.time-last_mix>=.032:
        mix_output(s)
        last_mix=s.time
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
    if not s.runup and s.time>next and pending.is_empty() and not radio.playing and s.agl()>65.:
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
        speaker="COASTAL 23" if pilot else ("TRAFFIC" if other else ("BAY DEPARTURE" if key in ["depart","climbing","other2"] else ("BAY APPROACH" if key in ["outside","arrival","missed"] else "BAY TOWER")))
        if not pilot and not other and key not in ["other","other2","repeat"]: previous=key
        if key in ["welcome","secure","goodbye"]: speaker="CABIN CREW"
        if key in ["ground","taxi","cargo_start","cargo_end"]: speaker="RAMP"
        caption=LINES[key]
        radio.stream=samples[key]
        radio.play()
        due=s.time+radio.stream.get_length()+.31
        stamp=due+.5

func apply_mute(value:bool):
    muted=value
    AudioServer.set_bus_mute(0,muted)

