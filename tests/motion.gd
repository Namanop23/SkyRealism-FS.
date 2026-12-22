extends SceneTree
const Unit=preload("res://turbofan.gd")
const Flight=preload("res://flight.gd")
const Jet=preload("res://jet.gd")
var bad:=0
func _initialize():
    call_deferred("check")

func verify(ok:bool,note:String):
    if not ok:
        bad+=1
        if bad<8: push_error(note)

func check():
    for fleet in 8:
        var plane=Jet.new()
        plane.build(fleet,0)
        var unit=plane.fans[0]
        for fps in [24,30,40,60]:
            var s=Flight.new()
            s.configure(fleet,0,0,12.,plane.wheel_height)
            s.runup=true
            s.brakes=true
            s.power=0.
            s.shafts.setup(fleet,false,0.)
            s.running=true
            var last:float=0.
            var tick:=0
            var crosses:=0
            var high:=false
            var coast:=false
            var early:=false
            unit.update(s.shafts,0,0.)
            for f in fps*39:
                if f==fps*10: s.gas=1.
                if f==fps*17: s.running=false
                while tick*fps<(f+1)*60:
                    s.physics(1./60.)
                    tick+=1
                var before:float=unit.hub_angle
                var prev_edge:float=unit.blade_angle
                unit.update(s.shafts,0,1./fps)
                var rotations:float=s.shafts.turns[0]-last
                last=s.shafts.turns[0]
                var diff:=wrapf(unit.hub_angle-before,-PI,PI)/TAU
                var edge:=wrapf((unit.blade_angle-prev_edge)*unit.blades,-PI,PI)/TAU
                verify(diff>=-.00001 and diff<.43 and edge>=-.00001 and edge<.43,"Reverse or phase jump")
                verify(rotations<.0001 or (diff>.00001 and edge>.00001),"Stopped while powered")
                if rotations<.2: verify(absf(diff-rotations)<.00001,"Low-speed mismatch")
                if high!=unit.high_speed.visible:
                    high=not high
                    crosses+=1
                if s.shafts.rpm(0)>100. and s.shafts.rpm(0)<155.:
                    if not s.running: coast=true
                    else: early=true
                    verify(not high and unit.blur<.8,"Premature blur at "+str(s.shafts.rpm(0)))
                if f==fps*10-1: verify(high and is_equal_approx(unit.blur,1.),"Idle envelope")
            verify(early and coast and crosses==2 and not high and s.shafts.rpm(0)==0.,"Bad start or stop")
            print("Motion fleet ",fleet," fps ",fps," turns ",snappedf(last,.01)," failures ",bad)
        plane.free()
    print("Motion tests 32 failures ",bad)
    quit(1 if bad else 0)
