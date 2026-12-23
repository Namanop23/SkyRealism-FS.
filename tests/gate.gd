extends SceneTree
var scene
var ui
var errors:=0

func _initialize():
    call_deferred("run")

func require(condition:bool,key:String):
    if not condition:
        errors+=1
        push_error("Failed: "+key)

func frames(n:=2):
    for i in n:
        await process_frame

func touch(index:int,point:Vector2,pressed:bool):
    var ev:=InputEventScreenTouch.new()
    ev.pressed=pressed
    ev.index=index
    ev.position=point
    ui._input(ev)

func tap(key:String):
    if not ui.buttons.has(key):
        require(false,"no visible button "+key)
        return
    var p:Vector2=ui.buttons[key].get_center()
    touch(2,p,true)
    touch(2,p,false)
    await frames()

func advance(n:int):
    for i in n:
        scene._physics_process(1./60)

func run():
    var prefs:="user://flight_preferences.cfg"
    if FileAccess.file_exists(prefs): DirAccess.remove_absolute(ProjectSettings.globalize_path(prefs))
    scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    ui=scene.panel
    require(scene.loading and not scene.booted,"loading screen starts first")
    while not scene.booted:
        await process_frame
    require(not scene.loading and scene.booted,"staged boot completes")
    await frames()
    # --- Gate departure ---
    scene.mode=3
    scene.weather=0
    scene.hour=1
    scene.airframe=0
    scene.start()
    await frames()
    require(scene.s.gate_mode and scene.s.gate_stage==0,"gate start")
    require(not scene.s.running and scene.s.brakes,"cold and dark at gate")
    require(ui.buttons.has("fast") and ui.buttons.has("finish"),"service buttons")
    await tap("fast")
    require(scene.s.services_fast,"fast services")
    await advance(420)
    await frames()
    require(scene.s.gate_stage==1,"boarding and baggage complete")
    require(scene.s.boarding>=1. and scene.s.baggage>=1.,"service progress")
    require(ui.buttons.has("pushback"),"pushback button")
    await tap("pushback")
    require(scene.s.gate_stage==2,"pushback started")
    await tap("systems")
    await tap("engine")
    require(scene.s.running,"engine start during pushback")
    await tap("back")
    await advance(18*60+90)
    await frames()
    require(scene.s.gate_stage==3,"pushback finished")
    require(scene.s.pos.distance_to(Vector3(-172.,scene.s.height,-40.))<6.,"pushback position")
    require(absf(wrapf(scene.s.hdg-PI,-PI,PI))<.12,"pushback heading")
    # Taxi south on Alpha to the hold short line.
    scene.s.brakes=false
    scene.s.gas=.3
    var guard:=0
    while scene.s.gate_stage==3 and guard<14000:
        scene._physics_process(1./60)
        guard+=1
    scene.s.gas=0.
    scene.s.brakes=true
    await advance(300)
    await frames()
    require(scene.s.gate_stage==4,"hold short reached "+str(scene.s.gate_stage)+" pos "+str(scene.s.pos))
    require(scene.s.failed=="","taxi safe")
    require(ui.buttons.has("clearance"),"clearance button")
    await tap("clearance")
    require(scene.s.gate_stage==5,"takeoff clearance")
    require(scene.s.actions.has("takeoff_clearance") or scene.radio.pending.has("takeoff_clearance") or scene.radio.previous=="takeoff_clearance","clearance radio")
    # Line up and depart from runway 36.
    scene.s.pos=Vector3(0.,scene.s.height,1500.)
    scene.s.hdg=0.
    scene.s.speed=0.
    scene.s.running=true
    scene.s.brakes=false
    scene.s.gas=1.
    for i in 60*70:
        if scene.s.speed>scene.s.approach_speed*1.024: scene.s.stick.y=.72
        scene._physics_process(1./60)
        if scene.s.agl()>100 or scene.s.failed!="": break
    require(scene.s.agl()>99 and scene.s.failed=="","gate departure takeoff "+scene.s.failed)
    require(scene.s.gate_stage==6,"gate stage airborne")
    require(scene.s.status>=2,"status climbing")
    scene.s.stick=Vector2.ZERO
    # --- Announcements and ground radio lines load ---
    require(scene.radio.samples.has("cabin_board") and scene.radio.samples.has("cabin_arrive"),"cabin audio")
    require(scene.radio.samples.has("takeoff_clearance") and scene.radio.samples.has("gate_arrived"),"ground radio audio")
    require(scene.radio.chime.stream.get_length()>0.5,"cabin chime")
    # --- Gate arrival taxi in ---
    scene.start()
    await frames()
    scene.s.gate_stage=6
    scene.s.status=6
    scene.s.ground=true
    scene.s.pos=Vector3(0.,scene.s.height,600.)
    scene.s.hdg=0.
    scene.s.speed=0.
    scene.s.gas=0.
    scene.s.power=.1
    scene.s.running=true
    scene.s.brakes=true
    scene.s.gear=true
    scene.s.legs=1.
    scene.s.flap=0
    scene.s.flap_amount=0.
    scene.s.actions.clear()
    scene.s.taxi_path=[]
    await frames()
    require(ui.buttons.has("taxi_in"),"taxi to gate button")
    await tap("taxi_in")
    require(scene.s.gate_stage==7,"taxi in started")
    guard=0
    while scene.s.gate_stage==7 and guard<60*260:
        scene._physics_process(1./60)
        guard+=1
    await frames()
    require(scene.s.gate_stage==8 and scene.s.gate_complete,"gate arrival")
    require(scene.s.failed=="","taxi in safe")
    require(Vector2(scene.s.pos.x,scene.s.pos.z).distance_to(Vector2(-285.,0.))<5.,"parked at gate "+str(scene.s.pos))
    require(absf(wrapf(scene.s.hdg+PI*.5,-PI,PI))<.12,"gate heading")
    require(not scene.s.running,"engines off at gate")
    require(scene.s.time>60.,"gate to gate time")
    require(scene.radio.previous=="gate_arrived" or scene.radio.caption.begins_with("Coastal two three, Bay Ground"),"arrival radio")
    # --- Earth globe map ---
    scene.act("menu")
    scene.mode=2
    scene.weather=1
    scene.hour=1
    scene.start()
    await frames()
    await tap("map")
    require(ui.buttons.has("globe"),"globe toggle in map")
    await tap("globe")
    await frames()
    require(scene.globe_visible and ui.buttons.has("globe_drag"),"globe active")
    require(scene.globe.viewport.render_target_update_mode!=SubViewport.UPDATE_ALWAYS,"globe redraws on demand only")
    var info0:Dictionary=scene.globe.route_info(scene.s.kind)
    require(info0.nm>500. and info0.nm<9000.,"route distance "+str(info0.nm))
    require(info0.minutes>60. and info0.minutes<1500.,"route duration "+str(info0.minutes))
    var before:float=scene.globe.rot_y
    var c:Vector2=ui.buttons.get("globe_drag",Rect2()).get_center()
    touch(4,c,true)
    var drag_ev:=InputEventScreenDrag.new()
    drag_ev.index=4
    drag_ev.position=c+Vector2(42,0)
    ui._input(drag_ev)
    touch(4,c+Vector2(42,0),false)
    require(absf(scene.globe.rot_y-before)>0.1,"globe drag rotation")
    var old_dest:int=scene.globe.dest
    await tap("globe_route")
    require(scene.globe.dest!=old_dest,"globe route change")
    var info1:Dictionary=scene.globe.route_info(scene.s.kind)
    require(absf(info1.nm-info0.nm)>.1,"route distance changes")
    require(scene.globe.distance_check(),"great circle")
    # --- Airport database and ICAO search ---
    var airport_count:int=scene.globe.airports.size()
    require(airport_count>1000,"airport database "+str(airport_count))
    require(String(scene.globe.airport_info("KSFO").name).contains("San Francisco"),"airport lookup KSFO")
    await tap("globe_search")
    require(scene.screen=="search","search screen opens")
    require(ui.buttons.has("icao_K") and ui.buttons.has("icao_ok") and ui.buttons.has("pick_0"),"search keypad and results")
    for ch in "KSFO": await tap("icao_"+ch)
    require(scene.search_text=="KSFO","typed ICAO code")
    require(scene.search_results.size()>0 and String(scene.search_results[0].code)=="KSFO","search finds KSFO")
    await tap("pick_0")
    require(scene.screen=="" and scene.globe_visible,"picked airport closes search")
    require(String(scene.globe.dest_data.code)=="KSFO","globe destination "+str(scene.globe.dest_data.get("code","")))
    var info_sfo:Dictionary=scene.globe.route_info(scene.s.kind)
    require(info_sfo.code=="KSFO" and info_sfo.nm>5000. and info_sfo.nm<6500.,"searched route info "+str(info_sfo.nm))
    require(scene.globe.pick_node.visible,"searched airport marker")
    await tap("globe_search")
    for ch in "ZZZZ": await tap("icao_"+ch)
    require(scene.search_results.is_empty(),"no false match for ZZZZ")
    await tap("icao_del")
    require(scene.search_text=="ZZZ","delete key")
    await tap("icao_clear")
    require(scene.search_text=="" and scene.search_results.size()>=5,"clear search shows featured")
    await tap("icao_ok")
    require(scene.screen=="" and String(scene.globe.dest_data.code)==String(scene.globe.FEATURED[0].code),"find picks first featured")
    require(not scene.globe.pick_node.visible,"featured airport uses built in marker")
    # Airport names are searchable with four letters too.
    await tap("globe_search")
    for ch in "DUBA": await tap("icao_"+ch)
    require(scene.search_results.size()>0 and String(scene.search_results[0].code)=="OMDB","name search DUBA finds OMDB")
    await tap("back")
    require(scene.screen=="","search back returns to flight")
    # --- Start location chooser ---
    scene.act("menu")
    await frames()
    require(ui.buttons.has("locations"),"locations button on flight deck")
    await tap("locations")
    require(scene.screen=="location","location screen opens")
    require(ui.buttons.has("loc_gate") and ui.buttons.has("loc_runway") and ui.buttons.has("loc_final") and ui.buttons.has("loc_cruise"),"location start options")
    require(String(scene.globe.airport_info("SMBY").name).contains("Meridian Bay"),"home airport info")
    await tap("loc_runway")
    await frames()
    require(scene.in_flight and scene.mode==0 and scene.screen=="","runway start from location")
    scene.act("pause")
    await frames()
    require(ui.buttons.has("locations"),"locations button in pause")
    await tap("locations")
    require(scene.screen=="location","location from pause")
    await tap("loc_final")
    await frames()
    require(scene.in_flight and scene.mode==1 and scene.screen=="","final approach from location")
    scene.act("menu")
    await frames()
    await tap("locations")
    await tap("loc_gate")
    await frames()
    require(scene.in_flight and scene.mode==3 and scene.s.gate_mode,"gate start from location")
    require(scene.s.gate_stage==0 and not scene.s.running,"gate start is cold and dark")
    scene.act("pause")
    await frames()
    await tap("locations")
    await tap("back")
    require(scene.screen=="pause","location back returns to pause")
    scene.act("back")
    await frames()
    # --- Interactive cockpit ---
    scene.act("menu")
    scene.mode=2
    scene.weather=1
    scene.start()
    await frames()
    scene.act("view1")
    await frames()
    require(ui.buttons.has("ap") and ui.buttons.has("map") and ui.buttons.has("systems"),"cockpit instruments")
    require(ui.buttons.has("gear") and ui.buttons.has("flap"),"cockpit levers")
    scene.s.speed=100.
    var gear_before:bool=scene.s.gear
    await tap("gear")
    require(scene.s.gear!=gear_before,"cockpit gear lever")
    await tap("ap")
    require(scene.screen=="ap","cockpit MCP opens autopilot")
    await tap("back")
    # --- Graphics presets, adaptive resolution and frame cap ---
    require(scene.quality==2 and scene.QUALITY_NAMES[scene.quality]=="High","default graphics preset")
    require(scene.adaptive and scene.target_fps==60 and Engine.max_fps==60,"default performance settings")
    var scales:Array=[]
    for i in 4:
        scene.act("quality")
        scales.append(scene.base_scale)
        require(scene.adaptive_scale==1.,"quality resets adaptive scale")
    var distinct:={}
    for v in scales: distinct[v]=true
    require(distinct.size()==4,"four graphics presets")
    require(scene.quality==2,"quality restored")
    require(scene.QUALITY_NAMES==["Low","Medium","High","Ultra"],"preset names")
    scene.act("adaptive")
    require(not scene.adaptive,"adaptive toggle off")
    scene.act("adaptive")
    require(scene.adaptive,"adaptive toggle on")
    scene.act("fps")
    require(scene.target_fps==30 and Engine.max_fps==30,"30 FPS mode")
    scene.act("fps")
    require(scene.target_fps==60 and Engine.max_fps==60,"60 FPS mode")
    print("Gate tests completed with ",errors," errors")
    for player in scene.radio.get_children(): player.stop()
    await create_timer(.24).timeout
    quit(1 if errors else 0)
