extends Node2D
# Rendering never advances the race; tapes are valid on every monitor refresh rate.
const Course=preload("res://course.gd")
const Pilot=preload("res://pilot.gd")
const INK=Color("272039")
const PAPER=Color("fff5d8")
const AQUA=Color("006f70")
const CREAM=Color("fffbea")
const FADE=Color("675254")
const SUN=Color("ffbf45")
const RED=Color("cc3a2d")
const WHITE=Color.WHITE
const TITLE=0
const READY=1
const RACE=2
const PAUSE=3
const END=4
const GUIDE=5
var state=TITLE
var resume_state=TITLE
var race=Course.new()
var ghost=null
var best=0
var best_stamps=0
var best_tape=PackedByteArray()
var best_splits=[]
var replay_tape=PackedByteArray()
var replay=false
var show_rival=true
var muted=false
var clock=0
var counter=0
var new_record=false
var level=-1
var pic={}
var regular=SystemFont.new()
var bold=SystemFont.new()
var latin=SystemFont.new()
var panels={}
var hot=""
var view_offset=0.0
var effects=[]
var archival=false
var camera=0.0
var record_error=false
func init_drawing():
 regular.font_names=PackedStringArray(["Noto Sans CJK SC","Microsoft YaHei","PingFang SC","WenQuanYi Zen Hei","Source Han Sans SC","Arial Unicode MS","sans-serif"])
 bold.font_names=regular.font_names
 bold.font_weight=800
 latin.font_names=PackedStringArray(["DejaVu Sans","Arial","Noto Sans","sans-serif"])
 latin.font_weight=800
 for key in ["harbour","quay","objects","courier"]:
  var im=Image.new()
  var r=im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/"+key+".png"))
  assert(r==OK and not im.is_empty(),key)
  im.fix_alpha_edges()
  im.generate_mipmaps()
  var tex=ImageTexture.create_from_image(im)
  pic[key]=tex
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
func showtime(t:int)->String:
 var v=roundi(t*100.0/60.0)
 return "%02d:%02d.%02d"%[v/6000,(v/100)%60,v%100]
func caption(t:String,x:float,y:float,size:int,col:Color=INK,weight:int=0,align:float=0.0,span:float=0.0):
 var type=regular if weight==0 else (bold if weight==1 else latin)
 var measure=type.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 if span>0 and measure>span:
  size=maxi(9,floori(size*span/measure))
  measure=type.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 draw_string(type,Vector2(round(x-measure*align),round(y)),t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
func middle(t:String,x:float,y:float,size:int,col:Color=INK,weight:int=1,span:float=0.0):
 caption(t,x,y,size,col,weight,0.5,span)
func line(x:float,y:float,x2:float,y2:float,col:Color,width2:float=3):
 draw_line(Vector2(x,y),Vector2(x2,y2),col,width2,true)
func rect(x:float,y:float,w:float,h:float,fill:Color):
 draw_rect(Rect2(x,y,w,h),fill)
func disk(x:float,y:float,r:float,fill:Color):
 draw_circle(Vector2(x,y),r,fill,true,-1,true)
func orb(x:float,y:float,w:float,h:float,col:Color):
 draw_set_transform(Vector2(x,y),0,Vector2(w,h))
 draw_circle(Vector2.ZERO,1.0,col,true,-1,true)
 draw_set_transform(Vector2.ZERO)
func card(x:float,y:float,w:float,h:float,col:Color,r:int=18,border:int=0,edge:Color=INK):
 var id=str(col)+str(r)+"-"+str(border)+str(edge)
 if not panels.has(id):
  var b=StyleBoxFlat.new()
  b.bg_color=col
  b.set_corner_radius_all(r)
  b.set_border_width_all(border)
  b.corner_detail=9
  b.border_color=edge
  panels[id]=b
 draw_style_box(panels[id],Rect2(x,y,w,h))
func tag(t:String,x:float,y:float,w:float,col:Color=AQUA,txt:Color=PAPER,sz:int=24):
 card(x,y,w,46,col,21)
 middle(t,x+w*.5,y+32,sz,txt,1,w-18)
func art(i:int,x:float,y:float,scale2:float=1.0,color:Color=WHITE,ang:float=0.0):
 draw_set_transform(Vector2(x,y),ang,Vector2.ONE*scale2)
 draw_texture_rect_region(pic.objects,Rect2(-192,-472,384,512),Rect2(i%6*384,i/6*512,384,512),color)
 draw_set_transform(Vector2.ZERO)
func hero(i:int,x:float,y:float,scale2:float=1.0,color:Color=WHITE,ang:float=0.0):
 draw_set_transform(Vector2(x,y),ang,Vector2.ONE*scale2)
 draw_texture_rect_region(pic.courier,Rect2(-192,-294,384,320),Rect2(i%8*384,i/8*320,384,320),color)
 draw_set_transform(Vector2.ZERO)
func star(x:float,y:float,r:float,col:Color):
 var pts=PackedVector2Array()
 for i in 8:
  pts.append(Vector2(x,y)+Vector2.from_angle(i*PI/4.0)*(r if i%2==0 else r*.32))
 draw_colored_polygon(pts,col)
func match_tile(i:int):
 var kind=race.code(i)
 var left=i*race.width-camera
 var a=race.ground(i*race.width)+view_offset
 var yp=a-(270 if kind=="U" else 176)
 var row=0 if kind=="U" else (2 if kind=="D" else 1)
 if kind=="G":
  var hw=int(race.d.half_gap)
  var r=480-hw
  art(10,left+475+sin(clock*.042)*12,842+6*sin(clock*.083),.91)
  rect(left+r,a+10,2*hw,620,Color("2b9fba56"))
  for j in 9:
   line(left+r+7+j*31,860+10*cos(clock*.07+j),left+r+28+j*31,860+10*cos(clock*.07+j),CREAM,4)
  for u in [0,480+hw]:
   draw_texture_rect_region(pic.quay,Rect2(left+u,yp,r,520),Rect2(u,row*520,r,520))
  for u in [r,480+hw]:
   line(left+u,a,left+u,915,INK,5)
   card(left+u-11,a-2,22,42,RED,5,3)
 else:
  draw_texture_rect_region(pic.quay,Rect2(left,yp,960.6,520),Rect2(0,row*520,960,520))
 if kind in ["G","C","H"]:
  var pos=race.centre(i)-camera-250
  card(pos-85,a+6,170,33,AQUA if kind!="H" else RED,6,2)
  for u in [-42,0,42]:
   line(pos+u-9,a+26,pos+u,a+17,PAPER,5)
   line(pos+u,a+17,pos+u+9,a+26,PAPER,5)
 if kind=="S":
  var pos=race.centre(i)-camera-240
  card(pos-85,a+6,170,32,INK,6)
  for u in [pos-48,pos,pos+48]:
   line(u-10,a+16,u,a+26,SUN,5);line(u,a+26,u+10,a+16,SUN,5)
func pennants(x:float,y:float,wide:float):
 for m in [0,1]:
  var z=x+m*wide
  line(z,y,z,690,Color("ad6045"),9)
  disk(z,y,11,INK);disk(z,y,8,SUN)
 var last=Vector2(x,y)
 for j in range(1,19):
  var f=j/18.0
  var v=Vector2(x+wide*f,y+209*f*(1-f))
  draw_line(last,v,Color("915746"),3,true)
  if j<18:
   var tri=PackedVector2Array([v+Vector2(-16,0),v+Vector2(14,0),v+Vector2(10+sin(clock*.111+j)*7,39)])
   draw_colored_polygon(tri,[AQUA,RED,PAPER,SUN][j%4])
  last=v
func bay():
 var t=clock
 draw_texture(pic.harbour,Vector2(-clampf(camera*.019,0,690),-9))
 for k in 4:
  var px=fposmod(k*431.0-camera*.04+t*.88,1920)-160
  art(16+abs(int(t/6.0+k)%6-3),px,278+k*10+cos(t*.031+k)*18,.72)
 for j in range(0,10):
  var x=j*387-fposmod(camera*.36,3870)
  if x<-370:x+=3870
  if x>1900:continue
  art(12+(j&1),x,726,.9+fposmod(j*.412,.34),Color("ffffffc2"))
 if state not in [TITLE,GUIDE]:
  if race.x>7900:
   for i in 3:
    var y=551+sin(clock*.026+i)*12
    art(10,fposmod(1902-227*i-clock*.37-camera*.12,2350)-240,y,.42+.1*i,Color("ffffffd9"))
  if race.x>18600:
   var tx=1660-(camera-18200)*.079
   line(tx-85,589,tx-33,227,Color("c24830"),6)
   draw_colored_polygon(PackedVector2Array([Vector2(tx-81,611),Vector2(tx-32,228),Vector2(tx+34,228),Vector2(tx+80,611)]),Color("fff1bb"))
   for j in 3:
    var ay=266+j*113
    var w=37+j*14
    draw_colored_polygon(PackedVector2Array([Vector2(tx-w,ay),Vector2(tx+w,ay),Vector2(tx+w+6,ay+54),Vector2(tx-w-6,ay+54)]),Color("df603a"))
   card(tx-49,171,98,65,AQUA,12)
   card(tx-36,180,72,37,SUN,8)
   line(tx,182,tx,215,INK,5)
   card(tx-62,226,124,19,RED,6)
   var top=Vector2(tx,199)
   var beam=Vector2.from_angle(-1.75+sin(clock*.012)*1.72)
   draw_colored_polygon(PackedVector2Array([top,top+beam.rotated(-.092)*1420,top+beam.rotated(.092)*1420]),Color("fffda35c"))
 if race.sector()>0 and state!=TITLE:
  var progress=race.x/float(race.finish)
  rect(0,0,1600,900,Color(1,.52,.32,.23*smoothstep(.38,.9,progress)))
 var k0=floori((camera-360)/1280)
 for k in range(k0,k0+4):
  var x=k*1280-camera
  if (k&1)==0:pennants(x+65,165,1160)
  art([0,1,2,3][posmod(k,4)],x+170,705,1.11,Color("fffaefff"))
  art([3,0,1,2][posmod(k,4)],x+959,720,.96,Color("fffaeff2"))
  art(0,x+1165,702,.74,Color("ffefd2eb"))
 rect(0,135,1600,760,Color("fff5de52"))
func hazards(i:int):
 var kind=race.code(i)
 var world=race.centre(i)
 var a=race.ground(world)+view_offset
 var x=world-camera
 if kind=="C":art(5,x,a)
 if kind=="S":art(7 if race.cleared.has(i) else 6,x,a)
 if kind=="." and i!=0:art(4,x-90,a,.92)
 if kind in ["G","C","H","S"] and not race.got.has(i):
  if kind!="S":
   var y=a-331+6*cos(clock*.119+i)
   art(11,x,y+54,.73)
   star(x-36+10*sin(clock*.19),y-37,8,PAPER)
  else:art(11,x,a-4,.50)
 if kind=="H":tag("加盖一枚",x-82,a-440,164,RED,PAPER,21)
 if (i+1)%12==0 and i>=0 and i<race.tiles.length():
  var tx=x+480
  if (i+1)*race.width==race.end:art(23,tx,a,1.02)
  art(9 if race.x>=(i+1)*race.width else 8,tx+96,a,.74)
func paint_runner(actor,other:bool=false):
 var z=actor.x
 var x=z-camera
 if x< -150 or x>1735:return
 var y=race.ground(z)+view_offset
 var base=y
 var turn=atan((race.ground(z+4)-race.ground(z-4))/8)
 var gap=race.code(z/race.width)=="G" and abs(z-race.centre(z/race.width))<int(race.d.half_gap)
 if not gap and not other:orb(x-10,base+2,127 if actor.slide>4 else 87,12,Color("63283b40"))
 y-=actor.lift
 if actor.freeze>0:
  var t=1-actor.freeze/float(actor.d.stagger_ticks)
  y+=142*t if gap else -65*sin(PI*t)
  x-=71*t
  turn-=.35*sin(t*PI)
 var dx=abs(actor.x-race.x)
 if other and dx<60:return
 var tone=Color(.71,.91,1,.46) if other else WHITE
 if actor.boost>0 and not other:
  for j in 4:
   var ox=120+(actor.ticks*9+j*79)%122
   var yy=y-(15+j*39)*(.31 if actor.slide>0 else 1.0)
   line(x-ox-54,yy,x-ox,yy,PAPER,6)
   star(x-ox,yy,9,SUN)
 if actor.freeze>0 and actor.freeze%6<2:tone.a=.47
 hero(actor.frame(),x,y,1.0,tone,turn)
 if other:
  if y>=570 and x>92 and x<1508 and race.freeze==0 and dx>192:tag("个人纪录",x-66,y-289,132,INK,PAPER,20)
 elif actor.freeze>0:
  for j in 3:star(x+cos(j*TAU/3+clock*.176)*83,y-220+sin(j*TAU/3+clock*.176)*22,14,SUN)
 elif actor.lift==0 and actor.ticks>0:
  for i in 5:
   var u=fposmod(actor.ticks+i*4,21)/21.0
   disk(x-79-u*88,y-9-29*sin(PI*u),11*sin(PI*u),Color(1,.96,.77,.76))
func panorama():
 view_offset=clampf((700.0-race.ground(race.x))*.76,0.0,72.0)
 bay()
 var k=floori(camera/960)-1
 for i in range(k,k+5):match_tile(i)
 for i in range(k,k+5):hazards(i)
 if show_rival and ghost!=null and ghost.status==0 and not replay:paint_runner(ghost,true)
 paint_runner(race)
 for i in 2:
  var u=fposmod(-camera*1.22+i*1359,2718)-316
  art(14,u,1017+26*cos(clock*.031+i),1.04)
 for e in effects:
  var t=(race.ticks-e[0])/35.0
  if t>1.0 or t<0:continue
  var y=e[2]+view_offset-325*t+180*t*t
  for i in 7:
   var v=Vector2.from_angle(i*TAU/7)*t*176
   star(e[1]-camera+v.x,y+v.y,18*(1.0-t),PAPER if i%2 else SUN)
func stamp_panel(x:float,y:float,w:float,h:float):
 card(x+7,y+12,w,h,Color("3d20396b"),35)
 card(x,y,w,h,PAPER,35,6,INK)
 card(x+16,y+16,w-32,h-32,Color.TRANSPARENT,20,2,Color("d99862"))
 for i in range(0,int(w-110),48):
  var col=RED if (i/48)%2==0 else AQUA
  line(x+50+i,y+22,x+35+i,y+37,col,13)
  line(x+w-44-i,y+h-37,x+w-59-i,y+h-22,col,13)
func button(key:String,txt:String,x:float,y:float,w:float,h:float,primary:bool=false):
 var fill=RED if primary else CREAM
 var ink=PAPER if primary else INK
 if hot==key:
  fill=SUN
  ink=INK
 card(x,y+6,w,h,INK,16,3)
 card(x,y,w,h,fill,16,4)
 middle(txt,x+w*.5,y+h*.5+11,32,ink,1,w-25)
func menu():
 view_offset=0.0
 var t=clock
 camera=0
 bay()
 for j in range(-1,3):match_tile(j)
 art(9,1443,700,1.1)
 var yy=694+sin(t*.08)*4
 orb(1103,697,191,23,Color("872d423a"))
 hero(64+([0,1,2,3,2,1,0,0][(t/10)%8] if (t/80)%2==0 else 7),1109,yy,2.01)
 art(21,1365+22*sin(t*.035),206+23*sin(t*.048),1.43,WHITE,-.18+.056*sin(t*.075))
 star(1226,159,22,PAPER);star(1280,105,15,SUN)
 art(14,924,974,1.33);art(14,1461,959,1.26)
 stamp_panel(94,66,704,770)
 caption("POST   /   03",153,165,30,AQUA,2)
 caption("CITRUS QUAY",740,165,28,AQUA,2,1)
 line(154,193,740,193,INK,3)
 middle("橘 港 快 邮",448,330,117,INK,1,571)
 middle("赶在末班船前，把信送过三个街区。",446,399,30,FADE,0,570)
 button("start","出 发    ↵",155,454,584,82,true)
 button("how","玩法   H",155,565,278,67)
 button("replay","看示范   V",460,565,279,67)
 middle("按 1 / 2 / 3 分段练习    ·    M "+("打开声音" if muted else "静音"),448,698,25,FADE,0,563)
 line(154,723,740,723,Color("d99862"),2)
 var s1="个人纪录   "+showtime(best)+"   ·   %d 枚邮戳"%best_stamps if best>0 else "首次挑战   ·   限时 75 秒   ·   24 枚邮戳"
 middle(s1,449,773,25,AQUA,1,570)
 if record_error:tag("存档未写入，本次仍可游玩",1168,786,391,INK)
func handbook():
 rect(0,0,1600,900,Color("211f3e77"))
 stamp_panel(108,52,1384,796)
 caption("邮 差 手 册",179,162,52,INK,1)
 caption("01—03    /    路线与计时",1420,156,28,AQUA,1,1)
 line(177,190,1423,190,INK,3)
 var cols=[389,802,1212]
 for j in 3:
  var x0=cols[j]
  orb(x0,409,90,9,Color("f6cf94"))
  hero([4,32,44][j],x0,406-(26 if j==1 else 0),.72)
  middle(["自动滚动","空格 / ↑ 跳跃","按住 ↓ / S"][j],x0,471,33,AQUA)
  middle(["三枚连续盖戳就能加速","看准青色箭头，越箱跨海","在黑箭头处提前压扁"][j],x0,522,25,INK,0,368)
  middle(["漏戳或碰撞会断连","红箭头是可选高戳","过闸就松手，久压会减速"][j],x0,561,25,FADE,0,373)
 line(177,601,1423,601,Color("d99862"),2)
 middle("撞到障碍会退回安全处，计时继续。正式赛在 75 秒内抵达即通过。",801,656,27,INK,1)
 middle("金章需零失误、至少 22 枚且不超过 55.33 秒。按 G 切换个人影子。",801,699,25,FADE,0)
 button("back","返回   Esc",440,734,329,62)
 button("start","出发   Enter",831,734,329,62,true)
func hud():
 var active=race.status==0
 var sprint=race.boost>0
 var tint=RED if not race.training and race.limit-race.ticks<720 else INK
 card(35,27,1530,101,PAPER,24,5,INK)
 var state_label=("示范" if not archival else "回放") if replay else ("练习" if race.training else "正式")
 tag(state_label,61,54,96,RED if replay else AQUA)
 var sec=race.sector()
 caption("%02d "%(sec+1)+race.segments[sec].district,179,93,37,INK,1,0,224)
 var base=437
 var pace=(race.x-race.start)/float(race.end-race.start)
 card(base,69,558,18,Color("e5c59e"),9)
 if pace>.018:card(base,69,ceil(558*pace),18,AQUA,8)
 if not race.training:
  for t in [1,2]:disk(base+186*t,78,10,INK)
 if ghost!=null and show_rival and not replay:
  var bench=base+558.0*ghost.x/race.finish
  disk(bench,78,16,INK);disk(bench,78,11,PAPER)
 disk(base+558*pace,78,17,INK)
 disk(base+558*pace,78,12,SUN if sprint else RED)
 line(1030,42,1030,111,Color("d99862"),2)
 art(11,1080,105,.427)
 caption(str(race.stamps)+"/"+str(race.max_stamps),1126,90,32,INK,2)
 for m in 3:disk(1137+m*31,106,6,RED if race.streak>m else Color("cbb496"))
 line(1253,42,1253,111,Color("d99862"),2)
 caption(showtime(race.ticks),1526,95,47,tint,2,1,252)
 if state==READY:
  tag("第 %d 段练习，无时间限制"%(level+1) if level>=0 else "抵达白帆角  ·  限时 75 秒",800-211,301,422,INK,PAPER,26)
  disk(800,450,85,INK)
  disk(800,450,77,SUN)
  middle(str(1+int(max(0,counter-1))/30),800,484,94,INK,2)
 if active and state!=PAUSE:
  var elapsed=race.ticks-race.last_event
  if race.freeze>0:tag(race.hint,588,188,424,RED,PAPER,29)
  elif sprint:tag("顺风   %0.1f 秒"%(race.boost/60.0),677,163,246,RED,PAPER,27)
  elif race.signal_kind=="split" and elapsed<77:tag("已用时   "+showtime(race.splits[-1]),629,163,342)
  elif race.signal_kind=="stamp" and elapsed<24:
   tag("+1",1085,139,109,AQUA,PAPER,29)
  if replay:
   tag("按键回放   ·   Q 返回",62,798,319,INK)
  else:
   tag("空格  跳跃     ↓  压扁",49,805,314,INK)
   tag("P  暂停     R  重来",1295,805,254,INK)
   var idx=int(race.x/race.width)
   if race.centre(idx)-race.x< -153:idx+=1
   var kind=race.code(idx)
   var dx=race.centre(idx)-race.x
   if kind in ["C","S","G","H"] and dx>0 and dx<901 and race.lift==0 and race.freeze==0:
    var good=dx<291 and dx>172
    var tip="按住  ↓" if kind=="S" else ("可选起跳" if kind=="H" else "空格  ↑")
    if race.slide>0 and kind=="S":tip="保持压扁"
    tag(tip,700,805,200,SUN if good else INK,INK if good else PAPER,26)
  if muted:tag("静音",1444,156,108,INK)
 if best>0 and ghost!=null and show_rival and not replay:
  var ahead=race.x-ghost.x
  var msg="与影子并列" if abs(ahead)<60 else ("领先 " if ahead>0 else "落后 ")+str(roundi(abs(ahead)/10.0))+" 米"
  tag(msg,44,151,212,AQUA if ahead>=0 else INK)
func modal():
 rect(0,0,1600,900,Color("1c142b89"))
 if state==PAUSE:
  stamp_panel(445,143,710,614)
  middle("歇一小会儿",800,277,56)
  middle("时钟、邮差和影子一同暂停。",800,338,29,FADE,0)
  button("resume","继续   P",530,389,540,75,true)
  button("retry","重来   R",530,492,257,66)
  button("home","回港   Q",814,492,256,66)
  middle(("M  打开声音" if muted else "M  静音")+"    ·    G  "+("隐藏" if show_rival else "显示")+"影子",800,636,26,AQUA)
  return
 var won=race.status==1
 var stamp=RED if not won else AQUA
 stamp_panel(289,74,1022,752)
 var kind=("示范回放" if not archival else "个人回放") if replay else ("练习结束" if race.training else "竞速成绩")
 tag(kind,377,154,196,stamp)
 caption(race.grade(),1219,194,49,stamp,1,1)
 middle("准时送达！" if won else "没赶上末班船",800,298,65,INK)
 middle(showtime(race.ticks),800,404,92,stamp,2)
 middle("邮戳  %d / %d      ·      失误  %d      ·      进度  %d%%"%[race.stamps,race.max_stamps,race.hits,floori(100.0*(race.x-race.start)/(race.end-race.start))],800,462,32,INK)
 line(373,495,1227,495,Color("d99862"),2)
 var splits=PackedStringArray()
 for i in race.splits.size():splits.append("第 %d 段   "%(level+1 if level>=0 else i+1)+showtime(race.splits[i]-(race.splits[i-1] if i>0 else 0)))
 middle("      ".join(splits) if not splits.is_empty() else "按 1 / 2 / 3 可在主菜单分段练习",800,550,27,FADE,0,830)
 var msg="M  声音      ·      R  再看本次回放" if replay else "G  切换个人最佳影子"
 if race.training:msg="练习不计入纪录，可按 R 再跑本段。"
 elif new_record:msg="个人纪录已刷新   ·   下次竞速可以追上自己的影子"
 if record_error:msg="未能写入本地存档，当前成绩保留在本次会话。"
 middle(msg,800,623,28,stamp)
 button("retry","再跑   R" if not replay else "再看   R",375,684,254,69,true)
 button("watch","看本局   V" if not replay else "出发   ↵",672,684,255,69)
 button("home","回港   Q",971,684,255,69)
func _draw():
 if pic.is_empty():return
 if state==TITLE or state==GUIDE:
  menu()
  if state==GUIDE:handbook()
  return
 panorama()
 hud()
 if state in [END,PAUSE]:modal()
