extends SceneTree
const Flight=preload("res://flight.gd")
const Journey=preload("res://journey.gd")
const Jet=preload("res://jet.gd")
func _initialize():
    var failures:=0
    var ncase:=0
    for route in 2:
        for k in 8:
            var f=Flight.new()
            f.configure(k,3,(k+route*3)%6,12.,4.)
            f.trip.begin(f,route,Jet.FLEET[k][1],k==6)
            var crossed:=false
            var last:float=f.trip.remaining(f)
            var jumped:=false
            for n in 60*2350:
                if f.trip.phase in [Journey.COLD,Journey.POWER,Journey.READY,Journey.RELEASE,Journey.LINEUP,Journey.SHUTDOWN] or (f.trip.phase==Journey.FLY and f.status==6):
                    f.trip.command(f)
                f.physics(1./60)
                if absf(f.trip.remaining(f)-last)>5.: jumped=true
                last=f.trip.remaining(f)
                if f.trip.shift>0.: crossed=true
                if f.trip.phase==Journey.DONE or f.failed!="":break
            ncase+=1
            print("Route ",route," jet ",k," phase ",f.trip.phase," ",f.failed," ",f.pos, " score ",f.score, " fuel ",int(f.trip.fuel_used)," seconds ",roundi(f.time))
            if f.trip.phase!=Journey.DONE or f.failed!="" or not crossed or f.score<=0 or f.trip.battery or f.running or f.trip.boarded!=0 or jumped:
                failures+=1
    print("Gate routes ",ncase," failures ",failures)
    quit(1 if failures>0 else 0)
