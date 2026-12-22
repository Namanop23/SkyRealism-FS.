extends Node3D
const Geo=preload("res://geometry.gd")
const Profiles=preload("res://spools.gd")
var low_speed:MeshInstance3D
var high_speed:MeshInstance3D
var rotor:MeshInstance3D
var sleeve:MeshInstance3D
var metal:=ShaderMaterial.new()
var fan_mat:=ShaderMaterial.new()
var blades:=0
var base_radius:=0.
var blur:=0.
var last_turns:=-1.
var hub_angle:=0.
var blade_angle:=0.
var grain_angle:=0.
var sweep_gain:=1.
const SIDES=112
# The front of the engine is -Z. Dimensions below are fractions of cowl radius.
func arc(a:float,r:float,z:float)->Vector3:
    return Vector3(cos(a)*r,sin(a)*r,z)

func lathe(g,rows:Array,code:float,steps:=SIDES):
    var prev:=[]
    var pn:=[]
    for k in rows.size():
        var p:Array=rows[k]
        var lo:Array=rows[maxi(0,k-1)]
        var hi:Array=rows[mini(k+1,rows.size()-1)]
        var dz:float=hi[0]-lo[0]
        var dr:float=hi[1]-lo[1]
        var ring:=[]
        var rn:=[]
        for j in steps+1:
            var theta:=TAU*j/float(steps)
            ring.append(arc(theta,p[1],p[0]))
            rn.append(arc(theta,-dz,dr).normalized())
            if k==0 or j==0: continue
            var tag:float=p[2] if p.size()>2 else code
            var col:=Color(tag,0.,0.)
            var idx:int=g.verts.size()
            g.quad(prev[j-1],ring[j-1],ring[j],prev[j],col,rn[j])
            g.normals[idx]=pn[j-1]
            g.normals[idx+1]=rn[j-1]
            g.normals[idx+2]=rn[j]
            g.normals[idx+3]=pn[j]
        prev=ring
        pn=rn

func blade(t:float,c:float,a:float)->Vector3:
    var r:=lerpf(.154,.813,t)
    var pitch:=TAU/blades
    var sweep:=sweep_gain*(.335*t-.12*t*t-.31*pow(t,4.))
    var theta:=a+sweep+pitch*(c-.44)*lerpf(1.25,.972,t)
    var z:=.126*c-.049*sin(PI*c)+.05*t-.109*t*t+.039*(1.-t)*c
    return arc(theta,r,z)

func build(jet,where:Vector3):
    position=where
    base_radius=jet.eng
    scale=Vector3.ONE*base_radius
    blades=Profiles.TYPES[jet.kind][0]
    sweep_gain=.76 if blades>30 else 1.23
    var g:=Geo.new()
    # 0 paint, .2 roll formed lip, .4 acoustic lining, .6 hot exhaust, .8 vanes.
    lathe(g,[[.22,.958],[-.28,.994],[-.92,1.],[-1.203,.99],[-1.355,.966],
        [-1.472,.938,.2],[-1.538,.91,.2],[-1.561,.884,.2],[-1.555,.862,.2],
        [-1.53,.845,.2],[-1.465,.829,.2],[-1.348,.822,.2],[-1.234,.819,.4],
        [-1.111,.819,.4],[-.961,.821,.4],[-.736,.821,.4],[-.738,.003,.8]],0.)
    lathe(g,[[1.70,.003],[1.68,.052],[1.48,.168],[1.18,.27],[.99,.32],
        [.96,.342],[.92,.368,.8],[1.292,.485,.8],[1.307,.508],[1.22,.548],
        [.91,.639],[.41,.693],[.265,.762,.8],[.55,.806,.8],[.658,.835],
        [.52,.874,.8],[.05,.91,.8]],.6)
    # Fan containment band and slim access panel edges.
    lathe(g,[[-.887,1.001],[-.899,1.002],[-.906,1.001]],.6)
    if jet.kind==2:
        for j in 20:
            var a:=TAU*j/20.
            var b:=a+TAU/20.
            var tip:=arc((a+b)*.5,.78,.9)
            g.quad(arc(a,.846,.635),arc(b,.846,.635),tip,tip,Color(.16,0,0),arc(a,1,.33).normalized())
    for j in 48:
        var a:=TAU*j/48.
        g.quad(arc(a,.712,.45),arc(a+.073,.83,.62),arc(a+.12,.835,.62),arc(a+.048,.715,.45),Color(.59,0,0),arc(a,1.,.52).normalized())
    metal.shader=preload("res://nacelle.gdshader")
    metal.set_shader_parameter("paint",jet.colors[5])
    g.finish(self,true,true,metal)
    var shroud:=Geo.new()
    lathe(shroud,[[.682,.839],[.647,.857],[.484,.903],[.211,.961],[.102,.971]],0.)
    sleeve=shroud.finish(self,true,true,metal)
    var f:=Geo.new()
    for j in blades:
        var a:=TAU*j/float(blades)
        var chord:=[0.,.042,.088,.25,.52,.83,1.]
        for i in 10:
            var t:=i*.1
            for u in chord.size()-1:
                var c:float=chord[u]
                var d:float=chord[u+1]
                var v0:=blade(t,c,a)
                var v1:=blade(t+.1,c,a)
                var v2:=blade(t+.1,d,a)
                var v3:=blade(t,d,a)
                var n:Vector3=(v3-v0).cross(v1-v0).normalized()
                var first:=f.cols.size()
                f.quad(v0,v3,v2,v1,Color(.4,c,0.),n)
                f.cols[first+1]=Color(.4,d,0.)
                f.cols[first+2]=Color(.4,d,0.)
    # Fan backplate fills the gaps at oblique angles and on the blurred disk.
    lathe(f,[[.198,.821],[.198,0.]],.8)
    var hub:=Geo.new()
    lathe(hub,[[.115,.185],[.045,.186],[-.023,.181],[-.073,.173],[-.145,.148],
        [-.236,.110],[-.293,.077],[-.328,.052],[-.345,.03],[-.35,.001]],.02)
    fan_mat.shader=preload("res://rotor.gdshader")
    fan_mat.set_shader_parameter("count_blades",float(blades))
    fan_mat.set_shader_parameter("sweep_gain",sweep_gain)
    rotor=hub.finish(self,true,false,fan_mat)
    rotor.position.z=-1.022
    low_speed=f.finish(self,true,false,fan_mat)
    low_speed.position=rotor.position
    var disc:=Geo.new()
    # At speed, render the time-averaged blade envelope. The hub remains
    # three-dimensional and independent of the cheaper high-speed surface.
    lathe(disc,[[-.048,.818],[-.022,.72],[.013,.51],[.019,.153]],.8)
    high_speed=disc.finish(self,true,false,fan_mat)
    high_speed.position=rotor.position
    high_speed.visible=false

func illuminate(day:float,zenith:Color,horizon:Color,dir:Vector3,sun:Color):
    metal.set_shader_parameter("top",zenith)
    metal.set_shader_parameter("rim",horizon)
    metal.set_shader_parameter("sun_dir",dir)
    metal.set_shader_parameter("sun_tint",sun)
    metal.set_shader_parameter("day",day)
    fan_mat.set_shader_parameter("day",day)
    fan_mat.set_shader_parameter("sun_dir",dir)


# A repeated pattern sampled beyond half a cycle per frame strobes or appears
# to reverse. Keep true shaft motion at low speed and soften only the visible
# phase above the limit. Exposure and the sound still follow the measured RPM.
static func sampled_cycles(travel:float)->float:
    if travel<=.205: return travel
    return .205+.223*(1.-exp(-((travel-.205)/.223)))

func update(shafts,i:int,_dt:float):
    var rps:float=shafts.rpm(i)/60.
    var turns:float=shafts.turns[i]
    if last_turns<0. or turns<last_turns:
        hub_angle=shafts.phase[i]
        blade_angle=hub_angle
        grain_angle=hub_angle
    else:
        var delta_turns:=turns-last_turns
        hub_angle=fposmod(hub_angle+TAU*sampled_cycles(delta_turns),TAU)
        blade_angle=fposmod(blade_angle+TAU*sampled_cycles(delta_turns*blades)/blades,TAU)
        grain_angle=fposmod(grain_angle+TAU*sampled_cycles(delta_turns*3.)/3.,TAU)
    last_turns=turns
    # Use a fixed exposure for the blade edge, independent of rendering FPS.
    # At low speed use the actual swept mesh. At higher speeds use its curved
    # envelope, with the same angular shader on both sides of the transition.
    var passes:=rps*blades/minf(205.,float(blades)*7.6)
    blur=smoothstep(.09,1.06,passes)
    low_speed.visible=passes<1.1
    high_speed.visible=not low_speed.visible
    rotor.rotation.z=hub_angle
    low_speed.rotation.z=blade_angle
    high_speed.rotation.z=blade_angle
    fan_mat.set_shader_parameter("blur",blur)
    fan_mat.set_shader_parameter("angle",blade_angle)
    fan_mat.set_shader_parameter("hub_angle",hub_angle)
    fan_mat.set_shader_parameter("grain_angle",grain_angle)
    fan_mat.set_shader_parameter("passes",passes)
    fan_mat.set_shader_parameter("exposure",clampf(rps*.0118,0.,.935))
    sleeve.position.z=shafts.reverser*.305
