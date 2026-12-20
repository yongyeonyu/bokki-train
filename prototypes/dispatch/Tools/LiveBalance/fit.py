"""Estimate the frequency of the faster runner profile for each adjacent pair.
Usage: python3 Tools/LiveBalance/fit.py paired.csv
Only the two sample means enter the interpolation, never individual seeds.
"""
import csv, sys, statistics
from collections import defaultdict

pairs=defaultdict(lambda:defaultdict(list))
with open(sys.argv[1]) as f:
    for row in csv.DictReader(f):
        if not row.get("profile_milli"): continue
        key=row["role"],row["reserve"],int(row["stage"])
        assert int(row["win"]) in (0,1)
        pairs[key][int(row["profile_milli"])].append(int(row["win"]))
for (role,paid,stage),groups in sorted(pairs.items()):
    if len(groups)!=2: continue
    target=([90,80,70,60,50] if paid=="yes" else [75,62.5,50,37.5,25])[stage-1]
    a,b=[100*statistics.mean(groups[i]) for i in sorted(groups)]
    weight=round(100*(target-a)/(b-a)) if b!=a else 50
    print(role,paid,stage,min(map(len,groups.values())),round(a,2),round(b,2),max(0,min(100,weight)))
