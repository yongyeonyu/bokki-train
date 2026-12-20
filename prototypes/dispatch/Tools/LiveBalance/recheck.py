"""Replace one entire condition with an equally sized independent run."""
import csv, sys
with open(sys.argv[1]) as f,open(sys.argv[2]) as g:
    main,new=csv.DictReader(f),csv.DictReader(g)
    assert main.fieldnames==new.fieldnames
    keys=("stage","role","reserve")
    index=lambda row:tuple(row[k] for k in keys)
    rows=list(new)
    key=index(rows[0])
    assert all(index(r)==key for r in rows)
    assert len(set(r["seed"] for r in rows))==len(rows)
    out=csv.DictWriter(sys.stdout,fieldnames=main.fieldnames,lineterminator="\n")
    out.writeheader()
    old=set()
    for row in main:
        if index(row)==key: old.add(row["seed"])
        else: out.writerow(row)
    assert len(old)==len(rows) and old.isdisjoint(r["seed"] for r in rows)
    out.writerows(rows)
