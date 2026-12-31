extends Node
# Short physical cues only. Every WAV is made at launch.
var bank={}
var voices=[]
var cycle=0
func _ready():
 for i in 6:
  var voice=AudioStreamPlayer.new()
  add_child(voice)
  voices.append(voice)
 for e in [["stamp",990,1470,.122,.045],["rush",480,1510,.237,.133],["split",811,535,.27,.05],["finish",581,1348,.49,.14],["timeout",319,115,.38,.21],["jump",352,818,.197,.067],["land",180,64,.12,.26],["bump",182,56,.287,.43],["slide",612,131,.122,.29],["tick",930,612,.06,.02]]:
  bank[e[0]]=make_stream(float(e[1]),float(e[2]),float(e[3]),float(e[4]))
func make_stream(start:float,stop_hz:float,duration:float,grit:float):
 var cue=AudioStreamWAV.new()
 cue.format=AudioStreamWAV.FORMAT_16_BITS;cue.mix_rate=24000
 var total=roundi(duration*24000)
 var pcm=PackedByteArray();pcm.resize(total*2)
 var ph=0.0
 var rng=RandomNumberGenerator.new()
 rng.seed=int(start)
 var n0=0.0
 for i in total:
  var f=i/float(total)
  n0=lerpf(n0,rng.randf_range(-1,1),.68)
  ph+=TAU*lerpf(start,stop_hz,1-pow(1-f,3))/24000
  var env=minf(1,f*27)*pow(1-f,2.1)
  var wave=(.46*sin(ph)+.105*sin(ph*2.153)+grit*n0)*env
  pcm.encode_s16(i*2,roundi(clampf(wave,-1,1)*18400))
 cue.data=pcm
 return cue
func cue(kind:String):
 if not bank.has(kind):return
 var v=voices[cycle]
 cycle=(cycle+1)%voices.size()
 v.stream=bank[kind];v.play()
func hush():
 for v in voices:v.stop()
