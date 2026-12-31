extends SceneTree
# Dispatch real input events to the scene. The clock runs via _physics_process.
const Client=preload("res://main.gd")
const Driver=preload("res://pilot.gd")
var g
var held=0
func _initialize():call_deferred("probe")
func key(code:int,down:bool):
 var e=InputEventKey.new()
 e.keycode=code;e.pressed=down
 Input.parse_input_event(e)
 Input.flush_buffered_events()
func tick(mask:int):
 if (mask^held)&1:key(KEY_SPACE,(mask&1)!=0)
 if (mask^held)&2:key(KEY_DOWN,(mask&2)!=0)
 held=mask
func action(code:int):
 key(code,true);key(code,false)
func probe():
 g=Client.new()
 g.save_enabled=false
 g.muted=true
 root.add_child(g)
 await physics_frame
 action(KEY_H)
 assert(g.state==g.GUIDE)
 action(KEY_ESCAPE);action(KEY_ENTER)
 assert(g.state==g.READY)
 var steps=0
 var did_pause=false
 while g.state!=g.END and steps<4700:
  steps+=1
  if g.state==g.RACE:
   if not did_pause and g.race.ticks==475:
    action(KEY_P)
    for k in 12:await physics_frame
    print("Pause check ",g.race.ticks)
    assert(g.state==g.PAUSE and g.race.ticks==475)
    action(KEY_P);did_pause=true
   tick(Driver.decide(g.race))
  await physics_frame
 tick(0)
 print("Keyboard delivery ",g.race.summary())
 var ok=g.race.status==1 and g.race.ticks==3296 and g.race.tape==g.demo
 action(KEY_V)
 steps=0
 while g.state!=g.END and steps<4700:
  steps+=1
  if steps%50==0:action(KEY_SPACE)
  await physics_frame
 print("Keyboard replay ",g.race.summary())
 var same=g.race.tape==g.demo and g.replay and g.archival
 print("MATCH ",ok and same)
 quit(0 if ok and same else 1)
