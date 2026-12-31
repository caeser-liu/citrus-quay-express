extends RefCounted
# Recorded input generator. Decisions use only the visible tile and runner state.
static func decide(s,mode:int=0,jitter:int=0)->int:
 if s.freeze>0:return 0
 var i=floori(float(s.x)/s.width)
 var kind=s.code(i)
 var dx=s.centre(i)-s.x
 var step_ahead=mini(s.boost,23)
 var ideal=230+2*step_ahead
 if kind=="S":
  if dx<=212+jitter and dx>=-146:return 2
 if kind in ["C","G","H"]:
  if kind=="H" and mode==1:return 0
  if mode==2 and s.hits==0 and kind=="C":return 0
  if dx>0 and dx<=ideal+jitter and s.lift==0:return 1
 return 0
static func run(model,mode:int=0,jitter:int=0):
 while model.status==0 and model.ticks<12000:model.step(decide(model,mode,jitter))
 return model
static func compress(a:PackedByteArray)->String:
 var out=PackedStringArray()
 var p=0
 while p<a.size():
  var q=p+1
  while q<a.size() and a[p]==a[q]:q+=1
  out.append(str(a[p])+"x"+str(q-p))
  p=q
 return ",".join(out)
static func expand(src:String,cap:int=4500)->PackedByteArray:
 var a=PackedByteArray()
 if src.length()>cap*4:return a
 for run in src.split(","):
  var p=run.split("x")
  if p.size()!=2 or p[0] not in ["0","1","2","3"] or not p[1].is_valid_int():return PackedByteArray()
  var n=int(p[1])
  if n<=0 or n>cap-a.size():return PackedByteArray()
  for j in n:a.append(int(p[0]))
 return a
