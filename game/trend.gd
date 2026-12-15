extends Control
var series=[]
var start_day=1
var face:Font
func _draw():
 var left=93.0
 var right=size.x-24
 var low=series.min()
 var high=series.max()
 var span=maxf(high-low,0.01)
 for i in 3:
  var y=21+48*i
  draw_line(Vector2(left,y),Vector2(right,y),Color("385758"),1)
  draw_string(face,Vector2(0,y+6),("%.2f"%(high-span*i/2)).replace(".",","),HORIZONTAL_ALIGNMENT_LEFT,91,16,Color("d4dacf"))
 var pts=PackedVector2Array()
 for i in series.size():
  pts.append(Vector2(lerpf(left,right,float(i)/(series.size()-1)),21+96*(high-series[i])/span))
 draw_polyline(pts,Color("76d3b2"),3,true)
 draw_circle(pts[-1],5,Color("ebc287"))
 draw_string(face,Vector2(left,145),"День "+str(start_day),0,-1,16,Color("d4dacf"))
 draw_string(face,Vector2(right-100,145),"День "+str(start_day+series.size()-1),2,100,16,Color("d4dacf"))
