extends RefCounted
# Deterministic 60 Hz simulation. No wall-clock time or rendering callbacks.
const RUNNING=0
const DELIVERED=1
const LATE=2
const UP=1
const DOWN=2
var d:Dictionary
var segments=[]
var tiles=""
var heights=PackedInt32Array()
var width=960
var finish=0
var limit=0
var sector_len=0
var max_stamps=0
var start=0
var end=0
var training=false
var x=0
var lift=0
var vy=0
var vx=10
var pressed=0
var held=0
var buffer=0
var hop_step=0
var landed=0
var slide=0
var out_of_slide=0
var ledge=0
var boost=0
var ticks=0
var status=0
var hits=0
var streak=0
var stamps=0
var got={}
var cleared={}
var splits=[]
var freeze=0
var crash_tile=-1
var signal_kind=""
var hint=""
var last_event=0
var events=[]
var tape=PackedByteArray()
func _init(practice_sector:int=-1,custom:Dictionary={}):
 d=custom if not custom.is_empty() else JSON.parse_string(FileAccess.get_file_as_string("res://route.json"))
 width=int(d.tile_width)
 segments=d.segments
 sector_len=width*int(d.tiles_per_sector)
 for sec in segments:
  assert(sec.tiles.length()==int(d.tiles_per_sector))
  tiles+=sec.tiles
 var yy=int(d.ground_y)
 for i in tiles.length():
  heights.append(yy)
  if tiles[i]=="U": yy-=int(d.ground_delta)
  if tiles[i]=="D": yy+=int(d.ground_delta)
 heights.append(yy)
 finish=tiles.length()*width
 training=practice_sector>=0
 start=clampi(practice_sector,0,segments.size()-1)*sector_len if training else 0
 x=start
 end=start+sector_len if training else finish
 limit=int(d.deadline_ticks)
 for i in range(start/width,end/width):
  if tiles[i] in ["C","G","S","H"]:max_stamps+=1
func code(i:int)->String:
 if i<0 or i>=tiles.length():return "."
 return tiles[i]
func centre(i:int)->int:
 return i*width+(width>>1)+(int(d.centre_delta[i]) if i>=0 and i<tiles.length() else 0)
func ground(a:float)->float:
 var index=floori(a/width)
 if index<0:return heights[0]
 if index>=tiles.length():return heights[-1]
 var f=a/width-index
 return lerpf(heights[index],heights[index+1],f*f*(3.0-2.0*f))
func sector()->int:
 return clampi(floori(x/float(sector_len)),0,segments.size()-1)
func summary()->Dictionary:
 return {"ticks":ticks,"x":x,"stamps":stamps,"misses":hits,"status":status,"splits":splits.duplicate(),"practice":training}
func sound(tag:String):
 events.append(tag)
func notify_event(tag:String,detail:String):
 signal_kind=tag
 hint=detail
 last_event=ticks
 sound(tag)
func crash(i:int):
 hits+=1;freeze=int(d.stagger_ticks);crash_tile=i
 lift=0;vy=0;vx=0;slide=0;ledge=0;out_of_slide=0;buffer=0;hop_step=0
 boost=0;streak=0
 notify_event("bump",{"C":"木箱前提早起跳","S":"按住下键穿过邮闸","G":"接近岸边再起跳"}[code(i)])
func recover():
 x=maxi(start,crash_tile*width-65)
 crash_tile=-1
 vx=int(d.base_speed)
func mark(i:int):
 if got.has(i):return
 got[i]=ticks
 stamps+=1;streak+=1
 notify_event("stamp","盖戳  +1")
 if streak==int(d.postal_combo):
  streak=0
  boost=int(d.boost_ticks)
  notify_event("rush","连盖三枚  ·  顺风！")
func update_hazard(i:int):
 var kind=code(i)
 var dx=x-centre(i)
 if kind=="C" and absi(dx)<int(d.half_crate_band) and lift<int(d.crate_height):
  crash(i);return
 if kind=="S" and absi(dx)<int(d.half_sorter_band) and (slide<4 or lift>0):
  crash(i);return
 if kind=="G" and absi(dx)<int(d.half_gap) and lift==0:
  ledge+=1
  if ledge>4 or dx>=0:
   crash(i);return
 else:ledge=0
 if kind in ["C","S","G","H"]:
  if absi(dx)<=38:
   if (kind=="S" and slide>=4) or (kind!="S" and lift>=int(d.postmark_lift)):mark(i)
  if dx>=150 and not cleared.has(i):
   cleared[i]=ticks
   if not got.has(i):streak=0
func step(mask:int):
 if status!=RUNNING:return
 events.clear()
 mask=mask&3
 ticks+=1
 tape.append(mask)
 pressed=mask&(~held)
 held=mask
 if freeze>0:
  freeze-=1
  if freeze==0:recover()
 else:
  if pressed&UP:buffer=6
  if landed>0:landed-=1
  if out_of_slide>0:out_of_slide-=1
  if (held&DOWN) and lift==0:
   slide+=1
   out_of_slide=0
  else:
   if slide>0:out_of_slide=4
   slide=0
  if buffer>0 and lift==0 and slide==0:
   buffer=0;vy=int(d.takeoff);hop_step=0;out_of_slide=0;landed=0
   sound("jump")
  if slide==1:sound("slide")
  if buffer>0:buffer-=1
  if lift>0 or vy>0:
   hop_step+=1
   lift+=vy
   vy-=1
   if lift<=0:
    vy=0;lift=0;hop_step=0;landed=5
    sound("land")
  vx=int(d.boost_speed) if boost>0 else int(d.base_speed)
  if slide>43:vx=7
  if boost>0:boost-=1
  var prev=x
  x=mini(end,x+vx)
  var i=floori(float(x)/width)
  if x<end:update_hazard(i)
  if x/sector_len!=prev/sector_len:
   splits.append(ticks)
   if x!=end:notify_event("split","分段投递成功")
  if x>=end:
   status=DELIVERED
   notify_event("finish","准时送达")
 if status==RUNNING and ticks>=limit and not training:
  status=LATE
  notify_event("timeout","末班船已开走")
func grade()->String:
 if training:return "练习"
 if status!=DELIVERED:return "未送达"
 if ticks<=int(d.gold_ticks) and stamps>=max_stamps-2 and hits==0:return "金章"
 if ticks<=int(d.silver_ticks) and stamps>=12:return "银章"
 return "铜章"
func frame()->int:
 if freeze>0:return 60+mini(3,(int(d.stagger_ticks)-freeze)/9)
 if slide>0:
  return 51+slide if slide<=4 else 40+(slide/2)%12
 if lift>0:return 25+clampi(roundi(11.0*hop_step/46.0),0,11)
 if landed>0:return 39-mini(2,(landed-1)/2)
 if out_of_slide>0:return 60-out_of_slide
 return int(x*24.0/(TAU*86))%24
