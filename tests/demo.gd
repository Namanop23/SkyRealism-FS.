extends SceneTree
# Use Godot movie writer at 24 fps. Inputs below call the same handlers as touch.
func _initialize():
    call_deferred("record")
func record():
    var scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.airframe=0
    scene.paint=0
    scene.hour=2
    scene.weather=0
    scene.fps_mode=1
    scene.apply_quality()
    scene.act("runup")
    for frame in 24*22:
        match frame:
            24: scene.act("engine")
            212: scene.act("full")
            328: scene.act("view11")
            384: scene.act("view1")
            443: scene.act("view10")
            461: scene.act("engine")
        if frame<328:
            scene.intake_angle=.23+.405*smoothstep(86.,303.,float(frame))
        else: scene.intake_angle=.32
        if frame%48==0: print("Demo frame ",frame," RPM ",roundi(scene.s.shafts.rpm(0)))
        await process_frame
    for voice in scene.radio.get_children(): voice.stop()
    scene.set_physics_process(false)
    await create_timer(.2).timeout
    print("Engine recording complete")
    quit()
