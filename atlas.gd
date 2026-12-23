extends ColorRect
# Coordinate pairs in the atlas use longitude first, in degrees.
const Trip=preload("res://journey.gd")
const Jet=preload("res://jet.gd")
const EWR=Vector2(-74.1686878,40.6924806)
const JFK=Vector2(-73.7786922,40.6399281)
const PHL=Vector2(-75.2406631,39.8720839)
const INK=Color("071321")
const CLOUD=Color("e9f6ff")
const ICE=Color("9aadbf")
const MINT=Color("7beac9")
const GOLD=Color("ffbc68")
const TOWNS=[
    ["New York",-74.006,40.7128],["Philadelphia",-75.1652,39.9526],["Newark",-74.1724,40.7357],
    ["Trenton",-74.7429,40.217],["Princeton",-74.6672,40.357],["Edison",-74.411,40.518],
    ["Brooklyn",-73.951,40.653],["Queens",-73.817,40.728],["Jersey City",-74.065,40.717],
    ["Staten Island",-74.15,40.577],["Long Beach",-73.66,40.587],["Morristown",-74.481,40.797],
    ["Long Branch",-73.993,40.304],["Toms River",-74.188,39.95],["Allentown",-75.49,40.601],
    ["Wilmington",-75.548,39.743],["White Plains",-73.76,41.034],["Huntington",-73.423,40.868]
]
const SITES=[["Liberty",-74.0445,40.68925],["One WTC",-74.0134,40.71275],["Empire State",-73.9857,40.74844],["Brooklyn Bridge",-73.997,40.706],["City Hall",-75.1636,39.9526],["Ben Franklin Bridge",-75.1358,39.955]]
const HIGHWAYS=[
    [-75.31,39.82,-75.24,39.865,-75.174,39.901,-75.14,39.919,-75.14,39.956,-75.084,39.99,-74.954,40.066,-74.832,40.16,-74.711,40.202,-74.53,40.322,-74.441,40.419,-74.337,40.526,-74.249,40.606,-74.147,40.679,-74.117,40.738,-74.071,40.777,-74.017,40.818,-73.966,40.859],
    [-74.179,40.003,-74.111,40.182,-74.078,40.308,-74.228,40.407,-74.29,40.553,-74.267,40.636,-74.213,40.751,-74.151,40.831],
    [-74.479,40.647,-74.318,40.69,-74.214,40.717,-74.119,40.694,-74.065,40.718,-74.013,40.721],
    [-74.21,40.625,-74.14,40.61,-74.062,40.601,-74.036,40.615,-74.025,40.653,-73.998,40.691,-73.952,40.719,-73.924,40.746,-73.782,40.739,-73.275,40.795],
    [-74.005,40.591,-73.943,40.594,-73.849,40.665,-73.78,40.669,-73.666,40.679],
    [-75.688,40.13,-75.33,40.104,-75.18,39.955,-75.137,39.955,-75.069,39.936,-74.887,39.932,-74.775,39.925]
]
var ink:=ShaderMaterial.new()
var region:=false
var focus:=Vector2(-76.,33.)
var follow:=false
var zoom:=1.
var mode:=0
var radius:=310.
var center:=Vector2.ZERO
var divider:=0.
var now:=0.
var held:={}
var reserved:Array[Rect2]=[]
var own:=EWR
var dest:=JFK
var ui
var sim
var angle:=0.

func _ready():
    show_behind_parent=true
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ink.shader=preload("res://orbit.gdshader")
    ink.set_shader_parameter("surface",preload("res://blue_marble.jpg"))
    ink.set_shader_parameter("lights",preload("res://night_lights.png"))
    ink.set_shader_parameter("shores",preload("res://atlantic.png"))
    material=ink
    hide()

func sync(s):
    sim=s
    var ll:Vector2=s.trip.location(s)
    own=Vector2(ll.y,ll.x)
    dest=JFK if s.trip.route==0 else PHL
    angle=s.hdg+s.trip.course-PI*.5

func enter(s):
    sync(s)
    held.clear()
    follow=false
    region=false
    mode=0
    zoom=1.
    focus=Vector2(own.x-6.,own.y-11.) if s.trip.active else Vector2(-81.,31.)
    show()

func bounds():
    if region:
        zoom=clampf(zoom,5.,96.)
        focus=focus.clamp(Vector2(-75.62,39.565),Vector2(-73.48,41.074))
    else:
        zoom=clampf(zoom,.76,7.8)
        focus=Vector2(wrapf(focus.x,-180.,180.),clampf(focus.y,-89.9,89.9))

func frame_route():
    follow=false
    region=true
    if sim.trip.active:
        focus=EWR.lerp(dest,.5)
        zoom=24. if sim.trip.route==0 else 79.
    else:
        focus=own
        zoom=27.
    bounds()

func act(key:String):
    match key:
        "atlas_route": frame_route()
        "atlas_planet":
            region=false
            focus=Vector2(own.x-6.,own.y-11.)
            follow=false
            zoom=1.
        "atlas_center":
            follow=not follow
            if follow: focus=own
        "atlas_light": mode=(mode+1)%3
        "atlas_in": zoom*=.654 if region else 1.53
        "atlas_out": zoom*=1.53 if region else .654
    bounds()

func drag(id:int,p:Vector2):
    if not held.has(id): return
    var delta:Vector2=p-held[id]
    follow=false
    if held.size()==2:
        var other:Vector2=held[held.keys()[1] if held.keys()[0]==id else held.keys()[0]]
        var factor:=p.distance_to(other)/maxf(10.,other.distance_to(held[id]))
        zoom*=clampf(factor,.64,1.55) if not region else 1./clampf(factor,.64,1.55)
    elif region:
        focus+=Vector2(-delta.x/cos(deg_to_rad(focus.y)),delta.y)*zoom/(radius*111.195)
    else:
        focus+=Vector2(-delta.x/maxf(.25,cos(deg_to_rad(focus.y))),delta.y)*57.296/maxf(1.,radius*zoom)
    held[id]=p
    bounds()

func project(ll:Vector2)->Vector2:
    var lon:=deg_to_rad(ll.x-focus.x)
    var lat:=deg_to_rad(ll.y)
    var off:=deg_to_rad(focus.y)
    if region: return center+Vector2((ll.x-focus.x)*cos(off),focus.y-ll.y)*111.195*radius/zoom
    var depth:=sin(off)*sin(lat)+cos(off)*cos(lat)*cos(lon)
    if depth<=.012: return Vector2(-5000,-5000)
    return center+Vector2(cos(lat)*sin(lon),sin(off)*cos(lat)*cos(lon)-cos(off)*sin(lat))*radius*zoom

func pin(p:Vector2,title:String,c:Color,side:float):
    if p.x<14. or p.x>divider-14 or p.y<74. or p.y>size.y-77.: return
    var q:=p+Vector2(37.*side,-37.)
    q.x=clampf(q.x,48.,divider-48.)
    if q.y<86.: q.y=p.y+42.
    var b:=Rect2(q-Vector2(40,18),Vector2(80,36))
    reserved.append(b.grow(4.))
    ui.line(p,q,c,1.4)
    ui.draw_circle(p,6.,INK)
    ui.draw_arc(p,5.,0,TAU,24,c,2.,true)
    ui.box(b.position.x,b.position.y,80,36,INK,8,c)
    ui.centre(title,q.x,q.y,17,c,76,true)

func place(p:Vector2,title:String,site:bool):
    var b:=Rect2(p+Vector2(6.,-12.),Vector2(ui.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+7.,24.))
    if not Rect2(47,87,divider-153,size.y-184).encloses(b): return
    for item in reserved:
        if item.intersects(b.grow(3.)): return
    reserved.append(b)
    if site:
        ui.draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),GOLD)
    else: ui.draw_circle(p,2.85,ICE)
    ui.label(title,b.position.x+2,p.y,16,GOLD if site else Color("c3d8e4"))

func paint(panel):
    ui=panel
    sync(ui.s)
    if follow:
        focus=own
        bounds()
    var w:float=ui.w
    var h:float=ui.h
    divider=w-clampf(w*.255,336.,402.)
    center=Vector2(divider*.5,h*.493)
    radius=minf((h-108.)*.487,divider*.425)
    var sun:=Vector2(deg_to_rad(EWR.x+(12.-sim.hour)*15.),.153)
    for pair in [["centre",center],["radius",radius if region else radius*zoom],["axis",focus*PI/180.],["screen_size",Vector2(w,h)],["sun",sun],["chart",region],["kilometres",zoom if region else 25.],["layer",mode]]:
        ink.set_shader_parameter(pair[0],pair[1])
    var active:bool=sim.trip.active
    var here:=project(own)
    var origin:=project(EWR)
    var end:=project(dest)
    reserved.clear()
    reserved.append(Rect2(here-Vector2(22,22),Vector2(44,44)))
    if region:
        for highway in HIGHWAYS:
            var path:=PackedVector2Array()
            for i in range(0,highway.size(),2): path.append(project(Vector2(highway[i],highway[i+1])))
            ui.draw_polyline(path,Color("5e83988a"),1.62,true)
        ui.draw_polyline(PackedVector2Array([project(Vector2(-74.16869,40.678)),project(Vector2(-74.16869,40.707))]),CLOUD,2.4,true)
        if active:
            ui.line(origin,end,Color("050e19"),6.)
            ui.line(origin,end,Color("67dbe5"),2.55)
            ui.line(origin,origin.lerp(end,clampf(1.-sim.trip.remaining(sim)/sim.trip.metres,0.,1.)),MINT,4.5)
        pin(origin,"EWR",MINT,-1.)
        if active: pin(end,Trip.CODES[sim.trip.route],CLOUD,1.)
        else:
            pin(project(JFK),"JFK",CLOUD,1.)
            pin(project(PHL),"PHL",CLOUD,1.)
        if zoom<41.:
            for site in SITES: place(project(Vector2(site[1],site[2])),site[0],true)
        for city in TOWNS: place(project(Vector2(city[1],city[2])),city[0],false)
    else:
        if here.x>0 and here.x<divider-46 and here.y>75 and here.y<h-83:
            var q:=here+Vector2(71.,-46.)
            ui.line(here,q,MINT,1.45)
            ui.box(q.x-11,q.y-17,143,34,INK,8,MINT)
            ui.centre("EWR  →  "+Trip.CODES[sim.trip.route] if active else "YOUR FLIGHT",q.x+60,q.y,15,MINT,129,true)
    var f:=Vector2.from_angle(angle)
    var b:=f.orthogonal()
    ui.draw_circle(here,19.,Color("061421d9"))
    ui.draw_arc(here,18.,0.,TAU,44,MINT,1.4,true)
    var plane:=PackedVector2Array()
    for p in [Vector2(14,0),Vector2(4,2),Vector2(-3,12),Vector2(-6,12),Vector2(-2,2),Vector2(-10,1),Vector2(-12,5),Vector2(-13,5),Vector2(-12,0),Vector2(-13,-5),Vector2(-12,-5),Vector2(-10,-1),Vector2(-2,-2),Vector2(-6,-12),Vector2(-3,-12),Vector2(4,-2)]: plane.append(here+f*p.x+b*p.y)
    ui.draw_colored_polygon(plane,CLOUD)
    ui.draw_rect(Rect2(0,0,divider,71.),Color("071220e8"))
    ui.button("map","‹   Flight",ui.pad,11,127,49,false,18)
    ui.button("atlas_planet","Earth",center.x-131,11,124,49,not region,18)
    ui.button("atlas_route","Route",center.x+3,11,131,49,region,18)
    ui.button("atlas_mini","Mini map",divider-168,11,142,49,false,17)
    ui.button("atlas_in","+",divider-82,h*.5-58,54,52,false,30)
    ui.button("atlas_out","−",divider-82,h*.5+4,54,52,false,30)
    ui.draw_rect(Rect2(0,h-68,divider,68.),Color("071220eb"))
    ui.button("atlas_center","Following" if follow else "Recenter",ui.pad,h-58,144,47,follow,16)
    if not region:
        ui.button("atlas_light",["Local time","Day","Night"][mode],divider-178,h-58,152,47,false,16)
        ui.centre("Drag to rotate    •    Pinch to zoom",center.x,h-35,16,ICE,divider-413.)
    else:
        var km:=20. if zoom>47. else (10. if zoom>18. else (5. if zoom>9. else 2.))
        var bar:float=km*radius/zoom
        var e:=Vector2(divider-49.,h-24.)
        ui.line(e-Vector2(bar,0),e,CLOUD,2.)
        for k in [0.,bar]: ui.line(e-Vector2(k,0),e-Vector2(k,7),CLOUD,2.)
        ui.centre("%d km"%int(km),e.x-bar*.5,h-43,14,ICE)
        ui.centre("North up    •    Drag to move",center.x,h-35,16,ICE,divider-416.)
    # Flight data remains live while the map is open.
    ui.draw_rect(Rect2(divider,0,w-divider,h),Color("091625"))
    ui.line(Vector2(divider,0),Vector2(divider,h),Color("264153"),1.45)
    var x:=divider+28.
    var wide:float=w-x-ui.pad
    ui.label("L I V E    F L I G H T",x,42,15,MINT,wide,0,true)
    ui.label("EWR  →  "+Trip.CODES[sim.trip.route] if active else "Meridian Bay",x,92,32,CLOUD,wide,0,true)
    ui.label(Jet.FLEET[sim.kind][0]+"   /   "+ui.root.plane.scheme,x,133,17,ICE,wide)
    ui.line(Vector2(x,165),Vector2(x+wide,165),Color("264153"),1.7)
    ui.label("POSITION",x,196,14,ICE,wide,0,true)
    ui.label("%.4f° %s    %.4f° %s"%[absf(own.y),"N" if own.y>=0 else "S",absf(own.x),"E" if own.x>=0 else "W"],x,226,19,CLOUD,wide,0,true)
    var route:=maxf(.0,sim.trip.remaining(sim))*1e-3
    var detail:=[["Altitude","%d ft"%roundi(sim.agl()*3.28084)],["Ground speed","%d kt"%roundi(sim.ground_speed*1.94384)],["Mass","%.1f t"%(sim.mass*.001)],["Fuel","%.0f kg"%sim.trip.fuel] if active else ["Bearing to field","%03d°"%(roundi(rad_to_deg(sim.course_to_strip()))%360)],["Time",ui.clock_text()]]
    for j in detail.size():
        var y:=278.+j*44.
        ui.label(detail[j][0],x,y,17,ICE,wide*.55)
        ui.label(detail[j][1],x+wide*.53,y,19,CLOUD,wide*.47,2,true)
    ui.line(Vector2(x,495),Vector2(x+wide,495),Color("264153"),1.7)
    ui.label("DISTANCE LEFT" if active else "DISTANCE TO FIELD",x,530,14,ICE,wide)
    ui.label("%.2f km"%(route if active else sim.distance_nm()*1.852),x,570,29,MINT,wide,0,true)
    if active:
        var progress:=clampf(1.-route*1000./sim.trip.metres,0.,1.)
        ui.box(x,600,wide,5,Color("335166"),2)
        if progress>.03: ui.box(x,600,wide*progress,5,MINT,2)
    ui.label("Flight continues while viewing the map",x,h-65,14,CLOUD,wide)
    ui.label("NASA Earth imagery   /   Game map",x,h-36,13,ICE,wide)
