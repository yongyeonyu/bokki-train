// Fast headless playtest & algorithm stress-test harness (no graphics).
// Simulates step-by-step courier play + 10-year Monte Carlo sweeps to expose edge cases.

var window = this;
load('./preview/rail-data.js');
load('./preview/sim-engine.js');

var S = DeliverySim;
var net = S.buildNetwork(RAIL_DATA);

function fmtWon(n) {
  return Math.round(n).toLocaleString('en-US') + ' KRW';
}

function playSingleDay(label, unlockedList, startMinute, allowedLines) {
  print('\n=== PLAYTEST DAY: ' + label + ' ===');
  var unlocked = new Set(unlockedList);
  var mastery = {};
  var cur = net.complexes.filter(function (c) {
    return !allowedLines || c.lines.some(function (l) { return allowedLines.has(l); });
  })[0];

  var minute = startMinute;
  var totalNet = 0;
  var jobsDone = 0;
  var lateCount = 0;
  var missedLastTrain = 0;
  var seed = 987654321;
  function rng() { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; }

  for (var step = 0; step < 18 && minute < 1480; step++) {
    var job = S.generateJob(net, cur, minute, unlocked, allowedLines, rng);
    var best = null;
    var modesSummary = [];

    ['walk', 'subway', 'bike', 'moto', 'truck'].forEach(function (vId) {
      if (!unlocked.has(vId)) return;
      if (job.cargo.weight > S.VEHICLES[vId].maxWeight) return;
      var tr = S.estimateJobTrip(net, cur, job, vId, minute, mastery, allowedLines);
      if (!tr.feasible) {
        modesSummary.push(vId + ':X(' + tr.reason + ')');
        if (vId === 'subway' && S.isLastTrainOver(minute)) missedLastTrain++;
        return;
      }
      var wpm = (job.baseFare - tr.cost) / tr.minutes;
      modesSummary.push(vId + ':' + tr.minutes.toFixed(0) + 'm/' + Math.round(wpm) + 'wpm');
      if (!best || wpm > best.wpm) best = { trip: tr, wpm: wpm };
    });

    if (!best) {
      print('  [' + Math.floor(minute / 60) + ':' + ('0' + (minute % 60)).slice(-2) + '] NO FEASIBLE MODE for ' + job.from.name + '->' + job.to.name + ' (' + job.cargo.label + ') | ' + modesSummary.join(', '));
      minute += 20;
      continue;
    }

    var delay = (best.trip.modeId === 'subway' && rng() < 0.1) ? 6 : 0;
    var damaged = (best.trip.modeId === 'subway' && S.isRushHour(minute) && rng() < 0.12);
    var res = S.settleJob(job, best.trip, { trainDelayMins: delay, damaged: damaged });
    if (!res.onTime) lateCount++;
    totalNet += res.net;
    jobsDone++;

    print('  [' + Math.floor(minute / 60) + ':' + ('0' + Math.floor(minute % 60)).slice(-2) + (S.isRushHour(minute) ? ' RUSH' : '     ') + '] ' +
      cur.name + '->(픽업 ' + job.from.name + ' ' + job.pickupKm.toFixed(1) + 'km)->' + job.to.name + ' (' + job.distKm.toFixed(1) + 'km, ' + job.cargo.label + ') => ' +
      best.trip.modeId + ' ' + res.actualMins.toFixed(0) + 'm/' + job.targetMins + 'm | net ' + fmtWon(res.net) +
      (damaged ? ' [DAMAGED]' : '') + (delay ? ' [DELAY+6m]' : '') + ' | [' + modesSummary.join(' | ') + ']');

    minute += Math.round(res.actualMins + 4);
    cur = job.to;
  }
  print('  SUMMARY: jobs=' + jobsDone + ', late=' + lateCount + ', lastTrainBlocks=' + missedLastTrain + ', totalNet=' + fmtWon(totalNet));
}

// 1. Playtest different progression stages & edge cases
playSingleDay('Day 1 (Free 1~4 lines, Walk+Subway)', ['walk', 'subway'], 450, S.FREE_LINES);
playSingleDay('Mid-game (Full 24 lines, Walk+Subway+Bike+Moto)', ['walk', 'subway', 'bike', 'moto'], 450, null);
playSingleDay('Late-night Last Train Test (23:10 start)', ['walk', 'subway'], 23 * 60 + 10, null);

// 2. Sweep 10-year outcomes across scenarios
print('\n=== 10-YEAR STRATEGY & IAP SWEEP ===');
var scenarios = [
  { name: 'Full + Normal 2016 Rates', opts: { fullLicense: true, crisisRate: false } },
  { name: 'Full + Crisis Rates (up to 4.8%)', opts: { fullLicense: true, crisisRate: true } },
  { name: 'Free (1~4 lines only) + Normal Rates', opts: { fullLicense: false, crisisRate: false } }
];

scenarios.forEach(function (sc) {
  print('\n--- ' + sc.name + ' ---');
  ['subway_only', 'balanced', 'moto_rush', 'chaining_master'].forEach(function (st) {
    var r = S.runTenYearSimulation(net, st, sc.opts);
    var status = r.cleared ? ('CLEARED in ' + r.clearedMonth + 'm (' + (r.clearedMonth / 12).toFixed(1) + 'y)')
      : (r.bankruptMonth ? ('BANKRUPT at ' + r.bankruptMonth + 'm') : ('UNFINISHED debt=' + fmtWon(r.finalDebt)));
    print('  ' + st + ': ' + status + ' | interest=' + fmtWon(r.totalInterestPaid) + ' | maxDelinq=' + r.maxDelinquency + ' | ms=' + r.milestones.map(function (m) { return m.month + ':' + m.text; }).join(', '));
  });
});
