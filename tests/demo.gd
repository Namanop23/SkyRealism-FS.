extends SceneTree
# Real game cameras in a short tour. The cuts between shots move to
# different play states. Each shot uses the normal game clock.
func _initialize():
    call_deferred("record")

func record():
    var scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.airframe=0
    scene.paint=0
    scene.hour=1
    scene.weather=1
    scene.fps_mode=1
    scene.apply_quality()
    scene.mode=3
    scene.real_time=true
    scene.start()
    scene.act("journey")
    scene.act("journey")
    for i in 300: scene.s.physics(.5)
    scene.s.actions.clear()
    scene.act("view4")
    scene.act("hud")
    for frame in 30*18:
        match frame:
            96:
                scene.mode=0
                scene.weather=0
                scene.hour=1
                scene.act("runup")
                scene.act("engine")
                scene.act("hud")
                for tick in 155: scene.s.physics(1./60)
            151: scene.act("full")
            210:
                scene.act("view1")
            314:
                scene.act("release")
                if scene.s.runup:
                    push_error("Demo failed to reach takeoff thrust")
                    quit(1)
                    return
                scene.act("view4")
            427:
                scene.mode=2
                scene.weather=1
                scene.hour=2
                scene.airframe=3
                scene.paint=1
                scene.start()
                scene.s.hour=16.87
                scene.act("view4")
                scene.act("hud")
        if frame<96:
            scene.orbit=Vector2(-.62-.481*smoothstep(0.,96.,float(frame)),.289-.097*frame/96.)
        elif frame<210:
            scene.intake_angle=.096+.355*smoothstep(96.,210.,float(frame))
        elif frame<314:
            scene.deck.seat=Vector2(.215*smoothstep(210.,314.,float(frame)),-.109)
        elif frame<427:
            scene.orbit=Vector2(-2.467+.57*smoothstep(314.,427.,float(frame)),.116)
        else:
            scene.orbit=Vector2(-2.52+.39*smoothstep(427.,540.,float(frame)),.219+.09*float(frame-427)/113.)
        if frame%30==0: print("Tour frame ",frame," view ",scene.s.camera," speed ",scene.s.speed)
        await process_frame
    for voice in scene.radio.get_children(): voice.stop()
    scene.set_physics_process(false)
    # In a headless fixed-clock test allow the audio mixer to drain in wall time.
    if DisplayServer.get_name()=="headless":
        for i in 12:
            OS.delay_msec(18)
            await process_frame
    await create_timer(.2).timeout
    print("Engine recording complete")
    quit()
