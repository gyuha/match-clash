import json,sys
C=json.load(open('data/countries.json'))['countries']; H=json.load(open('data/characters.json'))['characters']
S={s['id']:s for s in json.load(open('data/skills.json'))['skills']}
want={'kr','us','jp','cn','fr','it','br','in','de','gb','mx','au','ca','ar','es','se','eg','ng','tr','th'}
err=[]
ids={c['id'] for c in C}
if len(C)!=20 or ids!=want: err.append(f"countries {len(C)} diff={sorted(ids^want)}")
bad=[c['id'] for c in C for k in c if k in('hp','attack','defense','stat','bonus','max_hp')]
if bad: err.append(f"stat keys {bad}")
if len(H)!=40: err.append(f"characters {len(H)}")
for cid in want:
  g=sorted(h.get('gender') for h in H if h['country_id']==cid)
  if g!=['female','male']: err.append(f"{cid} genders {g}")
for h in H:
  for k in('job','motto'):
    if not str(h.get(k,'')).strip(): err.append(f"{h['id']} no {k}")
  for k in('passive_id','skill_id','ultimate_id'):
    if h.get(k) not in S: err.append(f"{h['id']} missing {k}")
for need in('bokssun','bigmike'):
  if need not in {h['id'] for h in H}: err.append(f"{need} removed")
print("FAIL "+"; ".join(err[:8]) if err else "ROSTER_OK"); sys.exit(1 if err else 0)
