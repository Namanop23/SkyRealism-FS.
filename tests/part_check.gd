extends SceneTree
# Close-up render check for aircraft control surfaces and gate ground equipment.
# Needs an OpenGL display:
#   RUNNER_TEMP=<outdir> godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tests/part_check.gd
# Views go to <outdir>/partviews.
const Jet=preload("res://jet.gd")
var out:String
var cam:Camera3D
var jet
var stage_root:Node3D

class TestSim:
    var flap_amount:=0.0
    var stick:=Vector2.ZERO
    var yaw:=0.0
    var legs:=1.0
    var beacon:=false
    var power:=0.0
    var ground:=true
    var reverse:=false
    var running:=false
    var speed:=0.0
    var time:=0.0

func _initialize():
    call_deferred("run")

func shot(name:String):
    await process_frame
    await process_frame
    await RenderingServer.frame_post_draw
    var img:=root.get_texture().get_image()
    assert(img.save_png(out+"/"+name+".png")==OK)
    print("Part view: ",name)

func look(pos:Vector3,target:Vector3,fov:float):
    cam.fov=fov
    cam.position=pos
    cam.look_at(target)

func state(prefix:String,label:String,flap:float,stick:Vector2,yaw:float,legs:float,view:String):
    var sim=TestSim.new()
    sim.flap_amount=flap
    sim.stick=stick
    sim.yaw=yaw
    sim.legs=legs
    jet.animate(1./60,sim)
    var L:float=jet.body_length
    var span:float=jet.span
    var r:float=jet.r
    match view:
        "wing": look(Vector3(span*.35,r*2.6,L*.34),Vector3(span*.30,r*1.55,L*.145),40.)
        "tail": look(Vector3(r*3.2,L*.25,L*.62),Vector3(0,L*.165,L*.455),40.)
        "side": look(Vector3(L*.95,r*2.4,L*.02),Vector3(0,r*1.5,0.),34.)
    await shot(prefix+"_"+label)

func surfaces(prefix:String,wing_views:bool):
    if wing_views:
        await state(prefix,"surfaces_neutral",0.,Vector2.ZERO,0.,1.,"wing")
        await state(prefix,"surfaces_flaps_full",1.,Vector2.ZERO,0.,1.,"wing")
        await state(prefix,"surfaces_roll_right",0.,Vector2(1.,0.),0.,1.,"wing")
        await state(prefix,"surfaces_roll_left",0.,Vector2(-1.,0.),0.,1.,"wing")
    await state(prefix,"tail_neutral",0.,Vector2.ZERO,0.,1.,"tail")
    await state(prefix,"tail_pull",0.,Vector2(0.,1.),0.,1.,"tail")
    await state(prefix,"tail_push",0.,Vector2(0.,-1.),0.,1.,"tail")
    await state(prefix,"tail_yaw_right",0.,Vector2.ZERO,1.,1.,"tail")
    await state(prefix,"tail_yaw_left",0.,Vector2.ZERO,-1.,1.,"tail")
    await state(prefix,"gear_down",0.,Vector2.ZERO,0.,1.,"side")
    await state(prefix,"gear_up",0.,Vector2.ZERO,0.,0.,"side")

func stage():
    var root3:=Node3D.new()
    stage_root=root3
    root.add_child(root3)
    var env:=Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("6f9ac6")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("c6d6e6")
    env.ambient_light_energy=.34
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure=.72
    var we:=WorldEnvironment.new()
    we.environment=env
    root3.add_child(we)
    var sun:=DirectionalLight3D.new()
    sun.rotation_degrees=Vector3(-38,28,0)
    sun.light_energy=1.05
    sun.shadow_enabled=true
    root3.add_child(sun)
    var plane_mesh:=PlaneMesh.new()
    plane_mesh.size=Vector2(400,400)
    var mat:=StandardMaterial3D.new()
    mat.albedo_color=Color("4d5860")
    mat.roughness=.9
    var ground:=MeshInstance3D.new()
    ground.mesh=plane_mesh
    ground.material_override=mat
    ground.position.y=-.02
    root3.add_child(ground)
    cam=Camera3D.new()
    cam.fov=36.
    cam.far=800.
    root3.add_child(cam)
    cam.current=true

func gate_views():
    var scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    while not scene.booted:
        await process_frame
    scene.airframe=0
    scene.paint=0
    scene.mode=3
    scene.weather=0
    scene.hour=1
    scene.start()
    # Let the game run for a short real time so the bridge docks and boarding starts.
    await create_timer(1.1).timeout
    scene.set_process(false)
    scene.panel.visible=false
    scene.world.tick(scene.s,0.)
    var view:Camera3D=scene.view
    view.near=.25
    view.fov=45.
    var shots:Array=[
        ["bridge_bus",Vector3(-333,10,25),Vector3(-332,3.2,0)],
        ["bus_close",Vector3(-329,2.4,1.0),Vector3(-349,1.5,7.8)],
        ["stand_wide",Vector3(-298,22,54),Vector3(-318,3,0)],
    ]
    for item in shots:
        view.position=item[1]
        view.look_at(item[2])
        await shot("gate_"+String(item[0]))
    # Start pushback so the tug is placed at the nose.
    scene.s.gate_stage=1
    scene.s.start_pushback()
    for n in 150:
        scene._physics_process(1./60)
        scene.world.tick(scene.s,1./60)
    # The camera is frozen, so move the aircraft and tug to the pushback pose by hand.
    scene.position_camera(0.)
    var hdg:float=scene.s.hdg
    var fwd:=Vector3(sin(hdg),0.,-cos(hdg))
    var right:=Vector3(cos(hdg),0.,sin(hdg))
    var nose:Vector3=scene.s.pos+fwd*(scene.plane.body_length*.5)
    view.position=nose+fwd*1.+right*24.+Vector3(0,6.,0)
    view.look_at(nose+fwd*2.+Vector3(0,1.8,0))
    await shot("gate_pushback_wide")
    if scene.world.gate_tug!=null:
        var tug_pos:Vector3=scene.world.gate_tug.position
        view.position=tug_pos+Vector3(2,3.0,10)
        view.look_at(tug_pos+Vector3(-1,1.2,0))
        await shot("gate_tug_close")

func run():
    if DisplayServer.get_name()=="headless":
        print("Part check needs a display")
        quit()
        return
    out=OS.get_environment("RUNNER_TEMP")+"/partviews"
    DirAccess.make_dir_recursive_absolute(out)
    root.size=Vector2i(1280,720)
    if OS.get_environment("PART_GATE_ONLY")=="":
        stage()
        jet=Jet.new()
        root.add_child(jet)
        jet.build(0,0)
        jet.position=Vector3(0,jet.wheel_height,0)
        await surfaces("a320",true)
        jet.queue_free()
        await process_frame
        jet=Jet.new()
        root.add_child(jet)
        jet.build(6,0)
        jet.position=Vector3(0,jet.wheel_height,0)
        await surfaces("freighter",true)
        jet.queue_free()
        await process_frame
        # Free the test stage so its environment does not affect the game scene.
        stage_root.queue_free()
        await process_frame
    await gate_views()
    for player in root.get_children():
        if player.has_method("get_children") and player is Node:
            for ch in player.get_children():
                if ch is AudioStreamPlayer: ch.stop()
    await create_timer(.24).timeout
    print("Part check complete")
    quit()
