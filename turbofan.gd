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
var glide:=0.
var rpm_blend:=0.
var shutter:=1./60.
var last_phase:=-1.
var section:=0
const SIDES=80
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
    var sweep:=.424*t-.28*t*t-.19*pow(t,5.)
    var theta:=a+sweep+pitch*(c-.44)*lerpf(1.25,.972,t)
    var z:=.126*c-.049*sin(PI*c)+.05*t-.109*t*t+.039*(1.-t)*c
    return arc(theta,r,z)

func build(jet,where:Vector3):
    position=where
    base_radius=jet.eng
    scale=Vector3.ONE*base_radius
    blades=Profiles.TYPES[jet.kind][0]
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
    fan_mat.set_shader_parameter("blades",float(blades))
    rotor=hub.finish(self,true,false,fan_mat)
    rotor.position.z=-1.022
    low_speed=f.finish(rotor,true,false,fan_mat)
    var disc:=Geo.new()
    # At speed, render the time-averaged blade envelope. The hub remains
    # three-dimensional and independent of the cheaper high-speed surface.
    lathe(disc,[[-.048,.818],[-.022,.72],[.013,.51],[.019,.153]],.8)
    high_speed=disc.finish(rotor,true,false,fan_mat)
    high_speed.visible=false

func illuminate(day:float,zenith:Color,horizon:Color,dir:Vector3,sun:Color):
    metal.set_shader_parameter("top",zenith)
    metal.set_shader_parameter("rim",horizon)
    metal.set_shader_parameter("sun_dir",dir)
    metal.set_shader_parameter("sun_tint",sun)
    metal.set_shader_parameter("day",day)
    fan_mat.set_shader_parameter("day",day)

func update(shafts,i:int,dt:float):
    var rps:float=shafts.rpm(i)/60.
    # Keep the shaft and spinner on the engine clock. Filter only the high-
    # frequency illumination that otherwise strobes at repeated blade angles.
    if dt>0.0001:
        shutter=lerpf(shutter,clampf(dt,1./120.,1./20.),1.-exp(-dt*8.))
    var spin:float=shafts.phase[i]
    var pitch_step:float=rps*blades*shutter
    var speed:float=shafts.n1[i]
    var limit:float=minf(14.,.405/shutter)
    var beat:float=rps*blades
    # Limit residual blade streaks below half a cycle per displayed frame.
    # Blade-passing detail yields to a broader moving reflection toward idle.
    var streak:float=limit*(1.-exp(-beat/limit))
    var highlight:float=lerpf(streak/blades,1.72,smoothstep(.097,.88,speed))
    if speed<.001 or last_phase<0.:
        glide=spin
    elif dt>0. and not is_equal_approx(spin,last_phase):
        glide=fposmod(glide+TAU*highlight*dt,TAU)
    last_phase=spin
    # Mesh and analytic disc converge to the same shading before the switch.
    blur=smoothstep(.20,.83,pitch_step)
    low_speed.visible=blur<.999
    high_speed.visible=not low_speed.visible
    rotor.rotation.z=spin
    rpm_blend=smoothstep(.25,.54,rps*shutter)
    fan_mat.set_shader_parameter("blur",blur)
    fan_mat.set_shader_parameter("angle",spin)
    fan_mat.set_shader_parameter("glide",glide)
    fan_mat.set_shader_parameter("speed",speed)
    fan_mat.set_shader_parameter("exposure",minf(rps*shutter*.88,1.))
    fan_mat.set_shader_parameter("paint_average",rpm_blend)
    sleeve.position.z=shafts.reverser*.305
