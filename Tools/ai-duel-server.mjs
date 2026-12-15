#!/usr/bin/env node
/**
 * BOKKI Train — Authoritative Zero-Cheating Local Duel Arena Server
 *
 * Bridges real external AIs (Gemini / Antigravity <-> ChatGPT / Codex),
 * local browser HTML visualization (preview/ai-duel-arena.html),
 * and built-in calibrated Local AI (Lv.1..Lv.6) over:
 *   1) Local HTTP JSON API (http://127.0.0.1:18888/api/...)
 *   2) Role-isolated shared workspace files (duel-arena/turn_for_<seat>.json <-> move_from_<seat>.json)
 *   3) 1-Tap Clipboard Prompt / Move Relay inside the HTML UI
 *
 * Zero dependencies (Node.js built-in http, fs, path, crypto only).
 * 100% aligned with patched BOKKICore (Classic1983RuleSet.swift & DeductionEngine.swift).
 */

import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { execFile } from "node:child_process";
import { promisify } from "node:util";
import { fileURLToPath } from "node:url";

const execFileAsync = promisify(execFile);

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const ROOT_DIR = path.resolve(__dirname, "..");
const GRAPH_PATH = path.join(ROOT_DIR, "Packages/BOKKIKit/Sources/BOKKICityData/Resources/daegu-v2.json");
const GIS_AUDIT_PATH = path.join(ROOT_DIR, "prototypes/daegu-gis-noir-v1/data/daegu-100-wgs84-audit.json");
const BOKKIKIT_DIR = path.join(ROOT_DIR, "Packages/BOKKIKit");
const SWIFT_PLAYTEST_BIN = path.join(BOKKIKIT_DIR, ".build/release/bokki-playtest");
const HTML_PATH = path.join(ROOT_DIR, "preview/ai-duel-arena.html");
const DUEL_DIR = path.join(ROOT_DIR, "duel-arena");
const HISTORY_DIR = path.join(DUEL_DIR, "history");
const LAB_DIR = path.join(DUEL_DIR, "algo-lab");
const SNAP_DIR = path.join(LAB_DIR, "snapshots");

const PORT = Number(process.env.BOKKI_DUEL_PORT || 18888);
const HOST = process.env.BOKKI_DUEL_HOST || "127.0.0.1";

fs.mkdirSync(HISTORY_DIR, { recursive: true });
fs.mkdirSync(SNAP_DIR, { recursive: true });

const gisAudit = fs.existsSync(GIS_AUDIT_PATH) ? JSON.parse(fs.readFileSync(GIS_AUDIT_PATH, "utf8")) : null;
const gisNodesById = new Map((gisAudit?.nodes || []).map((n) => [n.id, n]));

// ============================================================================
// 1. Load Real Daegu 100-Node Graph & Precompute Adjacency + BFS Distance
// ============================================================================

const rawGraph = JSON.parse(fs.readFileSync(GRAPH_PATH, "utf8"));
const nodesById = new Map();
for (const n of rawGraph.nodes) {
  nodesById.set(n.id, n);
}

const TRANSPORTS = ["taxi", "bus", "subway", "corridor"];
const POLICE_TRANSPORTS = ["taxi", "bus", "subway"];
const adj = new Map(); // id -> { taxi: Set, bus: Set, subway: Set, corridor: Set, all: Set, policeAll: Set }
for (const n of rawGraph.nodes) {
  adj.set(n.id, {
    taxi: new Set(),
    bus: new Set(),
    subway: new Set(),
    corridor: new Set(),
    all: new Set(),
    policeAll: new Set(),
  });
}
for (const e of rawGraph.edges) {
  const a = adj.get(e.from);
  const b = adj.get(e.to);
  if (!a || !b) continue;
  a[e.transport].add(e.to);
  b[e.transport].add(e.from);
  a.all.add(e.to);
  b.all.add(e.from);
  if (e.transport !== "corridor") {
    a.policeAll.add(e.to);
    b.policeAll.add(e.from);
  }
}

function neighborsOf(id, transport) {
  const rec = adj.get(id);
  if (!rec) return [];
  return [...rec[transport]].sort((x, y) => x - y);
}

function allNeighborPairs(id, includeCorridor = true) {
  const rec = adj.get(id);
  if (!rec) return [];
  const res = [];
  const list = includeCorridor ? TRANSPORTS : POLICE_TRANSPORTS;
  for (const t of list) {
    for (const to of rec[t]) res.push({ to, transport: t });
  }
  return res;
}

// Precompute shortest-path hop distances (police graph + full graph)
function buildDistMatrix(useCorridor) {
  const dist = new Map();
  for (const n of rawGraph.nodes) {
    const d = new Map();
    d.set(n.id, 0);
    const q = [n.id];
    let head = 0;
    while (head < q.length) {
      const cur = q[head++];
      const cd = d.get(cur);
      const nextSet = useCorridor ? adj.get(cur).all : adj.get(cur).policeAll;
      for (const nxt of nextSet) {
        if (!d.has(nxt)) {
          d.set(nxt, cd + 1);
          q.push(nxt);
        }
      }
    }
    dist.set(n.id, d);
  }
  return dist;
}

const policeDist = buildDistMatrix(false);
const fullDist = buildDistMatrix(true);

function hopDist(a, b, useCorridor = false) {
  const m = useCorridor ? fullDist : policeDist;
  return m.get(a)?.get(b) ?? 99;
}

// ============================================================================
// 2. Deterministic PRNG & SHA-256 Seed Commitment (`ISSUE-001` / `ISSUE-006`)
// ============================================================================

function makeSplitMix64(seedBigInt) {
  let state = BigInt.asUintN(64, seedBigInt);
  const MASK = (1n << 64n) - 1n;
  return function nextUint64() {
    state = (state + 0x9e3779b97f4a7c15n) & MASK;
    let z = state;
    z = ((z ^ (z >> 30n)) * 0xbf58476d1ce4e5b9n) & MASK;
    z = ((z ^ (z >> 27n)) * 0x94d049bb133111ebn) & MASK;
    return (z ^ (z >> 31n)) & MASK;
  };
}

function unbiasedShuffle(arr, nextUint64) {
  const copy = [...arr];
  for (let i = copy.length - 1; i > 0; i--) {
    const span = BigInt(i + 1);
    const j = Number(nextUint64() % span);
    [copy[i], copy[j]] = [copy[j], copy[i]];
  }
  return copy;
}

function sha256Hex(str) {
  return crypto.createHash("sha256").update(str, "utf8").digest("hex");
}

function computeSeedCommitment({ matchId, leg, cityId, rulesHash, seedHex, nonceHex }) {
  return sha256Hex(`${matchId}|leg${leg}|${cityId}|${rulesHash}|${seedHex}|${nonceHex}`);
}

function randomSeedHex() {
  return crypto.randomBytes(8).toString("hex");
}

// ============================================================================
// 3. Authoritative BOKKI Classic Rule Engine (Matches Classic1983RuleSet.swift)
// ============================================================================

const PRESETS = {
  "4d": { detectives: 4, patrols: 0, black: 4, patrolVariant: null, label: "4D Competitive (4 Detectives vs Phantom K)" },
  "5d": { detectives: 5, patrols: 0, black: 5, patrolVariant: null, label: "5D Classic (5 Detectives vs Phantom K)" },
  "2p": { detectives: 3, patrols: 2, black: 3, patrolVariant: "surfaceOnly", label: "2P Patrol A (3D + 2 Patrols surfaceOnly: no subway)" },
  "2p-classic": { detectives: 3, patrols: 2, black: 3, patrolVariant: null, label: "2P Classic (3D + 2 Patrols all transports)" },
};

const UNIT_COLORS = ["#ef4444", "#3b82f6", "#22c55e", "#f59e0b", "#ec4899"];

function createGameState({
  matchId,
  leg,
  preset = "4d",
  turnOrder = "free",
  seedHex = randomSeedHex(),
  forcedPoliceNodes = null,
}) {
  const p = PRESETS[preset] || PRESETS["4d"];
  const patrolVariant = p.patrolVariant ?? null;
  const nonceHex = crypto.randomBytes(16).toString("hex");
  const rulesHash = sha256Hex(
    `bokki-classic-v3.2|${rawGraph.cityId}|${rawGraph.version}|${preset}|${turnOrder}|patrol=${patrolVariant || "classic"}`
  );
  const nextRng = makeSplitMix64(BigInt("0x" + seedHex));

  const policeCount = p.detectives + p.patrols;
  let policeStartNodes;
  let phantomStartNode;

  if (forcedPoliceNodes && forcedPoliceNodes.length === policeCount) {
    // Duplicate Mirror Role-Swap (`ISSUE-006`): identical police layout, INDEPENDENT fresh secret Phantom K start!
    policeStartNodes = [...forcedPoliceNodes];
    const used = new Set(policeStartNodes);
    const remainingPool = rawGraph.startCardPool.filter((id) => !used.has(id));
    const shuffledRem = unbiasedShuffle(remainingPool, nextRng);
    phantomStartNode = shuffledRem[0];
  } else {
    const shuffled = unbiasedShuffle(rawGraph.startCardPool, nextRng);
    phantomStartNode = shuffled[0];
    policeStartNodes = shuffled.slice(1, 1 + policeCount);
  }

  const policeUnits = [];
  for (let i = 0; i < p.detectives; i++) {
    policeUnits.push({
      index: i,
      id: `D${i + 1}`,
      role: "detective",
      color: UNIT_COLORS[i % UNIT_COLORS.length],
      node: policeStartNodes[i],
      wallet: { taxi: 10, bus: 8, subway: 4 },
    });
  }
  for (let j = 0; j < p.patrols; j++) {
    const idx = p.detectives + j;
    policeUnits.push({
      index: idx,
      id: `P${j + 1}`,
      role: "patrol",
      color: UNIT_COLORS[idx % UNIT_COLORS.length],
      node: policeStartNodes[idx],
      wallet: { taxi: 999, bus: 999, subway: patrolVariant === "surfaceOnly" ? 0 : 999 }, // Option A: no subway for Patrol!
    });
  }

  const seedCommitment = computeSeedCommitment({
    matchId,
    leg,
    cityId: rawGraph.cityId,
    rulesHash,
    seedHex,
    nonceHex,
  });

  const pub = {
    matchId,
    leg,
    cityId: rawGraph.cityId,
    preset,
    patrolVariant, // "surfaceOnly" (2P Option A: Patrol taxi/bus infinite, subway prohibited) | null
    turnOrder, // "free" | "fixed"
    rulesHash,
    seedCommitment,
    slot: 0,
    maxSlots: rawGraph.maxSlots || 24,
    revealSlots: [...(rawGraph.revealSlots || [3, 8, 13, 18, 24])],
    phase: "phantomTurn", // phantomTurn | phantomDoubleSecond | policeFixedTurn | policeFreeTurn | finished
    activePoliceIndex: null,
    unmovedPoliceIndices: [],
    winner: null, // detectivesCaptured | detectivesSurrounded | phantomSurvived24 | phantomAllPoliceStuck
    policeUnits,
    phantomWallet: {
      taxi: 4,
      bus: 3,
      subway: 3,
      black: p.black,
      doubleMove: 2,
    },
    burnedPhantomTickets: {
      taxi: 0,
      bus: 0,
      subway: 0,
      black: 0,
      doubleMove: 0,
    },
    initialTotals: {
      taxi: 4 + p.detectives * 10,
      bus: 3 + p.detectives * 8,
      subway: 3 + p.detectives * 4,
      black: p.black,
      doubleMove: 2,
    },
    transitLog: [],
    lastRevealedSlot: null,
    lastRevealedNode: null,
    policeVisitHistory: [policeUnits.map((u) => u.node)],
    turnSeq: 1,
    moveLog: [],
    nearMissCount: 0,
  };

  const secret = {
    seedHex,
    nonceHex,
    startNode: phantomStartNode,
    currentNode: phantomStartNode,
    trajectory: [], // { slot, fromNode, toNode, actualTransport, ticketSpent, usedDoubleMove }
  };

  return { pub, secret };
}

function occupiedPoliceSet(pub, excludeIndex = -1) {
  const s = new Set();
  for (let i = 0; i < pub.policeUnits.length; i++) {
    if (i !== excludeIndex) s.add(pub.policeUnits[i].node);
  }
  return s;
}

function legalPoliceMovesForUnit(pub, unitIndex) {
  const u = pub.policeUnits[unitIndex];
  if (!u) return [];
  const others = occupiedPoliceSet(pub, unitIndex);
  const moves = [];
  for (const transport of POLICE_TRANSPORTS) {
    if (u.role === "detective" && u.wallet[transport] <= 0) continue;
    if (u.role === "patrol" && transport === "subway" && pub.patrolVariant === "surfaceOnly") continue;
    for (const toNode of neighborsOf(u.node, transport)) {
      if (others.has(toNode)) continue;
      moves.push({
        seat: "detectives",
        unitIndex,
        unitId: u.id,
        fromNode: u.node,
        toNode,
        transport,
      });
    }
  }
  moves.sort((a, b) => a.unitIndex - b.unitIndex || a.toNode - b.toNode || a.transport.localeCompare(b.transport));
  return moves;
}

function legalDetectiveMoves(pub) {
  if (pub.phase === "policeFixedTurn") {
    return legalPoliceMovesForUnit(pub, pub.activePoliceIndex);
  }
  if (pub.phase === "policeFreeTurn") {
    const all = [];
    for (const idx of pub.unmovedPoliceIndices) {
      all.push(...legalPoliceMovesForUnit(pub, idx));
    }
    return all;
  }
  return [];
}

function legalPhantomSingleSteps(fromNode, wallet, occupiedPolice) {
  const steps = [];
  for (const transport of TRANSPORTS) {
    for (const toNode of neighborsOf(fromNode, transport)) {
      if (occupiedPolice.has(toNode)) continue;
      if (transport === "corridor") {
        if (wallet.black > 0) {
          steps.push({ fromNode, toNode, actualTransport: "corridor", useBlackTicket: true, publicTicket: "black" });
        }
      } else {
        if (wallet[transport] > 0) {
          steps.push({ fromNode, toNode, actualTransport: transport, useBlackTicket: false, publicTicket: transport });
        }
        if (wallet.black > 0) {
          steps.push({ fromNode, toNode, actualTransport: transport, useBlackTicket: true, publicTicket: "black" });
        }
      }
    }
  }
  return steps;
}

function legalPhantomMoves(state) {
  const { pub, secret } = state;
  if (pub.phase !== "phantomTurn" && pub.phase !== "phantomDoubleSecond") return [];
  const occupied = occupiedPoliceSet(pub);
  const isSecond = pub.phase === "phantomDoubleSecond";
  const singleSteps = legalPhantomSingleSteps(secret.currentNode, pub.phantomWallet, occupied);

  const canActivateDouble = !isSecond && pub.phantomWallet.doubleMove > 0 && pub.slot <= pub.maxSlots - 2;
  const moves = [];

  for (const s of singleSteps) {
    moves.push({
      seat: "phantom",
      fromNode: s.fromNode,
      toNode: s.toNode,
      actualTransport: s.actualTransport,
      useBlackTicket: s.useBlackTicket,
      publicTicket: s.publicTicket,
      activateDoubleMove: false,
    });

    if (canActivateDouble) {
      // Atomic 2-step lookahead validation (`Classic1983RuleSet.swift` parity!)
      const testWallet = { ...pub.phantomWallet };
      testWallet[s.publicTicket] -= 1;
      testWallet.doubleMove -= 1;
      const step2 = legalPhantomSingleSteps(s.toNode, testWallet, occupied);
      if (step2.length > 0) {
        moves.push({
          seat: "phantom",
          fromNode: s.fromNode,
          toNode: s.toNode,
          actualTransport: s.actualTransport,
          useBlackTicket: s.useBlackTicket,
          publicTicket: s.publicTicket,
          activateDoubleMove: true,
        });
      }
    }
  }

  moves.sort(
    (a, b) =>
      a.toNode - b.toNode ||
      Number(a.useBlackTicket) - Number(b.useBlackTicket) ||
      Number(a.activateDoubleMove) - Number(b.activateDoubleMove) ||
      a.actualTransport.localeCompare(b.actualTransport)
  );
  return moves;
}

function checkTicketConservation(pub) {
  const detSum = { taxi: 0, bus: 0, subway: 0 };
  for (const u of pub.policeUnits) {
    if (u.role === "detective") {
      detSum.taxi += u.wallet.taxi;
      detSum.bus += u.wallet.bus;
      detSum.subway += u.wallet.subway;
    }
  }
  const cur = {
    taxi: detSum.taxi + pub.phantomWallet.taxi + pub.burnedPhantomTickets.taxi,
    bus: detSum.bus + pub.phantomWallet.bus + pub.burnedPhantomTickets.bus,
    subway: detSum.subway + pub.phantomWallet.subway + pub.burnedPhantomTickets.subway,
    black: pub.phantomWallet.black + pub.burnedPhantomTickets.black,
    doubleMove: pub.phantomWallet.doubleMove + pub.burnedPhantomTickets.doubleMove,
  };
  const ok =
    cur.taxi === pub.initialTotals.taxi &&
    cur.bus === pub.initialTotals.bus &&
    cur.subway === pub.initialTotals.subway &&
    cur.black === pub.initialTotals.black &&
    cur.doubleMove === pub.initialTotals.doubleMove;
  return { ok, current: cur, expected: pub.initialTotals };
}

function finalizePoliceRound(state, allPoliceStuck) {
  const { pub, secret } = state;
  pub.policeVisitHistory.push(pub.policeUnits.map((u) => u.node));

  // Count near-miss (any detective within 1 hop of Phantom K at end of round!)
  for (const u of pub.policeUnits) {
    if (hopDist(u.node, secret.currentNode, false) === 1) {
      pub.nearMissCount += 1;
      break;
    }
  }

  if (allPoliceStuck) {
    pub.phase = "finished";
    pub.winner = "phantomAllPoliceStuck";
    pub.activePoliceIndex = null;
    pub.unmovedPoliceIndices = [];
    return;
  }

  if (pub.slot >= pub.maxSlots) {
    pub.phase = "finished";
    pub.winner = "phantomSurvived24";
    pub.activePoliceIndex = null;
    pub.unmovedPoliceIndices = [];
    return;
  }

  pub.phase = "phantomTurn";
  pub.activePoliceIndex = null;
  pub.unmovedPoliceIndices = [];
  if (legalPhantomMoves(state).length === 0) {
    pub.phase = "finished";
    pub.winner = "detectivesSurrounded";
  }
}

function advanceFlexiblePoliceRound(state, unmovedIndices, hadAnyMoveThisRound) {
  const { pub } = state;
  // Re-evaluates ALL unmoved units after every single move (`ISSUE-002` fix!)
  const hasMovable = unmovedIndices.some((idx) => legalPoliceMovesForUnit(pub, idx).length > 0);
  if (hasMovable) {
    pub.phase = "policeFreeTurn";
    pub.unmovedPoliceIndices = [...unmovedIndices];
    pub.activePoliceIndex = null;
  } else {
    finalizePoliceRound(state, !hadAnyMoveThisRound);
  }
}

function advanceFixedPoliceRound(state, startingIndex) {
  const { pub } = state;
  for (let idx = startingIndex; idx < pub.policeUnits.length; idx++) {
    if (legalPoliceMovesForUnit(pub, idx).length > 0) {
      pub.phase = "policeFixedTurn";
      pub.activePoliceIndex = idx;
      pub.unmovedPoliceIndices = [];
      return;
    }
  }
  finalizePoliceRound(state, startingIndex === 0);
}

function applyMove(state, move, meta = {}) {
  const { pub, secret } = state;
  if (pub.phase === "finished") throw new Error("Game already finished");

  if (move.seat === "phantom") {
    if (pub.phase !== "phantomTurn" && pub.phase !== "phantomDoubleSecond") {
      throw new Error(`Not Phantom K turn (phase=${pub.phase})`);
    }
    const isSecond = pub.phase === "phantomDoubleSecond";
    const fromNode = secret.currentNode;
    const spent = move.useBlackTicket ? "black" : move.actualTransport;

    if (move.activateDoubleMove) {
      pub.phantomWallet.doubleMove -= 1;
      pub.burnedPhantomTickets.doubleMove += 1;
    }
    pub.phantomWallet[spent] -= 1;
    pub.burnedPhantomTickets[spent] += 1;

    pub.slot += 1;
    secret.currentNode = move.toNode;

    const isReveal = pub.revealSlots.includes(pub.slot);
    const doubleStepTag = move.activateDoubleMove ? 1 : isSecond ? 2 : null;

    pub.transitLog.push({
      slot: pub.slot,
      publicTicket: spent,
      isRevealSlot: isReveal,
      revealedNode: isReveal ? move.toNode : null,
      isDoubleMoveStep: doubleStepTag,
    });
    if (isReveal) {
      pub.lastRevealedSlot = pub.slot;
      pub.lastRevealedNode = move.toNode;
    }

    secret.trajectory.push({
      slot: pub.slot,
      fromNode,
      toNode: move.toNode,
      actualTransport: move.actualTransport,
      ticketSpent: spent,
      usedDoubleMove: Boolean(move.activateDoubleMove || isSecond),
    });

    const beliefAfter = computeBelief(pub);
    pub.moveLog.push({
      turnSeq: pub.turnSeq,
      slot: pub.slot,
      seat: "phantom",
      actor: meta.actorName || "Phantom K",
      publicSummary: isReveal
        ? `Slot ${pub.slot} [${spent.toUpperCase()}${doubleStepTag ? ` · 2X-${doubleStepTag}` : ""}] 🚨 REVEALED #${move.toNode} ${nodesById.get(move.toNode)?.nameKo}`
        : `Slot ${pub.slot} [${spent.toUpperCase()}${doubleStepTag ? ` · 2X-${doubleStepTag}` : ""}] (Hidden · |B|=${beliefAfter.candidates.length})`,
      secretDetail: `#${fromNode} -> #${move.toNode} via ${move.actualTransport}${move.useBlackTicket ? " (Shadow Pass)" : ""}${move.activateDoubleMove ? " [2X-1]" : isSecond ? " [2X-2]" : ""}`,
      secretThought: String(meta.secretThought || "").slice(0, 280),
      publicTaunt: String(meta.publicTaunt || "").slice(0, 120),
      beliefCount: beliefAfter.candidates.length,
      entropyBits: beliefAfter.entropyBits,
      timestamp: new Date().toISOString(),
    });

    if (move.activateDoubleMove) {
      pub.phase = "phantomDoubleSecond";
    } else if (pub.turnOrder === "free") {
      const allIdx = pub.policeUnits.map((_, i) => i);
      advanceFlexiblePoliceRound(state, allIdx, false);
    } else {
      advanceFixedPoliceRound(state, 0);
    }
    pub.turnSeq += 1;
    return;
  }

  if (move.seat === "detectives") {
    if (pub.phase !== "policeFixedTurn" && pub.phase !== "policeFreeTurn") {
      throw new Error(`Not Detectives turn (phase=${pub.phase})`);
    }
    const u = pub.policeUnits[move.unitIndex];
    const fromNode = u.node;
    if (u.role === "detective") {
      u.wallet[move.transport] -= 1;
      // Classic Ticket Conservation Transfer to Phantom K
      pub.phantomWallet[move.transport] += 1;
    }
    u.node = move.toNode;

    const captured = move.toNode === secret.currentNode;
    if (captured) {
      pub.phase = "finished";
      pub.winner = "detectivesCaptured";
      pub.policeVisitHistory.push(pub.policeUnits.map((x) => x.node));
      pub.activePoliceIndex = null;
      pub.unmovedPoliceIndices = [];
    } else if (pub.phase === "policeFreeTurn") {
      const rem = pub.unmovedPoliceIndices.filter((i) => i !== move.unitIndex);
      advanceFlexiblePoliceRound(state, rem, true);
    } else {
      advanceFixedPoliceRound(state, move.unitIndex + 1);
    }

    const beliefAfter = computeBelief(pub);
    pub.moveLog.push({
      turnSeq: pub.turnSeq,
      slot: pub.slot,
      seat: "detectives",
      actor: `${meta.actorName || "Detectives"} (${u.id})`,
      publicSummary: captured
        ? `${u.id}: #${fromNode} -> #${move.toNode} [${move.transport.toUpperCase()}] 🎯 ARREST!`
        : `${u.id}: #${fromNode} -> #${move.toNode} [${move.transport.toUpperCase()}] (|B|=${beliefAfter.candidates.length})`,
      secretDetail: `${u.id} dist to K = ${hopDist(move.toNode, secret.currentNode, false)}`,
      secretThought: String(meta.secretThought || "").slice(0, 280),
      publicTaunt: String(meta.publicTaunt || "").slice(0, 120),
      beliefCount: beliefAfter.candidates.length,
      entropyBits: beliefAfter.entropyBits,
      timestamp: new Date().toISOString(),
    });

    pub.turnSeq += 1;
    return;
  }

  throw new Error("Invalid move seat");
}

// ============================================================================
// 4. Exact BeliefSet + Bayesian HMM Posterior (Matches DeductionEngine.swift)
// ============================================================================

function computeBelief(pub, evasionBeta = 0.65) {
  const initPolice = new Set(pub.policeVisitHistory[0] || pub.policeUnits.map((u) => u.node));
  let candidates = new Set(rawGraph.startCardPool.filter((id) => !initPolice.has(id)));
  let dist = new Map();
  const u0 = 1 / Math.max(1, candidates.size);
  for (const id of candidates) dist.set(id, u0);

  let policeRoundIdx = 0;
  for (const entry of pub.transitLog) {
    const pBefore = new Set(pub.policeVisitHistory[Math.min(policeRoundIdx, pub.policeVisitHistory.length - 1)]);
    const didPoliceMove = entry.isDoubleMoveStep !== 1;
    if (didPoliceMove) policeRoundIdx += 1;
    const pAfter = didPoliceMove
      ? policeRoundIdx < pub.policeVisitHistory.length
        ? new Set(pub.policeVisitHistory[policeRoundIdx])
        : occupiedPoliceSet(pub)
      : pBefore;

    if (entry.isRevealSlot && entry.revealedNode != null) {
      candidates = new Set([entry.revealedNode]);
      dist = new Map([[entry.revealedNode, 1.0]]);
      continue;
    }

    const allowedTransports = entry.publicTicket === "black" ? TRANSPORTS : [entry.publicTicket];
    const nextCand = new Set();
    const nextDist = new Map();

    for (const src of candidates) {
      const pSrc = dist.get(src) || 0;
      const validTargets = new Set();
      for (const t of allowedTransports) {
        for (const dst of neighborsOf(src, t)) {
          if (!pBefore.has(dst)) validTargets.add(dst);
        }
      }
      if (validTargets.size === 0) continue;

      let wSum = 0;
      const weights = [];
      for (const dst of validTargets) {
        let minD = 10;
        for (const pn of pBefore) {
          const d = hopDist(dst, pn, false);
          if (d < minD) minD = d;
        }
        const w = Math.exp(evasionBeta * Math.min(minD, 5));
        weights.push([dst, w]);
        wSum += w;
      }
      for (const [dst, w] of weights) {
        if (!pAfter.has(dst)) {
          nextCand.add(dst);
          nextDist.set(dst, (nextDist.get(dst) || 0) + pSrc * (w / wSum));
        }
      }
    }

    // Normalize
    let total = 0;
    for (const v of nextDist.values()) total += v;
    if (total > 0) {
      for (const [k, v] of nextDist.entries()) nextDist.set(k, v / total);
    } else if (nextCand.size > 0) {
      for (const k of nextCand) nextDist.set(k, 1 / nextCand.size);
    }
    candidates = nextCand;
    dist = nextDist;
  }

  // Current live negative observation pruning (if police already moved mid-round without arresting!)
  if (pub.phase !== "finished") {
    const livePolice = occupiedPoliceSet(pub);
    for (const pn of livePolice) {
      candidates.delete(pn);
      dist.delete(pn);
    }
    let total = 0;
    for (const v of dist.values()) total += v;
    if (total > 0) {
      for (const [k, v] of dist.entries()) dist.set(k, v / total);
    }
  }

  let entropy = 0;
  for (const p of dist.values()) {
    if (p > 1e-12) entropy -= p * Math.log2(p);
  }
  const sorted = [...dist.entries()].sort((a, b) => b[1] - a[1] || a[0] - b[0]);
  return {
    candidates: [...candidates].sort((a, b) => a - b),
    entropyBits: Number(entropy.toFixed(3)),
    topSuspects: sorted.slice(0, 8).map(([nodeId, prob]) => ({
      nodeId,
      nameKo: nodesById.get(nodeId)?.nameKo || `#${nodeId}`,
      prob: Number((prob * 100).toFixed(1)),
    })),
    posteriorMap: dist,
  };
}

// ============================================================================
// 5. Built-in Local AI (`Lv.1..Lv.6`) for Calibration & Firsthand Playtesting
// ============================================================================

function pickLocalAIMove(state, level = 5) {
  const { pub, secret } = state;
  const lv = Math.max(1, Math.min(6, Number(level) || 5));

  if (pub.phase === "phantomTurn" || pub.phase === "phantomDoubleSecond") {
    const moves = legalPhantomMoves(state);
    if (moves.length === 0) return null;
    const policeNodes = pub.policeUnits.map((u) => u.node);
    const nextSlot = pub.slot + 1;
    const isNextReveal = pub.revealSlots.includes(nextSlot);
    const justRevealed = pub.revealSlots.includes(pub.slot);
    const curMinDist = Math.min(...policeNodes.map((pn) => hopDist(secret.currentNode, pn, false)));
    const singleMoves = moves.filter((m) => !m.activateDoubleMove);
    const allSinglesThreatened =
      singleMoves.length > 0 &&
      singleMoves.every((m) => Math.min(...policeNodes.map((pn) => hopDist(m.toNode, pn, false))) <= 1);

    let bestScore = -1e9;
    let bestIdx = 0;
    const scored = moves.map((m, idx) => {
      const dists = policeNodes.map((pn) => hopDist(m.toNode, pn, false));
      const minD = Math.min(...dists);
      const sumD = dists.reduce((a, b) => a + Math.min(b, 6), 0);
      const deg = adj.get(m.toNode).all.size;
      const subDeg = adj.get(m.toNode).subway.size;
      const corrDeg = adj.get(m.toNode).corridor.size;

      let score = minD * 38 + sumD * 4.5 + deg * 3.4 + subDeg * 5.0 + corrDeg * 4.0;

      // Corner-trap penalty (discovered in Leg 1 #58 Sawol trap!): avoid low-degree bottlenecks near reveal slots!
      if (deg <= 3) score -= isNextReveal ? 42 : 20;
      if (deg <= 4 && isNextReveal) score -= 14;

      // Avoid immediate capture traps!
      if (minD <= 1) score -= isNextReveal && !m.activateDoubleMove ? 145 : 95;
      if (minD === 2) score -= 12;

      // Shadow Pass economy: save for post-reveal bursts or Sincheon corridor escapes!
      if (m.useBlackTicket) {
        if (m.actualTransport === "corridor") {
          score += curMinDist <= 2 ? 42 : 12;
        } else if (justRevealed && lv >= 3) {
          score += 36; // Classic post-reveal black-ticket vanish!
        } else if (isNextReveal) {
          score -= 45; // Never waste Shadow Pass right ON a reveal slot!
        } else {
          score -= 22;
        }
      }

      // Express 2X timing: emergency escape when ALL single moves are threatened (incl. Reveal-Slot Ambush!)
      if (m.activateDoubleMove) {
        if ((allSinglesThreatened || (isNextReveal && minD <= 1)) && lv >= 3) {
          score += 115; // Reveal-Slot Express 2X Vanish (Leg 1 Discovery #5!)
        } else if (curMinDist <= 1 && lv >= 2) {
          score += 55;
        } else if (justRevealed && minD <= 2 && lv >= 4) {
          score += 28;
        } else if (pub.slot < 7) {
          score -= 60; // Don't burn Express 2X too early!
        } else {
          score -= 35;
        }
      }

      // Ticket preservation for subway
      if (m.actualTransport === "subway" && !m.useBlackTicket && pub.phantomWallet.subway <= 1) {
        score -= 10;
      }

      // Level-based noise (Lv.1 high noise -> Lv.6 deterministic optimal)
      const noiseAmp = lv >= 6 ? 0 : (6 - lv) * 7.5;
      const noise = noiseAmp > 0 ? (Math.random() - 0.5) * noiseAmp : 0;
      const finalScore = score + noise;
      if (finalScore > bestScore) {
        bestScore = finalScore;
        bestIdx = idx;
      }
      return { idx, m, finalScore, minD };
    });

    const chosen = scored[bestIdx];
    return {
      moveIndex: chosen.idx,
      secretThought: `[Local AI Lv.${lv}] #${chosen.m.fromNode}->#${chosen.m.toNode} (${chosen.m.actualTransport}${chosen.m.useBlackTicket ? "/Shadow" : ""}${chosen.m.activateDoubleMove ? "/2X" : ""}), minPoliceDist=${chosen.minD}, score=${chosen.finalScore.toFixed(1)}`,
      publicTaunt: chosen.m.activateDoubleMove ? "Catch me if you can." : "",
    };
  }

  // Detectives AI (uses STRICTLY public state + BeliefSet — ZERO cheating!)
  const moves = legalDetectiveMoves(pub);
  if (moves.length === 0) return null;
  const belief = computeBelief(pub);
  const cands = belief.candidates;
  const post = belief.posteriorMap;
  const otherUnits = pub.policeUnits;

  let bestScore = -1e9;
  let bestIdx = 0;

  for (let idx = 0; idx < moves.length; idx++) {
    const m = moves[idx];
    const u = pub.policeUnits[m.unitIndex];
    let score = 0;

    // 1) Direct capture probability (exact Bayesian posterior at destination!)
    const pHit = post.get(m.toNode) || 0;
    score += pHit * 450;

    // 2) Expected weighted distance reduction & net encirclement (dist 1 & dist 2 over belief)
    let weightedDist = 0;
    let cover1 = 0;
    let totalW = 0;
    for (const c of cands) {
      const w = post.get(c) || 1 / Math.max(1, cands.length);
      const dNew = hopDist(m.toNode, c, false);
      weightedDist += w * dNew;
      if (dNew === 1) cover1 += w;
      totalW += w;
    }
    const meanDist = totalW > 0 ? weightedDist / totalW : 5;
    score -= meanDist * 42;
    score += cover1 * 55;

    // 3) Anti-clustering & distinct-squad triangulation (don't stack next to teammates!)
    for (const o of otherUnits) {
      if (o.index === m.unitIndex) continue;
      const dTeam = hopDist(m.toNode, o.node, false);
      if (dTeam === 1) score -= 11;
    }

    // 4) Subway hub control & late-game Subway Reserve discipline (Leg 2 Discovery #8!)
    const subDeg = adj.get(m.toNode).subway.size;
    score += subDeg * 2.5;
    if (m.transport === "subway" && u.role === "detective") {
      const dBefore = cands.reduce((acc, c) => acc + (post.get(c) || 0) * hopDist(m.fromNode, c, false), 0);
      const gain = dBefore - meanDist;
      if (u.wallet.subway <= 1 && pub.slot < 14 && pHit < 0.30 && gain < 1.3) {
        score -= 48; // Protect final subway ticket for Slots 14-24 containment!
      } else if (gain < 0.7 && pHit < 0.15) {
        score -= u.wallet.subway <= 2 ? 28 : 14;
      }
    }
    if (m.transport === "bus" && u.role === "detective" && u.wallet.bus <= 2 && pHit < 0.1) {
      score -= 8;
    }

    // 5) Free-coop priority bonus: units closest to belief or with direct hit act first!
    if (pub.phase === "policeFreeTurn" && pHit > 0.25) {
      score += 40;
    }

    const noiseAmp = lv >= 6 ? 0 : (6 - lv) * 6.0;
    const noise = noiseAmp > 0 ? (Math.random() - 0.5) * noiseAmp : 0;
    const finalScore = score + noise;
    if (finalScore > bestScore) {
      bestScore = finalScore;
      bestIdx = idx;
    }
  }

  const chosen = moves[bestIdx];
  return {
    moveIndex: bestIdx,
    secretThought: `[Local AI Lv.${lv}] ${chosen.unitId} #${chosen.fromNode}->#${chosen.toNode} (${chosen.transport}), |B|=${cands.length}, pHit=${((post.get(chosen.toNode) || 0) * 100).toFixed(1)}%, score=${bestScore.toFixed(1)}`,
    publicTaunt: "",
  };
}

// ============================================================================
// 6. Match Session Manager (Leg 1 + Leg 2 Role Swap + File-Drop Bridge)
// ============================================================================

let session = null;

function activeSeatOf(pub) {
  if (pub.phase === "phantomTurn" || pub.phase === "phantomDoubleSecond") return "phantom";
  if (pub.phase === "policeFixedTurn" || pub.phase === "policeFreeTurn") return "detectives";
  return null;
}

function buildTurnPayload(state, seat) {
  const { pub, secret } = state;
  const activeSeat = activeSeatOf(pub);
  const belief = computeBelief(pub);
  const legalMoves =
    activeSeat !== seat
      ? []
      : seat === "phantom"
      ? legalPhantomMoves(state)
      : legalDetectiveMoves(pub);

  const beliefSet = new Set(belief.candidates);
  const indexedMoves = legalMoves.map((m, idx) => ({
    moveIndex: idx,
    ...m,
    fromNameKo: nodesById.get(m.fromNode)?.nameKo,
    toNameKo: nodesById.get(m.toNode)?.nameKo,
    ...(seat === "detectives"
      ? {
          inBelief: beliefSet.has(m.toNode),
          beliefProbPct: Number(((belief.posteriorMap.get(m.toNode) || 0) * 100).toFixed(1)),
        }
      : {
          category:
            m.useBlackTicket && m.activateDoubleMove
              ? "shadow+2x"
              : m.activateDoubleMove
              ? "2x"
              : m.useBlackTicket
              ? "shadow"
              : "standard",
        }),
  }));

  const legalMovesHash = sha256Hex(JSON.stringify(indexedMoves)).slice(0, 16);

  const base = {
    protocol: "bokki-duel-v1",
    seat,
    yourTurn: activeSeat === seat && pub.phase !== "finished",
    activeSeat,
    envelope: {
      matchId: pub.matchId,
      leg: pub.leg,
      turnSeq: pub.turnSeq,
      seat,
      legalMovesHash,
    },
    publicState: {
      slot: pub.slot,
      maxSlots: pub.maxSlots,
      revealSlots: pub.revealSlots,
      phase: pub.phase,
      winner: pub.winner,
      turnOrder: pub.turnOrder,
      preset: pub.preset,
      patrolVariant: pub.patrolVariant ?? null,
      rulesHash: pub.rulesHash,
      seedCommitment: pub.seedCommitment,
      policeUnits: pub.policeUnits.map((u) => ({
        index: u.index,
        id: u.id,
        role: u.role,
        node: u.node,
        nameKo: nodesById.get(u.node)?.nameKo,
        wallet: u.wallet,
      })),
      unmovedPoliceIndices: pub.unmovedPoliceIndices,
      activePoliceIndex: pub.activePoliceIndex,
      phantomWallet: pub.phantomWallet,
      lastRevealedSlot: pub.lastRevealedSlot,
      lastRevealedNode: pub.lastRevealedNode,
      lastRevealedNameKo: pub.lastRevealedNode ? nodesById.get(pub.lastRevealedNode)?.nameKo : null,
      transitLog: pub.transitLog,
      recentMoves: pub.moveLog.slice(-6).map((m) => ({
        turnSeq: m.turnSeq,
        slot: m.slot,
        seat: m.seat,
        actor: m.actor,
        publicSummary: m.publicSummary,
        publicTaunt: m.publicTaunt,
      })),
    },
    deduction: {
      beliefCount: belief.candidates.length,
      entropyBits: belief.entropyBits,
      candidates: belief.candidates,
      topSuspects: belief.topSuspects,
    },
    legalMoves: indexedMoves,
    howToSubmit: {
      httpEndpoint: `POST http://${HOST}:${PORT}/api/move`,
      fileDropPath: `duel-arena/move_from_${seat}.json`,
      bodySchema: {
        seat,
        turnSeq: pub.turnSeq,
        legalMovesHash,
        moveIndex: 0,
        secretThought: "brief tactical reasoning (stored privately for post-game audit)",
        publicTaunt: "optional short public radio taunt",
      },
    },
  };

  if (seat === "phantom") {
    base.secretPhantomState = {
      currentNode: secret.currentNode,
      currentNameKo: nodesById.get(secret.currentNode)?.nameKo,
      startNode: secret.startNode,
      policeDistances: pub.policeUnits.map((u) => ({
        id: u.id,
        node: u.node,
        hopDist: hopDist(secret.currentNode, u.node, false),
      })),
      recentTrajectory: secret.trajectory.slice(-6),
    };
  }

  return base;
}

function syncWorkspaceFiles() {
  if (!session) return;
  const st = session.currentState;
  const active = activeSeatOf(st.pub);

  const detFile = path.join(DUEL_DIR, "turn_for_detectives.json");
  const phFile = path.join(DUEL_DIR, "turn_for_phantom.json");
  const statusFile = path.join(DUEL_DIR, "match_status.json");

  // Strictly role-isolated files: delete inactive seat turn file to prevent accidental peeking!
  if (active === "detectives") {
    fs.writeFileSync(detFile, JSON.stringify(buildTurnPayload(st, "detectives"), null, 2));
    if (fs.existsSync(phFile)) fs.unlinkSync(phFile);
  } else if (active === "phantom") {
    fs.writeFileSync(phFile, JSON.stringify(buildTurnPayload(st, "phantom"), null, 2));
    if (fs.existsSync(detFile)) fs.unlinkSync(detFile);
  } else {
    if (fs.existsSync(detFile)) fs.unlinkSync(detFile);
    if (fs.existsSync(phFile)) fs.unlinkSync(phFile);
  }

  const belief = computeBelief(st.pub);
  const statusSummary = {
    matchId: session.matchId,
    leg: session.leg,
    preset: st.pub.preset,
    turnOrder: st.pub.turnOrder,
    seats: session.seats,
    slot: st.pub.slot,
    maxSlots: st.pub.maxSlots,
    phase: st.pub.phase,
    activeSeat: active,
    turnSeq: st.pub.turnSeq,
    winner: st.pub.winner,
    beliefCount: belief.candidates.length,
    entropyBits: belief.entropyBits,
    conservationOk: checkTicketConservation(st.pub).ok,
    legResults: session.legResults,
    updatedAt: new Date().toISOString(),
  };
  fs.writeFileSync(statusFile, JSON.stringify(statusSummary, null, 2));

  if (st.pub.phase === "finished" && !session.archivedLegs.has(session.leg)) {
    session.archivedLegs.add(session.leg);
    const detWinner = st.pub.winner === "detectivesCaptured" || st.pub.winner === "detectivesSurrounded";
    const winningPlayer = detWinner ? session.seats.detectives.name : session.seats.phantom.name;
    session.legResults.push({
      leg: session.leg,
      detectivesPlayer: session.seats.detectives.name,
      phantomPlayer: session.seats.phantom.name,
      winnerSide: detWinner ? "detectives" : "phantom",
      winnerReason: st.pub.winner,
      winningPlayer,
      endSlot: st.pub.slot,
      nearMissCount: st.pub.nearMissCount,
      seedCommitment: st.pub.seedCommitment,
      revealedSeedHex: st.secret.seedHex,
      revealedNonceHex: st.secret.nonceHex,
      phantomStartNode: st.secret.startNode,
      phantomEndNode: st.secret.currentNode,
    });
    const histPath = path.join(HISTORY_DIR, `${session.matchId}-leg${session.leg}.json`);
    fs.writeFileSync(
      histPath,
      JSON.stringify(
        {
          summary: session.legResults[session.legResults.length - 1],
          publicState: st.pub,
          revealedSecret: st.secret,
        },
        null,
        2
      )
    );
  }
}

function startNewMatch(opts = {}) {
  const matchId = opts.matchId || `bokki-${Date.now().toString(36)}`;
  const preset = PRESETS[opts.preset] ? opts.preset : "4d";
  const turnOrder = opts.turnOrder === "fixed" ? "fixed" : "free";
  const seedHex = opts.seedHex || randomSeedHex();

  const leg1State = createGameState({ matchId, leg: 1, preset, turnOrder, seedHex });

  session = {
    matchId,
    leg: 1,
    preset,
    turnOrder,
    leg1PoliceStartNodes: leg1State.pub.policeUnits.map((u) => u.node),
    seats: {
      detectives: {
        name: opts.detectivesName || "Gemini (Antigravity)",
        mode: opts.detectivesMode || "external-agent", // external-agent | human | local-ai
        aiLevel: Number(opts.detectivesAiLevel || 5),
      },
      phantom: {
        name: opts.phantomName || "ChatGPT (Codex)",
        mode: opts.phantomMode || "external-agent",
        aiLevel: Number(opts.phantomAiLevel || 5),
      },
    },
    currentState: leg1State,
    legResults: [],
    archivedLegs: new Set(),
  };

  // Clear stale move files
  for (const fn of ["move_from_detectives.json", "move_from_phantom.json"]) {
    const p = path.join(DUEL_DIR, fn);
    if (fs.existsSync(p)) fs.unlinkSync(p);
  }

  syncWorkspaceFiles();
  maybeScheduleAutoAI();
  return session;
}

function startLeg2RoleSwap() {
  if (!session) throw new Error("No active match");
  // Swap names, modes & AI levels between Detectives and Phantom K!
  const prevDet = { ...session.seats.detectives };
  const prevPh = { ...session.seats.phantom };
  session.leg = 2;
  session.seats = {
    detectives: prevPh,
    phantom: prevDet,
  };
  session.currentState = createGameState({
    matchId: session.matchId,
    leg: 2,
    preset: session.preset,
    turnOrder: session.turnOrder,
    seedHex: randomSeedHex(), // Fresh independent seed (`ISSUE-006`)!
    forcedPoliceNodes: session.leg1PoliceStartNodes, // Duplicate-mirror police layout!
  });

  for (const fn of ["move_from_detectives.json", "move_from_phantom.json"]) {
    const p = path.join(DUEL_DIR, fn);
    if (fs.existsSync(p)) fs.unlinkSync(p);
  }

  syncWorkspaceFiles();
  maybeScheduleAutoAI();
  return session;
}

function submitMove(payload) {
  if (!session) throw new Error("No active match");
  const st = session.currentState;
  const activeSeat = activeSeatOf(st.pub);
  if (!activeSeat) throw new Error("Match is already finished");

  const seat = payload.seat || activeSeat;
  if (seat !== activeSeat) {
    throw new Error(`Seat mismatch: expected active seat '${activeSeat}', got '${seat}'`);
  }
  if (payload.turnSeq != null && Number(payload.turnSeq) !== st.pub.turnSeq) {
    throw new Error(`Stale turnSeq: expected ${st.pub.turnSeq}, got ${payload.turnSeq}`);
  }

  const legalMoves = seat === "phantom" ? legalPhantomMoves(st) : legalDetectiveMoves(st.pub);
  const indexed = legalMoves.map((m, idx) => ({
    moveIndex: idx,
    ...m,
    fromNameKo: nodesById.get(m.fromNode)?.nameKo,
    toNameKo: nodesById.get(m.toNode)?.nameKo,
  }));
  const expectedHash = sha256Hex(JSON.stringify(indexed)).slice(0, 16);
  if (payload.legalMovesHash && payload.legalMovesHash !== expectedHash) {
    throw new Error(`legalMovesHash mismatch: expected ${expectedHash}, got ${payload.legalMovesHash}`);
  }

  const idx = Number(payload.moveIndex);
  if (!Number.isInteger(idx) || idx < 0 || idx >= legalMoves.length) {
    throw new Error(`Invalid moveIndex ${payload.moveIndex} (legal range 0..${legalMoves.length - 1})`);
  }

  applyMove(st, legalMoves[idx], {
    actorName: session.seats[seat].name,
    secretThought: payload.secretThought || "",
    publicTaunt: payload.publicTaunt || "",
  });

  syncWorkspaceFiles();
  maybeScheduleAutoAI();
  return {
    ok: true,
    turnSeq: st.pub.turnSeq,
    slot: st.pub.slot,
    phase: st.pub.phase,
    activeSeat: activeSeatOf(st.pub),
    winner: st.pub.winner,
    conservationOk: checkTicketConservation(st.pub).ok,
  };
}

let aiTimer = null;
function maybeScheduleAutoAI() {
  if (aiTimer) clearTimeout(aiTimer);
  if (!session) return;
  const active = activeSeatOf(session.currentState.pub);
  if (!active) return;
  const cfg = session.seats[active];
  if (cfg.mode !== "local-ai") return;

  // Prevent runaway CPU if BOTH seats are local-ai: pace at 220ms so spectators can watch!
  aiTimer = setTimeout(() => {
    try {
      const curActive = activeSeatOf(session.currentState.pub);
      if (!curActive || session.seats[curActive].mode !== "local-ai") return;
      const pick = pickLocalAIMove(session.currentState, session.seats[curActive].aiLevel);
      if (pick) {
        submitMove({
          seat: curActive,
          moveIndex: pick.moveIndex,
          secretThought: pick.secretThought,
          publicTaunt: pick.publicTaunt,
        });
      }
    } catch (err) {
      console.error("[AutoAI error]", err.message);
    }
  }, 180);
}

// Poll shared workspace file-drop moves (for sandboxed Codex/ChatGPT sessions without localhost HTTP!)
setInterval(() => {
  if (!session) return;
  const active = activeSeatOf(session.currentState.pub);
  if (!active) return;
  const dropPath = path.join(DUEL_DIR, `move_from_${active}.json`);
  if (!fs.existsSync(dropPath)) return;

  try {
    const raw = fs.readFileSync(dropPath, "utf8").trim();
    if (!raw) return;
    const parsed = JSON.parse(raw);
    fs.unlinkSync(dropPath);
    const res = submitMove(parsed);
    fs.writeFileSync(
      path.join(DUEL_DIR, "last_move_ack.json"),
      JSON.stringify({ accepted: true, seat: active, result: res, at: new Date().toISOString() }, null, 2)
    );
  } catch (err) {
    // Move malformed file aside so it doesn't loop forever
    try {
      fs.renameSync(dropPath, dropPath + ".rejected");
    } catch {}
    fs.writeFileSync(
      path.join(DUEL_DIR, "last_move_ack.json"),
      JSON.stringify({ accepted: false, seat: active, error: err.message, at: new Date().toISOString() }, null, 2)
    );
  }
}, 250);

// Initialize default Leg 1 Match Room: Gemini (Detectives) vs ChatGPT (Phantom K)
startNewMatch({
  preset: "4d",
  turnOrder: "free",
  detectivesName: "Gemini (Antigravity)",
  phantomName: "ChatGPT (Codex)",
  detectivesMode: "external-agent",
  phantomMode: "external-agent",
});

// ============================================================================
// 6.5 Swift 6 Real BOKKIAI Bridge (Watch Replay + A/B Benchmark + Rebuild)
// ============================================================================

function parseSwiftWatchOutput(stdout, opts) {
  const lines = stdout.split(/\r?\n/).map((l) => l.trimEnd()).filter(Boolean);
  const startLine = lines.find((l) => l.startsWith("Start:"));
  if (!startLine) throw new Error("Could not parse Start line from bokki-playtest watch");

  const mxStartMatch = startLine.match(/Mr\.X\s*=\s*#(\d+)/);
  const phantomStart = mxStartMatch ? Number(mxStartMatch[1]) : 1;
  const policeMatches = [...startLine.matchAll(/([DP]\d+):#(\d+)\(([^)]+)\)/g)];

  const preset = PRESETS[opts.preset] || PRESETS["4d"];
  const isSurfaceOnly = opts.preset === "2p" || opts.preset === "2p-a" || opts.preset === "2p-ab";
  const policeUnits = policeMatches.map((m, idx) => {
    const id = m[1];
    const isPatrol = id.startsWith("P") || id.startsWith("B");
    return {
      index: idx,
      id,
      role: isPatrol ? "patrol" : "detective",
      color: UNIT_COLORS[idx % UNIT_COLORS.length],
      node: Number(m[2]),
      wallet: isPatrol
        ? { taxi: 999, bus: 999, subway: isSurfaceOnly ? 0 : 999 }
        : { taxi: 10, bus: 8, subway: 4 },
    };
  });

  const simPub = {
    slot: 0,
    maxSlots: rawGraph.maxSlots || 24,
    revealSlots: [...(rawGraph.revealSlots || [3, 8, 13, 18, 24])],
    phase: "phantomTurn",
    policeUnits: policeUnits.map((u) => ({ ...u, wallet: { ...u.wallet } })),
    phantomWallet: { taxi: 4, bus: 3, subway: 3, black: preset.black, doubleMove: 2 },
    transitLog: [],
    lastRevealedSlot: null,
    lastRevealedNode: null,
    policeVisitHistory: [policeUnits.map((u) => u.node)],
  };

  let curPhantom = phantomStart;
  const trajectory = [];
  const frames = [];

  function pushFrame(stepInfo) {
    const belief = computeBelief(simPub);
    frames.push({
      frameIndex: frames.length,
      slot: simPub.slot,
      actor: stepInfo.actor,
      seat: stepInfo.seat,
      summary: stepInfo.summary,
      nearMiss: Boolean(stepInfo.nearMiss),
      arrest: Boolean(stepInfo.arrest),
      isReveal: Boolean(stepInfo.isReveal),
      dToX: stepInfo.dToX ?? null,
      phantomNode: curPhantom,
      policeUnits: simPub.policeUnits.map((u) => ({
        id: u.id,
        role: u.role,
        color: u.color,
        node: u.node,
        wallet: { ...u.wallet },
      })),
      phantomWallet: { ...simPub.phantomWallet },
      transitLog: simPub.transitLog.map((t) => ({ ...t })),
      trajectory: trajectory.map((t) => ({ ...t })),
      lastRevealedNode: simPub.lastRevealedNode,
      beliefCount: belief.candidates.length,
      entropyBits: belief.entropyBits,
      candidates: belief.candidates,
      topSuspects: belief.topSuspects.slice(0, 5),
    });
  }

  pushFrame({ actor: "START", seat: "system", summary: `시작 배치 · K=#${phantomStart} (${nodesById.get(phantomStart)?.nameKo})` });

  let lastWasPhantomDoubleStart = false;
  let pendingPoliceSnapshot = false;

  for (const line of lines) {
    // Slot  1 | Mr.X #34(율하) -> #33(용계) [taxi] | |B|=44 H=5.26b
    const mX = line.match(
      /^Slot\s+(\d+)\s+\|\s+Mr\.X\s+#(\d+)\([^)]*\)\s+->\s+#(\d+)\([^)]*\)\s+(?:🖤\[BLACK via (\w+)\]|\[(\w+)\])(.*?)\|\s+\|B\|=\s*(\d+)/
    );
    if (mX) {
      if (pendingPoliceSnapshot) {
        simPub.policeVisitHistory.push(simPub.policeUnits.map((u) => u.node));
        pendingPoliceSnapshot = false;
      }
      const slot = Number(mX[1]);
      const fromNode = Number(mX[2]);
      const toNode = Number(mX[3]);
      const isBlack = Boolean(mX[4]);
      const actualTransport = mX[4] || mX[5];
      const flags = mX[6] || "";
      const is2xStart = flags.includes("[2X-START]");
      const isReveal = flags.includes("[REVEAL]");
      const publicTicket = isBlack ? "black" : actualTransport;

      simPub.slot = slot;
      curPhantom = toNode;
      if (is2xStart) simPub.phantomWallet.doubleMove = Math.max(0, simPub.phantomWallet.doubleMove - 1);
      simPub.phantomWallet[publicTicket] = Math.max(0, simPub.phantomWallet[publicTicket] - 1);
      if (isReveal) {
        simPub.lastRevealedSlot = slot;
        simPub.lastRevealedNode = toNode;
      }

      const doubleStepTag = is2xStart ? 1 : lastWasPhantomDoubleStart ? 2 : null;
      simPub.transitLog.push({
        slot,
        publicTicket,
        isRevealSlot: isReveal,
        revealedNode: isReveal ? toNode : null,
        isDoubleMoveStep: doubleStepTag,
      });
      trajectory.push({ slot, fromNode, toNode, actualTransport, ticketSpent: publicTicket, usedDoubleMove: Boolean(doubleStepTag) });
      lastWasPhantomDoubleStart = is2xStart;
      if (!is2xStart) pendingPoliceSnapshot = true;

      pushFrame({
        actor: "괴도 K",
        seat: "phantom",
        isReveal,
        summary: `Slot ${slot}: K #${fromNode}→#${toNode} ${nodesById.get(toNode)?.nameKo} [${publicTicket.toUpperCase()}${isBlack ? `/${actualTransport}` : ""}${doubleStepTag ? `·2X-${doubleStepTag}` : ""}]${isReveal ? " 🚨목격" : ""}`,
      });
      continue;
    }

    //         | D1 #26(신천) -> #27(동대구역) [taxi] (dToX=3) 🔥[NEAR-MISS!]
    const mP = line.match(
      /^\s*\|\s+([DP]\d+)\s+#(\d+)\([^)]*\)\s+->\s+#(\d+)\([^)]*\)\s+\[(\w+)\]\s+\(dToX=(\d+)\)(.*)$/
    );
    if (mP) {
      const uid = mP[1];
      const fromNode = Number(mP[2]);
      const toNode = Number(mP[3]);
      const transport = mP[4];
      const dToX = Number(mP[5]);
      const tail = mP[6] || "";
      const u = simPub.policeUnits.find((x) => x.id === uid);
      if (u) {
        u.node = toNode;
        if (u.role === "detective") {
          u.wallet[transport] = Math.max(0, u.wallet[transport] - 1);
          simPub.phantomWallet[transport] += 1;
        }
      }
      const arrest = dToX === 0 || tail.includes("[ARREST");
      const nearMiss = dToX === 1 || tail.includes("[NEAR-MISS");
      if (arrest) simPub.phase = "finished";

      pushFrame({
        actor: uid,
        seat: "detectives",
        dToX,
        nearMiss,
        arrest,
        summary: `${uid}: #${fromNode}→#${toNode} ${nodesById.get(toNode)?.nameKo} [${transport.toUpperCase()}] (d=${dToX})${arrest ? " 🎯검거!" : nearMiss ? " 🔥근접!" : ""}`,
      });
      continue;
    }
  }

  const resLine = lines.find((l) => l.startsWith("=== RESULT:")) || "";
  const winMatch = resLine.match(/GameWinner\.(\w+)\)\s+at\s+Slot\s+(\d+)\s+\|\s+Near-Misses:\s+(\d+)/);
  const summary = {
    winner: winMatch ? winMatch[1] : "unknown",
    endSlot: winMatch ? Number(winMatch[2]) : simPub.slot,
    nearMisses: winMatch ? Number(winMatch[3]) : 0,
    rawResultLine: resLine,
  };

  return { meta: opts, summary, totalFrames: frames.length, frames };
}

function parseSwiftBenchOutput(stdout, opts) {
  const lines = stdout.split(/\r?\n/);
  const rows = [];
  const matrix = [];
  const diagonal = [];
  let violations = 0;

  for (const line of lines) {
    // apex-bench row: Lv.6 APEX Det vs Lv.6 APEX MrX  | DetWR: 44.2% | AvgCap:14.8 | ms(D/X): 0.49 / 17.09 | Violations:0
    const mApex = line.match(
      /^(.+?)\s*\|\s*DetWR:\s*([\d.]+)%\s*\|\s*AvgCap:\s*([\d.]+)\s*\|\s*ms\(D\/X\):\s*([\d.]+)\s*\/\s*([\d.]+)\s*\|\s*Violations:\s*(\d+)/
    );
    if (mApex) {
      violations += Number(mApex[6]);
      rows.push({
        matchup: mApex[1].trim(),
        detWR: Number(mApex[2]),
        avgCap: Number(mApex[3]),
        detMs: Number(mApex[4]),
        mrxMs: Number(mApex[5]),
        violations: Number(mApex[6]),
      });
      continue;
    }

    // matrix row: Det Lv.1 |  25.0% |  10.0% | ...
    const mMat = line.match(/^Det Lv\.(\d+)\s*\|(.+)$/);
    if (mMat) {
      const vals = [...mMat[2].matchAll(/([\d.]+)%/g)].map((x) => Number(x[1]));
      matrix.push({ detLv: Number(mMat[1]), wrByMrXLv: vals });
      continue;
    }

    // diagonal row: Lv.4 | DetWR: 32.5% | AvgCap: 9.8 | <Slot8:12.5% | NM:4.45 | Stuck(All/Any): 5.0%/67.5% ...
    const mDiag = line.match(
      /^Lv\.(\d+)\s*\|\s*DetWR:\s*([\d.]+)%\s*\|\s*AvgCap:\s*([\d.]+)\s*\|\s*<Slot8:\s*([\d.]+)%\s*\|\s*NM:\s*([\d.]+)\s*\|\s*Stuck\(All\/Any\):\s*([\d.]+)%\/([\d.]+)%/
    );
    if (mDiag) {
      diagonal.push({
        lv: Number(mDiag[1]),
        detWR: Number(mDiag[2]),
        avgCap: Number(mDiag[3]),
        earlyLt8Pct: Number(mDiag[4]),
        nearMiss: Number(mDiag[5]),
        stuckAllPct: Number(mDiag[6]),
        stuckAnyPct: Number(mDiag[7]),
      });
      continue;
    }

    const mViol = line.match(/Total BeliefSet Soundness Violations.*?:\s*(\d+)/);
    if (mViol) violations += Number(mViol[1]);
  }

  return {
    id: `${new Date().toISOString().replace(/[:.]/g, "-")}-${(opts.label || opts.mode).replace(/[^a-zA-Z0-9_-]/g, "")}`,
    createdAt: new Date().toISOString(),
    label: opts.label || `${opts.mode}-${opts.preset}-${opts.order}`,
    mode: opts.mode,
    preset: opts.preset,
    order: opts.order,
    games: opts.games,
    violations,
    apexRows: rows,
    matrix,
    diagonal,
  };
}

function listLabSnapshots() {
  if (!fs.existsSync(SNAP_DIR)) return [];
  return fs
    .readdirSync(SNAP_DIR)
    .filter((f) => f.endsWith(".json"))
    .map((f) => {
      try {
        return JSON.parse(fs.readFileSync(path.join(SNAP_DIR, f), "utf8"));
      } catch {
        return null;
      }
    })
    .filter(Boolean)
    .sort((a, b) => (a.isBaseline ? -1 : b.isBaseline ? 1 : (b.createdAt || "").localeCompare(a.createdAt || "")));
}

function readLabExperiments() {
  const p = path.join(LAB_DIR, "experiments.jsonl");
  if (!fs.existsSync(p)) return [];
  return fs
    .readFileSync(p, "utf8")
    .split(/\r?\n/)
    .filter(Boolean)
    .map((line) => {
      try {
        return JSON.parse(line);
      } catch {
        return null;
      }
    })
    .filter(Boolean)
    .reverse();
}

// ============================================================================
// 7. HTTP Server (HTML UI + Zero-Cheat JSON API + Swift Algorithm Lab API)
// ============================================================================

function sendJson(res, status, obj) {
  const body = JSON.stringify(obj);
  res.writeHead(status, {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type",
  });
  res.end(body);
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let data = "";
    req.on("data", (chunk) => {
      data += chunk;
      if (data.length > 256 * 1024) reject(new Error("Body too large"));
    });
    req.on("end", () => {
      if (!data.trim()) return resolve({});
      try {
        resolve(JSON.parse(data));
      } catch (e) {
        reject(new Error("Invalid JSON body"));
      }
    });
    req.on("error", reject);
  });
}

const server = http.createServer(async (req, res) => {
  if (req.method === "OPTIONS") {
    res.writeHead(204, {
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type",
    });
    return res.end();
  }

  const url = new URL(req.url, `http://${HOST}:${PORT}`);
  try {
    if (req.method === "GET" && url.pathname === "/favicon.ico") {
      res.writeHead(204);
      return res.end();
    }

    if (req.method === "GET" && (url.pathname === "/" || url.pathname === "/ai-duel-arena.html")) {
      const html = fs.readFileSync(HTML_PATH, "utf8");
      res.writeHead(200, { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-store" });
      return res.end(html);
    }

    if (req.method === "GET" && url.pathname === "/api/graph") {
      return sendJson(res, 200, {
        cityId: rawGraph.cityId,
        nameKo: rawGraph.nameKo,
        nameEn: rawGraph.nameEn,
        canvasWidth: rawGraph.canvasWidth,
        canvasHeight: rawGraph.canvasHeight,
        gisCanvasWidth: gisAudit?.projection?.canvasWidth || rawGraph.canvasWidth,
        gisCanvasHeight: gisAudit?.projection?.canvasHeight || rawGraph.canvasHeight,
        hasRealGis: Boolean(gisAudit),
        startCardPool: rawGraph.startCardPool,
        nodes: rawGraph.nodes.map((n) => {
          const gn = gisNodesById.get(n.id);
          return gn ? { ...n, gisX: gn.dispX, gisY: gn.dispY, lat: gn.lat, lon: gn.lon } : n;
        }),
        edges: rawGraph.edges,
        rivers: gisAudit?.rivers || null,
        realRailTracks: gisAudit?.realRailTracks || null,
        municipalities: gisAudit?.municipalities || null,
        landmarks: gisAudit?.landmarks || null,
      });
    }

    if (req.method === "POST" && url.pathname === "/api/swift-watch") {
      const body = await readBody(req);
      if (!fs.existsSync(SWIFT_PLAYTEST_BIN)) {
        return sendJson(res, 400, { error: "Release bokki-playtest binary not found. Click 'Rebuild Swift Engine' first." });
      }
      const detLv = Math.max(1, Math.min(6, Number(body.detLv || 5)));
      const mrxLv = Math.max(1, Math.min(6, Number(body.mrxLv || 5)));
      const preset = ["4d", "5d", "2p", "2p-a", "2p-b", "2p-classic"].includes(body.preset) ? body.preset : "4d";
      const order = ["fixed", "flex"].includes(body.order) ? body.order : "fixed";
      const seed = Math.max(1, Number(body.seed || 1983));
      const { stdout } = await execFileAsync(
        SWIFT_PLAYTEST_BIN,
        ["watch", "--det", String(detLv), "--mrx", String(mrxLv), "--seed", String(seed), "--preset", preset, "--order", order],
        { cwd: BOKKIKIT_DIR, timeout: 30000 }
      );
      const replay = parseSwiftWatchOutput(stdout, { detLv, mrxLv, preset, order, seed });
      return sendJson(res, 200, replay);
    }

    if (req.method === "POST" && url.pathname === "/api/swift-bench") {
      const body = await readBody(req);
      if (!fs.existsSync(SWIFT_PLAYTEST_BIN)) {
        return sendJson(res, 400, { error: "Release bokki-playtest binary not found. Click 'Rebuild Swift Engine' first." });
      }
      const mode = body.mode === "matrix" ? "matrix" : "apex-bench";
      const preset = ["4d", "5d", "2p", "2p-a", "2p-b", "2p-classic"].includes(body.preset) ? body.preset : "4d";
      const order = ["fixed", "flex"].includes(body.order) ? body.order : "fixed";
      const games = Math.max(10, Math.min(200, Number(body.games || (mode === "matrix" ? 20 : 40))));
      const label = String(body.label || `${mode}-${preset}-${order}`).slice(0, 48);
      const t0 = Date.now();
      const { stdout } = await execFileAsync(
        SWIFT_PLAYTEST_BIN,
        [mode, "--games", String(games), "--preset", preset, "--order", order],
        { cwd: BOKKIKIT_DIR, timeout: 180000 }
      );
      const snap = parseSwiftBenchOutput(stdout, { mode, preset, order, games, label });
      snap.durationMs = Date.now() - t0;
      const outPath = path.join(SNAP_DIR, `${snap.id}.json`);
      fs.writeFileSync(outPath, JSON.stringify(snap, null, 2));
      return sendJson(res, 200, { ok: true, snapshot: snap });
    }

    if (req.method === "POST" && url.pathname === "/api/swift-rebuild") {
      const t0 = Date.now();
      const testRes = await execFileAsync("swift", ["test"], { cwd: BOKKIKIT_DIR, timeout: 180000 });
      const testMs = Date.now() - t0;
      const t1 = Date.now();
      const buildRes = await execFileAsync("swift", ["build", "-c", "release", "--product", "bokki-playtest"], {
        cwd: BOKKIKIT_DIR,
        timeout: 240000,
      });
      const buildMs = Date.now() - t1;
      return sendJson(res, 200, {
        ok: true,
        testMs,
        buildMs,
        testTail: (testRes.stdout + "\n" + testRes.stderr).trim().split("\n").slice(-6).join("\n"),
        buildTail: (buildRes.stdout + "\n" + buildRes.stderr).trim().split("\n").slice(-4).join("\n"),
      });
    }

    if (req.method === "GET" && url.pathname === "/api/algo-lab") {
      return sendJson(res, 200, {
        binaryReady: fs.existsSync(SWIFT_PLAYTEST_BIN),
        snapshots: listLabSnapshots(),
        experiments: readLabExperiments(),
      });
    }

    if (req.method === "POST" && url.pathname === "/api/algo-lab/note") {
      const body = await readBody(req);
      const entry = {
        at: new Date().toISOString(),
        author: String(body.author || "Gemini / ChatGPT").slice(0, 40),
        issueId: String(body.issueId || "ALGO").slice(0, 20),
        hypothesis: String(body.hypothesis || "").slice(0, 260),
        result: String(body.result || "").slice(0, 260),
        seed: body.seed != null ? Number(body.seed) : null,
      };
      fs.appendFileSync(path.join(LAB_DIR, "experiments.jsonl"), JSON.stringify(entry) + "\n", "utf8");
      return sendJson(res, 200, { ok: true, entry });
    }

    if (req.method === "GET" && url.pathname === "/api/spectator") {
      const revealFlag = url.searchParams.get("reveal") === "1";
      const st = session.currentState;
      const isFinished = st.pub.phase === "finished";
      const allowSecret = revealFlag || isFinished;
      const belief = computeBelief(st.pub);
      const activeSeat = activeSeatOf(st.pub);

      // Build sanitized spectator view (hides secret Phantom K position unless Spectator Reveal or Finished!)
      const sanitizedLog = st.pub.moveLog.map((m) => ({
        turnSeq: m.turnSeq,
        slot: m.slot,
        seat: m.seat,
        actor: m.actor,
        publicSummary: m.publicSummary,
        secretDetail: allowSecret ? m.secretDetail : null,
        secretThought: allowSecret ? m.secretThought : null,
        publicTaunt: m.publicTaunt,
        beliefCount: m.beliefCount,
        entropyBits: m.entropyBits,
      }));

      const activeMoves =
        activeSeat === "detectives"
          ? legalDetectiveMoves(st.pub)
          : activeSeat === "phantom" && allowSecret
          ? legalPhantomMoves(st)
          : [];

      return sendJson(res, 200, {
        matchId: session.matchId,
        leg: session.leg,
        seats: session.seats,
        activeSeat,
        publicState: {
          ...st.pub,
          moveLog: sanitizedLog,
        },
        deduction: {
          beliefCount: belief.candidates.length,
          entropyBits: belief.entropyBits,
          candidates: belief.candidates,
          topSuspects: belief.topSuspects,
        },
        conservation: checkTicketConservation(st.pub),
        secretRevealed: allowSecret,
        secret: allowSecret ? st.secret : null,
        activeMoves,
        legResults: session.legResults,
        serverUrl: `http://${HOST}:${PORT}`,
        duelDir: DUEL_DIR,
      });
    }

    if (req.method === "GET" && url.pathname === "/api/turn") {
      const seat = url.searchParams.get("seat");
      if (seat !== "detectives" && seat !== "phantom") {
        return sendJson(res, 400, { error: "Query param ?seat=detectives or ?seat=phantom is required" });
      }
      return sendJson(res, 200, buildTurnPayload(session.currentState, seat));
    }

    if (req.method === "POST" && url.pathname === "/api/move") {
      const body = await readBody(req);
      const result = submitMove(body);
      return sendJson(res, 200, result);
    }

    if (req.method === "POST" && url.pathname === "/api/new-match") {
      const body = await readBody(req);
      startNewMatch(body);
      return sendJson(res, 200, {
        ok: true,
        matchId: session.matchId,
        leg: session.leg,
        activeSeat: activeSeatOf(session.currentState.pub),
      });
    }

    if (req.method === "POST" && url.pathname === "/api/start-leg2") {
      startLeg2RoleSwap();
      return sendJson(res, 200, {
        ok: true,
        matchId: session.matchId,
        leg: session.leg,
        seats: session.seats,
        activeSeat: activeSeatOf(session.currentState.pub),
      });
    }

    if (req.method === "POST" && url.pathname === "/api/update-seat") {
      const body = await readBody(req);
      const seat = body.seat;
      if (seat !== "detectives" && seat !== "phantom") {
        return sendJson(res, 400, { error: "seat must be detectives or phantom" });
      }
      if (body.name) session.seats[seat].name = String(body.name).slice(0, 40);
      if (body.mode && ["external-agent", "human", "local-ai"].includes(body.mode)) {
        session.seats[seat].mode = body.mode;
      }
      if (body.aiLevel != null) {
        session.seats[seat].aiLevel = Math.max(1, Math.min(6, Number(body.aiLevel)));
      }
      syncWorkspaceFiles();
      maybeScheduleAutoAI();
      return sendJson(res, 200, { ok: true, seats: session.seats });
    }

    if (req.method === "POST" && url.pathname === "/api/step-ai") {
      const body = await readBody(req);
      const st = session.currentState;
      const active = activeSeatOf(st.pub);
      if (!active) return sendJson(res, 400, { error: "Match already finished" });
      const level = Number(body.level || session.seats[active].aiLevel || 5);
      const pick = pickLocalAIMove(st, level);
      if (!pick) return sendJson(res, 400, { error: "No legal moves" });
      const resMove = submitMove({
        seat: active,
        moveIndex: pick.moveIndex,
        secretThought: pick.secretThought,
        publicTaunt: pick.publicTaunt,
      });
      return sendJson(res, 200, { ok: true, seat: active, pick, result: resMove });
    }

    return sendJson(res, 404, { error: "Not found" });
  } catch (err) {
    return sendJson(res, 400, { error: err.message });
  }
});

server.listen(PORT, HOST, () => {
  console.log(`[BOKKI Duel Arena] Live at http://${HOST}:${PORT}`);
  console.log(`[BOKKI Duel Arena] Role-isolated workspace bridge: ${DUEL_DIR}`);
  console.log(`[BOKKI Duel Arena] Loaded Daegu graph: ${rawGraph.nodes.length} nodes, ${rawGraph.edges.length} edges`);
});
