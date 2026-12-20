"""Summarize the chapter trials, excluding censored rounds from time and win estimates."""
import csv, statistics as st, sys
from collections import defaultdict
data = defaultdict(list)
with open(sys.argv[1]) as source:
    for row in csv.DictReader(source):
        data[(int(row["stage"]),row["role"],row["reserve"])].append(
            {k:int(v) for k,v in row.items() if k not in ("role","reserve")})
assert len(data)==20
seeds=None
out=csv.writer(sys.stdout,lineterminator="\n")
out.writerow("stage,role,reserve,rounds,wins,losses,timeouts,win_pct,target_pct,mean_seconds,median_seconds,p10_seconds,p90_seconds,mean_alleys,skill_rounds,reinforcements,passages,lures,smokes,slip_rounds,turn_rounds,Q_rounds,radar_rounds,block_rounds,door_plans,door_escapes,car_escapes,pct_5_to_7_min,delta_pp".split(","))
for key,rows in sorted(data.items()):
    ids={r["seed"] for r in rows}
    if seeds is None: seeds=ids
    assert len(ids)==len(seeds)==len(rows)
    assert ids==seeds or (key==(5,"thief","yes") and ids.isdisjoint(seeds))
    stage,role,paid=key
    target=([90,80,70,60,50] if paid=="yes" else [75,62.5,50,37.5,25])[stage-1]
    valid=[r for r in rows if r["win"]>=0]
    t=[r["wall_ms"]/1000 for r in valid]
    wins=sum(r["win"] for r in valid)
    pct=st.quantiles(t,n=10,method="inclusive")
    fields="skills reinforcement passage lure smoke slips masked_turns q radar blocks door".split()
    out.writerow([*key,len(rows),wins,len(valid)-wins,len(rows)-len(valid),round(100*wins/len(valid),2),target,
                  *[round(x,2) for x in (st.mean(t),st.median(t),pct[0],pct[8],st.mean(r["alleys"] for r in valid))],
                  *[sum(r[k]>0 for r in rows) for k in fields],
                  *[sum(r["ending"]==e for r in valid) for e in [2,1]],round(100*sum(300<=v<=420 for v in t)/len(t),2),round(100*wins/len(valid)-target,2)])
