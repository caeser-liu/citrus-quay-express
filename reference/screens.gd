extends SceneTree
const Client=preload("res://main.gd")
const Driver=preload("res://pilot.gd")
var g
func _initialize():
 call_deferred("study")
func shoot(label:String):
 g.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var shot=root.get_texture().get_image()
 var loc="user://screens"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(loc))
 assert(shot.save_jpg(loc+"/"+label+".jpg",.94)==OK)
 print(label," ",g.race.ticks," ",g.race.x," ",shot.get_size())
func study():
 g=Client.new();g.manual=true;g.save_enabled=false
 root.add_child(g)
 g.clock=17
 await shoot("01-title")
 g.command("how");await shoot("02-handbook")
 g.start_game()
 g.muted=true
 for i in 36:g.run_frame(0)
 await shoot("03-counter")
 for i in 54:g.run_frame(0)
 var frames={46:"04-approach",145:"05-post",330:"06-gap",428:"07-sorter",516:"08-rush",1123:"09-split",3171:"10-sprint"}
 while g.state==g.RACE:
  g.run_frame(Driver.decide(g.race))
  if frames.has(g.race.ticks):await shoot(frames[g.race.ticks])
  if g.race.ticks==1880:
   g.pause()
   await shoot("11-pause")
   g.command("resume")
 await shoot("12-delivery")
 g.start_game();g.muted=true
 for i in 245:g.run_frame(0)
 await shoot("13-collision")
 for i in 68:g.run_frame(0)
 await shoot("14-ghost")
 while g.state!=g.END:g.run_frame(0)
 await shoot("15-late")
 root.size=Vector2i(960,540)
 g.start_game(2);g.muted=true
 for i in 338:g.run_frame(Driver.decide(g.race))
 await shoot("16-practice")
 quit()
