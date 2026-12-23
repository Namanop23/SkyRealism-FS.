extends Node3D
const Flight=preload("res://flight.gd")
const Jet=preload("res://jet.gd")
const World=preload("res://world.gd")
const Deck=preload("res://deck.gd")
const Cabin=preload("res://cabin.gd")
const Ramp=preload("res://ramp.gd")
const Journey=preload("res://journey.gd")
var deck
var cabin
var ramp=Ramp.new()
var route:=0
var fps_mode:=1
var real_time:=true
var last_shift:=0.
var redraw_time:=0.
const Radio=preload("res://radio.gd")
const DeckUI=preload("res://panel.gd")
const HOURS=[6.45,11.6,17.51,22.25]
const TIMES=["Dawn","Day","Sunset","Night"]
var world=World.new()
var s=Flight.new()
var radio=Radio.new()
var plane
var view:=Camera3D.new()
var panel
var screen:="desk"
var airframe:=0
var paint:=0
var weather:=0
var hour:=2
var mode:=0
var in_flight:=false
var t:=0.
var unit_index:=0
var intake_angle:=.31
var orbit:=Vector2(-2.24,.22)
var flyby_set:=false
var map_visible:=false
var atlas_open:=false
var tilt:=false
var trim:=Vector3.ZERO
var help:=true
var show_hud:=true
var selected_rate:=1
var evolving:=false

func _ready():
    add_child(world)
    world.setup()
    add_child(view)
    add_child(ramp)
    view.near=.56
    view.far=29000
    view.current=true
    add_child(radio)
    panel=DeckUI.new()
    panel.root=self
    add_child(panel)
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    load_preferences()
    apply_quality()
    open_desk()
    print("SkyRealism Bay flight deck loaded")

func load_preferences():
    var cfg:=ConfigFile.new()
    if cfg.load("user://flight_preferences.cfg")!=OK: return
    airframe=clampi(int(cfg.get_value("deck","airframe",0)),0,Jet.FLEET.size()-1)
    paint=clampi(int(cfg.get_value("deck","paint",0)),0,Jet.FLEET[airframe][8].size()-1)
    weather=clampi(int(cfg.get_value("deck","weather",0)),0,5)
    hour=clampi(int(cfg.get_value("deck","hour",2)),0,3)
    mode=clampi(int(cfg.get_value("deck","mode",0)),0,3)
    route=clampi(int(cfg.get_value("deck","route",0)),0,1)
    fps_mode=clampi(int(cfg.get_value("deck","fps_mode",1)),0,2)
    real_time=bool(cfg.get_value("deck","real_time",true))
    selected_rate=clampi(int(cfg.get_value("deck","rate",1)),0,3)
    evolving=bool(cfg.get_value("deck","dynamic",false))
    tilt=bool(cfg.get_value("controls","tilt",false))
    help=bool(cfg.get_value("controls","guides",true))

func save_preferences():
    var cfg:=ConfigFile.new()
    for key in ["airframe","paint","weather","hour","mode","route","fps_mode","real_time"]:
        cfg.set_value("deck",key,get(key))
    cfg.set_value("deck","rate",selected_rate)
    cfg.set_value("deck","dynamic",evolving)
    cfg.set_value("controls","tilt",tilt)
    cfg.set_value("controls","guides",help)
    cfg.save("user://flight_preferences.cfg")

func apply_quality():
    var vp:=get_viewport()
    vp.scaling_3d_scale=[.86,1.,.70][fps_mode]
    vp.msaa_3d=Viewport.MSAA_DISABLED if fps_mode==2 else Viewport.MSAA_2X
    world.sun.shadow_enabled=fps_mode!=2
    world.sun.directional_shadow_max_distance=325. if fps_mode==1 else 178.
    Engine.max_fps=40 if fps_mode==2 else 60

func make_jet():
    if is_instance_valid(plane):
        if airframe==plane.kind and plane.scheme==Jet.FLEET[airframe][8][paint]:
            plane.visible=true
            return
        for old in [plane,deck,cabin]:
            if is_instance_valid(old):
                old.visible=false
                old.queue_free()
        deck=null
        cabin=null
    plane=Jet.new()
    add_child(plane)
    plane.build(airframe,paint)
    world.hero=plane

func open_desk():
    atlas_open=false
    map_visible=false
    in_flight=false
    radio.silence()
    panel.release_all()
    screen="desk"
    show_hud=true
    make_jet()
    if deck: deck.visible=false
    if cabin: cabin.visible=false
    s=Flight.new()
    s.configure(airframe,2,weather,HOURS[hour],plane.wheel_height)
    s.pos=Vector3(2190,454,-2320)
    s.actions.clear()
    s.legs=0
    s.flap_amount=0
    s.power=.73
    s.shafts.setup(airframe,true,.73)
    world.tick(s,0)
    position_camera(0.)

func start(test_engines:=false):
    make_jet()
    panel.release_all()
    screen=""
    in_flight=true
    s=Flight.new()
    unit_index=0
    intake_angle=.17
    if deck: deck.seat=Vector2.ZERO
    s.configure(airframe,0 if test_engines else mode,weather,HOURS[hour],plane.wheel_height)
    if test_engines:
        print("SkyRealism engine test")
        s.runup=true
        s.running=false
        s.reverse=false
        s.power=0.
        s.brakes=true
        s.camera=10
        s.actions.clear()
        s.shafts.setup(airframe,false,0.)
        map_visible=false
    elif mode==3:
        s.trip.begin(s,route,plane.body_length,airframe==6 or plane.scheme=="UPS",real_time)
        print("SkyRealism gate start EWR to ",Journey.CODES[route])
        orbit=Vector2(-.91,.278)
    else:
        orbit=Vector2(-2.24,.22)
    last_shift=0.
    s.auto_weather=evolving
    s.day_rate=selected_rate
    show_hud=true
    flyby_set=false
    if tilt: trim=Input.get_accelerometer()
    world.tick(s,0)
    position_camera(0.)
    radio.launch(Jet.FLEET[airframe][9],s)
    radio.plant.listener(s,view,plane,unit_index)
    radio.tick(s)
    print("SkyRealism flight started")

func switch_page(page:String):
    if atlas_open:
        atlas_open=false
        map_visible=false
    panel.release_all()
    panel.focus_display=-1
    screen=page
    if in_flight:
        for p in radio.get_children(): p.stream_paused=halted()
        if page=="": trim=Input.get_accelerometer()
    panel.queue_redraw()

func halted()->bool:
    return screen in ["pause","conditions","help","credits","failed"]

func _notification(what):
    if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        if in_flight and screen!="failed": switch_page("pause")
    if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(panel):
        if atlas_open: act("map")
        elif screen=="desk": get_tree().quit()
        elif screen=="failed": open_desk()
        elif screen=="pause": switch_page("")
        elif screen in ["credits","help"]: switch_page("pause" if in_flight else "desk")
        else: switch_page("pause" if screen=="" else "")

func _physics_process(dt):
    if not in_flight or halted(): return
    if not atlas_open and not s.runup and tilt and not panel.stick_active() and not s.trip.locked() and not s.trip.assisted:
        var acc:=Input.get_accelerometer()
        var cmd:=Vector2(acc.x-trim.x,trim.z-acc.z)*.25
        if cmd.length()<.108: cmd=Vector2.ZERO
        s.stick=s.stick.lerp(cmd.limit_length(1.),.2)
    s.physics(dt)
    if s.trip.shift!=last_shift:
        world.update_tiles(s)
        last_shift=s.trip.shift
        flyby_set=false
        s.tell("Entering "+Journey.NAMES[route]+" sector")
    if not s.ground and world.collision(s.pos): s.failed="Terrain or building contact"
    if not s.failed.is_empty():
        switch_page("failed")
        return
    radio.plant.listener(s,view,plane,unit_index)
    radio.tick(s)

func _process(dt):
    if halted(): return
    t+=dt
    if not in_flight:
        s.time=t
        s.shafts.step(s,dt)
    world.tick(s,dt)
    position_camera(dt)
    redraw_time+=dt
    if redraw_time>=1./30. or not panel.held.is_empty():
        redraw_time=0.
        panel.queue_redraw()

func position_camera(dt:float):
    var span:float=plane.span
    var length:float=plane.body_length
    var radius:float=plane.r
    plane.position=s.pos
    plane.animate(dt,s)
    ramp.visible=absf(s.pos.x)<4000. and absf(s.pos.z)<4800.
    if ramp.visible: ramp.tick(s,plane,world.clock)
    if deck and s.camera not in [1,8] and deck.visible: deck.visible=false
    if cabin and s.camera!=6 and cabin.visible: cabin.visible=false
    view.near=.47
    if not in_flight:
        var yaw:= -1.62
        var b:=Basis(Vector3.UP,yaw)
        plane.basis=b*Basis.from_euler(Vector3(.05,0,-.262+.044*sin(.216*t)))
        view.fov=29.3
        var angle:float=-2.265+.166*sin(t*.12)
        var arm:=b*Vector3(sin(angle),.178+.052*sin(t*.147),cos(angle)).normalized()
        var right:=Vector3.UP.cross(arm).normalized()
        var extent:=maxf(span,length*.98)
        var focus:Vector3=s.pos-right*extent*.286+Vector3.UP*extent*.012
        view.position=focus+arm*extent*1.64
        view.look_at(focus)
        return
    var yaw_basis:=Basis(Vector3.UP,-s.hdg)
    var b:=Basis.from_euler(Vector3(s.pitch,-s.hdg,-s.bank),EULER_ORDER_YXZ)
    plane.basis=b
    plane.visible=s.camera not in [1,6,8]
    var shake:float=(s.view_shake+(.016*s.speed/75. if s.ground else .0))*(sin(t*48.)+.5*cos(t*107.))
    var a:=Vector3.UP*shake
    if s.camera!=5: flyby_set=false
    match s.camera:
        0:
            view.fov=47.
            view.position=s.pos+yaw_basis*Vector3(-.067*span,.31*span,1.18*span)+a
            view.look_at(s.pos+yaw_basis*Vector3(0,.083*span,-.27*span))
            view.rotate_object_local(Vector3.BACK,-s.bank*.188)
        1,8:
            view.near=.059
            view.fov=64.
            if deck==null:
                deck=Deck.new()
                view.add_child(deck)
                deck.build(airframe,view)
            deck.tick(s)
            view.position=s.pos+b*Vector3(-.41*radius,radius*.443,-.397*length)+a*.21
            view.basis=b*Basis(Vector3.RIGHT,-.145)*deck.head(s.camera==8)
        6:
            view.near=.061
            view.fov=70.
            if cabin==null:
                cabin=Cabin.new()
                add_child(cabin)
                cabin.build(plane)
            if not cabin.visible: cabin.visible=true
            cabin.basis=b
            cabin.position=s.pos+b*Vector3(0,plane.door_home.y-.92,-.376*length)
            cabin.tick(s)
            view.position=cabin.position+b*Vector3(.025,1.508,minf(12.75,cabin.row_count*.835-.36))
            view.basis=b*Basis(Vector3.RIGHT,-.076)
        7:
            view.fov=51.
            if s.trip.active and s.pos.distance_to(s.trip.stand)<75.:
                view.position=s.trip.stand+Vector3(.161*length,9.1,.946*span)
                view.look_at(s.pos+b*Vector3(0,1.8,-.159*length))
            else:
                view.position=s.pos+b*Vector3(.728*span,.096*span,-.904*length)
                view.look_at(s.pos+b*Vector3(0,0,-.055*length))
        10,11:
            view.near=.087
            var unit=plane.fans[unit_index]
            var u:float=plane.eng
            var sig:=signf(unit.position.x)
            var forward:bool=s.camera==10
            var aim:Vector3=unit.position+Vector3.BACK*u*(-1.1 if forward else .81)
            var offset:=Vector3(sig*intake_angle,.064 if forward else -.139,-1. if forward else 1.).normalized()
            view.fov=40.5 if s.runup and forward else (33.4 if forward else 39.8)
            view.position=s.pos+b*(aim+offset*u*(4.19 if forward else 4.42))
            view.look_at(s.pos+b*(aim+Vector3(sig*-.11,.0,0.)*u),b.y)
        9:
            view.position=Vector3(-174,67,597)
            view.fov=clampf(rad_to_deg(2*atan(.71*span/maxf(10.,view.position.distance_to(s.pos)))),3.2,55.)
            view.look_at(s.pos)
        2,3:
            view.near=.109
            view.fov=62.
            var side:float=-1. if s.camera==2 else 1.
            view.position=s.pos+b*Vector3(side*(radius+.28),.475*radius,-.178*length)
            var focus:=Vector3(side*span*.269,-.45*radius,.036*length)
            view.look_at(s.pos+b*focus,b.y)
        4:
            view.fov=41.
            var offset:=Vector3(sin(orbit.x)*cos(orbit.y),sin(orbit.y),cos(orbit.x))
            view.position=s.pos+yaw_basis*offset*span*1.26
            view.position.y=maxf(view.position.y,2.4)
            view.look_at(s.pos)
        5:
            if not flyby_set or view.position.distance_to(s.pos)>maxf(235.,s.speed*3.48):
                flyby_set=true
                view.position=s.pos+yaw_basis*Vector3(1.35*span,span*.154,-maxf(length*1.75,s.speed*2.63))
            view.fov=clampf(rad_to_deg(2*atan(.692*span/maxf(10.,view.position.distance_to(s.pos)))),12,52)
            view.look_at(s.pos)

func act(key:String):
    if in_flight and s.runup and key in ["brk","rev","gear","hold","ils","flap","spoiler"]:
        return
    if in_flight and s.trip.active:
        if key=="journey":
            s.trip.command(s)
            panel.queue_redraw()
            return
        if key in ["powerup","apu"]:
            if (key=="powerup" and s.trip.phase==Journey.COLD) or (key=="apu" and s.trip.phase==Journey.POWER) or (key=="powerup" and s.trip.phase==Journey.SHUTDOWN and not s.running):
                s.trip.command(s)
            else: s.tell("Gate checklist   •   "+s.trip.title(s))
            return
        if key=="engine" and s.trip.phase in [Journey.RELEASE,Journey.SHUTDOWN]:
            if (s.trip.phase==Journey.RELEASE and not s.running) or (s.trip.phase==Journey.SHUTDOWN and s.running): s.trip.command(s)
            return
        if key in ["engine","brk","rev","spoiler","flap","flap-","flap+"] and s.trip.locked():
            s.tell("Ground crew in control   •   "+s.trip.title(s))
            return
        if key in ["hold","ils","s+","s-","a+","a-","h+","h-","gear","flap","brk","rev","spoiler","radioaround"]:
            s.trip.assisted=false
            if s.trip.rotation: s.stick=Vector2.ZERO
            s.trip.rotation=false
    elif key in ["powerup","apu"]:
        if s.ground and s.speed<.4 and not s.running:
            if key=="powerup":
                s.trip.battery=not s.trip.battery
                if not s.trip.battery: s.trip.apu=false
            elif s.trip.battery: s.trip.apu=not s.trip.apu
        else: s.tell("Switch engines off while parked")
        return
    match key:
        "quality":
            fps_mode=(fps_mode+1)%3
            apply_quality()
            save_preferences()
        "route":
            if mode==3: route=1-route
            mode=3
            save_preferences()
        "quick":
            mode=0
            save_preferences()
        "timing":
            real_time=not real_time
            save_preferences()
        "finish_service":
            if in_flight and s.trip.active: s.trip.finish_service(s)
        "forward":
            if deck: deck.seat=Vector2.ZERO
        "console":
            act("view1" if s.camera==8 else "view8")
        "prev","next":
            airframe=posmod(airframe+(1 if key=="next" else -1),Jet.FLEET.size())
            paint=0
            open_desk()
        "paint+","paint-":
            paint=posmod(paint+(1 if key=="paint+" else -1),Jet.FLEET[airframe][8].size())
            open_desk()
        "mode": mode=(mode+1)%4
        "wx":
            weather=(weather+1)%6
            s.change_weather(weather)
        "time":
            hour=(hour+1)%4
            s.hour=HOURS[hour]
        "start": start()
        "runup": start(true)
        "nextunit":
            unit_index=(unit_index+1)%plane.fans.size()
            position_camera(0.)
        "idle":
            s.gas=0.
        "full":
            if s.running:
                s.gas=1.
                print("Static thrust set")
        "release":
            if s.runup and s.shafts.ready and s.running:
                s.runup=false
                s.brakes=false
                s.actions.append("delivery")
                act("view0")
        "testback": open_desk()
        "menu": open_desk()
        "pause","help","credits","conditions","atc","ap","cam","systems":
            switch_page("" if screen==key else key)
        "back": switch_page(("pause" if in_flight else "desk") if screen in ["credits","help"] else "")
        "sound": radio.apply_mute(not radio.muted)
        "voices": radio.enabled=not radio.enabled
        "tilt":
            trim=Input.get_accelerometer()
            tilt=not tilt
        "guides": help=not help
        "map":
            panel.release_all()
            atlas_open=not atlas_open
            map_visible=atlas_open
            if atlas_open: panel.atlas.enter(s)
            panel.queue_redraw()
        "mini_close": map_visible=false
        "atlas_mini":
            panel.release_all()
            atlas_open=false
            map_visible=true
            panel.queue_redraw()
        "atlas_planet","atlas_route","atlas_center","atlas_light","atlas_in","atlas_out":
            panel.atlas.act(key)
            panel.queue_redraw()
        "engine":
            if not s.running and not s.trip.battery:
                s.tell("Turn on battery power")
                return
            if s.ground and s.speed<3.:
                s.running=not s.running
                s.gas=0.
                s.reverse=false
                s.brakes=s.runup or not s.running
                s.tell("Engine start" if s.running else "Engines off")
            else:
                s.tell("Stop on the ground first")
                switch_page("")
        "lamp": s.lights=not s.lights
        "beacon": s.beacon=not s.beacon
        "wipe": s.wipers=not s.wipers
        "flap-","flap+":
            s.manual()
            s.flap=clampi(s.flap+(1 if key=="flap+" else -1),0,3) if s.speed*1.944<255 else 0
        "brk":
            s.brakes=not s.brakes
            if not s.brakes: s.auto_roll=false
        "rev":
            if s.ground:
                s.reverse=not s.reverse
                s.gas=0.
            else: s.tell("Reverse available after touchdown")
        "spoiler":
            s.manual()
            s.spoilers=not s.spoilers
        "flap": s.cycle_flap()
        "gear": s.cycle_gear()
        "hold":
            if s.ap and not s.ils: s.manual()
            else: s.engage(false)
        "ils":
            if s.ils: s.manual()
            else: s.engage(true)
            switch_page("")
        "h+": s.hdg_sel=fposmod(s.hdg_sel+5.,360.)
        "h-": s.hdg_sel=fposmod(s.hdg_sel-5.,360.)
        "s+": s.spd_sel=minf(340.,s.spd_sel+5.)
        "s-": s.spd_sel=maxf(130.,s.spd_sel-5.)
        "a+": s.alt_sel=minf(28000.,s.alt_sel+250.)
        "a-": s.alt_sel=maxf(500.,s.alt_sel-250.)
        "trim+": s.pitch_trim=minf(.098,s.pitch_trim+.012)
        "trim-": s.pitch_trim=maxf(-.098,s.pitch_trim-.012)
        "dynamic":
            evolving=not evolving
            s.auto_weather=evolving
            s.next_weather=s.time+90.
        "rate":
            selected_rate=(s.day_rate+1)%4
            s.day_rate=selected_rate
        "hud":
            show_hud=not show_hud
            switch_page("")
        _:
            if key.begins_with("view"):
                if deck and key=="view1": deck.seat=Vector2.ZERO
                s.camera=clampi(int(key.substr(4)),0,Flight.VIEWS.size()-1)
                flyby_set=false
                switch_page("")
                position_camera(0.)
            elif key.begins_with("radio"):
                radio.request(s,key.substr(5))
                switch_page("")
            elif key.begins_with("weather"):
                weather=int(key.right(1))
                s.change_weather(weather)
            elif key.begins_with("hour"):
                hour=int(key.right(1))
                s.hour=HOURS[hour]
    if key in ["prev","next","paint+","paint-","mode","wx","time","dynamic","rate","tilt","guides"] or key.begins_with("weather") or key.begins_with("hour"):
        save_preferences()
    if screen=="conditions": world.tick(s,0.)
    panel.queue_redraw()

