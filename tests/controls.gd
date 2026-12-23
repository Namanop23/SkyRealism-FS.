extends SceneTree
var scene
var ui
var errors:=0
func _initialize():
    call_deferred("fly")

func require(condition:bool,key:String):
    if not condition:
        errors+=1
        push_error("Failed: "+key)

func frames():
    await process_frame
    await process_frame

func touch(index:int,point:Vector2,pressed:bool):
    var ev:=InputEventScreenTouch.new()
    ev.pressed=pressed
    ev.index=index
    ev.position=point
    ui._input(ev)

func tap(key:String):
    if not ui.buttons.has(key):
        require(false,"no visible button "+key)
        return
    var p:Vector2=ui.buttons[key].get_center()
    touch(2,p,true)
    touch(2,p,false)
    await frames()

func fly():
    scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    ui=scene.panel
    await frames()
    await tap("next")
    await tap("paint+")
    require(scene.plane.scheme=="Ryanair","livery selector")
    await tap("start")
    require(scene.in_flight,"start")
    await tap("systems")
    await tap("engine")
    require(not scene.s.running and scene.s.brakes,"engine stop")
    await tap("engine")
    require(scene.s.running and not scene.s.brakes,"engine restart")
    await tap("back")
    await tap("map")
    require(scene.map_visible and scene.atlas_open,"Earth map")
    await tap("atlas_light")
    require(ui.atlas.mode==1,"day on globe")
    var lon:float=ui.atlas.focus.x
    touch(3,Vector2(402,327),true)
    ui.drag(3,Vector2(546,326))
    touch(3,Vector2(546,326),false)
    require(absf(ui.atlas.focus.x-lon)>10.,"rotate globe")
    await tap("atlas_in")
    require(ui.atlas.zoom>1.,"globe zoom")
    await tap("atlas_route")
    require(ui.atlas.region and ui.atlas.zoom>7.,"route chart")
    await tap("atlas_center")
    require(ui.atlas.follow,"tracking")
    await tap("atlas_mini")
    require(scene.map_visible and not scene.atlas_open,"mini map")
    await tap("mini_close")
    require(not scene.map_visible,"map dismissal")
    var p:=Vector2(ui.power.x,ui.power.y-93.)
    touch(1,p,true)
    require(scene.s.gas==1.,"throttle")
    var pull:=false
    for n in 3800:
        if not pull and scene.s.speed>scene.s.approach_speed*1.024:
            touch(0,ui.stick+Vector2(0,51),true)
            pull=true
        scene._physics_process(1./60)
        if scene.s.agl()>100 or scene.s.failed!="": break
    touch(0,ui.stick,false)
    touch(1,p,false)
    require(scene.s.stick==Vector2.ZERO and scene.s.gas==1.,"multitouch release")
    require(scene.s.agl()>99 and scene.s.failed=="","departure")
    await tap("gear")
    require(not scene.s.gear,"gear")
    await tap("cam")
    await tap("view1")
    require(scene.s.camera==1,"cockpit view")
    for n in 3:
        var idx:int=[0,1,4][n]
        var centre:Vector3=scene.deck.to_global(scene.deck.touch_panels[idx][0])
        var pt:Vector2=scene.view.unproject_position(centre)
        touch(3,pt,true)
        touch(3,pt,false)
        await frames()
        require(ui.focus_display==n,"instrument zoom "+str(n))
        await tap("collapse")
        require(ui.focus_display<0,"instrument dismissal")
    await tap("atc")
    await tap("radiowx")
    require(scene.radio.pending.has("wind"),"conditions reply")
    await tap("ap")
    await tap("hold")
    var initial:float=scene.s.hdg_sel
    await tap("h+")
    require(scene.s.ap and scene.s.hdg_sel==fposmod(initial+5,360.),"autopilot heading")
    await tap("back")
    await tap("conditions")
    await tap("weather4")
    await tap("hour3")
    require(scene.s.weather==4 and scene.s.hour>22,"night fog")
    await tap("back")
    await tap("pause")
    require(scene.halted(),"pause")
    await tap("menu")
    await tap("mode")
    await tap("start")
    require(scene.s.ils and scene.s.ap,"final approach")
    for n in 6500:
        scene._physics_process(1./60)
        if scene.s.status==6 or scene.s.failed!="": break
    require(scene.s.status==6 and scene.s.score>0,"landed and stopped")
    await tap("pause")
    await tap("menu")
    await tap("route")
    require(scene.mode==3,"gate menu")
    require(scene.real_time,"real time default")
    await tap("timing")
    require(not scene.real_time,"quick services selected")
    await tap("start")
    require(not scene.s.running and not scene.s.trip.battery,"cold gate")
    await tap("cam")
    await tap("view8")
    await frames()
    for key in ["powerup","apu","h","lamp"]:
        var obj:Node3D=scene.deck.ports[key][0]
        var point:Vector2=scene.view.unproject_position(obj.global_position)
        require(scene.deck.pick(point)==key,"3D pick "+key)
        touch(4,point,true)
        touch(4,point,false)
        await frames()
    require(scene.s.trip.battery and scene.s.trip.apu,"3D battery and APU")
    require(scene.s.hdg_sel==5. and scene.s.lights,"rotary and lighting")
    for n in 720: scene.s.physics(1./60)
    await tap("cam")
    await tap("view6")
    require(scene.cabin.visible and scene.s.trip.boarded>0,"boarding in cabin")
    await tap("cam")
    await tap("view7")
    for n in 900: scene.s.physics(1./60)
    await frames()
    require(scene.s.trip.bridge==1. and scene.s.trip.service==1.,"ground services")
    await tap("journey")
    for n in 3700: scene.s.physics(1./60)
    await tap("journey")
    require(scene.s.running,"engines after pushback")
    await tap("journey")
    for n in 12200: scene.s.physics(1./60)
    require(scene.s.brakes and absf(scene.s.pos.x)<.5 and scene.s.pos.z>1400.,"runway lineup")
    await tap("cam")
    await tap("view8")
    var lever:Node3D=scene.deck.levers[0]
    var here:Vector2=scene.view.unproject_position(lever.global_position)
    touch(4,here,true)
    ui.drag(4,here-Vector2(0,90))
    touch(4,here-Vector2(0,90),false)
    require(scene.s.gas>.4,"3D thrust lever")
    print("Control tests completed with ",errors," errors")
    for player in scene.radio.get_children(): player.stop()
    await create_timer(.24).timeout
    quit(1 if errors else 0)
