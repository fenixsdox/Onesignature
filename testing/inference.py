import json,subprocess,resource,sys
cases=json.load(open('testing/AI_TEST_CASES.json'))
ctx='Directory: Голос истины=truth, Что творится=whats, Herter=herter, author_17, Китай=CN, D-12. Decree: '
p=subprocess.Popen(['.deps/analyze','.deps/Qwen3-0.6B-Q4_K_M.gguf',sys.argv[1]],stdin=-1,stdout=-1,text=True)
for c in cases:
 grammar=open("ai/actions.gbnf").read().split("outlet ::=")[0]+'outlet ::= "truth" | "whats" | "herter"\nauthor ::= "author_17"\ncountry ::= "CN"\nlaw ::= "D-12"\n'
 for label,key in [("что творится","whats"),("голос истины","truth"),("herter","herter")]:
  if label in c["input"].lower():grammar=grammar.replace('"truth" | "whats" | "herter"',json.dumps(key))
 print(ctx+json.dumps(c["input"],ensure_ascii=False)+"\t"+grammar.replace("\n","~"),file=p.stdin,flush=True)
 line=p.stdout.readline().strip()
 if not line:break
 try:
  a=json.loads(line.split('\t')[1])['actions'][0]
  ok=a['intent']==c['expected_intent'] and a['target_id']==c['expected_target']
 except Exception:ok=False
 print('OK' if ok else 'FAIL',c['input'],line,flush=True)
p.stdin.close()
print('exit',p.wait(),'maxrss KiB',resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss)
