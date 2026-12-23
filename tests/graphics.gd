extends SceneTree
var game
var errors:=0

func _initialize():call_deferred("run")

func check(ok:bool,title:String):
    if not ok:
        errors+=1
        push_error(title)

func frames():
    await process_frame
    await process_frame
    await process_frame

func target(action:String)->String:
    for key in game.panel.buttons:
        if key.begins_with(action+"@"): return key
    return ""

func touch_at(action:String):
    var key:=target(action)
    check(key!="","projected "+action+" target within camera")
    if key=="":return
    var pos:Vector2=game.panel.buttons[key].get_center()
    game.panel.press(7,pos)
    game.panel.release(7,pos)
    await frames()

func run():
    root.size=Vector2i(1440,720)
    game=load("res://main.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    while not game.booted: await process_frame
    game.airframe=0
    game.paint=0
    game.weather=0
    game.hour=1
    game.mode=0
    game.start()
    await frames()
    check(game.plane.airframe!=null and game.plane.airframe.name=="Barrel","A320 GLB")
    check(game.plane.letters.size()==2,"airline titles")
    check(game.world.relief!=null and game.world.elevation(-3515.,-8530.)>900.,"elevation tile")
    check(game.world.get_node("NorthRidge")!=null,"indexed ridge")
    for jet in game.world.traffic: check(jet.airframe!=null and jet.airframe.mesh!=null,"traffic GLB")
    game.act("view1")
    game.show_hud=false
    await frames()
    check(game.deck.visible and game.deck.glass.sim==game.s and not game.plane.visible,"active instruments")
    check(game.deck.stick.visible and not game.deck.yoke.visible,"Airbus stick")
    var initial:float=game.s.hdg_sel
    await touch_at("h+")
    check(is_equal_approx(game.s.hdg_sel,fposmod(initial+5.,360.)),"3D heading selector")
    await touch_at("map")
    check(game.map_visible,"3D ND input")
    game.map_visible=false
    game.show_hud=false
    await frames()
    await touch_at("systems")
    check(game.screen=="systems","3D engine display input")
    game.act("back")
    game.act("focus")
    await frames()
    check(game.view.fov<45.,"zoom")
    game.act("centre")
    await frames()
    game.panel.press(9,Vector2(596,187))
    game.panel.drag(9,Vector2(403,263))
    game.panel.release(9,Vector2(403,263))
    await frames()
    check(game.deck.eye_pan.length()>.1,"cockpit drag")
    game.act("centre")
    game.act("view6")
    await frames()
    check(not game.deck.visible and game.deck.canvas.render_target_update_mode==SubViewport.UPDATE_DISABLED,"hidden display sleeps")
    game.s.power=1.
    game.position_camera(1.)
    game.position_camera(1.)
    check(not game.plane.fans[0].visible and game.plane.fans_blur[0].visible,"fast fan")
    game.mode=3
    game.start()
    await frames()
    check(game.plane.fans[0].visible and not game.plane.fans_blur[0].visible,"cold fan")
    check(game.world.gate_bridge.visible and absf(game.world.bridge_cab.position.x+299.24)<.1,"forward door")
    check(game.world.bridge_cab.position.z>game.plane.r+3.7,"bridge approaches from port")
    for k in 8:
        game.airframe=k
        game.mode=2
        game.start()
        game.act("view1")
        await frames()
        check(game.deck.yoke.visible==(k in [1,2,4,6,7]),"control type "+str(k))
        game.act("view6")
        check(game.plane.fans.size()==(4 if k in [5,7] else 2),"powerplants "+str(k))
        check(game.plane.engine_mount.x<0. and game.view.position.is_finite(),"engine view "+str(k))
    for player in game.radio.get_children():player.stop()
    await create_timer(.3).timeout
    print("Visual checks completed with ",errors," errors")
    quit(1 if errors else 0)
