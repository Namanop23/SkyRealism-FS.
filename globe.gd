extends Node
const Jet=preload("res://jet.gd")
const EarthTexture=preload("res://assets/earth_map.png")
# Fictional home airfield. Real world cities are used for range planning only.
const HOME={"code":"MBY","name":"Meridian Bay","lat":36.5,"lon":14.0}
const DESTINATIONS=[
    {"code":"LHR","name":"London Heathrow","lat":51.47,"lon":-0.46},
    {"code":"CDG","name":"Paris Charles de Gaulle","lat":49.01,"lon":2.55},
    {"code":"FRA","name":"Frankfurt","lat":50.04,"lon":8.56},
    {"code":"DXB","name":"Dubai","lat":25.25,"lon":55.36},
    {"code":"JFK","name":"New York","lat":40.64,"lon":-73.78},
    {"code":"LAX","name":"Los Angeles","lat":33.94,"lon":-118.41},
    {"code":"SIN","name":"Singapore Changi","lat":1.36,"lon":103.99},
    {"code":"HND","name":"Tokyo Haneda","lat":35.55,"lon":139.78},
    {"code":"SYD","name":"Sydney","lat":-33.94,"lon":151.18}
]
var viewport:SubViewport
var camera:Camera3D
var pivot:Node3D
var earth:MeshInstance3D
var route_arc:MeshInstance3D
var rot_x:=0.64
var rot_y:=-1.815
var dest:=0
var active:=false
var labels:Array=[]

func setup():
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
    add_marker(HOME,"MBY",Color("cefc72"),true)
    for d in DESTINATIONS:
        add_marker(d,d.code,Color("ffb868"),false)
    rebuild_arc()
    update_labels()
    update_basis()
    viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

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
    var pos:=lat_lon_to_vec(data.lat,data.lon,1.018)
    node.position=pos
    pivot.add_child(node)
    var dot_mesh:=SphereMesh.new()
    dot_mesh.radius=.022 if home else .015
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
    var code:String=DESTINATIONS[dest].code
    for entry in labels:
        var label:Label3D=entry.label
        label.visible=entry.code==HOME.code or entry.code==code

func face_home():
    rot_y=-PI*.5-deg_to_rad(HOME.lon)
    rot_x=deg_to_rad(HOME.lat)
    update_basis()

func rotate_by(dx:float,dy:float):
    rot_y-=dx*.011
    rot_x=clampf(rot_x+dy*.011,-1.15,1.15)
    update_basis()

func set_route(index:int):
    dest=posmod(index,DESTINATIONS.size())
    rebuild_arc()
    update_labels()

func rebuild_arc():
    if is_instance_valid(route_arc):
        route_arc.queue_free()
    var d:Dictionary=DESTINATIONS[dest]
    var a:=lat_lon_to_vec(HOME.lat,HOME.lon,1.).normalized()
    var b:=lat_lon_to_vec(d.lat,d.lon,1.).normalized()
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
    return absf(distance_nm(HOME,DESTINATIONS[0])-1090.)<40.

func route_info(kind:int)->Dictionary:
    var d:Dictionary=DESTINATIONS[dest]
    var nm:=distance_nm(HOME,d)
    var tas:float=float(Jet.FLEET[kind][10]) if Jet.FLEET[kind].size()>10 else 480.
    var minutes:=roundi((nm/tas+28./60.)*60.)
    return {"code":d.code,"name":d.name,"nm":nm,"minutes":minutes,"tas":tas}

func set_active(value:bool):
    if active==value: return
    active=value
    viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED

func texture()->ViewportTexture:
    return viewport.get_texture()
