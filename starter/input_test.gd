extends SceneTree
const Start=preload("res://main.gd")
func _initialize():call_deferred("probe")
func key(code:int,down:bool):
 var k=InputEventKey.new()
 k.keycode=code;k.pressed=down
 Input.parse_input_event(k)
 Input.flush_buffered_events()
func probe():
 var node=Start.new()
 root.add_child(node)
 var seen=[]
 for n in [0,1,3,2,0]:
  key(KEY_SPACE,(n&1)!=0);key(KEY_DOWN,(n&2)!=0)
  await physics_frame
  await physics_frame
  seen.append(node.bits)
 print("INPUT ",seen)
 quit(0 if seen==[0,1,3,2,0] else 1)
