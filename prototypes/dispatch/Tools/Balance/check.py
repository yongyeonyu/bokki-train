"""Check every role separately against the release tolerance."""
import csv
import sys

with open(sys.argv[1]) as f:
    rows=list(csv.DictReader(f))
keys={(str(rank),role,paid) for rank in range(1,6)
      for role in ('police','thief') for paid in ('no','yes')}
assert len(rows)==20 and {(r['stage'],r['role'],r['paid']) for r in rows}==keys
for r in rows:
    goal=([75,62.5,50,37.5,25] if r['paid']=='no' else [90,80,70,60,50])[int(r['stage'])-1]
    observed=100*int(r['wins'])/int(r['games'])
    assert float(r['target_pct'])==goal and abs(observed-goal)<=2, r
    assert abs(float(r['win_pct'])-observed)<0.0051 and int(r['timeouts'])==0, r
print('PASS',sum(int(r['games']) for r in rows),'matches, max error',
      max(abs(float(r['delta_pp'])) for r in rows),'pp')
