extends SceneTree
const Flight=preload("res://flight.gd")
const Journey=preload("res://journey.gd")
const World=preload("res://world.gd")
const Jet=preload("res://jet.gd")
func _initialize():
    var failures:=0
    var ncase:=0
    var world=World.new()
    world.setup()
    for route in 2:
        for k in 8:
            var f=Flight.new()
            var plane=Jet.new()
            plane.build(k,0)
            f.configure(k,3,(k+route*3)%6,12.,plane.wheel_height)
            plane.free()
            var timed:bool=OS.get_environment("GATE_TIMING")=="1"
            f.trip.begin(f,route,Jet.FLEET[k][1],k==6,timed)
            var crossed:=false
            var last:float=f.trip.remaining(f)
            var jumped:=false
            for n in 60*2350:
                if f.trip.phase in [Journey.COLD,Journey.POWER,Journey.READY,Journey.RELEASE,Journey.LINEUP,Journey.SHUTDOWN] or (f.trip.phase==Journey.FLY and f.status==6):
                    f.trip.command(f)
                # Step the full duration even for large loads. No time skips.
                # Higher test dt is limited to stationary ground service.
                var stationary:bool=f.trip.phase in [Journey.BOARDING,Journey.EXIT]
                f.physics(.25 if stationary and timed else 1./60.)
                if not f.ground:
                    world.update_tiles(f)
                    if world.collision(f.pos): f.failed="Terrain or building contact"
                if absf(f.trip.remaining(f)-last)>5.: jumped=true
                last=f.trip.remaining(f)
                if f.trip.shift>0.: crossed=true
                if f.trip.phase==Journey.DONE or f.failed!="":break
            ncase+=1
            print("1x " if timed else "Quick ","Route ",route," jet ",k," phase ",f.trip.phase," ",f.failed," ",f.pos, " score ",f.score, " fuel ",int(f.trip.fuel_used)," seconds ",roundi(f.time))
            if f.trip.phase!=Journey.DONE or f.failed!="" or not crossed or f.score<=0 or f.trip.battery or f.running or f.trip.boarded!=0 or jumped:
                failures+=1
    world.free()
    print("Gate routes ",ncase," failures ",failures)
    quit(1 if failures>0 else 0)
