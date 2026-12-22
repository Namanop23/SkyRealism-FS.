extends SceneTree
var scene
var fails:=0
var checks:=0
func _initialize(): call_deferred("go")
func ok(flag:bool,note:String):
    checks+=1
    if not flag:
        fails+=1
        push_error(note)
func advance(ticks:int):
    for i in ticks:
        if i%6==0 or i==ticks-1: scene._physics_process(1./60.)
        else: scene.s.physics(1./60.)
    scene.position_camera(1./60.)
func tap(key:String):
    scene.panel.queue_redraw()
    await process_frame
    await process_frame
    ok(scene.panel.buttons.has(key),"missing "+key)
    if scene.panel.buttons.has(key):
        var p:Vector2=scene.panel.buttons[key].get_center()
        scene.panel.press(1,p)
        scene.panel.release(1,p)
    await process_frame

func go():
    scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    for k in 8:
        scene.airframe=k
        scene.paint=0
        scene.mode=3 if k==4 else 0
        scene.open_desk()
        await tap("runup")
        var s=scene.s
        var engine=s.shafts
        var mixer=scene.radio.plant
        var unit=scene.plane.fans[0]
        var start:Vector3=s.pos
        ok(engine.count==scene.plane.fans.size(),"fan count")
        ok(s.runup and s.camera==10 and not s.running and engine.mean_fan==0. and not s.trip.active,"cold")
        advance(10)
        ok(not unit.high_speed.visible and unit.low_speed.visible and mixer.gains.plume<.001,"stationary")
        await tap("engine")
        advance(90)
        ok(engine.n2[0]>engine.n2[1] and engine.n2[0]>engine.n1[0],"shaft order")
        ok(engine.n1[0]>0. and engine.n1[0]<engine.idle,"spool up")
        ok(engine.phase[0]>.81 and not engine.ready,"starter motion")
        advance(710)
        ok(engine.ready and mixer.ignitions==engine.count,"separate ignitions")
        ok(absf(engine.mean_fan-engine.idle)<.005 and unit.high_speed.visible,"idle")
        var idle_pitch:float=mixer.layers.blades.pitch_scale
        await tap("full")
        advance(395)
        ok(engine.mean_fan>.93 and s.pos==start and s.speed==0 and s.brakes,"static full run")
        ok(mixer.gains.growl>.43 and mixer.layers.blades.pitch_scale>idle_pitch*2.,"rising pitch and buzz")
        var front:float=mixer.gains.plume
        await tap("view11")
        advance(38)
        ok(s.camera==11 and mixer.gains.plume>1.48*front,"exhaust")
        await tap("view1")
        advance(38)
        ok(s.camera==1 and mixer.filt.cutoff_hz<1800. and mixer.gains.cabin>.3,"interior")
        await tap("nextunit")
        ok(scene.unit_index==1,"select fan")
        await tap("view10")
        await tap("engine")
        advance(60)
        ok(not s.running and engine.mean_fan>.28 and engine.mean_fan<.89,"coast")
        advance(1800)
        ok(engine.mean_fan==0. and not unit.high_speed.visible and mixer.gains.duct<.0001,"rest")
        await tap("engine")
        advance(831)
        await tap("release")
        ok(not s.runup and not s.brakes and s.camera==0 and s.running,"return to flight")
        scene.act("cam")
        await tap("view10")
        ok(s.camera==10,"two-digit view")
        scene.act("rev")
        advance(135)
        ok(engine.reverser>.99 and unit.sleeve.position.z>.30 and engine.mean_fan>.69,"reverse")
        scene.act("menu")
        scene.mode=1
        scene.start()
        advance(5700)
        ok(mixer.touchdown_count==1 and scene.s.status==6,"touchdown once")
        print("Engine, camera and landing audio checks, fleet ",k," / ",fails," failures")
    for pl in scene.radio.get_children(): pl.stop()
    await create_timer(.22).timeout
    print("Engine checks ",checks," failures ",fails)
    quit(0 if fails==0 else 1)
