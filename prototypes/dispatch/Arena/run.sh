#!/bin/bash
set -e
cd "$(dirname "$0")/.."
version=$1
src=${2:-Sources}
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
cp "$src"/{Alley,Replay,Chase,Rivals}.swift "$temp/"
# Only fix the simulator's chance rolls, leaving the game's percentages unchanged.
python3 - "$temp/Chase.swift" <<'PY'
import sys
p=sys.argv[1]
s=open(p).read().replace('Int.random(in:0..<100)','arenaRoll()').replace('final class Chase {','''final class Chase {
    var arenaSeed:UInt64=1
    func arenaRoll()->Int {
        arenaSeed=arenaSeed &* 6364136223846793005 &+ 1442695040888963407
        return Int((arenaSeed>>32)%100)
    }
''').replace('nextCount=count;support=', 'arenaSeed=UInt64((seed ?? 0)+123);nextCount=count;support=')
open(p,'w').write(s)
PY
extra=("$src/Strategy.swift")
if [ "$version" = expert ] || [ "$version" = incoming ];then extra=(-D EXPERT "$src/Strategy.swift");fi
suffix=""
if [ "$version" = ally ] || [ "$version" = pickup ];then extra=(-D EXPERT -D ALLY "$src/Strategy.swift");suffix=",call,privateCalls,keptPhone";fi
if [ "$version" = keep ];then extra=(-D EXPERT -D ALLY -D KEEP "$src/Strategy.swift");suffix=",call,privateCalls,keptPhone";fi
if [ "$version" = drop ];then extra=(-D EXPERT -D ALLY -D DROP "$src/Strategy.swift");suffix=",call,privateCalls,keptPhone";fi
if [ "$version" = booths ];then
    extra=(-D EXPERT -D ALLY -D BOOTHS "$src/Strategy.swift")
    # Allow overriding booth sites in the temporary simulator only.
    sed -i '' 's/static let booths:Set/static var booths:Set/' "$temp/Chase.swift"
fi
if [ "$version" = roads ] || [ "$version" = trail ];then
    extra=(-D EXPERT -D ALLY -D ROADTEST "$src/Strategy.swift")
fi
if [ "$version" = funds ];then extra=(-D EXPERT -D ALLY -D FUNDS -D ROADTEST "$src/Strategy.swift");fi
if [ "$version" = clock ];then extra=(-D EXPERT -D ALLY -D FUNDS -D CLOCK "$src/Strategy.swift");fi
if [ "$version" = jitter ];then extra=(-D EXPERT -D ALLY -D FUNDS -D CLOCK -D JITTER "$src/Strategy.swift");fi
if [ "$version" = hints ];then extra=(-D EXPERT -D ALLY -D FUNDS -D HINTS "$src/Strategy.swift");fi
if [ "$version" = stages ];then extra=(-D EXPERT -D ALLY -D FUNDS -D HINTS -D STAGES "$src/Strategy.swift");fi
swiftc -O -whole-module-optimization "$temp"/*.swift "${extra[@]}" Arena/main.swift -o "$temp/arena"
if [ "$version" = stages ];then
    echo 'id,origin,startMinute,count,automatedSeat,seed,winner,gameMinutes,seconds1x,alleys,cards,items,evaluations,mode,limit,used,paid,stage,crime,events,trial,tactic,windows,bias' >"$temp/results"
    for mode in ${MODES:-free hints support funded};do
        limit=5
        if [ "$mode" = free ] || [ "$mode" = support ];then limit=2;fi
        for stage in ${STAGES:-1 2 3 4 5};do
            pids=""
            for n in 0 1 2 3;do "$temp/arena" "$n" 4 "$mode" "$limit" late "$stage" "${TRIALS:-20}" >"$temp/out$n" & pids="$pids $!";done
            for p in $pids;do wait "$p";done
            cat "$temp"/out* >> "$temp/results"
            awk -F, '{n[$5]++;w[$5]+=($5==$7);t+=($7=="timeout")}END{print "'$mode' '$stage'",w["police"]/n["police"],w["thief"]/n["thief"],t}' "$temp"/out*
        done
    done
    mv "$temp/results" Results/${PREFIX:-stages}.csv
    exit
fi
if [ "$version" = hints ];then
    echo 'id,origin,startMinute,count,automatedSeat,seed,winner,gameMinutes,seconds1x,alleys,cards,items,evaluations,mode,limit,used,paid' > "$temp/results"
    phase=${PHASE:-early}
    for limit in ${LIMITS:-2 5};do
      for mode in mobility alley funded;do
        pids=""
        for n in 0 1 2 3;do "$temp/arena" "$n" 4 "$mode" "$limit" "$phase" >"$temp/out$n" & pids="$pids $!";done
        for p in $pids;do wait "$p";done
        cat "$temp"/out* >> "$temp/results"
        echo "$limit $mode"
      done
    done
    mv "$temp/results" Results/${PREFIX:-q256}-$phase.csv
    exit
fi
if [ "$version" = booths ];then
    python3 Arena/booths.py "$temp/arena"
    exit
fi
if [ "$version" = clock ] || [ "$version" = jitter ];then
    echo 'id,origin,startMinute,count,automatedSeat,seed,winner,gameMinutes,seconds1x,alleys,cards,items,evaluations,mode,liveRate,reviews,sleepSeconds,minutes,duels,duelWins,postHits,cameras,privateCalls' > "$temp/results"
    for rate in 0 4 8 2 1;do
        for mode in mobility alley funded;do
            pids=""
            for n in 0 1 2 3;do "$temp/arena" "$n" 4 "$mode" "$rate" >"$temp/out$n" & pids="$pids $!";done
            for p in $pids;do wait "$p";done
            cat "$temp"/out* >>"$temp/results"
            echo "$rate $mode $(wc -l < "$temp/results")"
        done
    done
    mv "$temp/results" Results/$version-trials.csv
    exit
fi
if [ "$version" = roads ] || [ "$version" = trail ] || [ "$version" = funds ];then
    modes="plain car posts"
    if [ "$version" = trail ];then modes="posts";fi
    if [ "$version" = funds ];then modes="mobility alley funded";suffix=",duels,duelWins,scout,bag";fi
    for mode in $modes;do
        pids=""
        for n in 0 1 2 3;do "$temp/arena" "$n" 4 "$mode" >"$temp/out$n" & pids="$pids $!";done
        for p in $pids;do wait "$p";done
        echo 'id,origin,startMinute,count,automatedSeat,seed,winner,gameMinutes,seconds1x,alleys,cards,items,evaluations,cameras,built,checks,vehicle'"$suffix" > "$temp/result"
        cat "$temp"/out* >>"$temp/result"
        mv "$temp/result" "Results/$version-$mode.csv"
    done
    exit
fi
pids=""
for n in 0 1 2 3;do "$temp/arena" "$n" 4 >"$temp/out$n" & pids="$pids $!";done
for p in $pids;do wait "$p";done
echo 'id,origin,startMinute,count,automatedSeat,seed,winner,gameMinutes,seconds1x,alleys,cards,items,evaluations'"$suffix" > "$temp/result"
cat "$temp"/out* >>"$temp/result"
wc -l "$temp/result"
mv "$temp/result" "Results/$version.csv"
