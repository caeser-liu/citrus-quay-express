extends "res://view.gd"
const Sound=preload("res://sound.gd")
var save_path="user://citrus-quay-v1.json"
var audio=Sound.new()
var demo=PackedByteArray()
var last_run=PackedByteArray()
var watch_sector=-1
var save_enabled=true
var transient_mask=0
var manual=false
var tap_jump=false
var tap_slide=false
func _ready():
 init_drawing()
 add_child(audio)
 demo=Pilot.expand(FileAccess.get_file_as_string("res://gold.rle").strip_edges())
 if save_enabled:read_personal()
 queue_redraw()
func read_personal():
 if not FileAccess.file_exists(save_path):return
 var f=FileAccess.open(save_path,FileAccess.READ)
 if f==null or f.get_length()>32000:return
 var data=JSON.parse_string(f.get_as_text())
 if not data is Dictionary or data.get("v")!=1:return
 if data.get("sound_off") is bool:muted=data.sound_off
 if data.get("shadow") is bool:show_rival=data.shadow
 var z=data.get("tape","")
 if not z is String or z=="":return
 var a=Pilot.expand(z)
 var proof=Course.new()
 for frame in a:proof.step(frame)
 if proof.status!=Course.DELIVERED or proof.ticks!=a.size():return
 best=proof.ticks;best_stamps=proof.stamps;best_tape=a;best_splits=proof.splits.duplicate()
func persist():
 if not save_enabled:return
 var f=FileAccess.open(save_path,FileAccess.WRITE)
 if f==null:
  record_error=true
  return
 f.store_string(JSON.stringify({"v":1,"tape":Pilot.compress(best_tape),"sound_off":muted,"shadow":show_rival}))
 f.flush()
 record_error=f.get_error()!=OK
 f.close()
func start_game(sec:int=-1,watch:PackedByteArray=PackedByteArray(),is_archival:bool=false):
 level=sec
 race=Course.new(sec)
 ghost=null
 replay_tape=watch
 replay=not watch.is_empty()
 archival=is_archival
 new_record=false
 if sec==-1 and not replay and best>0:ghost=Course.new()
 state=READY;counter=90;clock=0
 effects.clear();hot=""
 flush_input()
 camera=race.start-375
 audio.hush()
 if not muted:audio.cue("tick")
 queue_redraw()
func reset_menu():
 state=TITLE;race=Course.new();ghost=null
 camera=0;clock=0;hot=""
 replay=false;level=-1;counter=0
 effects.clear();flush_input()
 audio.hush();queue_redraw()
func flush_input():
 tap_jump=false;tap_slide=false;transient_mask=0
func pause():
 if state not in [RACE,READY]:return
 resume_state=state
 state=PAUSE;hot="";flush_input()
 audio.hush();queue_redraw()
func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:pause()
func command(id:String):
 if id=="mute":
  muted=not muted;audio.hush();persist()
 elif id=="rival":
  show_rival=not show_rival;persist()
 elif id=="home" or (id=="back" and state==GUIDE):reset_menu()
 elif id=="start":start_game()
 elif id=="how" and state==TITLE:
  state=GUIDE
 elif id=="resume" and state==PAUSE:
  flush_input()
  state=resume_state
 elif id=="pause":pause()
 elif id=="retry" and state in [READY,RACE,PAUSE,END]:start_game(level,replay_tape,archival)
 elif id=="watch" and state==END:
  if replay:start_game()
  else:start_game(watch_sector,last_run,true)
 elif id=="replay" and state==TITLE:start_game(-1,demo)
 elif id in ["1","2","3"] and state==TITLE:start_game(int(id)-1)
 hot=""
 queue_redraw()
func areas():
 match state:
  TITLE:return {"start":Rect2(155,454,584,82),"how":Rect2(155,565,278,67),"replay":Rect2(460,565,279,67)}
  GUIDE:return {"back":Rect2(440,734,329,62),"start":Rect2(831,734,329,62)}
  PAUSE:return {"resume":Rect2(530,389,540,75),"retry":Rect2(530,492,257,66),"home":Rect2(814,492,256,66)}
  END:return {"retry":Rect2(375,684,254,69),"watch":Rect2(672,684,255,69),"home":Rect2(971,684,255,69)}
  RACE:return {"pause":Rect2(1295,805,254,46)} if not replay else {"home":Rect2(62,798,319,46)}
 return {}
func hit_test(at:Vector2):
 var all=areas()
 for k in all:
  if all[k].has_point(at):return k
 return ""
func _input(ev):
 if ev is InputEventKey:
  if not ev.pressed or ev.echo:return
  if ev.keycode in [KEY_UP,KEY_SPACE,KEY_W] and state==RACE and not replay:transient_mask|=1
  if ev.keycode in [KEY_S,KEY_DOWN] and state==RACE and not replay:transient_mask|=2
  match ev.keycode:
   KEY_M:command("mute")
   KEY_G:command("rival")
   KEY_Q:command("home")
   KEY_H:command("how")
   KEY_ENTER,KEY_KP_ENTER:
    if state in [TITLE,GUIDE,END]:command("start")
    elif state==PAUSE:command("resume")
   KEY_P,KEY_ESCAPE:
    if state==GUIDE:command("back")
    elif state==END:command("home")
    else:command("resume" if state==PAUSE else "pause")
   KEY_R:command("retry")
   KEY_V:command(("retry" if replay else "watch") if state==END else "replay")
   KEY_1:command("1")
   KEY_2:command("2")
   KEY_3:command("3")
 elif ev is InputEventMouseMotion:
  hot=hit_test(ev.position);queue_redraw()
 elif ev is InputEventMouseButton:
  if ev.button_index==MOUSE_BUTTON_LEFT:
   var hit=hit_test(ev.position)
   if ev.pressed and not hit.is_empty():command(hit)
   elif state==RACE and not replay:
    tap_jump=ev.pressed
    if tap_jump:transient_mask|=1
   if not ev.pressed:tap_jump=false
  elif ev.button_index==MOUSE_BUTTON_RIGHT:tap_slide=ev.pressed and state==RACE
func keys():
 var mask=transient_mask
 transient_mask=0
 if tap_jump or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):mask|=1
 if tap_slide or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):mask|=2
 return mask
func settle():
 state=END
 if not replay:
  last_run=race.tape.duplicate();watch_sector=level
  if not race.training and race.status==Course.DELIVERED:
   if best==0 or race.ticks<best or (race.ticks==best and race.stamps>best_stamps):
    best=race.ticks;best_stamps=race.stamps;best_tape=last_run.duplicate();best_splits=race.splits.duplicate()
    new_record=true
    persist()
 flush_input();hot=""
func run_frame(mask:int):
 if state==PAUSE or state==END:return
 clock+=1
 if state==READY:
  counter-=1
  if counter==0:state=RACE
  if not muted and counter%30==0:audio.cue("tick")
 elif state==RACE:
  if replay:
   if race.ticks>=replay_tape.size():
    reset_menu()
    return
   mask=replay_tape[race.ticks]
  race.step(mask)
  if ghost!=null and ghost.ticks<best_tape.size():ghost.step(best_tape[ghost.ticks])
  if "stamp" in race.events:
   effects.append([race.ticks,race.x,race.ground(race.x)-race.lift-85])
  while not effects.is_empty() and race.ticks-effects[0][0]>35:effects.pop_front()
  if not muted:
   for name in race.events:audio.cue(name)
  var goal=race.x-375.0
  camera=lerpf(camera,goal,.22) if abs(camera-goal)>21 else goal
  if race.status!=0:settle()
func _physics_process(_dt:float):
 if manual:return
 run_frame(keys() if state==RACE and not replay else 0)
 queue_redraw()
