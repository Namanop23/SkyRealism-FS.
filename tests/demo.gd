extends SceneTree
# Record the actual game with fixed simulation time and the built-in movie writer.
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
    for frame in 60*18:
        match frame:
            42: scene.act("engine")
            136: scene.act("hud")
            438: scene.act("hud")
            519: scene.act("full")
            711: scene.act("hud")
            760: scene.act("view1")
            884: scene.panel.focus_display=2
            986: scene.act("view10")
        scene.intake_angle=.115+.295*smoothstep(64.,605.,float(frame))
        if frame%60==0: print("Demo frame ",frame," RPM ",roundi(scene.s.shafts.rpm(0)))
        await process_frame
    for voice in scene.radio.get_children(): voice.stop()
    scene.set_physics_process(false)
    await create_timer(.2).timeout
    print("Engine recording complete")
    quit()
