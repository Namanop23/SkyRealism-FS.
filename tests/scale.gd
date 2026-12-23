extends SceneTree
const Flight=preload("res://flight.gd")
const Jet=preload("res://jet.gd")
const Journey=preload("res://journey.gd")
var failures:=0
var checks:=0

func check(ok:bool,where:String):
    checks+=1
    if ok: return
    failures+=1
    push_error("Scale test "+where)

func _initialize():
    for k in 8:
        var jet=Jet.new()
        jet.build(k,0)
        var size:AABB=jet.airframe.mesh.get_aabb()
        var name_jet:String=Jet.FLEET[k][0]
        print("Measured ",name_jet," length ",size.size.z," span ",size.size.x," height ",size.end.y+jet.wheel_height)
        check(absf(size.size.z-Jet.FLEET[k][1])<.0001,name_jet+" length")
        check(absf(size.size.x-Jet.FLEET[k][2])<.0001,name_jet+" span")
        check(absf(size.end.y+jet.wheel_height-Jet.HEIGHT[k])<.0001,name_jet+" height")
        for route in 2:
            var f=Flight.new()
            var j=f.trip
            f.configure(k,3,0,12.,jet.wheel_height)
            j.begin(f,route,jet.body_length,k==6,true)
            check(absf(j.metres-[33410.,128800.][route])<15.,name_jet+" great circle")
            check(absf(j.remaining(f)-j.metres)<.01,name_jet+" stand")
            j.command(f)
            j.command(f)
            var empty:float=f.mass
            for tick in 3600: f.physics(1./60.)
            check(j.phase==Journey.BOARDING and j.bridge>.999 and f.door_open>.999,name_jet+" open door")
            check(j.elapsed>59.99 and j.elapsed<60.01 and absf((f.hour-12.)*3600.-60.)<.001,name_jet+" clock")
            check(j.onload_seconds>600. and j.offload_seconds>300.,name_jet+" service time")
            var mid:float=j.duration()*.57
            while j.elapsed<mid: f.physics(.25)
            check(j.bags>0 and j.bags<j.bag_count and f.mass>empty and f.mass<j.base_mass,name_jet+" luggage mass")
            check((j.freight and j.boarded==0) or (j.boarded>0 and j.boarded<j.pax),name_jet+" passengers")
            if route==0:
                for second in 5000:
                    if j.phase!=Journey.BOARDING: break
                    f.physics(.5)
                check(absf(j.onload_seconds-f.time)<.51,name_jet+" end of service")
            else:
                j.finish_service(f)
                check(absf(mid-f.time)<.26,name_jet+" skip preserves clock")
            check(j.bags==j.bag_count and j.boarded==j.pax and j.phase==Journey.READY,name_jet+" ready")
            check(absf(f.mass-j.base_mass)<.01 and f.door_open<.001,name_jet+" loaded mass")
            check(absf(j.fuel-j.planned_fuel)<.01,name_jet+" fuel")
            j.command(f)
            for n in 60*100:
                if j.phase==Journey.RELEASE: break
                f.physics(1./60.)
            check(j.phase==Journey.RELEASE and j.bridge<.001,name_jet+" pushback")
            j.command(f)
            j.command(f)
            var hold:Vector3=f.pos
            for n in 60*180:
                if f.shafts.ready: break
                f.physics(1./60.)
            check(f.pos.distance_to(hold)<.05 and f.shafts.ready and j.elapsed>20.,name_jet+" timed start")
            print(name_jet," trip ",route," boarding ",j.onload_seconds," seconds, engines ",j.elapsed," seconds, ",j.bags," bags")
            j.change(Journey.EXIT)
            f.running=false
            j.finish_service(f)
            check(j.phase==Journey.DONE and j.bags==0 and j.boarded==0,name_jet+" unload")
        jet.free()
    print("Scale checks ",checks," failures ",failures)
    quit(1 if failures>0 else 0)
