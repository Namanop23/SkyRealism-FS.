extends SceneTree
# Sweep parked -> idle -> thrust -> parked at different screen cadences.
const Fan=preload("res://turbofan.gd")
const Spools=preload("res://spools.gd")
const Jet=preload("res://jet.gd")
func _initialize(): call_deferred("test")
func test():
    var fails:=0
    var total:=0
    for k in 8:
        var plane:=Jet.new()
        root.add_child(plane)
        plane.build(k,0)
        var fan:Node3D=plane.fans[0]
        var motor:=Spools.new()
        for fps in [24,30,40,60,90,120]:
            motor.setup(k,false,0.)
            var step:float=1./fps
            var valid:=true
            var glide_at_idle:=0.
            var glide_at_power:=0.
            var moving:=0
            var prev:=0.
            for i in 12*fps:
                var t:float=i*step
                var load:=motor.idle*smoothstep(.34,3.,t)+(.98-motor.idle)*smoothstep(4.,7.,t)-.98*smoothstep(8.,11.,t)
                motor.n1[0]=maxf(0.,load)
                motor.phase[0]=fposmod(motor.phase[0]+TAU*step*motor.rpm(0)/60.,TAU)
                var before:float=fan.glide
                fan.update(motor,0,step)
                var delta:=angle_difference(before,fan.glide)
                if t>1. and t<10. and delta<=0.: valid=false
                if t>3. and t<4.: glide_at_idle+=delta
                if t>7. and t<8.: glide_at_power+=delta
                if t>.5 and t<4. and fan.blur<prev-.0001: valid=false
                if t>7. and t<8. and fan.rpm_blend<.15: valid=false
                if t>11.4 and (fan.high_speed.visible or fan.blur!=0. or absf(delta)>.0001): valid=false
                if fan.blur>.99 and absf(delta)>.0001: moving+=1
                if fan.high_speed.visible==fan.low_speed.visible: valid=false
                prev=fan.blur
            total+=1
            if not valid or glide_at_power<=glide_at_idle or moving<5*fps:
                fails+=1
                print("Invalid shutter ",k," ",fps," ",glide_at_idle," ",glide_at_power," ",moving)
        plane.free()
    print("Fan cadence sweeps ",total," failures ",fails)
    quit(0 if fails==0 else 1)
