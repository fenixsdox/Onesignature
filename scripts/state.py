import json,sys
stage,status,note=sys.argv[1:]
tasks=json.load(open('TASKS.json'))
for t in tasks:
 if t['id']==stage:t.update(status=status,evidence=note)
open('TASKS.json','w').write(json.dumps(tasks,ensure_ascii=False,indent=2)+'\n')
open('PROJECT_STATE.md','w').write('# One Signature · V2\n\n'+'\n'.join('- '+t['id']+' · '+t['status']+' · '+t.get('evidence',t['task']) for t in tasks)+'\n')
