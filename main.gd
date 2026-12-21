extends Node3D
var plane: Node3D
var camera: Camera3D
var hud: Label
var throttle := 0.5
var speed := 45.0
var pitch := 0.0
var bank := 0.0
var heading := 0.0
var held := {}
var view := 0
var radio: Label
var engine: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var phase := 0.0
var sun: DirectionalLight3D
var atmosphere: Environment
var clock := 12.0
var weather := 0
var rng := RandomNumberGenerator.new()
func mesh(parent: Node3D, shape: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
 var m := MeshInstance3D.new()
 m.mesh = shape
 var mat := StandardMaterial3D.new()
 mat.albedo_color = color
 m.material_override = mat
 parent.add_child(m)
 m.position = pos
 return m
func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
 var b := BoxMesh.new()
 b.size = size
 return mesh(parent,b,pos,color)
func _ready():
 rng.seed = 42
 var env := WorldEnvironment.new()
 env.environment = Environment.new()
 var sky := Sky.new()
 sky.sky_material = ProceduralSkyMaterial.new()
 env.environment.sky = sky
 env.environment.background_mode = Environment.BG_SKY
 env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
 add_child(env)
 atmosphere = env.environment
 sun = DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-48,-35,0)
 sun.shadow_enabled = true
 add_child(sun)
 box(self,Vector3(0,-2,0),Vector3(18000,4,18000),Color("66845b"))
 box(self,Vector3(0,0.03,0),Vector3(55,0.1,2600),Color("343940"))
 for i in range(-30,31):
  box(self,Vector3(0,0.11,i*40),Vector3(0.8,0.03,18),Color.WHITE)
 for side in [-1,1]:
  box(self,Vector3(side*26,0.11,0),Vector3(0.4,0.03,2580),Color.WHITE)
 for i in range(180):
  var x := rng.randf_range(100,2400)*(-1 if i%2==0 else 1)
  var z := rng.randf_range(-3500,3500)
  var h := rng.randf_range(8,65)
  box(self,Vector3(x,h/2,z),Vector3(rng.randf_range(12,40),h,25),Color.from_hsv(0.57,0.12,rng.randf_range(0.45,0.85)))
 plane = Node3D.new()
 add_child(plane)
 plane.position = Vector3(0,100,650)
 var body := CapsuleMesh.new()
 body.radius = 1.6
 body.height = 24
 var fuselage := mesh(plane,body,Vector3.ZERO,Color("e9edf2"))
 fuselage.rotation_degrees.x = 90
 box(plane,Vector3(0,0,1),Vector3(24,0.35,4),Color("c5cbd4"))
 box(plane,Vector3(0,0,9),Vector3(9,0.3,2),Color("c5cbd4"))
 box(plane,Vector3(0,2,9),Vector3(0.4,4,2.5),Color("2461a2"))
 for side in [-1,1]:
  var nacelle := CylinderMesh.new()
  nacelle.top_radius = 0.85
  nacelle.bottom_radius = 0.85
  nacelle.height = 3.5
  var n := mesh(plane,nacelle,Vector3(side*5,-1.1,0),Color("526c86"))
  n.rotation_degrees.x = 90
  for i in range(12):
   box(plane,Vector3(side*1.56,0.5,-7+i*1.25),Vector3(0.12,0.35,0.5),Color("263746"))
 camera = Camera3D.new()
 add_child(camera)
 camera.current = true
 camera.far = 15000
 var layer := CanvasLayer.new()
 add_child(layer)
 hud = Label.new()
 layer.add_child(hud)
 hud.position = Vector2(20,12)
 hud.add_theme_font_size_override("font_size",22)
 radio = Label.new()
 layer.add_child(radio)
 radio.position = Vector2(20,90)
 radio.text = "SKYREALISM • fictional game world"
 var controls := HBoxContainer.new()
 layer.add_child(controls)
 controls.position = Vector2(15,540)
 for pair in [["LEFT","left"],["RIGHT","right"],["UP","up"],["DOWN","down"],["POWER +","plus"],["POWER -","minus"],["VIEW","view"],["RADIO","radio"],["TIME","time"],["SKY","sky"]]:
  var b := Button.new()
  b.text = pair[0]
  b.custom_minimum_size = Vector2(105,85)
  controls.add_child(b)
  var action: String = pair[1]
  b.button_down.connect(func(): press(action))
  b.button_up.connect(func(): held[action] = false)
 engine = AudioStreamPlayer.new()
 var stream := AudioStreamGenerator.new()
 stream.mix_rate = 22050
 stream.buffer_length = 0.15
 engine.stream = stream
 add_child(engine)
 engine.play()
 playback = engine.get_stream_playback() as AudioStreamGeneratorPlayback
func press(action: String):
 held[action] = true
 if action == "view": view = (view+1)%3
 if action == "time": clock = fmod(clock+6,24)
 if action == "sky": weather = (weather+1)%3
 if action == "radio":
  radio.text = ["Sky tower: welcome to the virtual airspace.","Sky tower: traffic is clear in this game sector.","Sky tower: enjoy your flight."][rng.randi_range(0,2)]
func active(action: String, key: Key) -> bool:
 return held.get(action,false) or Input.is_physical_key_pressed(key)
func _physics_process(dt: float):
 clock = fmod(clock+dt/60.0,24.0)
 var daylight := maxf(0.0,sin((clock-6.0)*PI/12.0))
 sun.rotation_degrees.x = -daylight*75.0
 sun.light_energy = daylight*1.2
 atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 atmosphere.ambient_light_color = Color("879bc4").lerp(Color("ffffff"),daylight)
 atmosphere.ambient_light_energy = 0.12+daylight*0.65
 atmosphere.fog_enabled = weather != 0
 atmosphere.fog_density = 0.002 if weather == 1 else 0.009
 var p := float(active("up",KEY_UP))-float(active("down",KEY_DOWN))
 var b := float(active("right",KEY_RIGHT))-float(active("left",KEY_LEFT))
 throttle = clampf(throttle+(float(active("plus",KEY_W))-float(active("minus",KEY_S)))*dt*0.4,0,1)
 pitch = lerpf(pitch,p*0.32,dt*2)
 bank = lerpf(bank,b*0.65,dt*2)
 heading -= bank*dt*0.35
 speed = lerpf(speed,15+throttle*100,dt*0.2)
 plane.rotation = Vector3(pitch,heading,-bank)
 var forward := -plane.transform.basis.z
 plane.position += forward*speed*dt
 plane.position.y = maxf(3,plane.position.y-dt*maxf(0,40-speed)*0.3)
 if view == 0:
  camera.position = plane.position+plane.transform.basis*Vector3(0,10,34)
  camera.look_at(plane.position+forward*12)
 elif view == 1:
  camera.global_transform = plane.global_transform.translated_local(Vector3(0,2,-10))
 else:
  camera.position = plane.position+plane.transform.basis*Vector3(24,5,5)
  camera.look_at(plane.position)
 hud.text = "SPEED %03d   ALT %04d   POWER %d%%\nARCADE FLIGHT • arrows / W S or touch" % [speed*1.94,plane.position.y*3.28,throttle*100]
 hud.text += "   %02d:00  %s" % [int(clock), ["CLEAR","HAZE","FOG"][weather]]
 if playback:
  for i in range(playback.get_frames_available()):
   phase = fmod(phase+TAU*(45+throttle*95)/22050,TAU)
   var sample := (sin(phase)*0.12+sin(phase*3)*0.035+rng.randf_range(-0.04,0.04))*(0.25+throttle*0.75)
   playback.push_frame(Vector2(sample,sample))
