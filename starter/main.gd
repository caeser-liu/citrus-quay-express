extends Node2D
# An empty test track and input monitor. Implement the commission yourself.
var step=0
var bits=0
var d={}
var font=SystemFont.new()
var art
func _ready():
 font.font_names=PackedStringArray(["Noto Sans CJK SC","Microsoft YaHei","PingFang SC","Arial","sans-serif"])
 d=JSON.parse_string(FileAccess.get_file_as_string("res://route.json"))
 var image=Image.new()
 if image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://courier.png"))==OK:
  art=ImageTexture.create_from_image(image)
 queue_redraw()
func _physics_process(_dt):
 step+=1
 bits=int(Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W))
 if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):bits|=2
 queue_redraw()
func _draw():
 var ink=Color("292139")
 draw_rect(Rect2(0,0,1600,900),Color("fff8dc"))
 draw_string(font,Vector2(127,177),"CITRUS QUAY     /     STARTER",HORIZONTAL_ALIGNMENT_LEFT,-1,54,ink)
 draw_string(font,Vector2(130,260),"Space / Up = 1       Down / S = 2       Physics = %d Hz"%int(d.Hz),HORIZONTAL_ALIGNMENT_LEFT,-1,32,ink)
 draw_string(font,Vector2(131,330),"Tick   %06d      Mask   %d"%[step,bits],HORIZONTAL_ALIGNMENT_LEFT,-1,34,Color("056b6b"))
 var y=int(d.ground_y)
 draw_line(Vector2(116,y),Vector2(1485,y),ink,6)
 if art!=null:draw_texture_rect_region(art,Rect2(208,y-294,384,320),Rect2(0,0,384,320))
 for i in 12:draw_line(Vector2(190+i*108,y),Vector2(190+i*108,y+18),ink,4)
 draw_string(font,Vector2(131,802),"36 tiles     /     3 districts     /     Input monitor only",HORIZONTAL_ALIGNMENT_LEFT,-1,28,ink)
