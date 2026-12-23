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
        if scene.in_flight and scene.s.camera in [1,8]:
            await process_frame
            await process_frame
        await RenderingServer.frame_post_draw
        var shot:=root.get_texture().get_image()
        assert(shot.save_png(out+"/"+key+".png")==OK)
        if key in ["cockpit","instruments","cold","boeing"]:
            var luminous:=0
            var panel:Image=scene.deck.viewport.get_texture().get_image()
            for y in range(36,264,5):
                for x in range(79,281,5):
                    var pixel:=panel.get_pixel(x,y)
                    if pixel.b>.48 and pixel.b>pixel.r+.22: luminous+=1
            # Check the player's view too. A live screen can still sit behind its bezel.
            var visible_blue:=0
            var aim:Vector2=scene.view.unproject_position(scene.deck.to_global(scene.deck.pfd_center))
            for y in range(roundi(aim.y)-77,roundi(aim.y)+77,4):
                for x in range(roundi(aim.x)-78,roundi(aim.x)+78,4):
                    var rgb:=shot.get_pixel(x,y)
                    if rgb.b>.51 and rgb.b>rgb.r+.27 and rgb.b>rgb.g+.106: visible_blue+=1
            print("Attitude screen ",key," sky samples ",luminous," visible in game ",visible_blue)
            if (key=="cold" and (luminous>0 or visible_blue>8)) or (key!="cold" and (luminous<120 or visible_blue<68)):
                push_error("Invalid instrument state in "+key)
                quit(1)
    print("View: ",key)

func tour():
    render=DisplayServer.get_name()!="headless"
    out=OS.get_environment("RUNNER_TEMP")+"/views"
    if render:
        DirAccess.make_dir_recursive_absolute(out)
        root.size=Vector2i(1544,720)
    scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    scene.real_time=false
    await create_timer(.52).timeout
    await capture("desk")
    scene.act("runup")
    await capture("intake")
    scene.act("engine")
    for n in 180: scene.s.physics(1./60)
    await capture("start")
    for n in 375: scene.s.physics(1./60)
    await capture("idle")
    scene.act("full")
    for n in 330: scene.s.physics(1./60)
    await capture("runup")
    scene.act("view11")
    await capture("exhaust")
    scene.act("release")
    scene.act("cam")
    await capture("cameras")
    scene.act("back")
    scene.act("menu")
    scene.act("start")
    scene.act("view0")
    await capture("chase")
    scene.act("systems")
    await capture("switches")
    scene.act("back")
    scene.act("view1")
    await capture("pilot")
    scene.act("view4")
    await capture("engine")
    scene.act("hud")
    scene.orbit=Vector2(-2.29,.157)
    scene.s.hour=14.7
    scene.s.weather=1
    scene.world.tick(scene.s,0.)
    await capture("exterior")
    scene.orbit=Vector2(-2.73,.071)
    await capture("nose")
    scene.orbit=Vector2(-1.701,.101)
    await capture("profile")
    scene.act("view1")
    await capture("cockpit")
    for i in 3:
        scene.panel.focus_display=i
        await capture(["primary","nav","shafts"][i])
    scene.panel.focus_display=-1
    scene.deck.seat=Vector2(.34,-.236)
    await capture("look")
    scene.act("view8")
    await capture("console")
    scene.act("menu")
    scene.mode=3
    scene.route=0
    scene.hour=1
    scene.weather=1
    scene.open_desk()
    scene.real_time=true
    await capture("departure")
    scene.start()
    scene.act("journey")
    scene.act("journey")
    for tick in 840: scene.s.physics(.25)
    await capture("service")
    scene.act("map")
    await capture("globe")
    scene.act("atlas_light")
    scene.act("atlas_light")
    await capture("nightside")
    scene.act("atlas_route")
    await capture("area")
    scene.act("map")
    scene.act("finish_service")
    if scene.s.trip.phase!=scene.Journey.READY: push_error("Service control")
    scene.real_time=false
    scene.start()
    scene.act("hud")
    scene.act("view1")
    await capture("cold")
    scene.act("journey")
    scene.act("journey")
    for n in 740: scene.s.physics(1./60)
    scene.act("view7")
    await capture("terminal")
    scene.act("view6")
    await capture("cabin")
    scene.act("view4")
    scene.orbit=Vector2(-.76,.365)
    await capture("gate")
    scene.orbit=Vector2(2.29,.30)
    await capture("loading")
    scene.s.hour=20.45
    scene.world.tick(scene.s,0.)
    scene.orbit=Vector2(-.98,.29)
    await capture("apron-night")
    scene.s.hour=11.55
    scene.world.tick(scene.s,0.)
    scene.act("view1")
    scene.act("hud")
    await capture("checklist")
    scene.act("hud")
    scene.act("view4")
    for n in 900: scene.s.physics(1./60)
    scene.act("journey")
    for n in 960: scene.s.physics(1./60)
    scene.orbit=Vector2(-2.42,.232)
    await capture("pushback")
    scene.act("menu")
    scene.airframe=3
    scene.paint=1
    scene.mode=3
    scene.route=1
    scene.hour=2
    scene.start()
    scene.act("hud")
    for n in 60*950:
        if scene.s.trip.phase in [1,2,4,6,8]: scene.act("journey")
        scene.s.physics(1./60)
        if scene.s.trip.shift>0.: break
    scene.world.tick(scene.s,0.)
    scene.orbit=Vector2(-2.42,.173)
    await capture("cruise")
    scene.orbit=Vector2(.65,.492)
    scene.s.hour=12.4
    scene.world.tick(scene.s,0.)
    await capture("corridor")
    scene.act("map")
    scene.act("atlas_route")
    await capture("routing")
    scene.act("map")
    scene.act("view1")
    await capture("instruments")
    scene.act("view4")
    for n in 60*1020:
        if scene.s.trip.phase==9 and scene.s.status==6: scene.act("journey")
        scene.s.physics(1./60)
        if scene.s.trip.phase==12: break
    scene.s.hour=18.1
    scene.world.tick(scene.s,0.)
    scene.orbit=Vector2(-.92,.282)
    await capture("arrival")
    scene.paint=0
    scene.act("menu")
    scene.airframe=4
    scene.mode=1
    scene.hour=3
    scene.weather=0
    scene.start()
    scene.act("hud")
    scene.act("view0")
    await capture("runway-night")
    scene.act("view1")
    await capture("boeing")
    scene.act("view4")
    scene.s.hour=15.
    scene.s.change_weather(3)
    scene.world.tick(scene.s,0.)
    await capture("storm")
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
    scene.act("hud")
    await capture("wing")
    scene.act("view4")
    scene.orbit=Vector2(-2.31,.216)
    scene.s.hour=17.21
    scene.world.tick(scene.s,0.)
    await capture("superjumbo")
    scene.act("hud")
    scene.act("view2")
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
    scene.act("help")
    await capture("help")
    scene.act("back")
    scene.act("credits")
    await capture("credits")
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
