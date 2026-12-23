extends SceneTree
# Renders imported GLB assets on a neutral stage. Run with an OpenGL display:
#   RUNNER_TEMP=<outdir> godot --path . --resolution 1200x700 --script res://tests/model_preview.gd
var out:String
var dirs:Array=["res://assets/aircraft","res://assets/airport"]

func _initialize():
    call_deferred("run")

func stage():
    var root3:=Node3D.new()
    root.add_child(root3)
    var env:=Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("8fb4d9")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("c9d8e8")
    env.ambient_light_energy=.72
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    var we:=WorldEnvironment.new()
    we.environment=env
    root3.add_child(we)
    var sun:=DirectionalLight3D.new()
    sun.rotation_degrees=Vector3(-42,35,0)
    sun.light_energy=1.35
    sun.shadow_enabled=true
    root3.add_child(sun)
    var cam:=Camera3D.new()
    cam.fov=36.
    root3.add_child(cam)
    cam.current=true
    return [root3,cam]

func run():
    out=OS.get_environment("RUNNER_TEMP")+"/assetviews"
    if DisplayServer.get_name()=="headless":
        print("Model preview needs a display"); quit(); return
    DirAccess.make_dir_recursive_absolute(out)
    root.size=Vector2i(1200,700)
    var made=stage()
    var root3=made[0]
    var cam:Camera3D=made[1]
    for dir in dirs:
        for f in DirAccess.get_files_at(dir):
            if not f.ends_with(".glb"): continue
            var path=dir+"/"+f
            var scene:Node3D=load(path).instantiate()
            root3.add_child(scene)
            var box:Array=bounding(scene)
            var size:Vector3=box[1]-box[0]
            var c:Vector3=(box[0]+box[1])*.5
            var extent:=maxf(size.x,maxf(size.y,size.z))
            scene.position=-c
            cam.fov=34.
            cam.position=Vector3(extent*.92,extent*.34,extent*1.12)
            cam.look_at(Vector3.ZERO)
            for i in 3: await process_frame
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png(out+"/"+f.get_basename()+"_exterior.png")
            print("rendered ",f," tris~",count_tris(scene)," size ",size)
            if f in ["narrowbody.glb","turboprop.glb","regionaljet.glb"]:
                # cockpit eye view: 2.6 m above the bottom, near the nose
                scene.position=-c
                cam.fov=68.
                var eye:=Vector3(0,size.y*.42,size.z*.30)
                cam.position=eye*1.0
                cam.look_at(Vector3(0,size.y*.34,size.z*1.4))
                for i in 3: await process_frame
                await RenderingServer.frame_post_draw
                root.get_texture().get_image().save_png(out+"/"+f.get_basename()+"_cockpit.png")
            if f in ["jetbridge.glb","tower.glb","fuelbowser.glb","pushbacktug.glb","beltloader.glb","catering.glb","gpu.glb","airfieldcompound.glb"]:
                print("airport asset ",f," size ",size)
            root3.remove_child(scene)
            scene.queue_free()
            await process_frame
    print("model preview done")
    quit()

func bounding(n:Node) -> Array:
    var lo:=Vector3(1e9,1e9,1e9)
    var hi:=Vector3(-1e9,-1e9,-1e9)
    var stack:Array=[n]
    var inv:=Transform3D.IDENTITY
    while not stack.is_empty():
        var cur:Node=stack.pop_back()
        if cur is MeshInstance3D:
            var mi:MeshInstance3D=cur
            var t:=Transform3D.IDENTITY
            var p:Node=mi
            while p!=n:
                if p is Node3D: t=Transform3D((p as Node3D).transform.basis,(p as Node3D).transform.origin)*t
                p=p.get_parent()
            var aabb: AABB=mi.get_aabb()
            for i in 8:
                var corner=aabb.position+Vector3(aabb.size.x*((i>>0)&1),aabb.size.y*((i>>1)&1),aabb.size.z*((i>>2)&1))
                var w:Vector3=t*corner
                lo=lo.min(w); hi=hi.max(w)
        for ch in cur.get_children(): stack.append(ch)
    return [lo,hi]

func count_tris(n:Node) -> int:
    var total:=0
    var stack:Array=[n]
    while not stack.is_empty():
        var cur:Node=stack.pop_back()
        if cur is MeshInstance3D and (cur as MeshInstance3D).mesh!=null:
            var m:Mesh=(cur as MeshInstance3D).mesh
            for s in m.get_surface_count():
                var arr=m.surface_get_arrays(s)
                var idx=arr[Mesh.ARRAY_INDEX]
                if idx!=null and idx.size()>0: total+=idx.size()/3
                elif arr[Mesh.ARRAY_VERTEX]!=null: total+=arr[Mesh.ARRAY_VERTEX].size()/3
        for ch in cur.get_children(): stack.append(ch)
    return total
