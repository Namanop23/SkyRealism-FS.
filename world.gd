extends Node3D
const Geo=preload("res://geometry.gd")
const Jet=preload("res://jet.gd")
const HANGAR=Color("b2bdc2")
const WHITE_METAL=Color("e1e7e8")
const GLASS=Color("38576a")
const TAXI=Color("f9c941")
const PAINT=Color("f7f5ec")
var relief:=ShaderMaterial.new()
var parked:=[]
var hero
var env:=Environment.new()
var sun:=DirectionalLight3D.new()
var sky_mat:=ShaderMaterial.new()
var water:=ShaderMaterial.new()
var walls:=ShaderMaterial.new()
var asphalt:=ShaderMaterial.new()
var rng:=RandomNumberGenerator.new()
var land_noise:=FastNoiseLite.new()
var top_clouds:=ShaderMaterial.new()
var layer:=MeshInstance3D.new()
var apron_spots:=[]
var day:=1.
var flash:=0.
var light_shader:=ShaderMaterial.new()
var grass:=ShaderMaterial.new()
var leaves:=ShaderMaterial.new()
var clock:=0.
var last_shade:=-1
var last_day:=-1.
var last_weather:=-1
var heat:=0.
var storm:=0.
var traffic:=[]
var cars:=[]
var approach_lamps:MeshInstance3D
var papi:=[]
var obstacles:={}
var strip_material:=ShaderMaterial.new()
var tiles:=[]
var tile_center:=999
var previous_shift:=-1.
var noise_texture:=NoiseTexture2D.new()
var field:MeshInstance3D
var plane_light:=SpotLight3D.new()

func setup():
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
    relief.shader=preload("res://relief.gdshader")
    relief.set_shader_parameter("grain",noise_texture)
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
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure=1.04
    env.tonemap_white=3.47
    env.background_mode=Environment.BG_SKY
    env.sky=Sky.new()
    env.sky.sky_material=sky_mat
    env.sky.radiance_size=Sky.RADIANCE_SIZE_64
    env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
    env.fog_enabled=true
    env.fog_sky_affect=.04
    env.fog_aerial_perspective=.23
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
    top_clouds.shader=preload("res://cloudtops.gdshader")
    top_clouds.set_shader_parameter("puffs",noise_texture)
    var cloud_mesh:=PlaneMesh.new()
    cloud_mesh.size=Vector2(41000.,41000.)
    layer.mesh=cloud_mesh
    layer.material_override=top_clouds
    layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    layer.visible=false
    add_child(layer)
    for side in [-1.,1.]:
        var flood:=SpotLight3D.new()
        add_child(flood)
        flood.position=Vector3(-352.4,19.7,23.*side)
        flood.rotation=Basis.looking_at(Vector3(41.,-18.,-24.*side).normalized(),Vector3.UP).get_euler()
        flood.spot_angle=36.
        flood.spot_angle_attenuation=1.13
        flood.spot_range=79.
        flood.spot_attenuation=.74
        flood.light_color=Color("ffdfb2")
        flood.light_energy=1.63
        flood.visible=false
        apron_spots.append(flood)
    strip_material.shader=preload("res://corridor.gdshader")
    strip_material.set_shader_parameter("grain",noise_texture)
    var surface:=PlaneMesh.new()
    surface.size=Vector2(60000.,8192.)
    surface.subdivide_width=239
    surface.subdivide_depth=39
    for i in 9:
        var tile:=MeshInstance3D.new()
        tile.mesh=surface
        tile.material_override=strip_material
        tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        tile.extra_cull_margin=180.
        tile.visible=false
        tiles.append(tile)
        add_child(tile)
    coast()
    airport()
    town()
    for i in 4:
        var jet:=Jet.new()
        add_child(jet)
        jet.build([4,3,0,7][i],i,false)
        traffic.append(jet)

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
    sheet(ocean,0,0,216000,216000,-5.1,Color.WHITE)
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
            var base:Color=Color("838958").lerp(Color("405b50"),smoothstep(0,150.,h))
            base=base.lerp(Color("817d78"),smoothstep(200,470,h)).lerp(Color("e8edf5"),smoothstep(515,689,h))
            if h<-2.7: base=Color("c4b187")
            base=base.lightened(rng.randf()*.054)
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
    g.finish(self,true,false,relief)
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
            islands.box(Vector3(side*33.35,.194,z),Vector3(.17,.39,.17),Color("554938"))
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
        islands.box(Vector3(-47.-i*5.,.4,1260),Vector3(1.78,.78,1.47),Color("717577"))
        bulb.box(Vector3(-47.-i*5.,.66,1260.739),Vector3(1.66,.163,.08),Color.WHITE)
        papi.append(bulb.finish(self,false,false))
    lights.lamp_boxes=true
    approach_lamps=lights.finish(self,false,false,light_shader)
    ground.finish(self,true,false,asphalt)
    marks.finish(self,true,false)
    terminal(islands)
    apron_details(islands)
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
    var trim:=Geo.new()
    var glow:=Geo.new()
    for j in range(-8,9):
        var z:=j*91.
        # Arched concourse roof, steel ribs and two storeys of curtain wall.
        for i in 12:
            var a:=Vector3(-411,20.+sin(PI*i/12.)*5.7,z-45.5+i*91./12.)
            var b:=Vector3(-411,20.+sin(PI*(i+1)/12.)*5.7,z-45.5+(i+1)*91./12.)
            var width:=Vector3.RIGHT*59.
            g.quad(a-width,b-width,b+width,a+width,Color("c0cdd2") if i%2 else Color("dae0df"),Vector3.UP)
            g.beam(a+width,b+width,.7,.7,WHITE_METAL)
            trim.beam(a+width-Vector3.UP*1.3,b+width-Vector3.UP*1.3,.16,.16,GLASS)
            if i%3==0:
                trim.beam(a+width-Vector3.UP*1.3,a+width,.18,.18,GLASS)
            windows.quad(a+Vector3.RIGHT*38,b+Vector3.RIGHT*38,Vector3(-373,19,b.z),Vector3(-373,19,a.z),GLASS,Vector3.RIGHT)
        for x in [-369.,-357.]:
            for dz in [-38.,24.]:
                var mid:=Vector3(x,12,z+dz)
                g.beam(Vector3(x,0,z+dz),mid,.86,.86,HANGAR)
                for side in [-1.,1.]:
                    g.beam(mid,Vector3(x+3,22,z+dz+side*10),.55,.55,WHITE_METAL)
        for y in [3.4,9.5,15.6,19.2]:
            trim.box(Vector3(-372.9,y,z),Vector3(.8,.4,90.8),WHITE_METAL)
        for i in 21:
            trim.box(Vector3(-372.86,10,z-45.+i*4.5),Vector3(.38,20,.21),HANGAR)
        glow.box(Vector3(-351.8,19.3,z),Vector3(.23,.22,88.),Color("fff0c0"))
        glow.box(Vector3(-372.4,9.13,z),Vector3(.19,.15,89.9),Color("fbd095"))
        g.box(Vector3(-380,10,z+38),Vector3(58,20,5),HANGAR)
        if j!=0:
            g.box(Vector3(-358,5.5,z+12),Vector3(38,3.6,5),HANGAR)
            g.box(Vector3(-341,4.8,z+12),Vector3(7,7,6),GLASS)
            windows.box(Vector3(-357,5.6,z+12),Vector3(32,2.1,5.1),GLASS)
            for rib in 11:
                trim.box(Vector3(-373+rib*3.,5.6,z+12),Vector3(.19,3.6,5.2),HANGAR)
        g.box(Vector3(-387,26,z),Vector3(12,10,26),GLASS)
        for n in 3:
            g.box(Vector3(-280,1.1,z+29+n*4),Vector3(6,2.2,2.5),Color("edc05b"))
        if j%4!=0:
            var jet:=Jet.new()
            add_child(jet)
            jet.build(posmod(j,8),abs(j),false)
            parked.append(jet)
            jet.position=Vector3(-333+jet.body_length*.5,jet.wheel_height,z)
            jet.rotation.y=PI*.5
            for v in [Vector3(-.354,0,0),Vector3(.073,0,.087),Vector3(.073,0,-.087)]:
                var hub:Vector3=jet.position+v*jet.body_length
                var ht:=.397 if v.x<0 else .589
                var foot:=Vector3(hub.x,ht,hub.z)
                g.beam(hub,foot,.32,.32,HANGAR)
                for side in [-1.,1.]:
                    g.oval(foot+Vector3.BACK*side*.29,Vector3(ht,ht,.266),Color("1e232a"),8,4)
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
    var tower:=Vector3(-192,0,612)
    g.box(tower+Vector3.UP*33,Vector3(11,66,12),HANGAR)
    g.box(tower+Vector3(5.6,33,0),Vector3(.3,66,5),GLASS)
    for y in [55,60,64,72]:
        g.box(tower+Vector3.UP*y,Vector3(26,1.75,24),HANGAR)
    windows.box(tower+Vector3.UP*62,Vector3(22,19,21),GLASS)
    g.box(tower+Vector3.UP*79,Vector3(.54,17,.54),Color("e35d4e"))
    windows.finish(self,true,true,walls)
    trim.finish(self,true,false)
    glow.finish(self,false,false)

func town():
    var city:=Geo.new()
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
                var c:=Color("54718d").lerp(Color("c2b7a7"),rng.randf())
                var wall_width:=rng.randf_range(.92,1.38)
                var wall_depth:=rng.randf_range(.85,1.315)
                w*=wall_width
                l*=wall_depth
                var lot:=Color("5e686e").lerp(Color("878780"),rng.randf())
                sheet(roads,x,z,119.,119.,.0,lot)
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
                lamps.box(Vector3(x-59,6,z+59),Vector3(1.9,1.6,1.8),Color("ffcd80"))
                obstacles[Vector2i(roundi(x/133.),row)]=Vector3(w*.5,h+5.,l*.5)
    roads.finish(self,true,false)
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
    # Crossed canopy cards use a coherent leaf silhouette instead of cones.
    for j in 3:
        var a:=PI*j/3.
        var half_w:=Vector3(cos(a),0.,sin(a))*5.48
        var crown:=Vector3.UP*12.
        trees.quad(-half_w,half_w,half_w+crown,-half_w+crown,Color.WHITE)
    var tree_mesh=trees.arrays()
    leaves.shader=preload("res://foliage.gdshader")
    leaves.set_shader_parameter("grain",noise_texture)
    tree_mesh.surface_set_material(0,leaves)
    var poses:=[]
    for n in 2550:
        var x:=rng.randf_range(208,566) if n%4 else rng.randf_range(-626,-549)
        var z:=rng.randf_range(-2220,2217)
        poses.append(Transform3D(Basis(Vector3.UP,rng.randf()*PI).scaled(Vector3.ONE*rng.randf_range(.63,1.74)),Vector3(x,-1.4,z)))
    Geo.instances(self,tree_mesh,poses)

func collision(p:Vector3)->bool:
    if p.y>2000: return false
    if tile_center!=999:
        var z:=p.z-previous_shift
        var band:=smoothstep(6600.,12200.,minf(-z,previous_range+z))
        var wave:float=(sin(p.x*.00026)+cos(z*.0004))*21.+cos(p.x*.000533+z*.000821)*9.
        if p.y<maxf(-5.1,-48.+(74.+wave)*band): return true
    var k:=Vector2i(roundi(p.x/133.),roundi(p.z/133.))
    if obstacles.has(k):
        var b:Vector3=obstacles[k]
        if absf(p.x-133*k.x)<b.x and absf(p.z-133*k.y)<b.z and p.y<b.y: return true
    if p.x< -353 and p.x> -470 and absf(p.z)<1250 and p.y<24: return true
    if absf(p.x+192)<13 and absf(p.z-612)<13 and p.y<75: return true
    return p.y<elevation(p.x,p.z)

func update_tiles(s):
    # Keep only the nearby grid in the frame. Reuse all buffers across rebases.
    var index:int=roundi((s.trip.shift-s.pos.z)/8192.) if s.trip.active else 999
    if tile_center==index and previous_shift==s.trip.shift and s.trip.metres==previous_range: return
    tile_center=index
    previous_shift=s.trip.shift
    previous_range=s.trip.metres
    strip_material.set_shader_parameter("shift",s.trip.shift)
    strip_material.set_shader_parameter("distance_m",s.trip.metres)
    for j in tiles.size():
        var center:float=(tile_center+j-4)*8192.
        tiles[j].position.z=s.trip.shift-center
        tiles[j].visible=s.trip.active and center>2000. and center<s.trip.metres-2000.

var previous_range:=-1.
func tick(s,dt:float):
    update_tiles(s)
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
        var turn:=clock*(.021+i*.004)+1.48*i
        var radius:=3520.+i*790
        jet.position=Vector3(radius*sin(turn),426.+i*248.+sin(turn)*84.,-radius*cos(turn)-370.)
        jet.rotation=Vector3(.036,-turn-PI*.5,-.182)
    plane_light.visible=s.lights and day<.74
    if plane_light.visible:
        plane_light.position=s.pos+Vector3(0,-.6,0)
        plane_light.rotation=Vector3(-.104,-s.hdg,0.)

func lighting(s):
    var a:float=(s.hour-6.)*PI/12.
    var y:=sin(a)
    var dir:=Vector3(.807*cos(a),y,-.59*cos(a)+.115*sin(a)).normalized()
    day=smoothstep(-.184,.234,y)
    var dusk:float=smoothstep(-.137,.112,y)*(1.-smoothstep(.135,.583,y))
    var cover:float=[.208,.528,.78,1.,.86,.861][s.weather]
    storm=[0.,.08,.48,.806,.41,.25][s.weather]
    flash=0.
    if s.weather==3:
        var f:=fposmod(clock,12.8)
        flash=maxf(0.,.84-absf(f-1.74)*10.)+maxf(0.,.44-absf(f-1.98)*6.)
    var horizon:=Color("14213c").lerp(Color("c1ddf4"),day).lerp(Color("ffc188"),dusk*.948)
    leaves.set_shader_parameter("day",day)
    leaves.set_shader_parameter("snow",float(s.weather==5))
    leaves.set_shader_parameter("sun_dir",dir)
    var zenith:=Color("030a1b").lerp(Color("184c82"),day).lerp(Color("263968"),dusk)
    zenith=zenith.lerp(Color("344b5e"),storm*day)
    horizon=horizon.lerp(Color("7690a3"),storm*day)
    var shine:=Color("fff0cf").lerp(Color("ff9757"),dusk).darkened(clampf(1.-day+.66*storm,0,1))
    for pair in [["zenith",zenith],["horizon",horizon],["sun_color",shine],["sun_direction",dir],["coverage",cover],["daylight",day],["dusk",dusk],["storm",storm],["travel",clock*.00104],["flash",flash]]:
        sky_mat.set_shader_parameter(pair[0],pair[1])
    sky_mat.set_shader_parameter("observer",s.pos-Vector3.BACK*s.trip.shift)
    var cloud_alt:float=1280.-storm*439.+(340.+360.*cover)*.5
    layer.visible=s.pos.y>cloud_alt+6.
    if layer.visible:
        layer.position=Vector3(s.pos.x,cloud_alt,s.pos.z)
        for pair in [["coverage",cover],["daylight",day],["dusk",dusk],["storm",storm],["travel",clock*.00104],["shift",s.trip.shift],["sun_direction",dir]]:
            top_clouds.set_shader_parameter(pair[0],pair[1])
    for flood in apron_spots:
        flood.visible=day<.96 and s.pos.distance_squared_to(Vector3(-309,4,0))<460.*460.
        if flood.visible: flood.light_energy=(1.-day)*1.96
    if is_instance_valid(hero):
        asphalt.set_shader_parameter("origin",s.pos)
        asphalt.set_shader_parameter("shape",Vector3(hero.r,hero.body_length,hero.span))
        asphalt.set_shader_parameter("bearing",Vector2(cos(s.hdg),sin(s.hdg)))
    asphalt.set_shader_parameter("night",1.-day)
    strip_material.set_shader_parameter("night",1.-day)
    strip_material.set_shader_parameter("snow",float(s.weather==5))
    for material in [asphalt,walls]:
        material.set_shader_parameter("haze",horizon)
        material.set_shader_parameter("blue",zenith)
    if is_instance_valid(hero):
        hero.finish_light(zenith,horizon,dir,shine,day,s.weather in [2,3])
    if last_weather!=s.weather or floori(clock*2.)!=last_shade or absf(last_day-day)>.04:
        last_shade=floori(clock*2.)
        last_day=day
        for jet in parked+traffic:
            jet.finish_light(zenith,horizon,dir,shine,day,s.weather in [2,3])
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
        relief.set_shader_parameter("snow",float(s.weather==5))
        last_weather=s.weather
    env.ambient_light_color=Color("6989bf").lerp(Color("afbfd9"),day)
    env.ambient_light_energy=.214+.292*day+flash
    light_shader.set_shader_parameter("night",1.-day)
    env.fog_light_color=horizon
    env.fog_light_energy=.42+.37*day
    env.fog_density=[.000098,.000121,.000241,.000328,.000975,.000407][s.weather]*(1.-.67*smoothstep(1150.,6700.,s.pos.y))
    sun.look_at(-dir if y>0 else dir,Vector3.UP)
    sun.light_color=Color("b8d3ff") if y<0 else Color("fff4dc").lerp(Color("ffb272"),dusk)
    sun.light_energy=(.106+.83*day)*(1.-storm*.87)+flash*2.08

