extends Node3D
const Flight=preload("res://flight.gd")
const Jet=preload("res://jet.gd")
const World=preload("res://world.gd")
const Radio=preload("res://radio.gd")
const DeckUI=preload("res://panel.gd")
const Globe=preload("res://globe.gd")
const HOURS=[6.45,11.6,17.51,22.25]
const TIMES=["Dawn","Day","Sunset","Night"]
const QUALITY_NAMES=["Performance","Balanced","High"]
var world=World.new()
var s=Flight.new()
var radio=Radio.new()
var globe=Globe.new()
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
var orbit:=Vector2(-2.24,.22)
var flyby_set:=false
var map_visible:=false
var globe_visible:=false
var search_text:=""
var search_results:Array=[]
var quality:=1
var tilt:=false
var trim:=Vector3.ZERO
var help:=true
var show_hud:=true
var selected_rate:=1
var evolving:=false

func _ready():
    add_child(world)
    world.setup()
    add_child(globe)
    globe.setup()
    add_child(view)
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

func apply_quality():
    var scale:float=[.72,.85,1.02][quality]
    var msaa:int=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
    var shadow:int=[1024,2048,4096][quality]
    get_viewport().scaling_3d_scale=scale
    get_viewport().msaa_3d=msaa
    RenderingServer.directional_shadow_atlas_set_size(shadow,true)

func load_preferences():
    var cfg:=ConfigFile.new()
    if cfg.load("user://flight_preferences.cfg")!=OK: return
    airframe=clampi(int(cfg.get_value("deck","airframe",0)),0,Jet.FLEET.size()-1)
    paint=clampi(int(cfg.get_value("deck","paint",0)),0,Jet.FLEET[airframe][8].size()-1)
    weather=clampi(int(cfg.get_value("deck","weather",0)),0,5)
    hour=clampi(int(cfg.get_value("deck","hour",2)),0,3)
    mode=clampi(int(cfg.get_value("deck","mode",0)),0,3)
    selected_rate=clampi(int(cfg.get_value("deck","rate",1)),0,3)
    evolving=bool(cfg.get_value("deck","dynamic",false))
    quality=clampi(int(cfg.get_value("deck","quality",1)),0,2)
    tilt=bool(cfg.get_value("controls","tilt",false))
    help=bool(cfg.get_value("controls","guides",true))

func save_preferences():
    var cfg:=ConfigFile.new()
    for key in ["airframe","paint","weather","hour","mode"]:
        cfg.set_value("deck",key,get(key))
    cfg.set_value("deck","rate",selected_rate)
    cfg.set_value("deck","dynamic",evolving)
    cfg.set_value("deck","quality",quality)
    cfg.set_value("controls","tilt",tilt)
    cfg.set_value("controls","guides",help)
    cfg.save("user://flight_preferences.cfg")

func make_jet():
    if is_instance_valid(plane):
        if airframe==plane.kind and plane.scheme==Jet.FLEET[airframe][8][paint]:
            plane.visible=true
            return
        plane.visible=false
        plane.queue_free()
    plane=Jet.new()
    add_child(plane)
    plane.build(airframe,paint)

func open_desk():
    in_flight=false
    radio.silence()
    panel.release_all()
    screen="desk"
    show_hud=true
    make_jet()
    s=Flight.new()
    s.configure(airframe,2,weather,HOURS[hour],plane.wheel_height)
    s.pos=Vector3(2260,755,467)
    s.actions.clear()
    s.legs=0
    s.flap_amount=0
    s.power=.73
    world.tick(s,0)
    position_camera(0.)

func start():
    make_jet()
    panel.release_all()
    screen=""
    in_flight=true
    s=Flight.new()
    s.configure(airframe,mode,weather,HOURS[hour],plane.wheel_height)
    s.auto_weather=evolving
    s.day_rate=selected_rate
    show_hud=true
    flyby_set=false
    if tilt: trim=Input.get_accelerometer()
    world.tick(s,0)
    position_camera(0.)
    radio.launch(Jet.FLEET[airframe][9])
    radio.tick(s)
    print("SkyRealism flight started")

func switch_page(page:String):
    panel.release_all()
    screen=page
    if in_flight:
        for p in radio.get_children(): p.stream_paused=halted()
        if page=="": trim=Input.get_accelerometer()
    panel.queue_redraw()

func halted()->bool:
    return screen in ["pause","conditions","help","credits","failed","search","location"]

func refresh_search():
    search_results=globe.search_airports(search_text)

func choose_airport(code:String)->bool:
    if not globe.set_destination(code): return false
    globe_visible=true
    map_visible=true
    return true

func start_location(key:String):
    match key:
        "loc_runway": mode=0
        "loc_final": mode=1
        "loc_cruise": mode=2
        "loc_gate": mode=3
        _: return
    save_preferences()
    start()

func _notification(what):
    if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        if in_flight and screen!="failed": switch_page("pause")
    if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(panel):
        if screen=="desk": get_tree().quit()
        elif screen=="failed": open_desk()
        elif screen=="pause": switch_page("")
        elif screen in ["credits","help","location"]: switch_page("pause" if in_flight else "desk")
        elif screen=="search": switch_page("" if in_flight else "desk")
        else: switch_page("pause" if screen=="" else "")

func _physics_process(dt):
    if not in_flight or halted(): return
    if tilt and not panel.stick_active():
        var acc:=Input.get_accelerometer()
        var cmd:=Vector2(acc.x-trim.x,trim.z-acc.z)*.25
        if cmd.length()<.108: cmd=Vector2.ZERO
        s.stick=s.stick.lerp(cmd.limit_length(1.),.2)
    s.physics(dt)
    if not s.ground and world.collision(s.pos): s.failed="Terrain or building contact"
    if not s.failed.is_empty():
        switch_page("failed")
        return
    radio.tick(s)

func _process(dt):
    if halted(): return
    t+=dt
    if not in_flight: s.time=t
    world.tick(s,dt)
    position_camera(dt)
    globe.set_active(in_flight and map_visible and globe_visible and screen=="")
    panel.queue_redraw()

func position_camera(dt:float):
    var span:float=plane.span
    var length:float=plane.body_length
    var radius:float=plane.r
    plane.position=s.pos
    plane.animate(dt,s)
    view.near=.47
    if not in_flight:
        var yaw:= -1.31
        var b:=Basis(Vector3.UP,yaw)
        plane.basis=b*Basis.from_euler(Vector3(.034,0,-.119+.036*sin(.216*t)))
        view.fov=32.
        var angle:float=-2.35+.12*sin(t*.12)
        var arm:=b*Vector3(sin(angle),.18+.055*sin(t*.147),cos(angle)).normalized()
        var right:=Vector3.UP.cross(arm).normalized()
        var extent:=maxf(span,length*.98)
        var focus:Vector3=s.pos-right*extent*.284+Vector3.UP*extent*.012
        view.position=focus+arm*extent*1.86
        view.look_at(focus)
        return
    var yaw_basis:=Basis(Vector3.UP,-s.hdg)
    var b:=Basis.from_euler(Vector3(s.pitch,-s.hdg,-s.bank),EULER_ORDER_YXZ)
    plane.basis=b
    plane.visible=s.camera!=1
    var shake:float=(s.view_shake+(.016*s.speed/75. if s.ground else .0))*(sin(t*48.)+.5*cos(t*107.))
    var a:=Vector3.UP*shake
    if s.camera!=5: flyby_set=false
    match s.camera:
        0:
            view.fov=47.
            view.position=s.pos+yaw_basis*Vector3(0,.295*span,1.31*span)+a
            view.look_at(s.pos+yaw_basis*Vector3(0,.083*span,-.27*span))
            view.rotate_object_local(Vector3.BACK,-s.bank*.188)
        1:
            view.near=.2
            view.fov=64.
            view.position=s.pos+b*Vector3(-.41*radius,radius*.443,-.397*length)+a*.21
            view.basis=b*Basis(Vector3.RIGHT,-.121)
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
    match key:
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
        "menu": open_desk()
        "pause","help","credits","conditions","atc","ap","cam","systems":
            switch_page("" if screen==key else key)
        "locations":
            switch_page("" if screen=="location" else "location")
        "globe_search":
            search_text=""
            refresh_search()
            switch_page("search")
        "icao_del":
            if search_text.length()>0: search_text=search_text.left(search_text.length()-1)
            refresh_search()
        "icao_clear":
            search_text=""
            refresh_search()
        "icao_ok":
            refresh_search()
            if search_results.is_empty():
                s.tell("No airport found for "+search_text,2.)
            else:
                choose_airport(String(search_results[0].code))
                switch_page("")
        "back": switch_page(("pause" if in_flight else "desk") if screen in ["credits","help","location"] else ("" if screen!="search" or in_flight else "desk"))
        "sound": radio.apply_mute(not radio.muted)
        "voices": radio.enabled=not radio.enabled
        "tilt":
            trim=Input.get_accelerometer()
            tilt=not tilt
        "guides": help=not help
        "map": map_visible=not map_visible
        "globe":
            map_visible=true
            globe_visible=not globe_visible
            if globe_visible:
                globe.face_home()
                globe.set_route(globe.dest)
        "globe_route": globe.set_route(globe.dest+1)
        "pushback": s.start_pushback()
        "clearance": s.request_clearance()
        "finish": s.finish_services()
        "fast":
            s.services_fast=not s.services_fast
            s.tell("Ground services x8" if s.services_fast else "Ground services x1",2.)
        "taxi_in": s.start_taxi_in()
        "quality":
            quality=(quality+1)%3
            apply_quality()
            save_preferences()
        "engine":
            if s.ground and (s.speed<3. or (s.gate_mode and s.gate_stage==2)):
                s.running=not s.running
                s.gas=0.
                s.reverse=false
                s.brakes=not s.running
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
            if key.begins_with("loc_"):
                start_location(key)
            elif key.begins_with("icao_"):
                var letter:=key.substr(5)
                if letter.length()==1 and search_text.length()<4:
                    search_text+=letter
                    refresh_search()
            elif key.begins_with("pick_"):
                var index:=int(key.substr(5))
                if index>=0 and index<search_results.size():
                    choose_airport(String(search_results[index].code))
                    switch_page("")
            elif key.begins_with("view"):
                s.camera=int(key.right(1))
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

