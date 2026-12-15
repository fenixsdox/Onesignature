"""Separate eval fixture, generated after locking A. No import from game code."""
import random,json
from pathlib import Path
r=random.Random(479231)
sets=['сеть пешеходных маршрутов','центр семейной помощи','службу переводчиков','инспекцию на вокзале','лабораторию экологии','школу верховой езды','антарктическую станцию','городскую клинику','линию электропередачи','программу поддержки волонтёров','студию анимации','помощь безработным','общественную столовую','фабрику тканей','ремонтную мастерскую','станцию спасателей','почтовую службу','морскую академию','картинную галерею','поисковую экспедицию','биржу труда','спортивную базу','службу защиты животных','студенческую стипендию','систему переработки отходов','ферму на крыше','канатную дорогу','плавучую сцену','жилую коммуну','службу эвакуации']
rows=[]
for j,m in enumerate(sets):
 a=r.choice(['для жителей столицы','для соседних районов','в этом году','в конце лета','через полгода','с января','по пятницам'])
 for group,law in zip('ordinary unusual ambiguous impossible noise typos negative compound reference conflict'.split(),[
 r.choice(['Профинансировать ','Организовать ','Поддержать '])+m+' '+a,
 'Включить '+m+' в ежегодный фестиваль '+r.choice(['облаков','говорящих шляп','смеха','бумажных журавлей','звуков дождя']),
 r.choice(['Уточнить его параметры','Применить это','Оставить всё по-старому'])+f' с {j+1} числа',
 'Переместить '+m+' на поверхность Солнца без оборудования',
 ''.join(r.choices('zxqtghjvбчщьъдвгкнр',k=14)) if j%2 else ''.join(r.choices('йцукенгшщзхъфывапролджэячсмитьбю',k=22)),
 'Профинансирвать '+m+' '+a,
 'Не закрывать '+m+' '+a,
 'Сохранить '+m+' и выделить '+str(j+1)+' млн на персонал',
 'Добавить в D-'+str(j+1)+' гарантии для жителей',
 'Отменить D-'+str(j+1)+' и ликвидировать '+m]):
  rows.append(dict(group=group,text=law,country=r.choice(['RU','CN','US','DE']),split='holdout' if j>=21 else 'dev'))
r.shuffle(rows)
assert len(set(x['text'] for x in rows))==300
a=json.load(open('ai/contracts.json'))['A']
with open('testing/v4.jsonl','w') as f,open('.deps/v4.in','w') as b:
 print(a['system'],a['grammar'].replace('\n','~'),sep='\n',file=b)
 for x in rows:
  print(json.dumps(x,ensure_ascii=False),file=f)
  print(json.dumps({'country':x['country'],'law':x['text']},ensure_ascii=False,separators=(',',':')),file=b)
