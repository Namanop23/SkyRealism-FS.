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
    var prefs:="user://flight_preferences.cfg"
    if FileAccess.file_exists(prefs): DirAccess.remove_absolute(ProjectSettings.globalize_path(prefs))
    scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    ui=scene.panel
    while not scene.booted:
        await process_frame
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
    require(scene.map_visible,"moving map")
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
    print("Control tests completed with ",errors," errors")
    for player in scene.radio.get_children(): player.stop()
    await create_timer(.24).timeout
    quit(1 if errors else 0)
