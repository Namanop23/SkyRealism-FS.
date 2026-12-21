extends SceneTree
const Jet=preload("res://jet.gd")
const Sim=preload("res://flight.gd")
func _initialize():
    var count:=0
    var bad:=0
    for k in Jet.FLEET.size():
        var jet:=Jet.new()
        root.add_child(jet)
        jet.build(k,0)
        for w in 6:
            var f:=Sim.new()
            f.configure(k,1,w,18.,jet.wheel_height)
            for i in 60*120:
                f.physics(1./60)
                if f.failed!="" or f.status==6: break
            if f.status!=6 or f.failed!="":
                print("FAIL landing ",k, " ",w," ",f.failed," ",f.pos," V ",f.speed, " vz ",f.sink, " ",f.status)
                bad+=1
            elif w==0: print("Jet ",k," approach stop: ",f.pos, " sink ",roundi(f.sink), " score ",f.score)
            count+=1
            f=Sim.new()
            f.configure(k,0,w,13.,jet.wheel_height)
            f.gas=1.
            for i in 60*70:
                if f.speed>f.approach_speed*1.024: f.stick.y=.72
                f.physics(1./60)
                if f.failed!="" or f.agl()>100: break
            if f.failed!="" or f.agl()<100:
                print("FAIL takeoff ",k," ",w," ",f.failed," ",f.pos)
                bad+=1
            count+=1
        jet.free()
    print("Scenarios ",count," failures ",bad)
    quit(1 if bad else 0)
