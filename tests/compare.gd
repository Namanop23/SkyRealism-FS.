extends SceneTree
# Same aircraft, starts, weather and camera inputs for both revisions.
var game
var folder:=OS.get_environment("RUNNER_TEMP")+"/views/"
var render:=false

func _initialize():
    call_deferred("run")

func shot(key:String, cam:int, yaw_angle:float=-2.24, rise:float=.22):
    game.orbit=Vector2(yaw_angle,rise)
    game.act("view"+str(cam))
    if key=="zoom":game.act("focus")
    if key=="pedestal":game.deck.eye_pan=Vector2(-.735,-.684)
    if key=="overhead":game.deck.eye_pan=Vector2(-.612,.965)
    game.show_hud=false
    game.panel.queue_redraw()
    for i in 4: await process_frame
    if render:
        await RenderingServer.frame_post_draw
        var image_out:=root.get_texture().get_image()
        if image_out.save_png(folder+"compare_"+key+".png")!=OK:
            quit(1)
    print("Compare ",key)

func flight(start:int, hour:int, weather:int):
    game.airframe=0
    game.paint=0
    game.mode=start
    game.hour=hour
    game.weather=weather
    game.start()
    game.t=2.
    game.world.clock=2.

func run():
    render=DisplayServer.get_name()!="headless"
    if render:
        DirAccess.make_dir_recursive_absolute(folder)
        root.size=Vector2i(1544,720)
    game=load("res://main.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    while not game.booted: await process_frame
    game.quality=2
    game.adaptive=false
    game.apply_quality()
    flight(0,1,0)
    await shot("cockpit",1)
    await shot("exterior",4,-2.38,.106)
    await shot("engine",6)
    await shot("zoom",1)
    await shot("pedestal",1)
    await shot("overhead",1)
    flight(3,1,0)
    await shot("gate",4,-1.15,.15)
    await shot("bridge",4,1.12,.32)
    await shot("idle",6)
    flight(2,1,1)
    await shot("bay",4,2.34,.34)
    await shot("cruise",1)
    await shot("mountain",4,-.72,.126)
    flight(1,3,2)
    game.act("wipe")
    await shot("night",1)
    for player in game.radio.get_children():player.stop()
    await create_timer(.3).timeout
    print("Comparisons complete")
    quit()
