extends SceneTree
# Measures load time, frame times, draw calls and memory in each main screen.
# Optional long soak: set SOAK_SECONDS (wall clock) to keep flying gate-to-gate.
var scene
var fails:=0

func _initialize():
    call_deferred("run")

func touch(index:int,point:Vector2,pressed:bool):
    var ev:=InputEventScreenTouch.new()
    ev.pressed=pressed
    ev.index=index
    ev.position=point
    scene.panel._input(ev)

func tap(key:String):
    if not scene.panel.buttons.has(key): return
    var p:Vector2=scene.panel.buttons[key].get_center()
    touch(2,p,true)
    touch(2,p,false)
    await process_frame
    await process_frame

func sample(label:String,frames:int):
    scene.panel.queue_redraw()
    await process_frame
    var times:Array=[]
    var last:=Time.get_ticks_usec()
    for i in frames:
        await process_frame
        var now:=Time.get_ticks_usec()
        times.append((now-last)/1000.0)
        last=now
    times.sort()
    var total:=0.0
    for v in times: total+=v
    var avg:=total/times.size()
    var p95:float=times[mini(times.size()-1,int(times.size()*.95))]
    var worst:float=times[times.size()-1]
    var slow:=0
    for v in times:
        if v>33.4: slow+=1
    print("PERF %-14s avg=%6.2fms p95=%6.2fms max=%7.2fms slow33=%d draw=%d prim=%d obj=%d mem=%.0fMB"%[
        label,avg,p95,worst,slow,
        int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
        int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
        int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
        Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0])

func run():
    var prefs:="user://flight_preferences.cfg"
    if FileAccess.file_exists(prefs): DirAccess.remove_absolute(ProjectSettings.globalize_path(prefs))
    var frames:=int(OS.get_environment("PROFILE_FRAMES")) if OS.get_environment("PROFILE_FRAMES")!="" else 90
    var packed:PackedScene=load("res://main.tscn")
    var t0:=Time.get_ticks_msec()
    scene=packed.instantiate()
    root.add_child(scene)
    var instantiate_ms:=Time.get_ticks_msec()-t0
    var boot_frames:=0
    while not scene.booted:
        await process_frame
        boot_frames+=1
    print("PERF instantiate_ms=%d boot_ms=%d boot_frames=%d"%[instantiate_ms,Time.get_ticks_msec()-t0,boot_frames])
    await create_timer(.4).timeout
    await sample("desk",frames)
    scene.mode=2
    scene.weather=1
    scene.hour=1
    scene.airframe=2
    t0=Time.get_ticks_msec()
    scene.start()
    print("PERF start_ms=%d"%(Time.get_ticks_msec()-t0))
    await create_timer(.4).timeout
    await sample("cruise_chase",frames)
    scene.act("view1")
    await create_timer(.3).timeout
    await sample("cockpit",frames)
    scene.act("view4")
    await create_timer(.2).timeout
    await sample("engine_view",frames)
    scene.act("map")
    scene.act("globe")
    await create_timer(.3).timeout
    await sample("globe_open",frames)
    scene.act("globe_search")
    await create_timer(.2).timeout
    await sample("search",frames)
    scene.act("back")
    scene.act("pause")
    await create_timer(.2).timeout
    await sample("pause",frames)
    scene.act("back")
    scene.act("menu")
    scene.mode=3
    scene.weather=0
    scene.hour=1
    scene.airframe=0
    t0=Time.get_ticks_msec()
    scene.start()
    print("PERF gate_start_ms=%d"%(Time.get_ticks_msec()-t0))
    await create_timer(.5).timeout
    await sample("gate",frames)
    # Aircraft switch cost on the desk.
    scene.act("menu")
    var t_switch:=Time.get_ticks_msec()
    for i in 8:
        scene.airframe=(scene.airframe+1)%8
        scene.paint=0
        scene.make_jet()
        scene.open_desk()
    print("PERF aircraft_switch_ms=%d"%(Time.get_ticks_msec()-t_switch))
    # Compare the four graphics presets in a normal cruise view.
    scene.mode=2
    scene.weather=1
    scene.hour=1
    scene.airframe=2
    scene.paint=0
    scene.start()
    await create_timer(.3).timeout
    for qi in 4:
        scene.quality=qi
        scene.adaptive=false
        scene.apply_quality()
        await create_timer(.2).timeout
        print("PERF preset=%s render_scale=%.2f msaa=%d shadow_dist=%.0f globe_px=%d"%[scene.QUALITY_NAMES[qi],scene.base_scale,scene.get_viewport().msaa_3d,scene.world.sun.directional_shadow_max_distance,scene.globe.viewport.size.x])
        await sample("gfx_"+scene.QUALITY_NAMES[qi],frames)
    scene.quality=2
    scene.adaptive=true
    scene.apply_quality()
    var soak:=float(OS.get_environment("SOAK_SECONDS")) if OS.get_environment("SOAK_SECONDS")!="" else 0.
    if soak>0.:
        # Long real-time soak. Each cycle: gate services, pushback, engine start, taxi,
        # takeoff, autopilot cruise, then a full auto land and a new aircraft and weather.
        var start_ms:=Time.get_ticks_msec()
        var end:=start_ms+int(soak*1000.)
        var frames_run:=0
        var slow:=0
        var worst:=0.0
        var mem_max:=0.0
        var cycles:=0
        var phase:="gate"
        var deadline:=start_ms
        var cycle:=0
        scene.mode=3
        scene.weather=0
        scene.hour=1
        scene.airframe=0
        scene.paint=0
        scene.start()
        var last:=Time.get_ticks_usec()
        while Time.get_ticks_msec()<end:
            await process_frame
            var now:=Time.get_ticks_usec()
            var ms:=(now-last)/1000.0
            last=now
            frames_run+=1
            if ms>33.4: slow+=1
            worst=maxf(worst,ms)
            mem_max=maxf(mem_max,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0)
            var s=scene.s
            var wall:=Time.get_ticks_msec()
            match phase:
                "gate":
                    if s.gate_stage==0 and not s.services_fast and wall>deadline:
                        scene.act("fast")
                    if s.gate_stage==1:
                        scene.act("pushback")
                        scene.act("engine")
                        phase="pushback"
                        deadline=wall+45000
                    elif wall>deadline and s.gate_stage==0:
                        scene.act("finish")
                "pushback":
                    if s.gate_stage==3:
                        s.brakes=false
                        s.gas=.8
                        phase="taxi"
                        deadline=wall+150000
                    elif s.gate_stage==4:
                        scene.act("clearance")
                        phase="takeoff"
                        deadline=wall+20000
                    elif wall>deadline:
                        phase="restart"
                "taxi":
                    if s.gate_stage==4:
                        scene.act("clearance")
                        phase="takeoff"
                        deadline=wall+20000
                    elif wall>deadline:
                        phase="restart"
                "takeoff":
                    if s.gate_stage==5:
                        s.pos=Vector3(0,scene.s.height,1500.)
                        s.hdg=0.
                        s.speed=0.
                        s.running=true
                        s.brakes=false
                        s.gas=1.
                        s.stick=Vector2.ZERO
                        phase="roll"
                        deadline=wall+90000
                    elif wall>deadline:
                        phase="restart"
                "roll":
                    if s.speed>s.approach_speed*1.024:
                        s.stick.y=.72
                    else:
                        s.stick=Vector2.ZERO
                    if s.gate_stage==6 and s.agl()>160.:
                        s.stick=Vector2.ZERO
                        phase="cruise"
                        deadline=wall+20000
                    elif wall>deadline or s.failed!="":
                        phase="restart"
                "cruise":
                    if wall>deadline:
                        cycle+=1
                        scene.act("menu")
                        scene.mode=1
                        scene.weather=cycle%6
                        scene.hour=cycle%4
                        scene.airframe=cycle%8
                        scene.paint=cycle%3
                        scene.start()
                        phase="final"
                        deadline=wall+120000
                "final":
                    if s.ground and s.speed<1. and wall>deadline-115000:
                        cycles+=1
                        phase="restart"
                    elif wall>deadline or s.failed!="":
                        phase="restart"
                "restart":
                    scene.act("menu")
                    scene.mode=3
                    scene.weather=cycle%6
                    scene.hour=1+(cycle%3)
                    scene.airframe=cycle%8
                    scene.paint=cycle%3
                    scene.start()
                    phase="gate"
                    deadline=wall+8000
        print("PERF soak seconds=%.0f frames=%d avg_fps=%.2f slow33=%d worst_ms=%.1f mem_max=%.0fMB cycles=%d phase=%s failed=%s"%[soak,frames_run,frames_run/soak,slow,worst,mem_max,cycles,phase,scene.s.failed])
    for p in scene.radio.get_children(): p.stop()
    await create_timer(.2).timeout
    print("PERF done")
    quit(1 if fails else 0)
