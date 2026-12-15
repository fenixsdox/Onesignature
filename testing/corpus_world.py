import random,json
r=random.Random(826014)
objects='библиотеки|причалы|детские площадки|пляжи|музеи|рынки|пекарни|сады|читальные залы|фонтаны|школы|поликлиники|катки|общежития|архивы|мастерские|приюты|ярмарки|вокзалы|столовые|дворцы культуры|кружки|обсерватории|прачечные|кофейни|лавки|скверы|фермы|спортзалы|гостиницы'.split('|')
data=[]
for group in range(10):
 r.shuffle(objects)
 for j,o in enumerate(objects):
  a,b=r.sample(['по средам','в малых городах','для студентов','после заката','у моря','в столице','в сёлах','в выходные','по праздникам','в горных районах'],2)
  text=[r.choice(['Открыть','Финансировать','Модернизировать','Проверять'])+' '+o+' '+a,r.choice(['Обязать украшать','Разрешить раскрашивать','Украсить'])+' '+o+' '+b+' '+r.choice(['портретами улиток','стихами','гирляндами из бумаги','макетами планет']),r.choice(['Улучшить это','Сделать так','Вернуть прежний порядок'])+' '+a+' '+b+' с '+str(j+1)+' дня','Превратить '+o+' в '+r.choice(['машины вечного движения','настоящие звёзды','порталы в прошлое'])+' '+a,''.join(r.choices('бвгджзклмнпрстфхцчшщъь',k=14)),'Открить '+o+' '+a,'Не сносить '+o+' '+a,'Сохранить '+o+' и провести аудит '+a,'Продлить указ D-'+str(j+1)+' на '+str(r.randint(2,60))+' дней','Вопреки D-'+str(j+1)+' закрыть '+o+' '+b][group]
  data.append(dict(group=['ordinary','unusual','ambiguous','impossible','noise','typos','negative','compound','reference','conflict'][group],country=['RU','CN','US','DE'][(j+group)%4],text=text,split='sealed' if j>=21 else 'dev'))
assert len(set(i['text'] for i in data))==300
r.shuffle(data)
for row in sorted(data,key=lambda x:x['split'],reverse=True):print(json.dumps(row,ensure_ascii=False))
