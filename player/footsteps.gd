extends RefCounted
## Shoe contacts follow the leg phase. Alternating voices preserve the tail of
## the previous step when a runner lands or changes surface.
const SAMPLES={
    "stone":[preload("res://assets/steps/stone_0.wav"),preload("res://assets/steps/stone_1.wav")],
    "asphalt":[preload("res://assets/steps/asphalt_0.wav"),preload("res://assets/steps/asphalt_1.wav")],
    "metal":[preload("res://assets/steps/metal_0.wav"),preload("res://assets/steps/metal_1.wav")],
    "wet":[preload("res://assets/steps/wet_0.wav"),preload("res://assets/steps/wet_1.wav")]
}
var voices:Array[AudioStreamPlayer]=[]
var muted:=false
var count:=0
var last_surface:=""
var last_event:=""
var cooldown:=0.
var rng:=RandomNumberGenerator.new()

func setup(parent:Node) -> void:
    for i in range(2):
        var voice:=AudioStreamPlayer.new()
        voice.name="Footstep%d"%i
        parent.add_child(voice)
        voices.append(voice)

func stop() -> void:
    for voice in voices:voice.stop()
    cooldown=0.

func surface(platform:Vector3,curb:float,wetness:float) -> String:
    if platform.length_squared()>.01:return "metal"
    if wetness>.35:return "wet"
    return "asphalt" if curb<-.075 else "stone"

func contact(kind:String,material:String,run:float) -> void:
    if muted or (kind=="step" and cooldown>0.):return
    var slot:=count%2
    var voice:=voices[slot]
    voice.stream=SAMPLES[material][slot]
    voice.pitch_scale=rng.randf_range(.955,1.045)
    voice.volume_db=lerpf(-9.,-5.,run)+rng.randf_range(-.9,.9)
    if kind=="land":
        voice.pitch_scale*=.78
        voice.volume_db=-3.
    elif kind=="jump":
        voice.pitch_scale*=1.08
        voice.volume_db=-11.
    if DisplayServer.get_name()!="headless" or not Engine.get_write_movie_path().is_empty():
        voice.play()
    count+=1
    last_surface=material
    last_event=kind
    cooldown=.16

func update(dt:float,previous_phase:float,phase:float,run:float,grounded:bool,
        landed:bool,material:String) -> void:
    cooldown=maxf(0.,cooldown-dt)
    if landed:
        contact("land",material,run)
    elif grounded and (previous_phase<PI)!=(phase<PI):
        contact("step",material,run)
