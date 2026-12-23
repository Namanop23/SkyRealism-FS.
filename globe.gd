extends Node
const Jet=preload("res://jet.gd")
const EarthTexture=preload("res://assets/earth_map.png")
const AirportFile="res://assets/airports.json"
# Fictional home airfield. Real world airports come from OurAirports open data.
const HOME={"code":"SMBY","name":"Meridian Bay International","lat":36.5,"lon":14.0,"elev":10,"city":"Meridian Bay","runways":[["36","18",10827,223,360,"ASP"]],"home":true}
const FEATURED=[
    {"code":"EGLL","name":"London Heathrow Airport","lat":51.4707,"lon":-0.4599},
    {"code":"LFPG","name":"Paris Charles de Gaulle Airport","lat":49.0097,"lon":2.5479},
    {"code":"EDDF","name":"Frankfurt Airport","lat":50.0333,"lon":8.5706},
    {"code":"OMDB","name":"Dubai International Airport","lat":25.2498,"lon":55.371},
    {"code":"KJFK","name":"John F. Kennedy International Airport","lat":40.6394,"lon":-73.7793},
    {"code":"KLAX","name":"Los Angeles International Airport","lat":33.9425,"lon":-118.408},
    {"code":"WSSS","name":"Singapore Changi Airport","lat":1.3644,"lon":103.9915},
    {"code":"RJTT","name":"Tokyo Haneda Airport","lat":35.5523,"lon":139.7798},
    {"code":"YSSY","name":"Sydney Kingsford Smith Airport","lat":-33.9461,"lon":151.1772}
]
var viewport:SubViewport
var camera:Camera3D
var pivot:Node3D
var earth:MeshInstance3D
var route_arc:MeshInstance3D
var rot_x:=0.64
var rot_y:=-1.815
var dest:=0
var dest_data:Dictionary={}
var active:=false
var labels:Array=[]
var airports:Array=[]
var pick_node:Node3D
var pick_label:Label3D
var pick_dot:MeshInstance3D

func setup():
    _load_airports()
    dest_data=airport_info(String(FEATURED[0].code))
    viewport=SubViewport.new()
    viewport.size=Vector2i(600,600)
    viewport.own_world_3d=true
    viewport.transparent_bg=true
    viewport.msaa_3d=Viewport.MSAA_2X
    viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
    add_child(viewport)
    camera=Camera3D.new()
    camera.fov=34.
    camera.position=Vector3(0,0,3.55)
    viewport.add_child(camera)
    pivot=Node3D.new()
    viewport.add_child(pivot)
    var light:=DirectionalLight3D.new()
    light.rotation_degrees=Vector3(-24,38,0)
    light.light_energy=1.65
    light.light_color=Color("fff6e6")
    viewport.add_child(light)
    var env:=Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color(0,0,0,0)
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("8fb4d9")
    env.ambient_light_energy=.52
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    var world:=WorldEnvironment.new()
    world.environment=env
    viewport.add_child(world)
    var mesh:=SphereMesh.new()
    mesh.radius=1.
    mesh.height=2.
    mesh.radial_segments=72
    mesh.rings=36
    earth=MeshInstance3D.new()
    earth.mesh=mesh
    var mat:=StandardMaterial3D.new()
    mat.albedo_texture=EarthTexture
    mat.roughness=.72
    mat.metallic=.04
    mat.metallic_specular=.32
    earth.material_override=mat
    pivot.add_child(earth)
    var atmo_mesh:=SphereMesh.new()
    atmo_mesh.radius=1.045
    atmo_mesh.height=2.09
    atmo_mesh.radial_segments=48
    atmo_mesh.rings=24
    var atmo:=MeshInstance3D.new()
    atmo.mesh=atmo_mesh
    var amat:=ShaderMaterial.new()
    amat.shader=preload("res://atmosphere.gdshader")
    atmo.material_override=amat
    atmo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pivot.add_child(atmo)
    add_airport_dots()
    add_marker(HOME,HOME.code,Color("cefc72"),true)
    for d in FEATURED:
        add_marker(d,String(d.code),Color("b58cff"),false)
    build_pick_marker()
    rebuild_arc()
    update_labels()
    update_basis()
    viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func _load_airports():
    airports=[]
    if FileAccess.file_exists(AirportFile):
        var f:=FileAccess.open(AirportFile,FileAccess.READ)
        if f!=null:
            var parsed=JSON.parse_string(f.get_as_text())
            if parsed is Array:
                airports=parsed
    airports.push_front([HOME.code,HOME.name,HOME.lat,HOME.lon,HOME.elev,HOME.city,HOME.runways])

func add_airport_dots():
    var visible_count:int=0
    for a in airports:
        if a[0]==HOME.code: continue
        visible_count+=1
    var dot_mesh:=SphereMesh.new()
    dot_mesh.radius=.0085
    dot_mesh.height=.017
    dot_mesh.radial_segments=6
    dot_mesh.rings=3
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.mesh=dot_mesh
    mm.instance_count=visible_count
    var n:=0
    for a in airports:
        if a[0]==HOME.code: continue
        var p:=lat_lon_to_vec(float(a[2]),float(a[3]),1.012)
        mm.set_instance_transform(n,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE),p))
        n+=1
    var mmi:=MultiMeshInstance3D.new()
    mmi.multimesh=mm
    var dm:=StandardMaterial3D.new()
    dm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    dm.albedo_color=Color("e5edf2")
    mmi.material_override=dm
    mmi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pivot.add_child(mmi)

func build_pick_marker():
    pick_node=Node3D.new()
    pivot.add_child(pick_node)
    var dm:=SphereMesh.new()
    dm.radius=.026
    dm.height=.052
    dm.radial_segments=12
    dm.rings=6
    pick_dot=MeshInstance3D.new()
    pick_dot.mesh=dm
    var mat:=StandardMaterial3D.new()
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color=Color("b58cff")
    pick_dot.material_override=mat
    pick_dot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pick_node.add_child(pick_dot)
    pick_label=Label3D.new()
    pick_label.font_size=44
    pick_label.pixel_size=.0028
    pick_label.modulate=Color("e3d2ff")
    pick_label.outline_size=9
    pick_label.outline_modulate=Color(0.05,0.03,0.12,0.95)
    pick_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    pick_label.position=Vector3(0,.088,0)
    pick_node.add_child(pick_label)

static func lat_lon_to_vec(lat:float,lon:float,radius:=1.0)->Vector3:
    var la:=deg_to_rad(lat)
    var lo:=deg_to_rad(lon)
    return Vector3(cos(la)*cos(lo),sin(la),-cos(la)*sin(lo))*radius

static func distance_nm(a:Dictionary,b:Dictionary)->float:
    var p1:=lat_lon_to_vec(a.lat,a.lon,1.)
    var p2:=lat_lon_to_vec(b.lat,b.lon,1.)
    return 6371.0*acos(clampf(p1.dot(p2),-1.,1.))/1.852

func add_marker(data:Dictionary,text:String,col:Color,home:bool):
    var node:=Node3D.new()
    var pos:=lat_lon_to_vec(float(data.lat),float(data.lon),1.018)
    node.position=pos
    pivot.add_child(node)
    var dot_mesh:=SphereMesh.new()
    dot_mesh.radius=.022 if home else .017
    dot_mesh.height=dot_mesh.radius*2.
    dot_mesh.radial_segments=12
    dot_mesh.rings=6
    var dot:=MeshInstance3D.new()
    dot.mesh=dot_mesh
    var dm:=StandardMaterial3D.new()
    dm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    dm.albedo_color=col
    dot.material_override=dm
    dot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.add_child(dot)
    var label:=Label3D.new()
    label.text=text
    label.font_size=44
    label.pixel_size=.0026 if home else .0022
    label.modulate=col
    label.outline_size=8
    label.outline_modulate=Color(0.02,0.06,0.1,0.9)
    label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    label.no_depth_test=false
    label.position=pos.normalized()*.082
    label.visible=false
    node.add_child(label)
    labels.append({"node":node,"label":label,"code":text})

func update_basis():
    pivot.basis=Basis(Vector3.RIGHT,rot_x)*Basis(Vector3.UP,rot_y)

func update_labels():
    var code:String=String(dest_data.get("code",""))
    for entry in labels:
        var label:Label3D=entry.label
        label.visible=entry.code==HOME.code or (entry.code==code and code!=HOME.code)
    if is_instance_valid(pick_node):
        var featured:bool=false
        for d in FEATURED:
            if String(d.code)==code: featured=true
        var show_pick:=code!=HOME.code and not featured and not dest_data.is_empty()
        pick_node.visible=show_pick
        if show_pick:
            var pos:=lat_lon_to_vec(float(dest_data.lat),float(dest_data.lon),1.018)
            pick_node.position=pos
            pick_label.text=code

func airport_info(code:String)->Dictionary:
    var key:=code.strip_edges().to_upper()
    for a in airports:
        if String(a[0])==key:
            return {"code":String(a[0]),"name":String(a[1]),"lat":float(a[2]),"lon":float(a[3]),"elev":int(a[4]),"city":String(a[5]),"runways":a[6],"home":String(a[0])==HOME.code}
    return {}

func featured_info(entry:Dictionary)->Dictionary:
    var found:=airport_info(String(entry.code))
    if not found.is_empty(): return found
    return {"code":String(entry.code),"name":String(entry.name),"lat":float(entry.lat),"lon":float(entry.lon),"elev":0,"city":"","runways":[],"home":false}

func search_airports(query:String)->Array:
    var q:=query.strip_edges().to_upper()
    var out:Array=[]
    if q=="":
        for d in FEATURED:
            out.append(featured_info(d))
        return out
    for a in airports:
        if String(a[0]).begins_with(q):
            out.append(airport_info(String(a[0])))
            if out.size()>=8: return out
    for a in airports:
        var code:=String(a[0])
        if code.begins_with(q): continue
        if String(a[1]).to_upper().contains(q) or String(a[5]).to_upper().contains(q):
            out.append(airport_info(code))
            if out.size()>=8: break
    return out

func face_home():
    rot_y=-PI*.5-deg_to_rad(HOME.lon)
    rot_x=deg_to_rad(HOME.lat)
    update_basis()

func rotate_by(dx:float,dy:float):
    rot_y-=dx*.011
    rot_x=clampf(rot_x+dy*.011,-1.15,1.15)
    update_basis()
    refresh()

func set_route(index:int):
    dest=posmod(index,FEATURED.size())
    dest_data=featured_info(FEATURED[dest])
    rebuild_arc()
    update_labels()
    refresh()

func set_destination(code:String)->bool:
    var info:=airport_info(code)
    if info.is_empty(): return false
    dest_data=info
    dest=-1
    for i in FEATURED.size():
        if String(FEATURED[i].code)==info.code: dest=i
    rebuild_arc()
    update_labels()
    refresh()
    return true

func rebuild_arc():
    if is_instance_valid(route_arc):
        route_arc.queue_free()
    if dest_data.is_empty(): return
    var d:Dictionary=dest_data
    var a:=lat_lon_to_vec(HOME.lat,HOME.lon,1.).normalized()
    var b:=lat_lon_to_vec(float(d.lat),float(d.lon),1.).normalized()
    var im:=ImmediateMesh.new()
    im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
    for i in 49:
        var t:=float(i)/48.
        var p:=a.slerp(b,t).normalized()
        im.surface_add_vertex(p*(1.01+sin(t*PI)*.13))
    im.surface_end()
    route_arc=MeshInstance3D.new()
    route_arc.mesh=im
    var m:=StandardMaterial3D.new()
    m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.albedo_color=Color("cefc72")
    route_arc.material_override=m
    route_arc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    pivot.add_child(route_arc)

func distance_check()->bool:
    return absf(distance_nm(HOME,FEATURED[0])-1090.)<40.

func route_info(kind:int)->Dictionary:
    if dest_data.is_empty(): dest_data=featured_info(FEATURED[0])
    var d:Dictionary=dest_data
    var nm:=distance_nm(HOME,d)
    var tas:float=float(Jet.FLEET[kind][10]) if Jet.FLEET[kind].size()>10 else 480.
    var minutes:=roundi((nm/tas+28./60.)*60.)
    return {"code":d.code,"name":d.name,"nm":nm,"minutes":minutes,"tas":tas,"airport":d}

# The globe only redraws when the view changes, never every frame.
func refresh():
    if viewport!=null and active:
        viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func set_active(value:bool):
    if active==value: return
    active=value
    if active:
        refresh()
    else:
        viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func set_quality(size_px:int,msaa:int):
    if viewport==null: return
    var new_size:=Vector2i(size_px,size_px)
    if viewport.size!=new_size:
        viewport.size=new_size
    if viewport.msaa_3d!=msaa:
        viewport.msaa_3d=msaa
    refresh()

func texture()->ViewportTexture:
    return viewport.get_texture()
