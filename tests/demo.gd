extends SceneTree
# Godot movie writer with the same flight state and cameras players see.
func _initialize():
    call_deferred("record")

func record():
    var scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.airframe=0
    scene.paint=0
    scene.hour=1
    scene.weather=0
    scene.fps_mode=1
    scene.apply_quality()
    scene.act("runup")
    for frame in 24*24:
        match frame:
            12: scene.act("engine")
            183: scene.act("full")
            282:
                scene.act("menu")
                scene.mode=1
                scene.weather=1
                scene.hour=1
                scene.start()
            324: scene.act("hud")
            420: scene.act("view8")
            466: scene.act("view4")
            510: scene.act("view1")
        if frame>=324 and frame<420:
            scene.deck.seat=Vector2(.32,-.266)*(smoothstep(324.,390.,frame))
        if frame>=466 and frame<510:
            scene.orbit=Vector2(-2.12-(frame-466)*.01,.162)
        if frame%48==0: print("Demo frame ",frame," RPM ",roundi(scene.s.shafts.rpm(0)))
        await process_frame
    for voice in scene.radio.get_children(): voice.stop()
    scene.set_physics_process(false)
    await create_timer(.22).timeout
    print("Flight recording complete")
    quit()
