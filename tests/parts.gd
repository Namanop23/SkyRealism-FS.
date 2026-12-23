extends SceneTree
# Checks that imported aircraft control surfaces move the right way and that
# gate ground equipment sits on the ground. Runs headless:
#   godot --headless --path . --script res://tests/parts.gd
const Jet=preload("res://jet.gd")
var errors:=0
var scene
var jet
var sim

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

func require(condition:bool,key:String):
    if not condition:
        errors+=1
        push_error("Failed: "+key)
    else:
        print("OK  ",key)

func style(flap:float,stick:Vector2,yaw:float,legs:float):
    sim.flap_amount=flap
    sim.stick=stick
    sim.yaw=yaw
    sim.legs=legs
    jet.animate(1./60,sim)

func find(n:Node,name:String)->Node3D:
    if String(n.name)==name: return n as Node3D
    for c in n.get_children():
        var r=find(c,name)
        if r!=null: return r
    return null

func vertex_list(pivot:Node3D)->Array:
    var out:Array=[]
    var stack:Array=[pivot]
    while not stack.is_empty():
        var cur:Node=stack.pop_back()
        if cur is MeshInstance3D and (cur as MeshInstance3D).mesh!=null:
            var m:Mesh=(cur as MeshInstance3D).mesh
            for s in m.get_surface_count():
                var arr=m.surface_get_arrays(s)
                out.append([cur,arr[Mesh.ARRAY_VERTEX]])
        for ch in cur.get_children(): stack.append(ch)
    return out

# Index of the mesh vertex with the largest world Z (the trailing edge, tail side).
func tail_vertex(pivot:Node3D)->Array:
    var best:Array=[]
    var best_z:float=-1e9
    for item in vertex_list(pivot):
        var mi:MeshInstance3D=item[0]
        var verts:PackedVector3Array=item[1]
        var t:Transform3D=mi.global_transform
        for i in verts.size():
            var w:Vector3=t*verts[i]
            if w.z>best_z:
                best_z=w.z
                best=[mi,i]
    return best

func tail_point(ref:Array)->Vector3:
    var mi:MeshInstance3D=ref[0]
    var m:Mesh=mi.mesh
    for s in m.get_surface_count():
        var arr=m.surface_get_arrays(s)
        var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
        if ref[1]<verts.size():
            return mi.global_transform*verts[ref[1]]
    return Vector3.ZERO

func subtree_bounds(node:Node3D)->Array:
    var lo:=Vector3(1e9,1e9,1e9)
    var hi:=Vector3(-1e9,-1e9,-1e9)
    var stack:Array=[node]
    while not stack.is_empty():
        var cur:Node=stack.pop_back()
        if cur is MeshInstance3D and (cur as MeshInstance3D).mesh!=null:
            var mi:MeshInstance3D=cur
            for item in vertex_list(mi):
                var verts:PackedVector3Array=item[1]
                var t:Transform3D=mi.global_transform
                for v in verts:
                    var w:Vector3=t*v
                    lo=lo.min(w); hi=hi.max(w)
        for ch in cur.get_children(): stack.append(ch)
    return [lo,hi]

func check_aircraft(k:int,label:String):
    jet=Jet.new()
    root.add_child(jet)
    jet.build(k,0)
    jet.position=Vector3(0,jet.wheel_height,0)
    sim=TestSim.new()
    sim.legs=1.
    jet.animate(1./60,sim)
    await process_frame
    var flap_r:Node3D=find(jet,"flap-left")
    var flap_l:Node3D=find(jet,"flap-right")
    var ail_r:Node3D=find(jet,"aileron-left")
    var ail_l:Node3D=find(jet,"aileron-right")
    var elev:Node3D=find(jet,"elevator")
    var rud:Node3D=find(jet,"rudder")
    var gear_nodes:Array=[find(jet,"gear-nose"),find(jet,"gear-main-left"),find(jet,"gear-main-right")]
    require(flap_r!=null and flap_l!=null and ail_r!=null and ail_l!=null and elev!=null and rud!=null,label+" pivots found")
    # The right wing is +X in aircraft space (nose faces -Z). The asset turns 180 degrees,
    # so pick the wing sides by world position instead of by node name.
    if ail_r.global_position.x<0.:
        var swap:Node3D=ail_r
        ail_r=ail_l
        ail_l=swap
    require(ail_r.global_position.x>0. and ail_l.global_position.x<0.,label+" aileron sides")
    var n_refs:={}
    var n_pts:={}
    for pair in [["flapR",flap_r],["flapL",flap_l],["ailR",ail_r],["ailL",ail_l],["elev",elev],["rud",rud]]:
        n_refs[pair[0]]=tail_vertex(pair[1])
    for name in n_refs:
        n_pts[name]=tail_point(n_refs[name])
    style(1.,Vector2.ZERO,0.,1.)
    await process_frame
    for name in ["flapR","flapL"]:
        var dy:float=tail_point(n_refs[name]).y-n_pts[name].y
        require(dy<-.2,label+" %s trailing edge down with full flaps (dy %.2f m)"%[name,dy])
    style(0.,Vector2(1.,0.),0.,1.)
    await process_frame
    var dry:float=tail_point(n_refs["ailR"]).y-n_pts["ailR"].y
    var dly:float=tail_point(n_refs["ailL"]).y-n_pts["ailL"].y
    require(dry>.05,label+" roll right: right aileron up (dy %.2f m)"%dry)
    require(dly<-.05,label+" roll right: left aileron down (dy %.2f m)"%dly)
    style(0.,Vector2(-1.,0.),0.,1.)
    await process_frame
    dry=tail_point(n_refs["ailR"]).y-n_pts["ailR"].y
    dly=tail_point(n_refs["ailL"]).y-n_pts["ailL"].y
    require(dry<-.05,label+" roll left: right aileron down (dy %.2f m)"%dry)
    require(dly>.05,label+" roll left: left aileron up (dy %.2f m)"%dly)
    style(0.,Vector2(0.,1.),0.,1.)
    await process_frame
    var dey:float=tail_point(n_refs["elev"]).y-n_pts["elev"].y
    require(dey>.05,label+" pull: elevator trailing edge up (dy %.2f m)"%dey)
    style(0.,Vector2(0.,-1.),0.,1.)
    await process_frame
    dey=tail_point(n_refs["elev"]).y-n_pts["elev"].y
    require(dey<-.05,label+" push: elevator trailing edge down (dy %.2f m)"%dey)
    style(0.,Vector2.ZERO,1.,1.)
    await process_frame
    var drx:float=tail_point(n_refs["rud"]).x-n_pts["rud"].x
    require(drx>.04,label+" yaw right: rudder trailing edge right (dx %.2f m)"%drx)
    style(0.,Vector2.ZERO,-1.,1.)
    await process_frame
    drx=tail_point(n_refs["rud"]).x-n_pts["rud"].x
    require(drx<-.04,label+" yaw left: rudder trailing edge left (dx %.2f m)"%drx)
    # Gear: down on the ground, hidden when up.
    style(0.,Vector2.ZERO,0.,1.)
    await process_frame
    for gn in gear_nodes:
        require(gn!=null and gn.visible,label+" gear leg visible when down")
        if gn!=null:
            var b:Array=subtree_bounds(gn)
            require(float(b[0].y)>-.06 and float(b[0].y)<.08,label+" gear on ground (min y %.2f m)"%float(b[0].y))
    style(0.,Vector2.ZERO,0.,0.)
    await process_frame
    for gn in gear_nodes:
        require(gn!=null and not gn.visible,label+" gear leg hidden when up")
    jet.queue_free()
    await process_frame
    jet=null

func check_gate():
    scene=load("res://main.tscn").instantiate()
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
    # Dock the bridge and run boarding for a moment.
    for n in 90:
        scene._physics_process(1./60)
        scene.world.tick(scene.s,1./60)
    await process_frame
    var w=scene.world
    var L:float=Jet.FLEET[scene.s.kind][1]
    var tip_x:float=scene.s.pos.x-L*.5+L*.115
    require(w.gate_bus!=null and w.gate_bus.visible,"apron bus visible during boarding")
    if w.gate_bus!=null:
        var bb:Array=subtree_bounds(w.gate_bus)
        require(absf(float(bb[0].y))<.05,"apron bus on ground (min y %.3f m)"%float(bb[0].y))
    require(w.gate_bridge!=null and w.gate_bridge.visible,"jet bridge visible at gate")
    if w.gate_bridge!=null:
        var br:Array=subtree_bounds(w.gate_bridge)
        require(absf(float(br[0].y))<.05,"jet bridge wheels on ground (min y %.3f m)"%float(br[0].y))
        require(absf(float(br[0].x)-(-360.))<.3,"jet bridge starts at terminal (min x %.2f m)"%float(br[0].x))
        require(absf(float(br[1].x)-tip_x)<.4,"jet bridge cab reaches forward door (max x %.2f, door %.2f)"%[float(br[1].x),tip_x])
    scene.s.gate_stage=1
    scene.s.start_pushback()
    for n in 120:
        scene._physics_process(1./60)
        scene.world.tick(scene.s,1./60)
    await process_frame
    require(w.gate_tug!=null and w.gate_tug.visible,"pushback tug visible during pushback")
    if w.gate_tug!=null:
        var tb:Array=subtree_bounds(w.gate_tug)
        require(absf(float(tb[0].y))<.05,"pushback tug on ground (min y %.3f m)"%float(tb[0].y))
        var fwd:=Vector3(sin(scene.s.hdg),0.,-cos(scene.s.hdg))
        var nose:Vector3=scene.s.pos+fwd*(L*.5+3.)
        var d:=Vector2(w.gate_tug.position.x-nose.x,w.gate_tug.position.z-nose.z).length()
        require(d<1.5,"pushback tug stays at the nose (offset %.2f m)"%d)

func run():
    await check_aircraft(0,"A320/narrowbody")
    await check_aircraft(6,"767F/freighter")
    await check_gate()
    print("Part tests completed with ",errors," errors")
    quit(1 if errors else 0)
