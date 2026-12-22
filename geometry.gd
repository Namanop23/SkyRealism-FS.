extends RefCounted
# Batch static surfaces into a single draw per material.
var lamp_boxes:=false
var verts := PackedVector3Array()
var cols := PackedColorArray()
var normals := PackedVector3Array()
var idx := PackedInt32Array()

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color, normal:=Vector3.ZERO):
    var i := verts.size()
    var n := normal
    if n.is_zero_approx(): n=(b-a).cross(c-a).normalized()
    verts.append_array(PackedVector3Array([a,b,c,d]))
    cols.append_array(PackedColorArray([col,col,col,col]))
    normals.append_array(PackedVector3Array([n,n,n,n]))
    idx.append_array(PackedInt32Array([i,i+2,i+1,i,i+3,i+2]))

func box(p: Vector3,sz: Vector3,col: Color, basis:=Basis.IDENTITY):
    var x := basis.x*(sz.x*.5)
    var y := basis.y*(sz.y*.5)
    var z := basis.z*(sz.z*.5)
    quad(p-x+y-z,p-x+y+z,p+x+y+z,p+x+y-z,col,basis.y)
    quad(p-x-y-z,p+x-y-z,p+x-y+z,p-x-y+z,col,-basis.y)
    quad(p-x-y+z,p+x-y+z,p+x+y+z,p-x+y+z,col,basis.z)
    quad(p+x-y-z,p-x-y-z,p-x+y-z,p+x+y-z,col,-basis.z)
    quad(p+x-y+z,p+x-y-z,p+x+y-z,p+x+y+z,col,basis.x)
    quad(p-x-y-z,p-x-y+z,p-x+y+z,p-x+y-z,col,-basis.x)

func beam(a: Vector3,b: Vector3,w: float,h: float,col: Color):
    var z := (b-a).normalized()
    var x := (Vector3.UP if absf(z.y)<0.98 else Vector3.RIGHT).cross(z).normalized()
    box((a+b)*.5,Vector3(w,h,a.distance_to(b)),col,Basis(x,z.cross(x),z))

func arrays() -> ArrayMesh:
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX]=verts
    data[Mesh.ARRAY_NORMAL]=normals
    data[Mesh.ARRAY_COLOR]=cols
    data[Mesh.ARRAY_INDEX]=idx
    if lamp_boxes:
        var dots:=PackedVector3Array()
        var tex:=PackedVector2Array()
        var colors:=PackedColorArray()
        var indexes:=PackedInt32Array()
        for start in range(0,verts.size(),24):
            var center:Vector3=(verts[start]+verts[start+6])*.5
            var q:=dots.size()
            for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
                dots.append(center)
                tex.append(corner)
                colors.append(cols[start])
            indexes.append_array(PackedInt32Array([q,q+1,q+2,q,q+2,q+3]))
        data[Mesh.ARRAY_VERTEX]=dots
        data[Mesh.ARRAY_NORMAL]=null
        data[Mesh.ARRAY_INDEX]=indexes
        data[Mesh.ARRAY_COLOR]=colors
        data[Mesh.ARRAY_TEX_UV]=tex
    var out := ArrayMesh.new()
    out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    return out

func finish(parent: Node3D,lit:=true,shadows:=true,custom: Material=null) -> MeshInstance3D:
    var obj := MeshInstance3D.new()
    obj.mesh=arrays()
    if custom!=null:
        obj.material_override=custom
    else:
        var mat:=StandardMaterial3D.new()
        mat.vertex_color_use_as_albedo=true
        mat.vertex_color_is_srgb=true
        mat.roughness=.69
        mat.cull_mode=BaseMaterial3D.CULL_DISABLED
        if not lit: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        obj.material_override=mat
    if not shadows: obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(obj)
    return obj

static func instances(parent: Node3D, source: Mesh, poses: Array, shadows:=false) -> MultiMeshInstance3D:
    var obj:=MultiMeshInstance3D.new()
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.mesh=source
    mm.instance_count=poses.size()
    for i in poses.size(): mm.set_instance_transform(i,poses[i])
    obj.multimesh=mm
    if not shadows: obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(obj)
    return obj

func oval(p:Vector3,r:Vector3,c:Color,steps:=10,bands:=6):
    for j in bands:
        var a:=PI*(j/float(bands)-.5)
        var b:=a+PI/bands
        for i in steps:
            var u:=TAU*i/steps
            var v:=u+TAU/steps
            var x:=Vector3(cos(u),0,sin(u))
            var y:=Vector3(cos(v),0,sin(v))
            var a0:=x*cos(a)+Vector3.UP*sin(a)
            var a1:=x*cos(b)+Vector3.UP*sin(b)
            var b1:=y*cos(b)+Vector3.UP*sin(b)
            var b0:=y*cos(a)+Vector3.UP*sin(a)
            var k:=normals.size()
            quad(p+a0*r,p+a1*r,p+b1*r,p+b0*r,c,a1)
            normals[k]=(a0/r).normalized()
            normals[k+1]=(a1/r).normalized()
            normals[k+2]=(b1/r).normalized()
            normals[k+3]=(b0/r).normalized()
