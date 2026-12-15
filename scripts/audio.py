import wave,math,random,struct
r=random.Random(822)
for name,length in [('paper',.34),('pen',.44),('click',.08),('phone',.5),('room',5)]:
 with wave.open('assets/'+name+'.wav','wb') as f:
  f.setparams((1,2,22050,0,'NONE',''))
  y=0
  b=bytearray()
  for i in range(round(22050*length)):
   t=i/22050
   n=r.uniform(-1,1)
   y=.96*y+.04*n
   s=lambda hz:math.sin(math.tau*hz*t)
   a={'paper':(n-y)*(.2+.15*s(9)+.1*s(21)),'pen':n*.14*(.6+.4*s(10))+.04*s(1140+12*s(6)),'click':(.6*s(610)+n*.16)*math.exp(-68*t),'phone':.15*(s(660)+s(880))*(.5+.5*s(15)),'room':.009*s(60)+.035*y}[name]
   b.extend(struct.pack('<h',int(a*min(1,t*120,(length-t)*70)*26000)))
  f.writeframes(b)
