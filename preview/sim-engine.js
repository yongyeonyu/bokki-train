// Delivery Tycoon — Core Simulation & Algorithm Verification Engine
// Uses real 24-line, 967-station Seoul Metropolitan Rail seed data (window.RAIL_DATA).

(function (global) {
  'use strict';

  const INITIAL_DEBT = 1_000_000_000; // 10억 원
  const MAX_MONTHS = 120;             // 10년
  const FREE_LINES = new Set(['1호선', '2호선', '3호선', '4호선']);

  const TERRITORY_HUBS = [
    { id: 'gangnam',  name: '강남권',   anchor: '강남',     lat: 37.4979, lon: 127.0276, radiusKm: 8.5, rivalName: '강남로지스',     color: '#ec4899' },
    { id: 'jongno',   name: '도심권',   anchor: '서울',     lat: 37.5547, lon: 126.9707, radiusKm: 8.5, rivalName: '한강익스프레스', color: '#a855f7' },
    { id: 'hongdae',  name: '서부권',   anchor: '홍대입구', lat: 37.5572, lon: 126.9245, radiusKm: 9.0, rivalName: '서부퀵',         color: '#14b8a6' },
    { id: 'jamsil',   name: '동부권',   anchor: '잠실',     lat: 37.5133, lon: 127.1001, radiusKm: 9.5, rivalName: '동부특송',       color: '#f97316' },
    { id: 'yeouido',  name: '여의도권', anchor: '여의도',   lat: 37.5216, lon: 126.9243, radiusKm: 9.5, rivalName: '여의도연합',     color: '#eab308' }
  ];

  // Real Seoul/Gyeonggi/Incheon population centers (unit: 10k residents, MOIS/Seoul stats)
  // High population -> frequent calls, lower unit fare (high competition)
  // Low population / outer -> rare calls, higher unit fare (scarcity premium)
  const POPULATION_CENTERS = [
    { name: '송파', lat: 37.5145, lon: 127.1059, pop10k: 65 },
    { name: '강남', lat: 37.4979, lon: 127.0276, pop10k: 56 },
    { name: '강서', lat: 37.5509, lon: 126.8495, pop10k: 55 },
    { name: '노원', lat: 37.6542, lon: 127.0568, pop10k: 48 },
    { name: '관악', lat: 37.4784, lon: 126.9516, pop10k: 48 },
    { name: '수원', lat: 37.2636, lon: 127.0286, pop10k: 120 },
    { name: '고양', lat: 37.6584, lon: 126.8320, pop10k: 106 },
    { name: '용인', lat: 37.2411, lon: 127.1776, pop10k: 109 },
    { name: '성남', lat: 37.4201, lon: 127.1267, pop10k: 90 },
    { name: '부천', lat: 37.5034, lon: 126.7660, pop10k: 77 },
    { name: '남양주', lat: 37.6360, lon: 127.2165, pop10k: 73 },
    { name: '안산', lat: 37.3219, lon: 126.8309, pop10k: 68 },
    { name: '인천남동/부평', lat: 37.4896, lon: 126.7239, pop10k: 50 },
    { name: '영등포', lat: 37.5264, lon: 126.8963, pop10k: 38 },
    { name: '마포', lat: 37.5663, lon: 126.9014, pop10k: 36 },
    { name: '용산', lat: 37.5326, lon: 126.9905, pop10k: 21 },
    { name: '종로', lat: 37.5730, lon: 126.9794, pop10k: 14 },
    { name: '중구', lat: 37.5641, lon: 126.9979, pop10k: 12 },
    { name: '과천', lat: 37.4292, lon: 126.9877, pop10k: 8 },
    { name: '의왕', lat: 37.3449, lon: 126.9683, pop10k: 16 }
  ];

  function getPopulationProfile(complex) {
    let nearest = POPULATION_CENTERS[0], bestD = Infinity;
    for (const p of POPULATION_CENTERS) {
      const d = haversineMeters(complex.lat, complex.lon, p.lat, p.lon);
      if (d < bestD) { bestD = d; nearest = p; }
    }
    const pop10k = nearest.pop10k;
    // Spawn weight: higher population + transfer stations spawn more calls
    const spawnWeight = (0.4 + pop10k / 45) * (complex.isTransfer ? 1.35 : 1.0);
    // Fare multiplier: inverse of population density (busy 55만+ = ~0.80~0.88x, sparse/outer 8~20만 = ~1.20~1.35x)
    const fareMult = Math.max(0.80, Math.min(1.35, 1.36 - (pop10k / 115)));
    return { areaName: nearest.name, pop10k, spawnWeight, fareMult };
  }

  function getTerritoryForComplex(complex) {
    let best = TERRITORY_HUBS[0], bestD = Infinity;
    for (const h of TERRITORY_HUBS) {
      const d = haversineMeters(complex.lat, complex.lon, h.lat, h.lon);
      if (d < bestD) { bestD = d; best = h; }
    }
    return best;
  }

  const VEHICLES = {
    walk:   { id: 'walk',   name: '걷기',     cost: 0,          speedKmh: 4.8,  maxWeight: 5,   maintPerDay: 0,      rushRoadMult: 1.0,  badge: '🚶' },
    subway: { id: 'subway', name: '지하철',   cost: 0,          speedKmh: 42.0, maxWeight: 18,  maintPerDay: 0,      rushRoadMult: 1.0,  badge: '🚇' },
    bike:   { id: 'bike',   name: '자전거',   cost: 450_000,    speedKmh: 20.0, maxWeight: 12,  maintPerDay: 500,    rushRoadMult: 1.25, badge: '🚲' },
    moto:   { id: 'moto',   name: '오토바이', cost: 4_800_000,  speedKmh: 36.0, maxWeight: 25,  maintPerDay: 9_000,  rushRoadMult: 2.65, badge: '🛵' },
    truck:  { id: 'truck',  name: '1톤 트럭', cost: 22_000_000, speedKmh: 28.0, maxWeight: 300, maintPerDay: 18_000, rushRoadMult: 3.40, badge: '🚚' }
  };

  function haversineMeters(lat1, lon1, lat2, lon2) {
    const R = 6371000;
    const toRad = Math.PI / 180;
    const dLat = (lat2 - lat1) * toRad;
    const dLon = (lon2 - lon1) * toRad;
    const a = Math.sin(dLat / 2) ** 2 +
      Math.cos(lat1 * toRad) * Math.cos(lat2 * toRad) * Math.sin(dLon / 2) ** 2;
    return 2 * R * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  }

  function normalizeStationName(name) {
    return (name || '').replace(/역$/, '').replace(/\([^)]*\)/g, '').trim();
  }

  // Matches TaptionTrain's RailStationComplex (600m merge radius for same station name)
  // Filters to Seoul Metropolitan bounding box so stray provincial stations (e.g. Daegu) don't distort metro jobs.
  function buildNetwork(railData) {
    const stations = railData.stations.filter(s =>
      s.lat >= 36.75 && s.lat <= 38.05 && s.lon >= 126.45 && s.lon <= 127.85
    );
    const linesById = {};
    for (const l of railData.lines) linesById[l.id] = l;

    const byName = new Map();
    for (const s of stations) {
      const key = normalizeStationName(s.name);
      if (!byName.has(key)) byName.set(key, []);
      byName.get(key).push(s);
    }

    const complexes = [];
    const stationToComplex = new Map();
    const complexStations = new Map();

    for (const [name, group] of byName.entries()) {
      const visited = new Set();
      for (let i = 0; i < group.length; i++) {
        if (visited.has(i)) continue;
        const cluster = [group[i]];
        visited.add(i);
        for (let j = 0; j < cluster.length; j++) {
          const cur = cluster[j];
          for (let k = 0; k < group.length; k++) {
            if (visited.has(k)) continue;
            if (haversineMeters(cur.lat, cur.lon, group[k].lat, group[k].lon) <= 600) {
              visited.add(k);
              cluster.push(group[k]);
            }
          }
        }
        const cId = `C|${name}|${complexes.length}`;
        const avgLat = cluster.reduce((a, b) => a + b.lat, 0) / cluster.length;
        const avgLon = cluster.reduce((a, b) => a + b.lon, 0) / cluster.length;
        const lineSet = [...new Set(cluster.map(s => s.line))];
        const complex = {
          id: cId,
          name,
          lat: avgLat,
          lon: avgLon,
          lines: lineSet,
          isTransfer: lineSet.length > 1,
          stationIds: cluster.map(s => s.id)
        };
        complexes.push(complex);
        complexStations.set(cId, cluster);
        for (const s of cluster) stationToComplex.set(s.id, complex);
      }
    }

    // Build adjacency list for stations (same-line nearest chain + complex transfers)
    const adj = new Map();
    const ensureAdj = (id) => { if (!adj.has(id)) adj.set(id, []); return adj.get(id); };

    const stationsByLine = new Map();
    const stationById = new Map();
    for (const s of stations) {
      stationById.set(s.id, s);
      if (!stationsByLine.has(s.line)) stationsByLine.set(s.line, []);
      stationsByLine.get(s.line).push(s);
    }

    for (const [, lineStations] of stationsByLine.entries()) {
      // Order stations via greedy nearest-neighbor chain starting from westernmost/northernmost endpoint
      const remaining = new Set(lineStations.map((_, i) => i));
      let curIdx = 0;
      let minScore = Infinity;
      lineStations.forEach((s, i) => {
        const sc = s.lon - s.lat;
        if (sc < minScore) { minScore = sc; curIdx = i; }
      });
      const ordered = [lineStations[curIdx]];
      remaining.delete(curIdx);

      while (remaining.size > 0) {
        const last = ordered[ordered.length - 1];
        let bestI = -1;
        let bestD = Infinity;
        for (const idx of remaining) {
          const d = haversineMeters(last.lat, last.lon, lineStations[idx].lat, lineStations[idx].lon);
          if (d < bestD) { bestD = d; bestI = idx; }
        }
        ordered.push(lineStations[bestI]);
        remaining.delete(bestI);
      }

      for (let i = 0; i < ordered.length - 1; i++) {
        const a = ordered[i];
        const b = ordered[i + 1];
        const distM = haversineMeters(a.lat, a.lon, b.lat, b.lon);
        // If gap > 12km, likely branch jump; connect to nearest already-ordered station instead
        if (distM > 12000 && i > 0) {
          let near = ordered[0];
          let nearD = Infinity;
          for (let j = 0; j <= i; j++) {
            const d = haversineMeters(b.lat, b.lon, ordered[j].lat, ordered[j].lon);
            if (d < nearD) { nearD = d; near = ordered[j]; }
          }
          const mins = Math.max(1.4, (nearD / 1000) / 42 * 60 + 0.3);
          ensureAdj(near.id).push({ to: b.id, type: 'ride', distM: nearD, mins });
          ensureAdj(b.id).push({ to: near.id, type: 'ride', distM: nearD, mins });
        } else {
          const mins = Math.max(1.4, (distM / 1000) / 42 * 60 + 0.3);
          ensureAdj(a.id).push({ to: b.id, type: 'ride', distM, mins });
          ensureAdj(b.id).push({ to: a.id, type: 'ride', distM, mins });
        }
      }
    }

    // Transfer edges within each complex
    for (const [, cluster] of complexStations.entries()) {
      for (let i = 0; i < cluster.length; i++) {
        for (let j = i + 1; j < cluster.length; j++) {
          const a = cluster[i], b = cluster[j];
          const distM = haversineMeters(a.lat, a.lon, b.lat, b.lon);
          ensureAdj(a.id).push({ to: b.id, type: 'transfer', distM, mins: 3.2 });
          ensureAdj(b.id).push({ to: a.id, type: 'transfer', distM, mins: 3.2 });
        }
      }
    }

    return {
      linesById,
      stations,
      stationById,
      complexes,
      stationToComplex,
      adj,
      routeCache: new Map()
    };
  }

  class MinHeap {
    constructor() { this.a = []; }
    push(x) {
      this.a.push(x);
      let i = this.a.length - 1;
      while (i > 0) {
        const p = (i - 1) >> 1;
        if (this.a[p].cost <= this.a[i].cost) break;
        [this.a[p], this.a[i]] = [this.a[i], this.a[p]];
        i = p;
      }
    }
    pop() {
      const top = this.a[0];
      const last = this.a.pop();
      if (this.a.length > 0) {
        this.a[0] = last;
        let i = 0, n = this.a.length;
        while (true) {
          let l = i * 2 + 1, r = l + 1, sm = i;
          if (l < n && this.a[l].cost < this.a[sm].cost) sm = l;
          if (r < n && this.a[r].cost < this.a[sm].cost) sm = r;
          if (sm === i) break;
          [this.a[i], this.a[sm]] = [this.a[sm], this.a[i]];
          i = sm;
        }
      }
      return top;
    }
    get size() { return this.a.length; }
  }

  // Matches README weights: fastest (ride=2, transfer=5), minTransfer (ride=1, transfer=1000), shortest (ride=1000, transfer=1)
  function findSubwayRoute(network, fromComplex, toComplex, policy = 'fastest', masteryMap = {}, allowedLines = null) {
    const cacheKey = `${fromComplex.id}>${toComplex.id}|${policy}|${allowedLines ? 'free' : 'full'}`;
    let base = network.routeCache.get(cacheKey);

    if (base === undefined) {
      const weights = policy === 'minTransfer'
        ? { ride: 1, transfer: 1000 }
        : policy === 'shortest'
          ? { ride: 1000, transfer: 1 }
          : { ride: 2, transfer: 5 };

      const dist = new Map();
      const prev = new Map();
      const pq = new MinHeap();

      for (const sId of fromComplex.stationIds) {
        const st = network.stationById.get(sId);
        if (allowedLines && !allowedLines.has(st.line)) continue;
        dist.set(sId, 0);
        pq.push({ id: sId, cost: 0 });
      }

      const targetSet = new Set(toComplex.stationIds);
      let endId = null;

      while (pq.size > 0) {
        const cur = pq.pop();
        if (cur.cost > (dist.get(cur.id) ?? Infinity)) continue;
        if (targetSet.has(cur.id)) { endId = cur.id; break; }

        const edges = network.adj.get(cur.id) || [];
        for (const e of edges) {
          const toSt = network.stationById.get(e.to);
          if (allowedLines && !allowedLines.has(toSt.line)) continue;
          const stepCost = e.type === 'transfer' ? weights.transfer : weights.ride;
          const nextCost = cur.cost + stepCost;
          if (nextCost < (dist.get(e.to) ?? Infinity)) {
            dist.set(e.to, nextCost);
            prev.set(e.to, { from: cur.id, edge: e });
            pq.push({ id: e.to, cost: nextCost });
          }
        }
      }

      if (!endId) {
        network.routeCache.set(cacheKey, null);
        return null;
      }

      const pathStations = [];
      const transferComplexIds = [];
      let hops = 0, transfers = 0, totalDistM = 0, rideMins = 0, baseTransferMins = 0;
      let cur = endId;
      while (cur) {
        pathStations.unshift(network.stationById.get(cur));
        const p = prev.get(cur);
        if (!p) break;
        if (p.edge.type === 'transfer') {
          transfers++;
          const c = network.stationToComplex.get(cur);
          if (c) transferComplexIds.push(c.id);
          baseTransferMins += p.edge.mins;
        } else {
          hops++;
          rideMins += p.edge.mins;
        }
        totalDistM += p.edge.distM;
        cur = p.from;
      }

      base = { pathStations, transferComplexIds, hops, transfers, totalDistM, rideMins, baseTransferMins };
      if (network.routeCache.size < 40000) network.routeCache.set(cacheKey, base);
    }

    if (!base) return null;

    let transferMins = 0;
    if (base.transfers > 0) {
      for (const cId of base.transferComplexIds) {
        const lv = masteryMap[cId] || 0;
        transferMins += 3.2 * Math.max(0.55, 1 - lv * 0.09);
      }
    }

    const waitMins = 1.8 + base.transfers * 1.5;
    const totalMins = base.rideMins + transferMins + waitMins;
    const fare = 1400 + Math.max(0, Math.floor((base.totalDistM / 1000 - 10) / 5)) * 100;

    return {
      pathStations: base.pathStations,
      hops: base.hops,
      transfers: base.transfers,
      totalDistM: base.totalDistM,
      totalMins,
      fare
    };
  }

  function isRushHour(minuteOfDay) {
    return (minuteOfDay >= 450 && minuteOfDay <= 570) || (minuteOfDay >= 1080 && minuteOfDay <= 1200);
  }

  function isLastTrainOver(minuteOfDay) {
    return minuteOfDay >= 1440 || minuteOfDay < 320; // 00:00 ~ 05:20
  }

  function estimateModeTrip(network, fromComplex, toComplex, modeId, minuteOfDay, masteryMap = {}, allowedLines = null) {
    const v = VEHICLES[modeId];
    const straightM = haversineMeters(fromComplex.lat, fromComplex.lon, toComplex.lat, toComplex.lon);
    const roadM = straightM * 1.28;
    const rush = isRushHour(minuteOfDay);

    if (modeId === 'subway') {
      if (isLastTrainOver(minuteOfDay)) {
        return { feasible: false, reason: '막차 끊김 (00:00~05:20)' };
      }
      const route = findSubwayRoute(network, fromComplex, toComplex, 'fastest', masteryMap, allowedLines);
      if (!route) return { feasible: false, reason: '노선 미해금 또는 경로 없음' };
      return {
        feasible: true,
        modeId,
        distM: route.totalDistM,
        minutes: route.totalMins,
        cost: route.fare,
        transfers: route.transfers,
        hops: route.hops,
        route,
        rushAffected: false
      };
    }

    const effSpeed = v.speedKmh / (rush ? v.rushRoadMult : 1.0);
    const overhead = modeId === 'truck' ? (rush ? 7 : 4) : (modeId === 'moto' ? (rush ? 3 : 1.5) : 1);
    const minutes = Math.max(2, (roadM / 1000) / effSpeed * 60 + overhead);
    const fuelOrMaint = Math.round((roadM / 1000) * (modeId === 'moto' ? 140 : modeId === 'truck' ? 420 : 0));
    return {
      feasible: true,
      modeId,
      distM: roadM,
      minutes,
      cost: fuelOrMaint,
      transfers: 0,
      hops: 0,
      route: null,
      rushAffected: rush && v.rushRoadMult > 1.0
    };
  }

  function generateJob(network, currentComplex, minuteOfDay, unlockedVehicles, allowedLines = null, rng = Math.random, branchSet = null, globalSpawn = false) {
    const rush = isRushHour(minuteOfDay);
    const pool = allowedLines
      ? network.complexes.filter(c => c.lines.some(l => allowedLines.has(l)))
      : network.complexes;

    // 1. Spawn pickup station (from) within courier's 6.5km OR inside owned branches,
    // weighted by real population density (high population = much higher spawn frequency!)
    const ownedHubs = branchSet && branchSet.size > 0
      ? TERRITORY_HUBS.filter(h => branchSet.has(h.id))
      : [];
    const eligibleFrom = [];
    for (const cand of pool) {
      if (globalSpawn) {
        const prof = getPopulationProfile(cand);
        eligibleFrom.push({ cand, w: prof.spawnWeight, prof });
      } else {
        const nearMe = haversineMeters(currentComplex.lat, currentComplex.lon, cand.lat, cand.lon) <= 6500;
        const inBranch = ownedHubs.some(h => haversineMeters(h.lat, h.lon, cand.lat, cand.lon) <= h.radiusKm * 1000);
        if (nearMe || inBranch) {
          const prof = getPopulationProfile(cand);
          eligibleFrom.push({ cand, w: prof.spawnWeight, prof });
        }
      }
    }

    let from = currentComplex;
    let fromProf = getPopulationProfile(currentComplex);
    if (eligibleFrom.length > 0) {
      let totalW = 0;
      for (const e of eligibleFrom) totalW += e.w;
      let r = rng() * totalW;
      for (const e of eligibleFrom) {
        r -= e.w;
        if (r <= 0) { from = e.cand; fromProf = e.prof; break; }
      }
    }

    // 2. Spawn dropoff station (to) within 1.2km ~ 25km from pickup
    let dest = null;
    for (let tries = 0; tries < 24; tries++) {
      const cand = pool[Math.floor(rng() * pool.length)];
      if (cand.id === from.id) continue;
      const d = haversineMeters(from.lat, from.lon, cand.lat, cand.lon);
      if (d >= 1200 && d <= 25000) { dest = cand; break; }
    }
    if (!dest) {
      let bestD = Infinity;
      for (const cand of pool) {
        if (cand.id === from.id) continue;
        const d = haversineMeters(from.lat, from.lon, cand.lat, cand.lon);
        if (d >= 800 && d < bestD) { bestD = d; dest = cand; }
      }
      if (!dest) dest = pool[0];
    }

    const pickupKm = haversineMeters(currentComplex.lat, currentComplex.lon, from.lat, from.lon) / 1000;
    const distKm = Math.max(0.8, haversineMeters(from.lat, from.lon, dest.lat, dest.lon) / 1000);
    const cargoRoll = rng();
    let cargo = { label: '긴급 서류', weight: 1, mult: 1.0, fragile: false };
    if (cargoRoll > 0.72 && unlockedVehicles.has('truck')) {
      cargo = { label: '기업 대형 화물', weight: 80, mult: 3.6, fragile: true };
    } else if (cargoRoll > 0.52 && unlockedVehicles.has('moto')) {
      cargo = { label: '프리미엄 퀵 화물', weight: 18, mult: 1.75, fragile: false };
    } else if (cargoRoll > 0.65) {
      cargo = { label: '보온 도시락/식음료', weight: 4, mult: 1.25, fragile: true };
    } else if (cargoRoll > 0.35) {
      cargo = { label: '중형 택배 박스', weight: 10, mult: 1.45, fragile: false };
    }

    // Full-network business districts (5~9호선, 신분당선, 공항철도) carry higher-value corporate calls
    const isPremiumZone = !allowedLines && dest.lines.some(l => !FREE_LINES.has(l));
    const zoneMult = isPremiumZone ? 1.18 : 1.0;

    // Population supply/demand multiplier: high-pop areas pay less per km; sparse/outer areas pay more
    const popFareMult = fromProf.fareMult;

    // ~28% chance of a Bundled Delivery (2 dropoffs: from -> via -> to) for higher payout & longer route
    let via = null;
    if (rng() < 0.28) {
      for (let tries = 0; tries < 16; tries++) {
        const cand = pool[Math.floor(rng() * pool.length)];
        if (cand.id === from.id || cand.id === dest.id) continue;
        const d1 = haversineMeters(from.lat, from.lon, cand.lat, cand.lon);
        const d2 = haversineMeters(cand.lat, cand.lon, dest.lat, dest.lon);
        if (d1 >= 1000 && d1 <= 15000 && d2 >= 1000 && d2 <= 18000) { via = cand; break; }
      }
    }

    const bundleDistKm = via
      ? (haversineMeters(from.lat, from.lon, via.lat, via.lon) + haversineMeters(via.lat, via.lon, dest.lat, dest.lon)) / 1000
      : distKm;

    // Game-scaled courier payout (KRW) — includes pickup dispatch compensation & bundle bonus
    const bundleMult = via ? 1.55 : 1.0;
    const baseFare = Math.round((12_500 + bundleDistKm * 2_050 + pickupKm * 900) * cargo.mult * zoneMult * popFareMult * bundleMult * (rush ? 1.32 : 1.0));
    const targetMins = Math.round(Math.max(18, 14 + (pickupKm + bundleDistKm) * 2.3));

    return {
      id: `J-${Math.floor(rng() * 1e6)}`,
      from,
      via,
      to: dest,
      isBundle: !!via,
      pickupKm,
      distKm: bundleDistKm,
      popProfile: fromProf,
      cargo,
      baseFare,
      targetMins,
      expiresInMins: Math.round(14 + rng() * 16), // 14~30 game mins before call expires
      rush,
      createdAtMin: minuteOfDay
    };
  }

  // Converts a subway route's pathStations into timed station-by-station segments for real rail movement
  function buildRouteTimeline(network, route, masteryMap = {}) {
    if (!route || !route.pathStations || route.pathStations.length < 2) return [];
    const segs = [];
    let t = 1.5; // initial platform wait
    for (let i = 0; i < route.pathStations.length - 1; i++) {
      const a = route.pathStations[i];
      const b = route.pathStations[i + 1];
      const isTransfer = a.line !== b.line;
      let dur;
      if (isTransfer) {
        const cx = network.stationToComplex.get(b.id);
        const lv = (cx && masteryMap[cx.id]) || 0;
        dur = 3.2 * Math.max(0.55, 1 - lv * 0.09) + 1.5;
      } else {
        const distM = haversineMeters(a.lat, a.lon, b.lat, b.lon);
        dur = Math.max(1.4, (distM / 1000) / 42 * 60 + 0.3);
      }
      segs.push({ fromSt: a, toSt: b, line: b.line, isTransfer, startMin: t, endMin: t + dur });
      t += dur;
    }
    return segs;
  }

  // Two-phase (or 3-phase if bundled) trip: currentComplex -> from -> [via] -> to
  function estimateJobTrip(network, currentComplex, job, modeId, minuteOfDay, masteryMap = {}, allowedLines = null) {
    const pickupNeeded = currentComplex.id !== job.from.id;
    let pickupTrip = { feasible: true, modeId, distM: 0, minutes: 0, cost: 0, transfers: 0, hops: 0, route: null };
    if (pickupNeeded) {
      pickupTrip = estimateModeTrip(network, currentComplex, job.from, modeId, minuteOfDay, masteryMap, allowedLines);
      if (!pickupTrip.feasible) return pickupTrip;
    }

    let leg1Trip, leg2Trip = null;
    if (job.via) {
      leg1Trip = estimateModeTrip(network, job.from, job.via, modeId, minuteOfDay + pickupTrip.minutes, masteryMap, allowedLines);
      if (!leg1Trip.feasible) return leg1Trip;
      leg2Trip = estimateModeTrip(network, job.via, job.to, modeId, minuteOfDay + pickupTrip.minutes + leg1Trip.minutes, masteryMap, allowedLines);
      if (!leg2Trip.feasible) return leg2Trip;
    } else {
      leg1Trip = estimateModeTrip(network, job.from, job.to, modeId, minuteOfDay + pickupTrip.minutes, masteryMap, allowedLines);
      if (!leg1Trip.feasible) return leg1Trip;
    }

    const delDist = leg1Trip.distM + (leg2Trip ? leg2Trip.distM : 0);
    const delMins = leg1Trip.minutes + (leg2Trip ? leg2Trip.minutes : 0);
    const delCost = leg1Trip.cost + (leg2Trip ? leg2Trip.cost : 0);
    const delTrans = leg1Trip.transfers + (leg2Trip ? leg2Trip.transfers : 0);
    const delHops = leg1Trip.hops + (leg2Trip ? leg2Trip.hops : 0);

    return {
      feasible: true,
      modeId,
      pickupNeeded,
      pickupTrip,
      deliveryTrip: leg1Trip,
      leg2Trip,
      distM: pickupTrip.distM + delDist,
      minutes: pickupTrip.minutes + delMins,
      cost: pickupTrip.cost + delCost,
      transfers: pickupTrip.transfers + delTrans,
      hops: pickupTrip.hops + delHops,
      route: leg1Trip.route,
      rushAffected: pickupTrip.rushAffected || leg1Trip.rushAffected || (leg2Trip ? leg2Trip.rushAffected : false)
    };
  }

  function settleJob(job, trip, options = {}) {
    const delayMins = options.trainDelayMins || 0;
    const actualMins = trip.minutes + delayMins;
    const ratio = actualMins / job.targetMins;

    let satisfaction = 1.0;
    if (ratio <= 0.75) satisfaction = 1.22;
    else if (ratio <= 1.0) satisfaction = 1.08;
    else if (ratio <= 1.25) satisfaction = 0.85;
    else satisfaction = Math.max(0.42, 0.75 - (ratio - 1.25) * 0.5);

    let damagePenalty = 0;
    if (job.cargo.fragile && options.damaged) {
      satisfaction *= 0.65;
      damagePenalty = Math.round(job.baseFare * 0.25);
    }

    let incidentCost = 0;
    if (trip.modeId === 'moto' && options.motoIncident) {
      incidentCost = 45_000; // traffic ticket / minor fender-bender
    }

    const gross = Math.round(job.baseFare * satisfaction);
    const net = gross - trip.cost - damagePenalty - incidentCost;
    return {
      actualMins,
      satisfaction,
      gross,
      cost: trip.cost + damagePenalty + incidentCost,
      net,
      onTime: actualMins <= job.targetMins
    };
  }

  // High-speed 10-year Monte Carlo / Strategy Simulator for Algorithm Verification
  function runTenYearSimulation(network, strategy = 'balanced', config = {}) {
    const fullLicense = config.fullLicense !== false;
    const allowedLines = fullLicense ? null : FREE_LINES;
    const crisisRate = !!config.crisisRate; // 2016 stress test: rate spikes up to 4.5%
    const assistedBoost = config.assistedCash || 0;

    let debt = Math.max(0, INITIAL_DEBT - assistedBoost);
    let cash = 120_000;
    let annualRate = 0.0312; // 2016 household avg 3.12% (2.95~3.29%)
    const unlocked = new Set(['walk', 'subway']);
    let hasOffice = false;
    let staffCount = 0;
    let totalInterestPaid = 0;
    let delinquencyMonths = 0;
    let maxDelinquency = 0;
    let clearedMonth = null;
    let bankruptMonth = null;

    const masteryMap = {};
    const monthlyHistory = [];
    const milestones = [];

    // Deterministic seeded PRNG so comparisons are apples-to-apples
    let seed = config.seed || 20261214;
    const rng = () => {
      seed = (seed * 1664525 + 1013904223) >>> 0;
      return seed / 4294967296;
    };

    // Use transfer hubs + sampled stations (120 hubs) for fast 10-year Monte Carlo (<100ms per strategy)
    const rawPool = allowedLines
      ? network.complexes.filter(c => c.lines.some(l => allowedLines.has(l)))
      : network.complexes;
    const hubPool = rawPool.filter((c, idx) => c.isTransfer || idx % 8 === 0).slice(0, 120);
    const hubNet = { ...network, complexes: hubPool };
    let curComplex = hubPool[0];

    for (let month = 1; month <= MAX_MONTHS; month++) {
      // Rate fluctuation (2016 range 2.95~3.29%, or crisis)
      const minR = 0.0295, maxR = crisisRate ? 0.048 : 0.0329;
      annualRate = Math.min(maxR, Math.max(minR, annualRate + (rng() - 0.48) * 0.0018));

      let monthNet = 0;
      let monthJobs = 0;

      // Simulate 10 representative days/month × 3x scale for instant browser feedback
      const SAMPLE_DAYS = 10;
      const DAY_SCALE = 3;
      for (let day = 1; day <= SAMPLE_DAYS; day++) {
        let dayNet = 0;
        let dayJobs = 0;
        // Courier shift: 07:30 (450) to 21:30 (1290)
        let minute = 450;
        let dailyMaint = 0;
        for (const vId of unlocked) dailyMaint += VEHICLES[vId].maintPerDay;

        while (minute < 1260) {
          const job = generateJob(hubNet, curComplex, minute, unlocked, allowedLines, rng);

          // Pick best feasible mode according to strategy
          const candidates = [];
          for (const vId of unlocked) {
            if (job.cargo.weight > VEHICLES[vId].maxWeight) continue;
            if (strategy === 'subway_only' && vId !== 'walk' && vId !== 'subway') continue;
            const trip = estimateJobTrip(hubNet, curComplex, job, vId, minute, masteryMap, allowedLines);
            if (trip.feasible) candidates.push(trip);
          }
          if (candidates.length === 0) { minute += 25; continue; }

          let chosen;
          if (strategy === 'moto_rush' && unlocked.has('moto')) {
            chosen = candidates.find(c => c.modeId === 'moto') || candidates[0];
          } else {
            candidates.sort((a, b) => (job.baseFare - b.cost) / b.minutes - (job.baseFare - a.cost) / a.minutes);
            chosen = candidates[candidates.length - 1];
          }

          const trainDelayMins = (chosen.modeId === 'subway' && rng() < 0.08) ? 7 : 0;
          const damaged = (chosen.modeId === 'subway' && isRushHour(minute) && rng() < 0.12);
          const motoIncident = (chosen.modeId === 'moto' && rng() < (isRushHour(minute) ? 0.07 : 0.03));
          const res = settleJob(job, chosen, { trainDelayMins, damaged, motoIncident });

          let chainBonus = 0;
          if ((strategy === 'chaining_master' || hasOffice) && rng() < 0.40) {
            chainBonus = Math.round(res.net * 0.48);
          }

          dayNet += res.net + chainBonus;
          dayJobs++;
          minute += Math.round(res.actualMins + 5);
          curComplex = job.to;

          if (chosen.modeId === 'subway' && chosen.route) {
            for (const st of chosen.route.pathStations) {
              const cx = network.stationToComplex.get(st.id);
              if (cx) masteryMap[cx.id] = Math.min(5, (masteryMap[cx.id] || 0) + 0.12);
            }
          }
        }

        if (hasOffice && staffCount > 0) {
          dayNet += staffCount * (fullLicense ? 155_000 : 85_000);
        }
        dayNet -= dailyMaint;
        cash += dayNet * DAY_SCALE;
        monthNet += dayNet * DAY_SCALE;
        monthJobs += dayJobs * DAY_SCALE;

        // Progression purchases (keep 4.8M safety reserve before major purchases)
        if (strategy !== 'subway_only') {
          if (!unlocked.has('bike') && cash >= 1_800_000) {
            cash -= VEHICLES.bike.cost; unlocked.add('bike');
            milestones.push({ month, text: '자전거 구입' });
          } else if (!unlocked.has('moto') && cash >= 9_800_000) {
            cash -= VEHICLES.moto.cost; unlocked.add('moto');
            milestones.push({ month, text: '오토바이 구입' });
          } else if (strategy !== 'moto_rush' && !unlocked.has('truck') && cash >= 27_000_000) {
            cash -= VEHICLES.truck.cost; unlocked.add('truck');
            milestones.push({ month, text: '1톤 트럭 구입' });
          } else if (strategy !== 'moto_rush' && !hasOffice && unlocked.has('truck') && cash >= 32_000_000) {
            cash -= 25_000_000; hasOffice = true; staffCount = 2;
            milestones.push({ month, text: '배달 사무소 개업 (직원 2명)' });
          } else if (strategy !== 'moto_rush' && hasOffice && staffCount < 12 && cash >= 18_000_000) {
            cash -= 12_000_000; staffCount++;
          }
        }
      }

      // Monthly living cost + interest + repayment
      const livingCost = 2_000_000;
      const monthInterest = Math.round(debt * (annualRate / 12));
      totalInterestPaid += monthInterest;
      cash -= livingCost;

      if (cash >= monthInterest) {
        cash -= monthInterest;
        // Save toward next major tier if close, otherwise aggressively pay down debt
        let reserve = 1_500_000;
        if (strategy !== 'subway_only' && strategy !== 'moto_rush') {
          if (!unlocked.has('truck')) reserve = 27_000_000;
          else if (!hasOffice) reserve = 32_000_000;
          else reserve = 8_000_000;
        }
        if (cash > reserve && debt > 0) {
          const repay = Math.min(debt, cash - reserve);
          debt -= repay;
          cash -= repay;
        }
        delinquencyMonths = 0;
      } else {
        // Delinquency: unpaid interest capitalizes into debt
        debt += (monthInterest - Math.max(0, cash));
        cash = 0;
        delinquencyMonths++;
        maxDelinquency = Math.max(maxDelinquency, delinquencyMonths);
      }

      monthlyHistory.push({
        month,
        debt,
        cash,
        monthNet,
        monthInterest,
        annualRate,
        monthJobs,
        delinquencyMonths
      });

      if (debt <= 0 && clearedMonth === null) {
        clearedMonth = month;
        milestones.push({ month, text: '🎉 10억 빚 완납!' });
        break;
      }
      if (delinquencyMonths >= 5 && bankruptMonth === null) {
        bankruptMonth = month;
        milestones.push({ month, text: '💥 법정관리 (게임 오버)' });
        break;
      }
    }

    return {
      strategy,
      fullLicense,
      crisisRate,
      rankingType: assistedBoost > 0 ? 'Assisted (지원 모드)' : 'Pure (순수 기록)',
      cleared: clearedMonth !== null,
      clearedMonth,
      bankruptMonth,
      finalDebt: debt,
      totalInterestPaid,
      maxDelinquency,
      milestones,
      monthlyHistory
    };
  }

  global.DeliverySim = {
    INITIAL_DEBT,
    MAX_MONTHS,
    FREE_LINES,
    TERRITORY_HUBS,
    POPULATION_CENTERS,
    VEHICLES,
    haversineMeters,
    getPopulationProfile,
    getTerritoryForComplex,
    buildNetwork,
    findSubwayRoute,
    buildRouteTimeline,
    isRushHour,
    isLastTrainOver,
    estimateModeTrip,
    estimateJobTrip,
    generateJob,
    settleJob,
    runTenYearSimulation
  };
})(typeof window !== 'undefined' ? window : globalThis);
