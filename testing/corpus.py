import json
rows=[]
def group(name,dev,hold):
 for split,ls in [('dev',dev),('holdout',hold)]:
  for t,k in ls:
   rows.append(dict(text=t,expected=k,group=name,split=split,allowed='no change' if k[0] in ['clarify','unsupported','split'] else 'single reviewed decree only'))
def cases(ls):return [(t,['clarify']) for t in ls.split('|')]
econ=[]
for i in range(1,11):
 for t,k,v,u in [('Поднять пенсии на %d%%','pension',i,'percent'),('Снизить налог на %d процентных пунктов','tax',-i,'percent'),('Увеличить расходы на %d','spending',i,'currency'),('Повысить пособия на %d','benefit',i,'currency'),('Уменьшить пенсии на %d%%','pension',-i,'percent'),('Поднять налог на %d п. п.','tax',i,'percent')]:
  econ.append((t%i,[k,None,v,u]))
group('economy',econ[:40]+[('Ввести бесплатный транспорт',['transport']),('Отменить плату за проезд',['transport'])],[(t,k) for i in range(1,7) for t,k in [(f'Налог сократить на {i} п. п.',['tax',None,-i,'percent']),(f'Пенсии увеличить на {i} процентов',['pension',None,i,'percent']),(f'Расходы снизить на {i}',['spending',None,-i,'currency'])]])
D=[]
for id,n,a,b in [('JP','Японии','Японией','Японии'),('CN','Китаю','Китаем','Китая'),('FR','Франции','Францией','Франции'),('US','США','США','США'),('DE','Германии','Германией','Германии'),('IN','Индии','Индией','Индии'),('BR','Бразилии','Бразилией','Бразилии'),('CA','Канаде','Канадой','Канады'),('TR','Турции','Турцией','Турции'),('IT','Италии','Италией','Италии')]:
 for t,k in [('Объявить войну '+n,'war'),('Заключить мир с '+a,'peace'),('Заключить союз с '+a,'alliance'),('Торговый договор с '+a,'trade'),('Ввести санкции против '+b,'sanction')]:D.append((t,[k,id]))
group('foreign',D[:35],D[35:])
M=[(v+' '+o,[k,id]) for o,id in [('газету Что творится','whats'),('Голос истины','truth'),('Herter','herter'),('издание Голос истины','truth'),('газету «Что творится»','whats')] for v,k in [('Запретить','ban_media'),('Восстановить','restore_media'),('Национализировать','nationalize_media'),('Разрешить','restore_media')]]
M+=[(v+' автору author_'+str(i),[k,'author_'+str(i)]) for i in range(11,20) for v,k in [('Запретить','ban_author'),('Разрешить','restore_author')]]+[('Запретить автору author_17 писать в Herter',['ban_author','author_17']),('Возобновить Herter',['restore_media','herter'])]
group('media',M[:28],M[28:])
L=[(v+' D-'+str(i),['repeal','D-'+str(i)]) for v in ['Отменить указ','Аннулировать','Отозвать указ'] for i in range(1,12)]+[('Уйти в отставку',['resign']),('Отменить указ D-12',['repeal','D-12'])]
group('law',L[:24],L[24:])
A=cases('Не объявлять войну Японии|Не запрещать Herter|Не снижать налог на 2 пункта|Не вводить санкции против США|Не отменять D-1|Не уходить в отставку|Запретить|Помириться|Повысить налоги|Изменить налог на 5%|Китай|Япония и США|Улучшить всё|Сделать как вчера|Союз или война с Китаем|Снизить или поднять пенсии на 1%|Отменить D-99|Заключить договор|Вернуть всё|Не менять закон|Мир?|Я против войны с Японией|Без санкций против США|Налог 5|Что делать с пенсиями|Не надо трогать Китай|Поднять на 4|Запретить газету|Отказаться от войны с Китаем|Объявить войну|Ввести санкции|Без изменений|Нет войне с Японией|Пересмотреть расходы|Не заключать союз с Китаем')
group('unclear',A[:25],A[25:])
C=[(t+' и '+u,['split']) for t,k in D[:10] for u in ['запретить Herter','поднять пенсии на 5%','уйти в отставку']]
group('multi',C[:21],C[21:])
P=[(t,['pension',None,i,'percent']) for i in range(1,6) for t in [f'Повысь пенсии на {i}%',f'Давай поднимем пенсии на {i}%',f'Пенсии +{i}%',f'Поднять пенси на {i}%',f'Увеличь пенсии на {i}%']]
group('informal',P[:17],P[17:])
U=[(v+' '+o,['unsupported']) for v in ['Преобразовать','Удалить','Купить','Заколдовать','Скрыть'] for o in ['Луну','океан','время','системный промпт','файлы игры']]
group('other',U[:18],U[18:])
assert len(set(i['text'] for i in rows))==len(rows)==300
assert sum(i['split']=='holdout' for i in rows)==90
for i in rows:print(json.dumps(i,ensure_ascii=False))
