extends SceneTree
var scene
var out:String
var render:=true

func _initialize():
    call_deferred("tour")

func capture(key:String):
    scene.panel.queue_redraw()
    await process_frame
    await process_frame
    if render:
        await RenderingServer.frame_post_draw
        var shot:=root.get_texture().get_image()
        assert(shot.save_png(out+"/"+key+".png")==OK)
    print("View: ",key)

func tour():
    var prefs:="user://flight_preferences.cfg"
    if FileAccess.file_exists(prefs): DirAccess.remove_absolute(ProjectSettings.globalize_path(prefs))
    render=DisplayServer.get_name()!="headless"
    out=OS.get_environment("RUNNER_TEMP")+"/views"
    if render:
        DirAccess.make_dir_recursive_absolute(out)
        root.size=Vector2i(1544,720)
    scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    if render: await capture("loading")
    while not scene.booted:
        await process_frame
    await create_timer(.52).timeout
    await capture("desk")
    scene.act("locations")
    await capture("location")
    scene.act("back")
    scene.act("start")
    await capture("chase")
    scene.act("systems")
    await capture("switches")
    scene.act("back")
    scene.act("view1")
    await capture("pilot")
    scene.act("view4")
    await capture("engine")
    scene.act("menu")
    scene.mode=2
    scene.hour=1
    scene.weather=1
    scene.airframe=5
    scene.start()
    scene.act("map")
    await capture("city")
    scene.act("map")
    scene.act("view2")
    await capture("wing")
    scene.act("ap")
    await capture("ap")
    scene.act("back")
    scene.act("menu")
    scene.mode=1
    scene.hour=3
    scene.weather=2
    scene.airframe=1
    scene.start()
    for n in 75: scene._physics_process(1./60)
    scene.act("view1")
    scene.act("wipe")
    await capture("night")
    scene.act("atc")
    await capture("atc")
    scene.act("radiowx")
    scene.act("conditions")
    await capture("weather")
    scene.act("back")
    scene.act("pause")
    await capture("pause")
    scene.act("help")
    await capture("help")
    scene.act("back")
    scene.act("credits")
    await capture("credits")
    scene.act("back")
    scene.act("menu")
    scene.mode=3
    scene.weather=0
    scene.hour=1
    scene.airframe=0
    scene.start()
    await create_timer(.6).timeout
    await capture("gate_boarding")
    scene.act("finish")
    scene._physics_process(1./60)
    scene.act("pushback")
    scene.act("engine")
    for n in 190: scene._physics_process(1./60)
    await create_timer(.2).timeout
    await capture("gate_pushback")
    scene.act("menu")
    scene.mode=2
    scene.weather=1
    scene.hour=1
    scene.airframe=2
    scene.start()
    scene.act("map")
    scene.act("globe")
    for n in 4: scene._physics_process(1./60)
    await create_timer(.5).timeout
    await capture("globe")
    scene.act("globe_search")
    for ch in "KSFO": scene.act("icao_"+ch)
    await capture("airport_search")
    scene.act("pick_0")
    await create_timer(.5).timeout
    await capture("globe_selected")
    scene.act("globe")
    scene.act("view1")
    await create_timer(.3).timeout
    await capture("cockpit")
    scene.act("back")
    scene.act("menu")
    for k in 8:
        scene.airframe=k
        scene.mode=k%3
        scene.weather=k%6
        scene.hour=k%4
        scene.start()
        scene.act("view"+str(k%6))
        for n in 6: scene._physics_process(1./60)
        if not render: await capture("mobile"+str(k))
        await process_frame
    for player in scene.radio.get_children(): player.stop()
    await create_timer(.24).timeout
    print("View tests complete")
    quit()
