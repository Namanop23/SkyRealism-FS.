extends Node3D
const Geo=preload("res://geometry.gd")
const Jet=preload("res://jet.gd")
const HANGAR=Color("b2bdc2")
const GLASS=Color("38576a")
const TAXI=Color("f9c941")
const PAINT=Color("f7f5ec")
var env:=Environment.new()
var sun:=DirectionalLight3D.new()
var sky_mat:=ShaderMaterial.new()
var water:=ShaderMaterial.new()
var walls:=ShaderMaterial.new()
var asphalt:=ShaderMaterial.new()
var ground_mat:=ShaderMaterial.new()
var asset_scenes:={}
var rng:=RandomNumberGenerator.new()
var land_noise:=FastNoiseLite.new()
var day:=1.
var flash:=0.
var light_shader:=ShaderMaterial.new()
var grass:=ShaderMaterial.new()
var clock:=0.
var last_weather:=-1
var heat:=0.
var storm:=0.
var traffic:=[]
var cars:=[]
var approach_lamps:MeshInstance3D
var papi:=[]
var obstacles:={}
var noise_texture:=NoiseTexture2D.new()
var field:MeshInstance3D
var plane_light:=SpotLight3D.new()
var gate_root:Node3D
var gate_bridge:Node3D
var gate_bus:Node3D
var gate_loader:Node3D
var gate_cases:Array=[]
var gate_fuel:Node3D
var gate_catering:Node3D
var gate_tug:Node3D
var gate_cones:MeshInstance3D
var gate_dock:=0.0

func setup_sky():
    rng.seed=81172
    land_noise.seed=4092
    land_noise.frequency=.000248
    land_noise.fractal_octaves=4
    land_noise.fractal_gain=.395
    var noise:=FastNoiseLite.new()
    noise.frequency=.012
    noise.fractal_octaves=5
    noise.seed=54
    noise_texture.noise=noise
    noise_texture.seamless=true
    noise_texture.generate_mipmaps=true
    sky_mat.shader=preload("res://bay.gdshader")
    sky_mat.set_shader_parameter("puffs",noise_texture)
    water.shader=preload("res://water.gdshader")
    water.set_shader_parameter("ripples",noise_texture)
    walls.shader=preload("res://city.gdshader")
    asphalt.shader=preload("res://tarmac.gdshader")
    asphalt.set_shader_parameter("grain",noise_texture)
    light_shader.shader=preload("res://lights.gdshader")
    grass.shader=preload("res://grass.gdshader")
    grass.set_shader_parameter("grain",noise_texture)
    # CC0 PBR textures from Poly Haven (asphalt_04, concrete, aerial_grass_rock).
    asphalt.set_shader_parameter("surf",load("res://assets/textures/asphalt_04_diff_1k.jpg"))
    asphalt.set_shader_parameter("surf_arm",load("res://assets/textures/asphalt_04_arm_1k.jpg"))
    grass.set_shader_parameter("turf",load("res://assets/textures/aerial_grass_rock_diff_1k.jpg"))
    grass.set_shader_parameter("turf_arm",load("res://assets/textures/aerial_grass_rock_arm_1k.jpg"))
    ground_mat.shader=preload("res://ground.gdshader")
    ground_mat.set_shader_parameter("slab",load("res://assets/textures/concrete_diff_1k.jpg"))
    ground_mat.set_shader_parameter("slab_arm",load("res://assets/textures/concrete_arm_1k.jpg"))
    ground_mat.set_shader_parameter("grain",noise_texture)
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure=1.04
    env.tonemap_white=3.47
    env.background_mode=Environment.BG_SKY
    env.sky=Sky.new()
    env.sky.sky_material=sky_mat
    env.sky.radiance_size=Sky.RADIANCE_SIZE_64
    env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
    env.fog_enabled=true
    env.fog_sky_affect=.04
    env.fog_aerial_perspective=.23
    env.fog_sun_scatter=.22
    env.adjustment_enabled=true
    env.adjustment_contrast=1.07
    env.adjustment_saturation=1.1
    env.adjustment_brightness=1.01
    var world:=WorldEnvironment.new()
    world.environment=env
    add_child(world)
    sun.shadow_enabled=true
    sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun.directional_shadow_max_distance=236.
    sun.shadow_bias=.047
    sun.shadow_normal_bias=1.6
    add_child(sun)
    add_child(plane_light)
    plane_light.light_color=Color("ffe7c9")
    plane_light.spot_range=142.
    plane_light.spot_angle=19.
    plane_light.spot_attenuation=.33
    plane_light.light_energy=6.

func setup_coast():
    coast()

func setup_airport():
    airport()

func setup_town():
    town()

func setup_gate():
    gate_services()

func setup_traffic(i:int):
    var jet:=Jet.new()
    add_child(jet)
    jet.build([4,3,0,7][i],i,false)
    traffic.append(jet)

func setup():
    setup_sky()
    setup_coast()
    setup_airport()
    setup_town()
    setup_gate()
    for i in 4: setup_traffic(i)

func sheet(g,x:float,z:float,w:float,l:float,y:float,c:Color):
    var a:=Vector3(x-.5*w,y,z-.5*l)
    var b:=Vector3(w,0,0)
    var d:=Vector3(0,0,l)
    g.quad(a,a+d,a+d+b,a+b,c,Vector3.UP)

func elevation(x:float,z:float)->float:
    if absf(x)<2610 and z> -3220 and z<2970: return -.55
    var coast_range:=sqrt(pow(x*.96,2)+pow((z+320.)*1.09,2))
    var rim:=clampf((coast_range-4310.)/1800.,0.,1.)
    var h:=land_noise.get_noise_2d(x,z)
    var delta:=sin(x*.000855)*cos(z*.00051)
    var harbor:=smoothstep(3300.,5200.,z+absf(x)*.13)
    var scale:=smoothstep(1800.,6400.,absf(x)+maxf(0.,-z-1600.)*1.03)
    var ridge:=maxf(0.,(h+.44+delta*.22)*849.*scale)
    ridge*=smoothstep(0.,1960.,maxf(absf(x)-2610.,-z-3220.))
    var edge:=rim*(h*365.-331.-harbor*745.)
    if absf(x)<1230 and z>-3530: return maxf(-140.,-7.-(z-2600.)*.18) if z>2600 else -.56
    return maxf(-190.,ridge*(1.-harbor)+edge-1.)

func coast():
    var ocean:=Geo.new()
    sheet(ocean,0,0,108000,108000,-5.1,Color.WHITE)
    ocean.finish(self,false,false,water)
    var g:=Geo.new()
    var previous:=[]
    for j in range(-77,78):
        var line:=[]
        for i in range(-77,78):
            var x:=i*206.+rng.randf_range(-31,31)
            var z:=j*206.+rng.randf_range(-31,31)
            var d:=Vector3(x,elevation(x,z),z)
            line.append(d)
            if i==-77 or j==-77: continue
            var a:Vector3=previous[i+76]
            var b:Vector3=line[i+76]
            var c:Vector3=previous[i+77]
            var h:float=(d.y+c.y+b.y+a.y)*.25
            if maxf(maxf(a.y,b.y),maxf(c.y,d.y))<-5.: continue
            var base:Color=Color("5d7742").lerp(Color("2f4a3b"),smoothstep(0,150.,h))
            base=base.lerp(Color("716f66"),smoothstep(175,440,h)).lerp(Color("e8edf5"),smoothstep(545,689,h))
            if h<-2.7: base=Color("bfa97c")
            base=base.lightened(rng.randf()*.062)
            g.quad(a,b,d,d,base)
            g.quad(a,d,c,c,base.darkened(.024))
        previous=line
    # Average adjacent faces to soften distant terrain ridges.
    var normals:={}
    for i in g.verts.size():
        var p:Vector3=g.verts[i]
        normals[p]=normals.get(p,Vector3.ZERO)+g.normals[i]
    for i in g.verts.size():
        g.normals[i]=normals[g.verts[i]].normalized()
    g.finish(self,true,false)
    var park:=Geo.new()
    sheet(park,-50,0,1220,4570,-.11,Color("748855"))
    for i in 128:
        var x:=rng.randf_range(-1020,960)
        var z:=rng.randf_range(-2110,2110)
        sheet(park,x,z,57,202,-.103+i*.00014,Color("758853").lightened(rng.randf()*.048))
    field=park.finish(self,true,false,grass)

func airport():
    var ground:=Geo.new()
    var marks:=Geo.new()
    var lights:=Geo.new()
    var islands:=Geo.new()
    var runway:=Geo.new()
    sheet(runway,0,0,68,3300,.061,Color.WHITE)
    runway.finish(self,true,false,asphalt)
    sheet(ground,0,0,79,3308,.007,Color("535960"))
    sheet(ground,-151,0,32,3080,.012,Color("777b7f"))
    sheet(ground,-355,0,338,2320,.015,Color("8a8e8c"))
    sheet(marks,-151,0,.38,3020,.067,TAXI)
    for t in range(-1490,1491,298):
        sheet(ground,-101,t,156,31,.025,Color("717678"))
        sheet(marks,-92,t,119,.48,.078,TAXI)
        islands.box(Vector3(-56,.69,t+20),Vector3(4.,1.31,.38),Color("222326"))
        islands.box(Vector3(-56,.7,t+20.225),Vector3(3.7,1.,.03),TAXI)
    for side in [-1,1]:
        sheet(marks,side*31.6,0,.72,3297,.087,PAINT)
        for z in range(-1640,1641,40):
            lights.box(Vector3(side*33.35,.41,z),Vector3(.68,.68,.68),Color("ffecb1") if abs(z)<1250 else Color("ffbd50"))
            lights.box(Vector3(-151+side*14,.35,z*.92),Vector3(.54,.54,.54),Color("429eff"))
        for z in range(-1590,1591,60):
            if abs(z)<1460:
                lights.box(Vector3(0,.139,z-23),Vector3(.39,.08,.46),Color("f8f8ff"))
                sheet(marks,0,z,1.1,29,.103,PAINT)
        for sign_z in [-1,1]:
            sheet(marks,side*12,sign_z*1260,6.5,53,.095,PAINT)
            for t in [780,920,1060,1420]:
                for n in (2 if t>850 else 1):
                    sheet(marks,side*(9+n*3.6),sign_z*t,1.63,25,.104,PAINT)
            for n in 8:
                sheet(marks,side*(2.96+n*3.54),sign_z*1603,2.,35,.108,PAINT)
            for n in 10:
                lights.box(Vector3(side*(1.5+3*n),.37,sign_z*1647),Vector3(.8,.57,.8),Color("2aff8d") if sign_z>0 else Color("ff433a"))
            for k in 22:
                var z:float=(1680+k*30)*sign_z
                lights.box(Vector3(side*2.9,1.19,z),Vector3(1.45,1.,1.),Color("fff2c5"))
                if k%5==0:
                    for u in 6:
                        lights.box(Vector3(side*(u+2)*2.9,1.19,z),Vector3(1.43,1.,1.),Color("ff7766") if k<6 else Color("ffe6ab"))
    # Runway identifiers are painted strips, read from each approach.
    for sign_z in [1,-1]:
        for n in 2:
            var x:float=(n*15.-7.5)*sign_z
            var digits:Array=([[0,1,2,4,6],[0,1,2,3,5,6]] if sign_z>0 else [[4,6],[0,1,2,3,4,5,6]])[n]
            for bar in digits:
                var p:Vector2= [Vector2(0,-14),Vector2.ZERO,Vector2(0,14),Vector2(-4,-7),Vector2(4,-7),Vector2(-4,7),Vector2(4,7)][bar]
                sheet(marks,x+p.x*sign_z,(1534+p.y)*sign_z,10. if bar<3 else 2.,3. if bar<3 else 14.,.117,PAINT)
    for i in 4:
        var bulb:=Geo.new()
        bulb.box(Vector3(-47.-i*5.,.92,1260),Vector3(2.75,1.7,2.1),Color.WHITE)
        papi.append(bulb.finish(self,false,false))
    lights.lamp_boxes=true
    approach_lamps=lights.finish(self,false,false,light_shader)
    ground.finish(self,true,false,ground_mat)
    marks.finish(self,true,false)
    terminal(islands)
    apron_details(islands)
    terminal_upgrade(islands)
    visual_details(islands)
    islands.finish(self)

func apron_details(g):
    var markings:=Geo.new()
    for j in range(-8,9):
        var z:=j*91.
        # Gate guidance lines and equipment safety boundaries.
        sheet(markings,-300,z,65.,.32,.084,TAXI)
        sheet(markings,-267,z, .42,13.,.084,PAINT)
        for side in [-1,1]:
            sheet(markings,-305,z+side*33.,69.,.26,.084,PAINT)
        # Ground service equipment beside the terminal, away from taxi lanes.
        g.box(Vector3(-365,1.1,z-28),Vector3(5.8,2.2,2.6),Color("e8e8df"))
        g.box(Vector3(-362.8,1.55,z-28),Vector3(1.5,1.1,2.5),GLASS)
        for n in 3:
            var x:float=-357.+n*3.4
            g.box(Vector3(x,.65,z-28),Vector3(2.9,1.3,2.1),Color("b9c3c9"))
            for side in [-1,1]:
                g.box(Vector3(x,.28,z-28+side*1.05),Vector3(1.8,.55,.22),Color("30343a"))
        # Roof ventilation and mechanical equipment.
        for n in 3:
            g.box(Vector3(-429.+n*13.,22.1,z-19),Vector3(7.,2.2,5.),Color("8d999f"))
    markings.finish(self,true,false)

func terminal(g):
    var windows:=Geo.new()
    windows.box(Vector3(-413,10,0),Vector3(80,20,1600),GLASS)
    for j in range(-8,9):
        var z:=j*91.
        g.box(Vector3(-410,20,z),Vector3(118,2,90),HANGAR)
        g.box(Vector3(-380,10,z+38),Vector3(58,20,5),HANGAR)
        g.box(Vector3(-358,5.5,z+12),Vector3(38,3.6,5),HANGAR)
        g.box(Vector3(-341,4.8,z+12),Vector3(7,7,6),GLASS)
        g.box(Vector3(-387,26,z),Vector3(12,10,26),GLASS)
        for n in 3:
            g.box(Vector3(-280,1.1,z+29+n*4),Vector3(6,2.2,2.5),Color("edc05b"))
        if j in [-4,4]:
            var jet:=Jet.new()
            add_child(jet)
            jet.build(posmod(j,8),abs(j),false)
            jet.position=Vector3(-333+jet.body_length*.5,jet.wheel_height,z)
            jet.rotation.y=PI*.5
            for v in [Vector3(-.324,0,0),Vector3(.073,0,.087),Vector3(.073,0,-.087)]:
                g.box(jet.position+v*jet.body_length-Vector3.UP*jet.wheel_height*.57,Vector3(1.65,jet.wheel_height*.86,1.2),Color("303739"))
    for sign_z in [-1,1]:
        for n in 4:
            var p:=Vector3(-370,0,(871+n*109)*sign_z)
            g.box(p+Vector3.UP*11,Vector3(109,22,95),HANGAR)
            g.box(p+Vector3(55,9,0),Vector3(1,18,76),GLASS)
            g.box(p+Vector3.UP*22,Vector3(116,3,97),PAINT)
        for n in 15:
            var p:=Vector3(-224,0,(39+n*82)*sign_z)
            g.box(p+Vector3.UP*12,Vector3(.63,24,.63),Color("5f6976"))
            g.box(p+Vector3.UP*24,Vector3(4,1.4,2),PAINT)
    # Control tower from the CC0 airport pack (replaces the box stack).
    place_asset("tower",self,Vector3(-192,0,612),0.,Vector3(30,79,26))
    windows.finish(self,true,true,walls)

func town():
    var city:=Geo.new()
    var homes:=Geo.new()
    var roads:=Geo.new()
    var lamps:=Geo.new()
    for sign_x in [-1,1]:
        for col in range(5,18):
            var x:float=col*133*sign_x
            sheet(roads,x-64,0,14,5490,.04,Color("44484d"))
            for row in range(-20,20):
                var z:=row*133.
                if col==5: sheet(roads,sign_x*1510,z+64,1850,15,.039,Color("474b4e"))
                if rng.randf()<.21 or (col>14 and row>7): continue
                var density:=exp(-pow((x-1270.*sign_x)/695.,2)-pow((z+910.)/1210.,2))
                var h:=rng.randf_range(9.,38.)+rng.randf_range(11.,242.)*density
                var w:=rng.randf_range(34,74)
                var l:=rng.randf_range(44,91)
                var c:=Color("3c556c").lerp(Color("9a9388"),rng.randf())
                var wall_width:=rng.randf_range(.92,1.38)
                var wall_depth:=rng.randf_range(.85,1.315)
                w*=wall_width
                l*=wall_depth
                var lot:=Color("5e686e").lerp(Color("878780"),rng.randf())
                sheet(roads,x,z,119.,119.,.0,lot)
                if h<24.:
                    # Low-rise housing fills the outer districts between the main roads.
                    for k in 4:
                        var hx:float=x+(-31. if k%2==0 else 31.)
                        var hz:float=z+(-30. if k<2 else 30.)
                        var hw:=rng.randf_range(17.,25.)
                        var hd:=rng.randf_range(18.,28.)
                        var hh:=rng.randf_range(5.2,9.8)
                        var hc:=Color("c8beae").lerp(Color("8f8c85"),rng.randf())
                        var rc:=Color("a25f47").lerp(Color("73706c"),rng.randf())
                        homes.box(Vector3(hx,hh*.5,hz),Vector3(hw,hh,hd),hc)
                        homes.box(Vector3(hx,hh+1.2,hz),Vector3(hw*.82,2.4,hd*.82),rc)
                    obstacles[Vector2i(roundi(x/133.),row)]=Vector3(48.,16.,48.)
                else:
                    if h<65. and w<65.:
                        var extra_height:=h*.48
                        city.box(Vector3(x+43,extra_height*.5,z+12),Vector3(19,extra_height,44),c.darkened(.113))
                    city.box(Vector3(x,h*.5-4.,z),Vector3(w,h+8,l),c)
                    if h>73:
                        city.box(Vector3(x,h+3,z),Vector3(w*.61,7,l*.49),c.darkened(.13))
                        if h>161:
                            city.box(Vector3(x,h+15,z),Vector3(1.7,29,1.7),c)
                            lamps.box(Vector3(x,h+30,z),Vector3(2,2,2),Color("ff3025"))
                            h+=30.
                    obstacles[Vector2i(roundi(x/133.),row)]=Vector3(w*.5,h+5.,l*.5)
                lamps.box(Vector3(x-59,6,z+59),Vector3(1.9,1.6,1.8),Color("ffcd80"))
    roads.finish(self,true,false)
    homes.finish(self,true,false,walls)
    city.finish(self,true,false,walls)
    lamps.finish(self,false,false)
    # Road traffic is instanced to keep draw calls low on phones.
    for j in 2:
        var g:=Geo.new()
        g.box(Vector3(0,1.22,0),Vector3(2.3,1.92,5.9),Color("e8e5e4") if j==0 else Color("ba382b"))
        g.box(Vector3(0,2.02,0),Vector3(2.13,1.07,3.31),GLASS)
        g.box(Vector3(0,1.,-2.98),Vector3(2.04,.44,.13),Color("ffffc6"))
        var transforms:=[]
        for n in 100: transforms.append(Transform3D.IDENTITY)
        var mesh=g.arrays()
        var material:=StandardMaterial3D.new()
        material.vertex_color_use_as_albedo=true
        material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        mesh.surface_set_material(0,material)
        cars.append(Geo.instances(self,mesh,transforms))
    var trees:=Geo.new()
    for j in 5:
        var density:=Color("345633").lightened(j*.018)
        var ang:=TAU*j/5.
        var a:=Vector3(3*cos(ang),1.6,3*sin(ang))
        var b:=Vector3(3*cos(ang+TAU/5),1.6,3*sin(ang+TAU/5))
        trees.quad(a,Vector3.UP*10,b,b,density)
    var tree_mesh=trees.arrays()
    var mat:=StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo=true
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    tree_mesh.surface_set_material(0,mat)
    var poses:=[]
    for n in 2900:
        var x:=rng.randf_range(208,566) if n%4 else rng.randf_range(-626,-549)
        var z:=rng.randf_range(-2220,2217)
        poses.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*rng.randf_range(.59,1.64)),Vector3(x,-1.4,z)))
    Geo.instances(self,tree_mesh,poses)

func collision(p:Vector3)->bool:
    if p.y>2000: return false
    var k:=Vector2i(roundi(p.x/133.),roundi(p.z/133.))
    if obstacles.has(k):
        var b:Vector3=obstacles[k]
        if absf(p.x-133*k.x)<b.x and absf(p.z-133*k.y)<b.z and p.y<b.y: return true
    if p.x< -353 and p.x> -470 and absf(p.z)<1250 and p.y<24: return true
    if absf(p.x+192)<13 and absf(p.z-612)<13 and p.y<75: return true
    return p.y<elevation(p.x,p.z)

func tick(s,dt:float):
    var step:=floori(clock*12.)
    clock+=dt
    if last_weather!=s.weather or step!=floori(clock*12.) or dt==0:
        lighting(s)
        for j in 2:
            var dir:=1. if j==0 else -1.
            for n in 100:
                var lane:=1. if n%2==0 else -1.
                var x:float=((n%7)+5)*133.*lane-64.+3.*dir
                var z:=fposmod(n*677.+j*97.-clock*dir*(13.8+(n%5)*2.),5240.)-2620.
                cars[j].multimesh.set_instance_transform(n,Transform3D(Basis(Vector3.UP,PI*j),Vector3(x,0,z)))
        var angle:=rad_to_deg(atan2(s.agl(),maxf(1.,s.pos.z-1260)))
        for i in 4:
            papi[i].material_override.albedo_color=Color("fffde7") if angle>2.65+.213*i else Color("ff291d")
    for i in 4:
        var jet=traffic[i]
        if not jet.visible: continue
        var turn:=clock*(.021+i*.004)+1.48*i
        var radius:=3520.+i*790
        jet.position=Vector3(radius*sin(turn),426.+i*248.+sin(turn)*84.,-radius*cos(turn)-370.)
        jet.rotation=Vector3(.036,-turn-PI*.5,-.182)
    plane_light.visible=s.lights and day<.74
    if plane_light.visible:
        plane_light.position=s.pos+Vector3(0,-.6,0)
        plane_light.rotation=Vector3(-.104,-s.hdg,0.)
    update_gate(s,dt)

func asset_bounds(node:Node)->Array:
    var lo:=Vector3(1e9,1e9,1e9)
    var hi:=Vector3(-1e9,-1e9,-1e9)
    var stack:Array=[node]
    while not stack.is_empty():
        var cur:Node=stack.pop_back()
        if cur is MeshInstance3D and (cur as MeshInstance3D).mesh!=null:
            var mi:MeshInstance3D=cur
            var t:=Transform3D.IDENTITY
            var p:Node=mi
            while p!=node:
                if p is Node3D: t=(p as Node3D).transform*t
                p=p.get_parent()
            var box:AABB=mi.get_aabb()
            for i in 8:
                var corner:=box.position+Vector3(box.size.x*((i>>0)&1),box.size.y*((i>>1)&1),box.size.z*((i>>2)&1))
                var w:Vector3=t*corner
                lo=lo.min(w); hi=hi.max(w)
        for ch in cur.get_children(): stack.append(ch)
    return [lo,hi]

# Place an imported CC0 airport asset, scaled to a target size (width, height, length)
# with its base centre at pos. Returns a holder node for animation.
func place_asset(key:String,parent:Node3D,pos:Vector3,yaw:float,target:Vector3)->Node3D:
    if not asset_scenes.has(key):
        var path:String="res://assets/airport/"+key+".glb"
        asset_scenes[key]=load(path) if ResourceLoader.exists(path) else null
    var packed:PackedScene=asset_scenes[key]
    if packed==null: return null
    var holder:=Node3D.new()
    holder.name=key
    parent.add_child(holder)
    holder.position=pos
    holder.rotation.y=yaw
    var model:Node3D=packed.instantiate()
    holder.add_child(model)
    var box:Array=asset_bounds(model)
    var size:Vector3=box[1]-box[0]
    var lo:Vector3=box[0]
    var hi:Vector3=box[1]
    var k:=Vector3(target.x/maxf(size.x,.001),target.y/maxf(size.y,.001),target.z/maxf(size.z,.001))
    model.scale=k
    model.position=Vector3(-(lo.x+hi.x)*.5*k.x,-lo.y*k.y,-(lo.z+hi.z)*.5*k.z)
    return holder

func gate_services():
    gate_root=Node3D.new()
    add_child(gate_root)
    # CC0 airport ground-service assets replace the old box vehicles.
    gate_bridge=place_asset("jetbridge",gate_root,Vector3(-354,4,0),PI*.5,Vector3(3.9,6.0,21.9))
    gate_bus=place_asset("apronbus",gate_root,Vector3(-352,0,7.8),PI*.5,Vector3(2.7,3.0,11.5))
    gate_fuel=place_asset("fuelbowser",gate_root,Vector3(-356,0,-14),PI*.5,Vector3(2.5,3.7,8.4))
    gate_catering=place_asset("catering",gate_root,Vector3(-356,0,15.5),PI*.5,Vector3(2.6,6.1,7.6))
    gate_loader=place_asset("beltloader",gate_root,Vector3(-262,0,5.35),PI*.5,Vector3(2.2,3.2,8.4))
    var g:=Geo.new()
    for i in 8:
        var case_geo:=Geo.new()
        var col:Color=Color("7c5b39").lerp(Color("3d5f86"),fmod(i*.37,1.))
        case_geo.box(Vector3.ZERO,Vector3(.62,.42,.44),col)
        case_geo.box(Vector3(0,.18,0),Vector3(.2,.06,.22),Color("20252a"))
        var item:=case_geo.finish(self,true,false)
        gate_cases.append(item)
    # Pushback tug.
    gate_tug=place_asset("pushbacktug",self,Vector3.ZERO,0.,Vector3(2.8,2.6,5.5))
    if gate_tug!=null: gate_tug.visible=false
    # Parking cones around the stand.
    g=Geo.new()
    for p in [Vector2(-312,10),Vector2(-312,-10),Vector2(-285,11),Vector2(-285,-11),Vector2(-258,10),Vector2(-258,-10)]:
        g.box(Vector3(p.x,.42,p.y),Vector3(.42,.85,.42),Color("ff7a24"))
        g.box(Vector3(p.x,.58,p.y),Vector3(.44,.16,.44),Color("f4f4f4"))
        g.box(Vector3(p.x,.04,p.y),Vector3(.75,.08,.75),Color("30343a"))
    gate_cones=g.finish(self,true,false)
    gate_cones.visible=false
    var sign:=Label3D.new()
    sign.text="A01"
    sign.font_size=140
    sign.pixel_size=.036
    sign.modulate=Color("f7f2d8")
    sign.outline_size=0
    sign.position=Vector3(-340,8.6,-36)
    sign.rotation.y=PI*.5
    add_child(sign)
    var sign_box:=Geo.new()
    sign_box.box(Vector3(-340.4,8.6,-36),Vector3(.4,5.2,9.6),Color("102532"))
    sign_box.box(Vector3(-340.1,8.6,-36),Vector3(.1,4.5,8.6),Color("183a4e"))
    sign_box.finish(self,true,false)
    gate_root.visible=true

func update_gate(s,dt:float):
    if gate_root==null: return
    var active:bool=s.gate_mode
    var stage:int=s.gate_stage
    var ground:bool=s.ground
    var at_stand:bool=s.pos.x<-215. and absf(s.pos.z)<140.
    var docked:bool=active and ground and at_stand and stage in [0,1,8]
    gate_dock=move_toward(gate_dock,1. if docked else 0.,(dt*1.4) if dt>0. else 1.)
    var data:Array=Jet.FLEET[s.kind]
    var L:float=data[1]
    var r:float=data[3]*.5
    var tip_x:float=s.pos.x-L*.5+L*.115
    if gate_bridge!=null:
        # The jet bridge asset has its wheels at the base and the cab at its +Z end.
        # Keep the base on the ground, anchor the rotunda at the terminal (x = -360)
        # and stretch only the length so the cab reaches the forward door.
        var near_x:float=-360.
        var reach:float=lerpf(near_x+Jet.BRIDGE_LENGTH*.4,tip_x,gate_dock)
        gate_bridge.visible=gate_root.visible and active and gate_dock>.002 and ground and at_stand
        gate_bridge.position=Vector3((near_x+reach)*.5,0.,0.)
        gate_bridge.rotation.y=PI*.5
        gate_bridge.scale=Vector3(1.,1.,maxf(.05,(reach-near_x)/Jet.BRIDGE_LENGTH))
    var at_gate_now:=active and ground and at_stand
    if gate_bus!=null:
        gate_bus.visible=at_gate_now and stage==0
        if gate_bus.visible:
            var prog:=clampf(s.boarding,0.,1.)
            gate_bus.position=Vector3(-352.+40.*sin(prog*PI),0.,7.8)
            gate_bus.rotation.y=PI*.5 if prog<.5 else -PI*.5
    if gate_loader!=null:
        gate_loader.visible=at_gate_now and (stage==0 or stage==1)
        if gate_loader.visible:
            gate_loader.position=Vector3(-262,-.15 if stage==1 else .0,5.35)
    for i in gate_cases.size():
        var item:MeshInstance3D=gate_cases[i]
        var p:=fposmod(s.baggage*3.4+float(i)/float(gate_cases.size()),1.)
        item.visible=gate_loader.visible and stage==0 and s.baggage<1.
        if item.visible:
            item.position=Vector3(-258.8-5.2*p,1.72+3.15*p,5.35)
            item.rotation=Vector3(.49,0.,0.)
    if gate_fuel!=null:
        gate_fuel.visible=at_gate_now and stage<=1
        if gate_fuel.visible:
            var fp:=smoothstep(0.,.32,s.boarding)
            gate_fuel.position=Vector3(lerpf(-356.,-292.,fp),0.,-14.)
            gate_fuel.rotation.y=PI*.5
    if gate_catering!=null:
        gate_catering.visible=at_gate_now and stage<=1
        if gate_catering.visible:
            var cp:=smoothstep(0.,.42,s.boarding)
            gate_catering.position=Vector3(lerpf(-356.,-296.,cp),0.,15.5)
            gate_catering.rotation.y=PI*.5
    if gate_tug!=null:
        gate_tug.visible=active and stage==2 and ground
        if gate_tug.visible:
            var fwd:=Vector3(sin(s.hdg),0.,-cos(s.hdg))
            gate_tug.position=s.pos+fwd*(L*.5+3.)
            gate_tug.position.y=0.
            gate_tug.rotation.y=-s.hdg
    if gate_cones!=null: gate_cones.visible=at_gate_now and stage in [0,1,8]

func lighting(s):
    var a:float=(s.hour-6.)*PI/12.
    var y:=sin(a)
    var dir:=Vector3(.807*cos(a),y,-.59*cos(a)+.115*sin(a)).normalized()
    day=smoothstep(-.184,.234,y)
    var dusk:float=smoothstep(-.137,.112,y)*(1.-smoothstep(.135,.583,y))
    var cover:float=[.27,.62,.78,1.,.86,.861][s.weather]
    storm=[0.,.08,.48,.806,.41,.25][s.weather]
    flash=0.
    if s.weather==3:
        var f:=fposmod(clock,12.8)
        flash=maxf(0.,.84-absf(f-1.74)*10.)+maxf(0.,.44-absf(f-1.98)*6.)
    var horizon:=Color("162b48").lerp(Color("c4e3fa"),day).lerp(Color("ffb772"),dusk*.85)
    var zenith:=Color("030a1b").lerp(Color("2563a2"),day).lerp(Color("3e608e"),dusk)
    zenith=zenith.lerp(Color("344b5e"),storm*day)
    horizon=horizon.lerp(Color("7690a3"),storm*day)
    var shine:=Color("fff0cf").lerp(Color("ff9757"),dusk).darkened(clampf(1.-day+.66*storm,0,1))
    for pair in [["zenith",zenith],["horizon",horizon],["sun_color",shine],["sun_direction",dir],["coverage",cover],["daylight",day],["dusk",dusk],["storm",storm],["travel",clock*.00104],["flash",flash]]:
        sky_mat.set_shader_parameter(pair[0],pair[1])
    water.set_shader_parameter("sun_direction",dir)
    water.set_shader_parameter("tint",horizon)
    water.set_shader_parameter("glint",shine)
    water.set_shader_parameter("time_w",clock*.141)
    water.set_shader_parameter("light",.074+day*.93)
    walls.set_shader_parameter("night",1.-day*.98)
    if last_weather!=s.weather:
        asphalt.set_shader_parameter("wet",1. if s.weather in [2,3] else 0.)
        asphalt.set_shader_parameter("snow",float(s.weather==5))
        grass.set_shader_parameter("snow",float(s.weather==5))
        last_weather=s.weather
    env.ambient_light_color=Color("88a6df").lerp(Color("c6ddff"),day)
    env.ambient_light_energy=.19+.309*day+flash
    light_shader.set_shader_parameter("night",1.-day)
    env.fog_light_color=horizon
    env.fog_light_energy=.55+.29*day
    env.fog_density=[.000094,.000117,.000241,.000328,.000975,.000407][s.weather]
    sun.look_at(-dir if y>0 else dir,Vector3.UP)
    sun.light_color=Color("b8d3ff") if y<0 else Color("fff4dc").lerp(Color("ffb272"),dusk)
    sun.light_energy=(.106+.718*day)*(1.-storm*.81)+flash*2.08



func terminal_upgrade(g):
    var steel:=Color("aeb8c1")
    var glass:=Color("395568")
    for z in range(-780,781,8):
        g.box(Vector3(-372.6,10,z),
            Vector3(.42,19.8,.28),steel)
    for y in [3.,7.,11.,15.,19.]:
        g.box(Vector3(-372.3,y,0),
            Vector3(.5,.18,1590),steel)
    for j in range(-8,9):
        var z:=j*91.
        for n in range(6):
            g.box(Vector3(-358,5.5,z+9.4+n),
                Vector3(37.5,.18,.12),steel)
        for n in range(8):
            g.box(Vector3(-375+n*4.8,5.8,z+9.4),
                Vector3(3.9,1.6,.12),glass)
        g.box(Vector3(-340,1.8,z+12),
            Vector3(1.4,3.6,1.4),steel)
        g.box(Vector3(-340,.25,z+12),
            Vector3(3.,.5,2.8),Color("30343a"))


func visual_details(g):
    var metal:=Color("929da7")
    var rubber:=Color("25292e")
    var white:=Color("e6e9ec")
    var glass:=Color("294656")

    for j in range(-8,9):
        var z:=j*91.

        # Terminal entrance canopy and support columns.
        g.box(Vector3(-365,13,z),
            Vector3(16,.65,68),metal)

        for n in range(5):
            g.box(Vector3(-358,6.5,z-30+n*15),
                Vector3(.65,13,.65),metal)

        # Detailed airport service vehicles.
        var x:float=-310.
        var vz:float=z-31.

        g.box(Vector3(x,1.25,vz),
            Vector3(6.5,1.7,2.6),white)
        g.box(Vector3(x+2.1,2.35,vz),
            Vector3(1.8,1.1,2.4),glass)

        for a in [-1.,1.]:
            for b in [-1.,1.]:
                g.box(Vector3(x+a*2.,.48,vz+b*1.28),
                    Vector3(.95,.95,.42),rubber)

        # Baggage loading equipment.
        g.box(Vector3(x-11,.8,vz),
            Vector3(5.8,1.1,2.1),metal)
        g.beam(Vector3(x-13,1.1,vz),
            Vector3(x-8,3.6,vz),.65,.18,rubber)

        # Roof equipment and ventilation ducts.
        for n in range(4):
            g.box(Vector3(-440+n*9.,22.4,z),
                Vector3(5.8,2.8,4.8),metal)
            g.box(Vector3(-440+n*9.,24.,z),
                Vector3(5.4,.25,4.4),rubber)
