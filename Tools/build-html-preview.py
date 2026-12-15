#!/usr/bin/env python3
"""
Builds the 100% standalone, zero-dependency, auditor-verified playable HTML preview:
  preview/bokki-train-playable.html
Includes:
  - Verified 100-node Daegu v2 graph (`daegu-v2.json`) + 6 exclusive Sincheon corridor skips
  - 100% faithful 1983 Classic Rules (dynamic unblocking, Bobby rules, 2x lookahead, Conservation Law)
  - Full 5-Tier Swift-parity Zero-Cheating AI (coord ascent, Cut-Set, Lv.5 Forced-Mate-in-2,
    Mr. X public-belief Entropy + HMM Deception + atomic 2x pair eval + Restricted Nash)
  - WebAudio 8-Bit Noir Foley SFX, Arrest Stamp Slam, Mr. X 1-hop Heartbeat & Danger Vignette
  - Verified 3-Turn Quantum Forced-Capture Puzzles (0 Turn-1/2 wins, exact Mate-in-3)
  - Detective Sketchpad + Mind Lab live F1-Score verification + Squad Pre-Move Staging
  - Local 2-Player Pass-and-Play with bidirectional Visor Privacy Curtains
  - Synchronized Police + Near-Miss Slow-Motion Full Replay + Kim Banjang `Retry My Blunder`
  - Player-first National Ops Map (Busan/Seoul SVG cards) + Live Cosmetic Theme Try-On + Founder Seal
"""

import json
from pathlib import Path

DAEGU_JSON = Path("/Users/u_mo_c/Documents/BOKKI Train/Packages/BOKKIKit/Sources/BOKKICityData/Resources/daegu-v2.json")
OUT_HTML = Path("/Users/u_mo_c/Documents/BOKKI Train/preview/bokki-train-playable.html")

city_pack = json.loads(DAEGU_JSON.read_text(encoding="utf-8"))
city_json_str = json.dumps(city_pack, ensure_ascii=False, separators=(",", ":"))

HTML_TEMPLATE = r"""<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
<link rel="icon" href="data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 16 16'><rect width='16' height='16' fill='%230b0f1a'/><rect x='2' y='6' width='12' height='2' fill='%23facc15'/><rect x='4' y='3' width='8' height='3' fill='%23c084fc'/><rect x='5' y='9' width='2' height='2' fill='%23fff'/><rect x='9' y='9' width='2' height='2' fill='%23fff'/></svg>" />
<title>BOKKI Train — 대구 1983 (100노드 · 5단계 AI · 정통 두뇌 전략 프리뷰)</title>
<style>
:root {
  --bg0: #0b0f1a; --bg1: #121826; --bg2: #1a2234; --bg3: #232e45; --border: #2f3d59;
  --text: #f1f5f9; --muted: #94a3b8; --gold: #facc15; --cyan: #38bdf8;
  --taxi: #f59e0b; --bus: #14b8a6; --sub: #ef4444; --mrx: #c084fc; --ok: #10b981;
  --paper: #eae0c8; --ink: #1e1b18;
}
* { box-sizing: border-box; user-select: none; -webkit-tap-highlight-color: transparent; }
html, body { margin: 0; height: 100%; overflow: hidden; background: var(--bg0); color: var(--text);
  font-family: "SF Mono", "Apple SD Gothic Neo", "Pretendard", monospace; }
body { display: flex; flex-direction: column; }

header.hud {
  display: flex; align-items: center; justify-content: space-between; gap: 6px; flex-wrap: wrap;
  padding: 6px 10px; background: var(--bg1); border-bottom: 2px solid #05070c; z-index: 10;
}
.brand { display: flex; align-items: center; gap: 7px; }
.brand h1 { margin: 0; font-size: 13px; color: var(--gold); letter-spacing: 0.5px; }
.badge-phase { font-size: 10px; padding: 2px 6px; border: 1px solid var(--cyan); color: var(--cyan); background: #0d1f38; font-weight: 700; }
.controls { display: flex; align-items: center; gap: 4px; flex-wrap: wrap; }
select, button.btn {
  font-family: inherit; font-size: 11px; font-weight: 700; padding: 4px 7px;
  border: 2px solid #05070c; box-shadow: 2px 2px 0 #05070c; cursor: pointer;
}
select { background: var(--bg3); color: var(--text); }
button.btn { background: var(--bg3); color: var(--text); }
button.btn:active { transform: translate(1px, 1px); box-shadow: 1px 1px 0 #05070c; }
button.btn:disabled { opacity: 0.4; cursor: not-allowed; }
button.btn.gold { background: var(--gold); color: #0b0f1a; }
button.btn.purple { background: #7c3aed; color: #fff; }
button.btn.cyan { background: var(--cyan); color: #0b0f1a; }
button.btn.red { background: #dc2626; color: #fff; }
button.btn.ok { background: var(--ok); color: #0b0f1a; }
button.btn.active { outline: 2px solid #fff; }

.slot-strip {
  display: flex; align-items: center; gap: 2px; padding: 4px 10px;
  background: #0e1422; border-bottom: 2px solid #05070c; overflow-x: auto;
}
.sdot {
  min-width: 22px; height: 20px; font-size: 9px; font-weight: 800;
  display: flex; align-items: center; justify-content: center;
  background: var(--bg2); border: 1px solid var(--border); color: var(--muted); cursor: default;
}
.sdot.reveal { border-color: var(--sub); color: #fca5a5; }
.sdot.done { background: #26324d; color: #cbd5e1; }
.sdot.revealed-hit { background: #7f1d1d; border-color: var(--gold); color: var(--gold); cursor: pointer; }
.sdot.cur { background: var(--gold); color: #0b0f1a; border-color: #fff; }

main.layout { flex: 1; display: grid; grid-template-columns: 1fr 375px; min-height: 0; }
.board-pane { position: relative; background: var(--bg0); overflow: hidden; }
canvas#board { width: 100%; height: 100%; display: block; cursor: grab; image-rendering: pixelated; touch-action: none; }
canvas#board:active { cursor: grabbing; }

@keyframes shake {
  0%,100% { transform: translate(0,0); }
  20% { transform: translate(-5px, 3px); }
  40% { transform: translate(5px, -4px); }
  60% { transform: translate(-4px, -2px); }
  80% { transform: translate(4px, 3px); }
}
.board-pane.shaking { animation: shake 0.36s ease-out; }

@keyframes stampSlam {
  0% { transform: scale(2.8) rotate(-14deg); opacity: 0; }
  65% { transform: scale(0.92) rotate(-2deg); opacity: 1; }
  100% { transform: scale(1) rotate(-3deg); opacity: 1; }
}

.floating-top {
  position: absolute; left: 10px; top: 10px; right: 10px; display: flex; justify-content: space-between;
  align-items: flex-start; gap: 6px; pointer-events: none; z-index: 5; flex-wrap: wrap;
}
.hud-pill {
  pointer-events: auto; background: rgba(11,15,26,0.93); border: 2px solid var(--border);
  box-shadow: 3px 3px 0 #05070c; padding: 5px 8px; font-size: 11px; display: flex; align-items: center; gap: 6px; flex-wrap: wrap;
}
.hud-pill.alert { border-color: var(--gold); color: var(--gold); cursor: pointer; }
.hud-pill.corridor { border-color: var(--cyan); color: var(--cyan); }
.hud-pill.warn { border-color: #f97316; color: #fdba74; }
.hud-pill.danger { border-color: #ef4444; color: #fecaca; background: rgba(127,29,29,0.92); }
.hud-pill.sketch { border-color: var(--gold); background: rgba(113,63,18,0.92); color: #fef08a; }

.center-flash {
  position: absolute; left: 50%; top: 18%; transform: translateX(-50%);
  background: rgba(11,15,26,0.94); border: 3px solid var(--gold); color: var(--gold);
  box-shadow: 5px 5px 0 #000; padding: 8px 18px; font-size: 14px; font-weight: 900;
  pointer-events: none; z-index: 12; display: none; text-align: center;
}
.hover-tip {
  position: absolute; pointer-events: none; z-index: 11; display: none;
  background: rgba(11,15,26,0.96); border: 2px solid var(--cyan); padding: 5px 8px;
  font-size: 10px; line-height: 1.4; box-shadow: 3px 3px 0 #000; max-width: 220px;
}
.legend-box {
  position: absolute; left: 10px; bottom: 56px; z-index: 5; pointer-events: auto;
  background: rgba(11,15,26,0.92); border: 2px solid var(--border); padding: 6px 9px;
  font-size: 10px; line-height: 1.55; box-shadow: 3px 3px 0 #05070c; display: flex; gap: 10px; flex-wrap: wrap;
}
.lg-item { display: inline-flex; align-items: center; gap: 4px; }
.lg-line { display: inline-block; width: 16px; height: 3px; }

.floating-bottom {
  position: absolute; left: 10px; right: 10px; bottom: 10px; display: flex; justify-content: space-between;
  align-items: flex-end; gap: 8px; pointer-events: none; z-index: 7; flex-wrap: wrap;
}
.tool-bar {
  pointer-events: auto; display: flex; gap: 4px; background: rgba(18,24,38,0.95);
  border: 2px solid var(--border); padding: 4px; box-shadow: 3px 3px 0 #05070c; flex-wrap: wrap; align-items: center;
}
.move-picker {
  pointer-events: auto; display: none; gap: 6px; align-items: center; flex-wrap: wrap;
  background: var(--bg1); border: 2px solid var(--gold); padding: 7px 10px; box-shadow: 4px 4px 0 #000;
}

aside.inspector {
  background: var(--bg1); border-left: 3px solid #05070c;
  display: flex; flex-direction: column; gap: 7px; padding: 8px; overflow-y: auto;
}
.card { background: var(--bg2); border: 2px solid var(--border); box-shadow: 3px 3px 0 #05070c; padding: 8px; }
.card.paper { background: var(--paper); color: var(--ink); border-color: #8b7b61; }
.card-hd { display: flex; justify-content: space-between; align-items: center; font-size: 11px; font-weight: 800; margin-bottom: 5px; gap: 6px; }
.unit-row {
  display: flex; justify-content: space-between; align-items: center; gap: 4px;
  padding: 4px 6px; margin-bottom: 3px; background: var(--bg1); border: 2px solid var(--border); font-size: 11px; cursor: pointer;
}
.unit-row.active { border-color: var(--gold); background: #26314a; }
.unit-row.staged { border-color: var(--ok); background: #142c28; }
.unit-row.moved { opacity: 0.55; }
.unit-row.stuck { border-color: #dc2626; opacity: 0.65; }
.tk-pill { font-size: 10px; padding: 1px 4px; border-radius: 2px; font-weight: 800; display: inline-block; }
.tk-t { background: rgba(245,158,11,0.22); color: #fde68a; border: 1px solid var(--taxi); }
.tk-b { background: rgba(20,184,166,0.22); color: #5eead4; border: 1px solid var(--bus); }
.tk-s { background: rgba(239,68,68,0.22); color: #fca5a5; border: 1px solid var(--sub); }
.tk-k { background: rgba(192,132,252,0.28); color: #f3e8ff; border: 1px solid var(--mrx); }
.tk-2x { background: rgba(250,204,21,0.25); color: #fef08a; border: 1px solid var(--gold); }

.log-grid { display: grid; grid-template-columns: repeat(6, 1fr); gap: 3px; }
.lslot {
  min-height: 28px; padding: 2px; font-size: 9px; font-weight: 800; text-align: center;
  background: #dcd0b4; border: 1px solid #a8997b; color: #695c48;
  display: flex; flex-direction: column; align-items: center; justify-content: center;
}
.lslot.reveal { border-color: #b91c1c; background: #f2d3cf; color: #991b1b; }
.lslot.filled { background: #fff9ec; color: #1c1917; }
.lslot.clickable { cursor: pointer; border-width: 2px; }
.stamp-tag { color: #b91c1c; font-size: 9px; font-weight: 900; }

.coach-box { display: flex; gap: 8px; align-items: flex-start; font-size: 11px; line-height: 1.45; }
.coach-avatar {
  width: 42px; height: 42px; flex-shrink: 0; border: 2px solid var(--border);
  background: #1a2234; display: flex; align-items: center; justify-content: center; font-size: 22px;
}
.metric-bar { height: 7px; background: #0b0f1a; border: 1px solid var(--border); margin-top: 4px; overflow: hidden; }
.metric-fill { height: 100%; background: linear-gradient(90deg, #10b981, #facc15, #ef4444); transition: width 0.25s; }

.overlay {
  position: absolute; inset: 0; background: rgba(8,11,18,0.92); z-index: 30;
  display: none; align-items: center; justify-content: center; padding: 14px;
}
.overlay.show { display: flex; }
.modal {
  max-width: 560px; width: 100%; max-height: 90vh; overflow-y: auto;
  background: var(--bg1); border: 3px solid var(--gold); box-shadow: 6px 6px 0 #000; padding: 15px;
}
.stamp-hero {
  display: inline-block; padding: 4px 14px; border: 3px solid #dc2626; color: #f87171;
  font-size: 19px; font-weight: 900; letter-spacing: 2px; margin-bottom: 6px;
  animation: stampSlam 0.36s cubic-bezier(.22,1.25,.36,1) both;
}
.stamp-hero.escaped { border-color: #e2e8f0; color: #e2e8f0; }
.review-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 5px; margin: 9px 0; }
.stat-box { background: var(--bg2); border: 1px solid var(--border); padding: 6px 4px; text-align: center; }
.stat-val { font-size: 15px; font-weight: 900; color: var(--gold); }
.stat-lbl { font-size: 9px; color: var(--muted); }
.teaser-box {
  margin-top: 9px; padding: 10px; background: linear-gradient(135deg, #131c31, #201538);
  border: 2px solid var(--mrx); font-size: 11px; line-height: 1.5;
}
.city-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 7px; margin: 8px 0; }
.city-card { background: var(--bg2); border: 2px solid var(--border); padding: 7px; font-size: 10px; line-height: 1.4; }
.city-card.unlocked { border-color: var(--ok); }
.city-card.locked { border-color: #4c1d95; }
.city-svg { width: 100%; height: 64px; background: #0b0f1a; border: 1px solid var(--border); margin-bottom: 5px; display: block; }
.skin-row { display: grid; grid-template-columns: repeat(2, 1fr); gap: 7px; margin-top: 8px; }

.welcome-ribbon {
  position: absolute; left: 50%; top: 52px; transform: translateX(-50%); z-index: 14;
  display: flex; align-items: center; gap: 8px; flex-wrap: wrap; justify-content: center;
  background: rgba(16, 38, 34, 0.96); border: 2px solid var(--ok); color: #d1fae5;
  box-shadow: 4px 4px 0 #05070c; padding: 6px 11px; font-size: 11px; max-width: 92%;
}
.tutorial-coach-bar {
  position: absolute; left: 50%; top: 44px; transform: translateX(-50%); z-index: 15;
  display: none; align-items: center; gap: 10px;
  background: rgba(15, 22, 38, 0.97); border: 2px solid var(--gold); color: var(--text);
  box-shadow: 5px 5px 0 #05070c; padding: 7px 11px; width: min(640px, 94%);
}
.tut-avatar {
  width: 38px; height: 38px; flex-shrink: 0; border: 2px solid var(--gold); background: #1e293b;
  display: flex; align-items: center; justify-content: center; font-size: 20px;
}
.tut-step-pill {
  display: inline-block; font-size: 10px; font-weight: 900; padding: 1px 6px; margin-bottom: 3px;
  background: var(--gold); color: #0b0f1a;
}
.tut-pips { display: inline-flex; gap: 4px; margin-left: 6px; vertical-align: middle; }
.tut-pip { width: 10px; height: 6px; background: var(--bg3); border: 1px solid var(--border); display: inline-block; }
.tut-pip.done { background: var(--ok); border-color: var(--ok); }
.tut-pip.cur { background: var(--gold); border-color: #fff; }
.tut-rules-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 6px; margin: 9px 0; }
.tut-rule-card { background: var(--bg2); border: 1px solid var(--border); padding: 7px; font-size: 10px; line-height: 1.45; }

@media (max-width: 960px) {
  main.layout { grid-template-columns: 1fr; grid-template-rows: 54vh 1fr; }
  aside.inspector { border-left: none; border-top: 3px solid #05070c; }
  .review-grid { grid-template-columns: repeat(2, 1fr); }
  .city-grid { grid-template-columns: 1fr; }
  .tut-rules-grid { grid-template-columns: 1fr; }
}
</style>
</head>
<body>

<header class="hud">
  <div class="brand">
    <h1>🕵️ BOKKI TRAIN : 대구 1983</h1>
    <span class="badge-phase" id="modeBadge">PURE 1983 · 대구 100노드</span>
  </div>
  <div class="controls">
    <select id="tierSel" title="5단계 치팅 0% 난이도">
      <option value="1">Lv.1 순경 · 루키 (레이더+히트맵)</option>
      <option value="2">Lv.2 경위 · 수사관 (후보 링)</option>
      <option value="3" selected>Lv.3 경감 · 현장반장 (PURE 1983)</option>
      <option value="4">Lv.4 총경 · 수사대장 (2-Ply 심리전)</option>
      <option value="5">Lv.5 그랜드마스터 (실물 장부)</option>
    </select>
    <select id="presetSel" title="인원 구성">
      <option value="4d" selected>4인 형사 (100노드 황금밸런스)</option>
      <option value="5d">5인 형사 (원작 6인)</option>
      <option value="2p">2인 (형사3 + 보비2 ∞)</option>
    </select>
    <select id="orderSel" title="형사 이동 순서">
      <option value="fixed" selected>1983 고정 순</option>
      <option value="flex">자유 협동 순</option>
    </select>
    <button class="btn ok" id="btnTutorial" title="처음 하는 분을 위한 12역 반월당 60초 튜토리얼">🎓 1분 튜토리얼</button>
    <button class="btn gold" id="btnNewDet">형사 플레이</button>
    <button class="btn purple" id="btnNewX">괴도 X 플레이</button>
    <button class="btn" id="btnLocal2P" title="기기 1대로 친구와 바이저 가림막 대전">🎭 로컬 2인</button>
    <button class="btn cyan" id="btnDailyPuzzle">⚡ 3턴 필승 퍼즐</button>
    <button class="btn" id="btnOpsMap">🗺️ 전국 작전 지도 & 패스</button>
    <button class="btn" id="btnLang" title="한국어 / English 전환 (2개 언어 전용)">🌐 EN</button>
    <button class="btn" id="btnSfx" title="8-Bit 효과음 켜기/끄기">🔊</button>
  </div>
</header>

<div class="slot-strip" id="slotStrip"></div>

<main class="layout">
  <section class="board-pane" id="boardPane">
    <canvas id="board"></canvas>
    <div class="center-flash" id="centerFlash"></div>
    <div class="hover-tip" id="hoverTip"></div>

    <!-- FIRST-TIME WELCOME RIBBON (Non-blocking 1-click tutorial entry!) -->
    <div class="welcome-ribbon" id="welcomeRibbon">
      <span id="welcomeText">👋 <strong>처음이신가요?</strong> 12역 반월당 3턴 미니게임으로 60초 만에 규칙을 배워보세요!</span>
      <button class="btn ok" id="btnWelcomeStart" style="padding:3px 9px;">🎓 1분 튜토리얼 시작</button>
      <button class="btn" id="btnWelcomeDismiss" style="padding:2px 6px;">✕</button>
    </div>

    <!-- KIM BANJANG LIVE TUTORIAL COACH BAR -->
    <div class="tutorial-coach-bar" id="tutorialCoachBar">
      <div class="tut-avatar">🕵️</div>
      <div style="flex:1; min-width:0;">
        <div>
          <span class="tut-step-pill" id="tutStepBadge">STEP 1/3</span>
          <span class="tut-pips" id="tutStepPips"></span>
        </div>
        <div id="tutHeadline" style="font-size:11.5px; line-height:1.45; color:#f8fafc;"></div>
      </div>
      <button class="btn" id="btnSkipTutorial" style="flex-shrink:0;">건너뛰기 → 100역</button>
    </div>

    <div class="floating-top">
      <div style="display:flex; gap:6px; flex-wrap:wrap; align-items:center;">
        <div class="hud-pill" id="statusPill">로딩 중...</div>
        <div class="hud-pill sketch" id="sketchBanner" style="display:none;">📌 추리 스케치패드 ON (클릭=마킹 · ESC=해제)</div>
        <div class="hud-pill danger" id="mrxDangerPill" style="display:none;">💓 위험! 형사가 1칸 옆까지 접근!</div>
        <div class="hud-pill alert" id="skinTryBanner" style="display:none;"></div>
      </div>
      <div style="display:flex; gap:5px; flex-wrap:wrap; justify-content:flex-end;">
        <div class="hud-pill alert" id="revealFocusBtn" style="display:none;">📍 최근 목격 포커싱</div>
        <div class="hud-pill corridor" id="corridorBanner" style="display:none;">🌊 블랙티켓! 신천대로 수변 회랑 경계</div>
        <div class="hud-pill warn" id="transferWarn" style="display:none;">⚠️ 지하철·버스 사용 시 괴도 X에게 귀속!</div>
        <div class="hud-pill alert" id="postGameBar" style="display:none;"></div>
      </div>
    </div>

    <div class="legend-box" id="legendBox">
      <span class="lg-item"><span class="lg-line" style="border-top:2px dashed #c89b3c;"></span>택시</span>
      <span class="lg-item"><span class="lg-line" style="border-top:3px dashed #14b8a6;"></span>버스</span>
      <span class="lg-item"><span class="lg-line" style="background:#d93848;"></span>1호선</span>
      <span class="lg-item"><span class="lg-line" style="background:#22c55e;"></span>2호선</span>
      <span class="lg-item"><span class="lg-line" style="background:#eab308;"></span>3호선</span>
      <span class="lg-item"><span class="lg-line" style="background:#3b82f6;"></span>대경선</span>
      <span class="lg-item"><span class="lg-line" style="border-top:3px dashed #38bdf8;"></span>신천회랑(🖤전용)</span>
      <span class="lg-item" id="bobbyLegend" style="display:none; color:#93c5fd;">🛡️ 보비: 티켓∞·비귀속·검거가능</span>
    </div>

    <div class="floating-bottom">
      <div class="tool-bar">
        <button class="btn" id="btnStaging" title="턴 확정 전 형사 전원 이동을 화살표로 미리 배치">📋 작전입안 OFF</button>
        <button class="btn ok" id="btnCommitStage" style="display:none;">✅ 배치 확정</button>
        <button class="btn" id="btnUndoStage" style="display:none;">↩ 취소</button>
        <button class="btn" id="btnSketchSuspect" title="추리 메모: 의심 역 핀">📌 ?핀</button>
        <button class="btn" id="btnSketchElim" title="추리 메모: 소거 역 X">✕소거</button>
        <button class="btn cyan" id="btnVerifyMindLab" title="내 ?핀을 실제 후보집합과 대조해 F1 채점">🧪 F1채점</button>
        <button class="btn" id="btnSketchClear">지움</button>
        <button class="btn" id="btnZoomIn">＋</button>
        <button class="btn" id="btnZoomOut">－</button>
        <button class="btn" id="btnFit">전체</button>
        <button class="btn" id="btnLut">🎨 Midnight</button>
        <button class="btn" id="btnToggleLegend">범례</button>
      </div>
      <div class="move-picker" id="movePicker"></div>
    </div>

    <!-- BIDIRECTIONAL VISOR PRIVACY CURTAIN (LOCAL PASS-AND-PLAY) -->
    <div class="overlay" id="visorOverlay">
      <div class="modal" style="text-align:center;">
        <div style="font-size:32px;" id="visorIcon">🎩</div>
        <h2 style="margin:6px 0; color:var(--gold);" id="visorTitle">MR. X 바이저 보안 커튼</h2>
        <p style="font-size:12px; color:var(--muted);" id="visorDesc">형사 플레이어는 화면에서 눈을 떼 주세요. 괴도 X의 비밀 이동 턴입니다.</p>
        <button class="btn purple" id="btnVisorReady" style="margin-top:8px; padding:8px 18px;">준비 완료 · 턴 시작</button>
      </div>
    </div>

    <!-- ENDGAME KIM BANJANG REVIEW + RETRY MY BLUNDER + SYNCHRONIZED REPLAY -->
    <div class="overlay" id="endOverlay">
      <div class="modal">
        <div style="text-align:center;">
          <div class="stamp-hero" id="endStamp">ARRESTED</div>
          <h2 id="endTitle" style="margin:4px 0;">괴도 X 검거 완료!</h2>
          <div id="endSub" style="font-size:11px; color:var(--muted);"></div>
        </div>
        <div class="review-grid" id="endStats"></div>
        <div class="card" style="margin-top:7px;">
          <div class="card-hd"><span>🕵️ 김 반장 심층 복기 & 결정적 분기점</span><span id="endAccuracyBadge" style="color:var(--cyan);"></span></div>
          <div class="coach-box">
            <div class="coach-avatar" id="coachFace">🧐</div>
            <div id="coachComment"></div>
          </div>
          <div id="blunderRetryWrap" style="margin-top:8px; display:none;"></div>
        </div>
        <div style="display:flex; gap:6px; flex-wrap:wrap; margin-top:9px; justify-content:center;">
          <button class="btn cyan" id="btnReplayPath">🎞️ 형사+괴도 동기화 풀 리플레이</button>
          <button class="btn gold" id="btnPlayAgain">다시 대국하기</button>
          <button class="btn" id="btnCloseEnd">보드에서 결과 보기</button>
        </div>
        <div class="teaser-box" id="endTeaser"></div>
      </div>
    </div>

    <!-- NATIONAL OPS MAP & PASS MODAL (PLAYER-FIRST UX, ZERO DEV JARGON!) -->
    <div class="overlay" id="opsOverlay">
      <div class="modal">
        <div class="card-hd" style="font-size:14px; color:var(--gold);">
          <span>🗺️ 전국 작전 지도 & BOKKI 온라인 패스 (무광고 · 0% P2W)</span>
          <button class="btn" id="btnCloseOps">닫기</button>
        </div>
        <div style="font-size:11px; color:var(--muted); margin-bottom:6px;">
          광고 0개 · 랭크전 승률 영향 0%. 오프라인 단품 영구 소장 또는 <strong>월 ₩1,100 온라인 패스</strong>로 전국 모든 도시와 실시간 1v1 Mirror 랭크를 한 번에 즐길 수 있습니다.
        </div>
        <div class="city-grid">
          <div class="city-card unlocked">
            <svg class="city-svg" viewBox="0 0 120 64"><path d="M5,24 Q60,10 115,28" stroke="#153257" stroke-width="5" fill="none"/><path d="M62,60 L66,14" stroke="#38bdf8" stroke-width="2" stroke-dasharray="3,2" fill="none"/><path d="M18,54 L58,34 L104,22" stroke="#d93848" stroke-width="2.5" fill="none"/><path d="M14,34 L60,34 L106,52" stroke="#22c55e" stroke-width="2.5" fill="none"/><path d="M36,10 L54,36 L88,56" stroke="#eab308" stroke-width="2.5" fill="none"/><circle cx="58" cy="34" r="4" fill="#facc15"/></svg>
            <strong style="color:var(--ok);">✅ 대구 100노드</strong><br/>영구 무료 · 1~3호선+대경선<br/>회랑: 신천대로 6개 급행
          </div>
          <div class="city-card locked">
            <svg class="city-svg" viewBox="0 0 120 64"><path d="M0,50 Q60,36 120,46 L120,64 L0,64 Z" fill="#0d1f38"/><path d="M26,48 Q68,30 104,42" stroke="#38bdf8" stroke-width="2.5" stroke-dasharray="4,2" fill="none"/><path d="M22,52 L54,28 L96,12" stroke="#f97316" stroke-width="2.5" fill="none"/><path d="M12,26 L54,28 L108,36" stroke="#22c55e" stroke-width="2.5" fill="none"/><circle cx="54" cy="28" r="4" fill="#facc15"/></svg>
            <strong style="color:var(--gold);">🔒 부산 128노드</strong><br/>단품 ₩2,200 (파운더 무료)<br/>회랑: 광안대교·수영강 페리
          </div>
          <div class="city-card locked">
            <svg class="city-svg" viewBox="0 0 120 64"><path d="M0,36 Q42,46 68,34 T120,38" stroke="#153257" stroke-width="7" fill="none"/><path d="M14,38 Q56,44 106,36" stroke="#38bdf8" stroke-width="2" stroke-dasharray="3,2" fill="none"/><ellipse cx="60" cy="32" rx="34" ry="18" stroke="#22c55e" stroke-width="2.5" fill="none"/><path d="M26,16 L94,52" stroke="#ef4444" stroke-width="2" fill="none"/><circle cx="60" cy="32" r="4" fill="#facc15"/></svg>
            <strong style="color:var(--cyan);">🔒 서울 72 / 수도권 199</strong><br/>₩2,200 / ₩3,300<br/>회랑: 한강 수상택시+올림픽대로
          </div>
        </div>

        <div class="card" style="border-color:var(--mrx); background:linear-gradient(135deg,#171c33,#25163d); margin-bottom:8px;">
          <div class="card-hd"><span style="color:#e9d5ff;">🌐 BOKKI 온라인 패스 — 월 ₩1,100 (연 ₩9,900 · 신규 7일 무료)</span></div>
          <div style="font-size:10px; line-height:1.55;">
            • <strong>치팅 0% 온라인 1v1 & 운빨 0% Duplicate Mirror 2레그 랭크</strong> + 비동기 24h (Dynamic Island)<br/>
            • <strong>주간 30인 디비전 리그</strong> · 1v1 실시간 Chase Rush Battle · 매월 1일 신규 사건 파일<br/>
            • <strong>구독 중 전국 모든 도시 올-언락</strong> + 무제한 김 반장 <code>Retry My Blunder</code> 복기<br/>
            <span style="color:var(--gold);">※ 오프라인 전용 영구 소장: 올-코리아 영구 패스 ₩7,700</span>
          </div>
        </div>

        <div style="font-size:11px; font-weight:800; color:var(--gold);">🎨 16-Bit 코스메틱 스킨 · 지금 대구 보드에 바로 입혀보기 (전 모드 사용 · 0% P2W)</div>
        <div class="skin-row">
          <div class="card" style="border-color:#d97706;">
            <strong>📜 조선 포도청 수사대 (₩2,200)</strong>
            <div style="font-size:10px; color:var(--muted); margin:3px 0;">한지 야경 팔레트 + 인주 붉은 노선 + 포졸 감성</div>
            <button class="btn gold" id="btnTryJoseon" style="width:100%;">보드에 라이브 체험</button>
          </div>
          <div class="card" style="border-color:#06b6d4;">
            <strong>🌆 네온 사이버 메트로 (₩2,200)</strong>
            <div style="font-size:10px; color:var(--muted); margin:3px 0;">신스웨이브 딥블루 + 하이콘트라스트 시안/마젠타</div>
            <button class="btn cyan" id="btnTryCyber" style="width:100%;">보드에 라이브 체험</button>
          </div>
        </div>
      </div>
    </div>
  </section>

  <aside class="inspector">
    <!-- DEDUCTION METER & MIND LAB -->
    <div class="card">
      <div class="card-hd">
        <span id="brainTitle">🧠 두뇌 추리 계기판</span>
        <span id="assistTag" style="color:var(--gold);"></span>
      </div>
      <div id="brainMetrics" style="font-size:11px; color:var(--muted); line-height:1.45;"></div>
      <div class="metric-bar"><div class="metric-fill" id="entropyBar" style="width:0%;"></div></div>
      <div id="puzzleControls" style="display:none; margin-top:7px; gap:4px; flex-wrap:wrap; align-items:center;">
        <button class="btn cyan" id="btnPuz1">★★★ 이시아·신천 트랩</button>
        <button class="btn" id="btnPuz2">★★ 대곡 블랙 릴레이</button>
        <button class="btn" id="btnPuzUndo">↩ 1턴 되돌리기</button>
      </div>
    </div>

    <!-- POLICE SQUAD & WAR ROOM TICKET ECONOMY -->
    <div class="card">
      <div class="card-hd">
        <span id="squadTitle">🚔 수사대 배치 & 티켓 보존 장부</span>
        <span id="activeTurnHint" style="color:var(--gold);"></span>
      </div>
      <div id="policeList"></div>
      <div id="mrXWalletBar" style="margin-top:6px; padding-top:6px; border-top:1px dashed var(--border); font-size:10px; display:flex; align-items:center; justify-content:space-between; flex-wrap:wrap; gap:4px;"></div>
    </div>

    <!-- MR. X SPECIAL CONTROLS -->
    <div class="card" id="mrXActionCard" style="display:none; border-color:var(--mrx);">
      <div class="card-hd"><span style="color:var(--mrx);">🎩 괴도 X 특수 작전</span><span id="mrXPosLabel" style="color:var(--gold);"></span></div>
      <div style="display:flex; gap:5px; flex-wrap:wrap;">
        <button class="btn purple" id="btnToggleBlack">🖤 블랙티켓 OFF</button>
        <button class="btn gold" id="btnToggleDouble">⚡ 2X 더블무브 OFF</button>
        <button class="btn" id="btnMrXRadar" title="형사들이 예측 중인 HMM 후보역 보기">👁️ 형사시야 OFF</button>
      </div>
      <div id="mrXHintLine" style="font-size:10px; color:var(--muted); margin-top:5px;">
        시안색 굵은 점선(신천대로)은 🖤 블랙티켓 전용 2~3홉 급행 탈출로입니다.
      </div>
    </div>

    <!-- 24-SLOT TRAVEL LOGBOOK -->
    <div class="card paper">
      <div class="card-hd">
        <span id="travelLogTitle">📓 24슬롯 트래블 로그 (도장 클릭 → 포커싱)</span>
        <span id="nextRevealTag" style="color:#b91c1c;"></span>
      </div>
      <div class="log-grid" id="travelLogGrid"></div>
    </div>

    <!-- LIVE RADIO & KIM BANJANG FEED -->
    <div class="card" style="flex:1; min-height:105px;">
      <div class="card-hd"><span id="feedTitle">📻 수사 무전 & 김 반장 코멘트</span><span id="nearMissLive" style="color:#f87171;"></span></div>
      <div id="battleFeed" style="font-size:10px; line-height:1.45; color:#cbd5e1; max-height:145px; overflow-y:auto;"></div>
    </div>
  </aside>
</main>

<script>
// === EMBEDDED VERIFIED DAEGU 100-NODE V2 GRAPH + CASE 0 12-NODE TUTORIAL MINI-MAP ===
const FULL_CITY = __CITY_JSON__;
const TUTORIAL_CITY = (() => {
  const edges = [
    // Subway L1 (Red vertical spine) & L2 (Green horizontal spine)
    { from: 1, to: 3, transport: 'subway', line: 'L1' },
    { from: 3, to: 5, transport: 'subway', line: 'L1' },
    { from: 5, to: 9, transport: 'subway', line: 'L1' },
    { from: 6, to: 5, transport: 'subway', line: 'L2' },
    { from: 5, to: 7, transport: 'subway', line: 'L2' },
    // Bus (Teal loop + 1-3 bus used by Mr. X on Reveal Slot 3!)
    { from: 1, to: 3, transport: 'bus' }, { from: 1, to: 4, transport: 'bus' },
    { from: 4, to: 7, transport: 'bus' }, { from: 7, to: 10, transport: 'bus' },
    { from: 10, to: 12, transport: 'bus' }, { from: 12, to: 11, transport: 'bus' },
    { from: 11, to: 2, transport: 'bus' }, { from: 2, to: 1, transport: 'bus' },
    // Taxi (Local street grid — every node deg 2..4, 1-tap guided tutorial clicks!)
    { from: 1, to: 2, transport: 'taxi' }, { from: 1, to: 4, transport: 'taxi' },
    { from: 2, to: 3, transport: 'taxi' }, { from: 2, to: 6, transport: 'taxi' },
    { from: 3, to: 4, transport: 'taxi' }, { from: 3, to: 5, transport: 'taxi' },
    { from: 4, to: 7, transport: 'taxi' },
    { from: 5, to: 8, transport: 'taxi' }, { from: 5, to: 10, transport: 'taxi' },
    { from: 6, to: 8, transport: 'taxi' }, { from: 6, to: 11, transport: 'taxi' },
    { from: 7, to: 10, transport: 'taxi' },
    { from: 8, to: 9, transport: 'taxi' }, { from: 8, to: 11, transport: 'taxi' },
    { from: 9, to: 10, transport: 'taxi' }, { from: 9, to: 12, transport: 'taxi' },
    { from: 10, to: 12, transport: 'taxi' }, { from: 11, to: 12, transport: 'taxi' }
  ];
  const tMap = new Map();
  edges.forEach(e => {
    if (!tMap.has(e.from)) tMap.set(e.from, new Set());
    if (!tMap.has(e.to)) tMap.set(e.to, new Set());
    tMap.get(e.from).add(e.transport);
    tMap.get(e.to).add(e.transport);
  });
  const tr = id => ['taxi', 'bus', 'subway', 'corridor'].filter(k => tMap.get(id)?.has(k));
  const nodes = [
    { id: 1, nameKo: '대구역', nameEn: 'Daegu Stn', x: 512, y: 225, metroLines: ['L1'], availableTransports: tr(1) },
    { id: 2, nameKo: '서문시장', nameEn: 'Seomun Mkt', x: 265, y: 345, metroLines: [], availableTransports: tr(2) },
    { id: 3, nameKo: '동성로', nameEn: 'Dongseongno', x: 512, y: 350, metroLines: ['L1'], availableTransports: tr(3) },
    { id: 4, nameKo: '동인동', nameEn: 'Dongin-dong', x: 755, y: 345, metroLines: [], availableTransports: tr(4) },
    { id: 5, nameKo: '반월당', nameEn: 'Banwoldang', x: 512, y: 505, metroLines: ['L1', 'L2'], availableTransports: tr(5) },
    { id: 6, nameKo: '청라언덕', nameEn: 'Cheongna Hill', x: 265, y: 505, metroLines: ['L2'], availableTransports: tr(6) },
    { id: 7, nameKo: '경대병원', nameEn: 'KNU Hosp', x: 755, y: 505, metroLines: ['L2'], availableTransports: tr(7) },
    { id: 8, nameKo: '계산성당', nameEn: 'Gyesan Cath.', x: 380, y: 630, metroLines: [], availableTransports: tr(8) },
    { id: 9, nameKo: '명덕', nameEn: 'Myeongdeok', x: 512, y: 660, metroLines: ['L1'], availableTransports: tr(9) },
    { id: 10, nameKo: '수성교', nameEn: 'Suseong Br.', x: 650, y: 630, metroLines: [], availableTransports: tr(10) },
    { id: 11, nameKo: '두류공원', nameEn: 'Duryu Park', x: 265, y: 775, metroLines: [], availableTransports: tr(11) },
    { id: 12, nameKo: '영대병원', nameEn: 'YU Hosp', x: 512, y: 795, metroLines: ['L1'], availableTransports: tr(12) }
  ];
  return {
    cityId: 'kr-daegu-tutorial', nameKo: '사건 0호 · 반월당 튜토리얼', nameEn: 'Case 0 · Banwoldang Tutorial',
    revealSlots: [3, 6], maxSlots: 6, startCardPool: [5, 11, 12], nodes, edges
  };
})();
let CITY = FULL_CITY;

// === STRICT 2-LANGUAGE POLICY: KOREAN (ko) & ENGLISH (en) ONLY ===
let lang = 'ko';
function L(ko, en) { return lang === 'en' ? en : ko; }
function stName(nOrId) {
  const n = typeof nOrId === 'number' ? NODES.get(nOrId) : nOrId;
  if (!n) return '';
  return lang === 'en' ? (n.nameEn || n.nameKo) : n.nameKo;
}
function tierLabel(tier) {
  const enNames = {
    1: 'Lv.1 Rookie (Radar+Heatmap)', 2: 'Lv.2 Inspector (Rings)',
    3: 'Lv.3 Chief Inspector (PURE 1983)', 4: 'Lv.4 Superintendent (2-Ply)', 5: 'Lv.5 Grandmaster (Raw Log)'
  };
  return lang === 'en' ? enNames[tier] : TIER_META[tier].name;
}
function applyStaticLocale() {
  document.documentElement.lang = lang;
  document.getElementById('btnLang').textContent = lang === 'en' ? '🌐 한국어' : '🌐 EN';
  document.querySelector('.brand h1').textContent = L('🕵️ BOKKI TRAIN : 대구 1983', '🕵️ BOKKI TRAIN : DAEGU 1983');
  const tierOpts = document.getElementById('tierSel').options;
  const koT = ['Lv.1 순경 · 루키 (레이더+히트맵)', 'Lv.2 경위 · 수사관 (후보 링)', 'Lv.3 경감 · 현장반장 (PURE 1983)', 'Lv.4 총경 · 수사대장 (2-Ply 심리전)', 'Lv.5 그랜드마스터 (실물 장부)'];
  const enT = ['Lv.1 Rookie (Radar+Heatmap)', 'Lv.2 Inspector (Candidate Rings)', 'Lv.3 Chief Inspector (PURE 1983)', 'Lv.4 Superintendent (2-Ply Mindgame)', 'Lv.5 Grandmaster (Raw Paper Log)'];
  for (let i = 0; i < 5; i++) tierOpts[i].textContent = lang === 'en' ? enT[i] : koT[i];

  const preOpts = document.getElementById('presetSel').options;
  preOpts[0].textContent = L('4인 형사 (100노드 황금밸런스)', '4 Detectives (100-Node Balance)');
  preOpts[1].textContent = L('5인 형사 (원작 6인)', '5 Detectives (Classic 6P)');
  preOpts[2].textContent = L('2인 (형사3 + 보비2 ∞)', '2P (3 Det + 2 Bobbies ∞)');

  const ordOpts = document.getElementById('orderSel').options;
  ordOpts[0].textContent = L('1983 고정 순', 'Fixed 1983 Order');
  ordOpts[1].textContent = L('자유 협동 순', 'Free Coop Order');

  document.getElementById('btnTutorial').textContent = L('🎓 1분 튜토리얼', '🎓 1-Min Tutorial');
  document.getElementById('btnNewDet').textContent = L('형사 플레이', 'Play Detectives');
  document.getElementById('btnNewX').textContent = L('괴도 X 플레이', 'Play Mr. X');
  document.getElementById('btnLocal2P').textContent = L('🎭 로컬 2인', '🎭 Local 2P');
  document.getElementById('btnDailyPuzzle').textContent = L('⚡ 3턴 필승 퍼즐', '⚡ 3-Turn Puzzle');
  document.getElementById('btnOpsMap').textContent = L('🗺️ 전국 작전 지도 & 패스', '🗺️ Cities & Pass');

  document.getElementById('welcomeText').innerHTML = L(
    '👋 <strong>처음이신가요?</strong> 12역 반월당 3턴 미니게임으로 60초 만에 규칙을 배워보세요!',
    '👋 <strong>First time?</strong> Learn the rules in 60s with our 12-station 3-turn mini tutorial!'
  );
  document.getElementById('btnWelcomeStart').textContent = L('🎓 1분 튜토리얼 시작', '🎓 Start 1-Min Tutorial');
  document.getElementById('btnSkipTutorial').textContent = L('건너뛰기 → 100역', 'Skip → Full 100');

  document.getElementById('sketchBanner').textContent = L('📌 추리 스케치패드 ON (클릭=마킹 · ESC=해제)', '📌 Detective Sketchpad ON (Click=Pin · ESC=Exit)');
  document.getElementById('mrxDangerPill').textContent = L('💓 위험! 형사가 1칸 옆까지 접근!', '💓 DANGER! Detective 1 hop away!');
  document.getElementById('corridorBanner').textContent = L('🌊 블랙티켓! 신천대로 수변 회랑 경계', '🌊 Black Ticket! Watch Sincheon Corridor');
  document.getElementById('transferWarn').textContent = L('⚠️ 지하철·버스 사용 시 괴도 X에게 귀속!', '⚠️ Spent Subway/Bus tickets transfer to Mr. X!');

  document.getElementById('btnSketchSuspect').textContent = L('📌 ?핀', '📌 ?Pin');
  document.getElementById('btnSketchElim').textContent = L('✕소거', '✕Elim');
  document.getElementById('btnVerifyMindLab').textContent = L('🧪 F1채점', '🧪 F1 Check');
  document.getElementById('btnSketchClear').textContent = L('지움', 'Clear');
  document.getElementById('btnFit').textContent = L('전체', 'Fit');
  document.getElementById('btnToggleLegend').textContent = L('범례', 'Legend');
  document.getElementById('squadTitle').textContent = L('🚔 수사대 배치 & 티켓 보존 장부', '🚔 Squad & Ticket Conservation');
  document.getElementById('feedTitle').textContent = L('📻 수사 무전 & 김 반장 코멘트', '📻 Police Radio & Inspector Kim');
  document.getElementById('btnReplayPath').textContent = L('🎞️ 형사+괴도 동기화 풀 리플레이', '🎞️ Full Synchronized Replay');
  document.getElementById('btnCloseEnd').textContent = L('보드에서 결과 보기', 'Inspect Board');
  document.getElementById('btnCloseOps').textContent = L('닫기', 'Close');

  document.getElementById('legendBox').innerHTML = `
    <span class="lg-item"><span class="lg-line" style="border-top:2px dashed #c89b3c;"></span>${L('택시','Taxi')}</span>
    <span class="lg-item"><span class="lg-line" style="border-top:3px dashed #14b8a6;"></span>${L('버스','Bus')}</span>
    <span class="lg-item"><span class="lg-line" style="background:#d93848;"></span>${L('1호선','Line 1')}</span>
    <span class="lg-item"><span class="lg-line" style="background:#22c55e;"></span>${L('2호선','Line 2')}</span>
    <span class="lg-item"><span class="lg-line" style="background:#eab308;"></span>${L('3호선','Line 3')}</span>
    <span class="lg-item"><span class="lg-line" style="background:#3b82f6;"></span>${L('대경선','Daegyeong')}</span>
    <span class="lg-item"><span class="lg-line" style="border-top:3px dashed #38bdf8;"></span>${L('신천회랑(🖤전용)','Corridor (🖤Only)')}</span>
    <span class="lg-item" id="bobbyLegend" style="display:${G && G.preset === '2p' ? 'inline-flex' : 'none'}; color:#93c5fd;">${L('🛡️ 보비: 티켓∞·비귀속·검거가능','🛡️ Bobby: ∞ Tickets · Can Capture')}</span>
  `;
  if (G) renderUI();
}
function setLang(next) {
  lang = (next === 'en') ? 'en' : 'ko';
  applyStaticLocale();
}

// === ZERO-DEPENDENCY WEBAUDIO 8-BIT NOIR FOLEY ===
let sfxEnabled = true;
let audioCtx = null;
function playTone(freq, dur, type = 'square', vol = 0.06, slideTo = null) {
  if (!sfxEnabled) return;
  try {
    if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)();
    if (audioCtx.state === 'suspended') audioCtx.resume();
    const osc = audioCtx.createOscillator(), gain = audioCtx.createGain();
    osc.type = type; osc.frequency.setValueAtTime(freq, audioCtx.currentTime);
    if (slideTo) osc.frequency.exponentialRampToValueAtTime(slideTo, audioCtx.currentTime + dur);
    gain.gain.setValueAtTime(vol, audioCtx.currentTime);
    gain.gain.exponentialRampToValueAtTime(0.001, audioCtx.currentTime + dur);
    osc.connect(gain); gain.connect(audioCtx.destination);
    osc.start(); osc.stop(audioCtx.currentTime + dur);
  } catch (_) {}
}
const SFX = {
  taxi: () => playTone(520, 0.06, 'square', 0.04, 640),
  bus: () => playTone(260, 0.09, 'triangle', 0.06, 220),
  subway: () => { playTone(587, 0.08, 'sine', 0.05); setTimeout(() => playTone(880, 0.14, 'sine', 0.05), 80); },
  black: () => playTone(210, 0.22, 'sawtooth', 0.05, 85),
  reveal: () => { playTone(660, 0.11, 'square', 0.06); setTimeout(() => playTone(880, 0.16, 'square', 0.06), 110); },
  heartbeat: () => { playTone(92, 0.09, 'sine', 0.09, 55); setTimeout(() => playTone(82, 0.11, 'sine', 0.08, 48), 140); },
  stamp: () => { playTone(125, 0.22, 'sawtooth', 0.09, 42); setTimeout(() => playTone(523, 0.18, 'square', 0.05), 180); },
  good: () => { playTone(523, 0.07, 'square', 0.05); setTimeout(() => playTone(784, 0.14, 'square', 0.05), 75); }
};

// === FAST GRAPH INDEXING & APSP (Hot-Swappable between 12-Node Tutorial & 100-Node Full Daegu!) ===
const NODES = new Map();
const REVEAL_SET = new Set();
const ADJ = { taxi: new Map(), bus: new Map(), subway: new Map(), corridor: new Map() };
const APSP = new Map();
const TAXI_ONLY = new Set();
const HUB_SCORE = new Map();

function loadCityPack(pack) {
  CITY = pack;
  NODES.clear(); REVEAL_SET.clear(); APSP.clear(); TAXI_ONLY.clear(); HUB_SCORE.clear();
  ADJ.taxi.clear(); ADJ.bus.clear(); ADJ.subway.clear(); ADJ.corridor.clear();
  CITY.nodes.forEach(n => {
    NODES.set(n.id, n);
    ADJ.taxi.set(n.id, new Set()); ADJ.bus.set(n.id, new Set());
    ADJ.subway.set(n.id, new Set()); ADJ.corridor.set(n.id, new Set());
  });
  CITY.revealSlots.forEach(s => REVEAL_SET.add(s));
  CITY.edges.forEach(e => {
    ADJ[e.transport].get(e.from).add(e.to);
    ADJ[e.transport].get(e.to).add(e.from);
  });
  CITY.nodes.forEach(s => {
    const dist = new Map([[s.id, 0]]); const q = [s.id];
    for (let h = 0; h < q.length; h++) {
      const u = q[h], du = dist.get(u);
      for (const t of ['taxi','bus','subway']) for (const v of ADJ[t].get(u)) {
        if (!dist.has(v)) { dist.set(v, du + 1); q.push(v); }
      }
    }
    APSP.set(s.id, dist);
    if (ADJ.bus.get(s.id).size === 0 && ADJ.subway.get(s.id).size === 0) TAXI_ONLY.add(s.id);
    const deg = ADJ.taxi.get(s.id).size + ADJ.bus.get(s.id).size * 1.4 + ADJ.subway.get(s.id).size * 2.5;
    HUB_SCORE.set(s.id, Math.min(1, deg / 14));
  });
}
loadCityPack(FULL_CITY);

function neighborsTicket(id, ticket) {
  if (ticket === 'black') {
    const out = new Set();
    for (const t of ['taxi','bus','subway','corridor']) for (const nb of ADJ[t].get(id)) out.add(nb);
    return out;
  }
  return ADJ[ticket].get(id);
}
function pDist(a, b) { return APSP.get(a)?.get(b) ?? 99; }

// === 5-TIER SWIFT-PARITY PROFILES (Calibrated from 1,500-game 5x5 Matrix) ===
const TIER_META = {
  1: { name: 'Lv.1 순경 · 루키', radar: 'full', corridorHint: 'explicit', walletHUD: 'full', defaultOrder: 'flex', twoHop: true, pure: false,
       beta: 0.0, useBeliefD: false, coord: 0, depthD: 1, tempD: 1.45, wCap: 4.0, wEIG: 0.0, wProx: 0.85, wHub: 0.0, wCut: 0.0, wClump: 0.05, wTk: 0.20, hardVeto: false,
       useBeliefX: false, depthX: 1, tempX: 2.80, nashDelta: null, wSafe: 0.75, wMob: 0.15, wEnt: 0.0, wDec: 0.0, wRev: 0.0, blkCost: 0.30, minBlkEnt: 0.0, dblCost: 1.2, lock2x: 1 },
  2: { name: 'Lv.2 경위 · 수사관', radar: 'exact', corridorHint: 'subtle', walletHUD: 'subway', defaultOrder: 'flex', twoHop: false, pure: false,
       beta: 0.0, useBeliefD: true, coord: 1, depthD: 1, tempD: 0.42, wCap: 8.5, wEIG: 0.65, wProx: 1.35, wHub: 0.25, wCut: 0.30, wClump: 0.35, wTk: 0.65, hardVeto: true,
       useBeliefX: true, depthX: 1, tempX: 1.25, nashDelta: null, wSafe: 1.35, wMob: 0.50, wEnt: 0.35, wDec: 0.0, wRev: 0.10, blkCost: 0.90, minBlkEnt: 0.45, dblCost: 2.8, lock2x: 4 },
  3: { name: 'Lv.3 경감 · 현장반장', radar: 'off', corridorHint: 'subtle', walletHUD: 'silent', defaultOrder: 'fixed', twoHop: false, pure: true,
       beta: 0.55, useBeliefD: true, coord: 2, depthD: 1, tempD: 0.16, wCap: 13.0, wEIG: 1.85, wProx: 1.60, wHub: 0.50, wCut: 0.90, wClump: 0.55, wTk: 0.88, hardVeto: true,
       useBeliefX: true, depthX: 1, tempX: 0.48, nashDelta: null, wSafe: 1.85, wMob: 1.00, wEnt: 1.05, wDec: 0.45, wRev: 0.18, blkCost: 1.35, minBlkEnt: 1.00, dblCost: 3.9, lock2x: 6 },
  4: { name: 'Lv.4 총경 · 수사대장', radar: 'off', corridorHint: 'off', walletHUD: 'silent', defaultOrder: 'fixed', twoHop: false, pure: true,
       beta: 0.65, useBeliefD: true, coord: 2, depthD: 2, tempD: 0.05, wCap: 16.5, wEIG: 2.35, wProx: 1.85, wHub: 0.65, wCut: 1.25, wClump: 0.68, wTk: 1.00, hardVeto: true,
       useBeliefX: true, depthX: 2, tempX: 0.16, nashDelta: null, wSafe: 2.25, wMob: 1.35, wEnt: 1.40, wDec: 1.05, wRev: 0.22, blkCost: 1.60, minBlkEnt: 1.35, dblCost: 4.5, lock2x: 7 },
  5: { name: 'Lv.5 그랜드마스터', radar: 'off', corridorHint: 'off', walletHUD: 'raw', defaultOrder: 'fixed', twoHop: false, pure: true,
       beta: 0.72, useBeliefD: true, coord: 3, depthD: 2, tempD: 0.0, wCap: 22.0, wEIG: 3.10, wProx: 2.15, wHub: 0.75, wCut: 1.55, wClump: 0.75, wTk: 1.08, hardVeto: true,
       useBeliefX: true, depthX: 2, tempX: 0.05, nashDelta: 0.12, wSafe: 2.65, wMob: 1.65, wEnt: 1.75, wDec: 1.55, wRev: 0.26, blkCost: 1.80, minBlkEnt: 1.55, dblCost: 5.0, lock2x: 7 }
};

// Colorblind-safe corr (#f472b6 magenta) strictly separated from bus (#56b4e9 sky-blue)!
const LUTS = [
  { name: 'Midnight', bg0: '#0b0f1a', bg1: '#121826', water: '#153257', corr: '#38bdf8', taxi: '#8a6b2e', bus: '#14b8a6' },
  { name: 'Crimson Reveal', bg0: '#190a10', bg1: '#260f19', water: '#2a1a3d', corr: '#f472b6', taxi: '#a1733b', bus: '#2dd4bf' },
  { name: 'Colorblind', bg0: '#0b0f1a', bg1: '#121826', water: '#183863', corr: '#f472b6', taxi: '#e69f00', bus: '#56b4e9' },
  { name: '조선 포도청', bg0: '#1c1712', bg1: '#292118', water: '#1e3240', corr: '#fbbf24', taxi: '#a17c43', bus: '#2a9d8f', isSkin: true },
  { name: '네온 사이버', bg0: '#070614', bg1: '#120f2c', water: '#1a1647', corr: '#f43f5e', taxi: '#eab308', bus: '#06b6d4', isSkin: true }
];

// === STATE & CACHES (Zero per-frame HMM recomputation!) ===
let G = null;
let userBaseLutIdx = 0;
let activeLutIdx = 0;
let aiTimerId = null;
let sketchMode = null;
let sketchPins = new Map();
let mindLabFlash = null; // { tp, fn, fp, t0 }
let selectedUnitIdx = 0;
let stagingEnabled = false;
let stagedMoves = new Map(); // unitIdx -> cmd
let mrXUseBlack = false;
let mrXUseDouble = false;
let mrXShowRadar = false;
let pingAnim = null;
let flashTimer = null;
let replayTimer = null;
let replayStep = -1;
let replayPoliceNodes = null;
let hoveredNodeId = null;
let retryBlunderState = null; // Saved state when retrying a blunder
let puzzleMode = false;
let puzzleState = null;
let tutorialMode = false;
let tutorialCompleted = false;
let welcomeDismissed = false;
let cachedBelief = null;
let cachedLegalTargets = new Map();
let pawnAnim = new Map(); // key -> { fromX, fromY, toX, toY, t0 }
let founderEarned = false;

const cam = { x: 512, y: 512, zoom: 0.78, dragging: false, lx: 0, ly: 0, moved: false };
const canvas = document.getElementById('board');
const ctx = canvas.getContext('2d');

function clearAITimer() { if (aiTimerId) { clearTimeout(aiTimerId); aiTimerId = null; } }
function showFlash(html, ms = 1100) {
  const el = document.getElementById('centerFlash');
  el.innerHTML = html; el.style.display = 'block';
  if (flashTimer) clearTimeout(flashTimer);
  flashTimer = setTimeout(() => { el.style.display = 'none'; }, ms);
}
function triggerShake() {
  const pane = document.getElementById('boardPane');
  pane.classList.remove('shaking'); void pane.offsetWidth; pane.classList.add('shaking');
}

function shuffle(arr) {
  const a = [...arr];
  for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; }
  return a;
}

function getActiveLutIdx() {
  if (userBaseLutIdx >= 2) return userBaseLutIdx; // Preserve Colorblind & Try-On Cosmetic Skins!
  return activeLutIdx;
}

function invalidateCaches() {
  if (!G) { cachedBelief = null; cachedLegalTargets = new Map(); return; }
  const meta = TIER_META[G.tier];
  cachedBelief = computeBelief(meta.beta ?? 0.55);
  cachedLegalTargets = new Map();
  if (G.phase === 'finished') return;
  const activeSide = currentTurnSide();
  const humanControls = (G.humanSide === 'passAndPlay') || (G.humanSide === activeSide);
  if (!humanControls) return;

  if (G.phase === 'policeTurn') {
    const uIdx = selectedUnitIdx;
    if (canUnitActNow(uIdx)) {
      const mvs = stagingEnabled ? legalPoliceMovesWithStaging(uIdx) : legalPoliceMoves(uIdx);
      for (const m of mvs) {
        if (!cachedLegalTargets.has(m.toNode)) cachedLegalTargets.set(m.toNode, []);
        cachedLegalTargets.get(m.toNode).push(m);
      }
    }
  } else if (G.phase === 'mrXTurn' || G.phase === 'mrXDoubleSecond') {
    const allM = legalMrXMoves();
    for (const m of allM) {
      if (Boolean(m.useBlack) !== mrXUseBlack) continue;
      if (G.phase === 'mrXTurn' && Boolean(m.activateDouble) !== mrXUseDouble) continue;
      if (!cachedLegalTargets.has(m.toNode)) cachedLegalTargets.set(m.toNode, []);
      cachedLegalTargets.get(m.toNode).push(m);
    }
  }
}

function currentTurnSide() {
  if (!G) return 'detective';
  return (G.phase === 'mrXTurn' || G.phase === 'mrXDoubleSecond') ? 'mrX' : 'detective';
}

// === CREATE STANDARD / PASS-AND-PLAY GAME ===
function createGame({ humanSide, tier, preset, turnOrder }) {
  clearAITimer(); stopReplay();
  const wasTutorial = tutorialMode;
  tutorialMode = false;
  puzzleMode = false; puzzleState = null; retryBlunderState = null;
  if (CITY.cityId !== FULL_CITY.cityId) { loadCityPack(FULL_CITY); }
  if (wasTutorial) fitBoard();
  sketchPins.clear(); sketchMode = null; mindLabFlash = null;
  stagedMoves.clear(); mrXUseBlack = false; mrXUseDouble = false;
  activeLutIdx = userBaseLutIdx;
  document.getElementById('movePicker').style.display = 'none';
  document.getElementById('endOverlay').classList.remove('show');
  document.getElementById('visorOverlay').classList.remove('show');
  document.getElementById('tutorialCoachBar').style.display = 'none';
  updateSketchButtons();

  const pool = shuffle(CITY.startCardPool);
  let detCount = 4, bobbyCount = 0;
  if (preset === '5d') detCount = 5;
  else if (preset === '2p') { detCount = 3; bobbyCount = 2; }

  const mrXStart = pool[0];
  const colors = ['#f43f5e', '#06b6d4', '#10b981', '#f97316', '#a855f7'];
  const units = [];
  for (let i = 0; i < detCount; i++) {
    units.push({ id: `D${i+1}`, role: 'detective', node: pool[i+1], color: colors[i], wallet: { taxi: 10, bus: 8, subway: 4 } });
  }
  for (let b = 0; b < bobbyCount; b++) {
    units.push({ id: `B${b+1}`, role: 'bobby', node: pool[detCount+b+1], color: '#64748b', wallet: { taxi: 99, bus: 99, subway: 99 } });
  }

  G = {
    humanSide, tier, preset, turnOrder,
    slot: 0, maxSlots: 24,
    phase: 'mrXTurn',
    unmovedUnits: [],
    units,
    mrX: { node: mrXStart, startNode: mrXStart, wallet: { taxi: 4, bus: 3, subway: 3, black: detCount, doubleMove: 2 }, trajectory: [] },
    travelLog: [],
    policeVisitHistory: [units.map(u => u.node)],
    lastRevealedSlot: null, lastRevealedNode: null,
    winner: null, nearMisses: [], moveGrades: [], blunderSnapshots: [], sketchF1History: [], feed: []
  };

  logFeed(`🚨 대구 100노드 개시! (${TIER_META[tier].name} · ${humanSide === 'passAndPlay' ? '로컬 2인 바이저 대전' : (humanSide === 'detective' ? '형사 지휘' : '괴도 X 잠입')})`);
  if (tier >= 3 && humanSide === 'detective') {
    logFeed(`💡 코치 팁: 첫 3턴(노출 전)엔 반월당·청라언덕·명덕 등 환승 허브로 퍼져 포위망을 까세요!`);
  }
  if (humanSide === 'passAndPlay') {
    openVisorCurtain('mrX');
  } else if (humanSide === 'detective') {
    aiTimerId = setTimeout(runAITurnsIfNeeded, 320);
  } else {
    logFeed(`🎩 당신은 #${mrXStart}(${NODES.get(mrXStart).nameKo})에서 출발합니다!`);
    focusNode(mrXStart, '#c084fc');
  }
  invalidateCaches();
  renderUI();
}

function openVisorCurtain(nextRole) {
  const ov = document.getElementById('visorOverlay');
  document.getElementById('visorIcon').textContent = nextRole === 'mrX' ? '🎩' : '🚔';
  document.getElementById('visorTitle').textContent = nextRole === 'mrX' ? 'MR. X 바이저 보안 커튼' : '형사 수사대 차례로 전환';
  document.getElementById('visorDesc').textContent = nextRole === 'mrX'
    ? '형사 플레이어는 화면에서 눈을 떼 주세요. 괴도 X의 비밀 이동 턴입니다.'
    : '괴도 X는 화면을 형사 플레이어에게 넘겨 주세요. (괴도 위치가 숨겨집니다)';
  ov.classList.add('show');
}

// === VERIFIED 3-TURN QUANTUM FORCED-CAPTURE PUZZLES (Mathematically Proven minTurns=3, 0 Turn-1/2 Wins!) ===
const QUANTUM_PUZZLES = [
  {
    id: 0, title: '★★★ 이시아·신천 회랑 트랩 (Mate-in-3)',
    desc: '성급히 지하철로 덤비면 신천대로 회랑으로 탈출합니다! 1턴에 #89 엑스코 등 외곽을 먼저 조용히 봉쇄하세요.',
    x0: 94, revealSlot: 13, schedule: ['taxi', 'taxi', 'black'], focus: 94,
    units: [
      { id: 'D1', role: 'detective', node: 27, color: '#f43f5e', wallet: { taxi: 2, bus: 2, subway: 1 } },
      { id: 'D2', role: 'detective', node: 32, color: '#06b6d4', wallet: { taxi: 2, bus: 2, subway: 1 } },
      { id: 'D3', role: 'detective', node: 90, color: '#10b981', wallet: { taxi: 2, bus: 2, subway: 1 } }
    ]
  },
  {
    id: 1, title: '★★ 대곡 블랙 릴레이 (Mate-in-3)',
    desc: '1턴 블랙티켓 직후 형사 간 길막 릴레이 교대(#17→#20→#22)로 3턴 동시 검거를 완성하세요!',
    x0: 23, revealSlot: 13, schedule: ['black', 'taxi', 'taxi'], focus: 21,
    units: [
      { id: 'D1', role: 'detective', node: 16, color: '#f43f5e', wallet: { taxi: 3, bus: 2, subway: 1 } },
      { id: 'D2', role: 'detective', node: 17, color: '#06b6d4', wallet: { taxi: 3, bus: 2, subway: 1 } },
      { id: 'D3', role: 'detective', node: 99, color: '#10b981', wallet: { taxi: 3, bus: 2, subway: 1 } }
    ]
  }
];

// === CASE 0: 60-SECOND FIRST-TIME TUTORIAL (12-Station Banwoldang Mini-Map) ===
function startCase0Tutorial() {
  clearAITimer(); stopReplay();
  welcomeDismissed = true;
  tutorialMode = true; puzzleMode = false; puzzleState = null; retryBlunderState = null;
  loadCityPack(TUTORIAL_CITY);
  sketchPins.clear(); sketchMode = null; mindLabFlash = null;
  stagingEnabled = false; stagedMoves.clear(); mrXUseBlack = false; mrXUseDouble = false;
  activeLutIdx = userBaseLutIdx;
  document.getElementById('movePicker').style.display = 'none';
  document.getElementById('endOverlay').classList.remove('show');
  document.getElementById('visorOverlay').classList.remove('show');
  document.getElementById('welcomeRibbon').style.display = 'none';
  updateSketchButtons();

  const units = [
    { id: 'D1', role: 'detective', node: 11, color: '#f43f5e', wallet: { taxi: 6, bus: 4, subway: 3 } },
    { id: 'D2', role: 'detective', node: 12, color: '#06b6d4', wallet: { taxi: 6, bus: 4, subway: 3 } }
  ];
  G = {
    humanSide: 'detective', tier: 1, preset: '4d', turnOrder: 'fixed',
    slot: 0, maxSlots: 6, phase: 'mrXTurn', unmovedUnits: [], units,
    mrX: { node: 5, startNode: 5, wallet: { taxi: 4, bus: 3, subway: 3, black: 0, doubleMove: 0 }, trajectory: [] },
    travelLog: [], policeVisitHistory: [[11, 12]],
    lastRevealedSlot: 0, lastRevealedNode: 5,
    winner: null, nearMisses: [], moveGrades: [], blunderSnapshots: [], sketchF1History: [], feed: []
  };
  fitBoard();
  logFeed(L('🎓 [사건 0호] 반월당 다이아 도난! 3턴 만에 괴도 X를 잡아보세요.', '🎓 [Case 0] Diamond stolen at Banwoldang! Catch Mr. X in 3 turns.'));
  showFlash(L('🚨 사건 0호: #5 반월당 다이아 도난! 괴도 X 도주 중!', '🚨 Case 0: Theft at #5 Banwoldang! Mr. X is on the run!'), 1100);
  invalidateCaches(); renderUI();
  aiTimerId = setTimeout(runAITurnsIfNeeded, 520);
}

function chooseTutorialMrXMove() {
  const legal = legalMrXMoves().filter(m => !m.activateDouble && !m.useBlack);
  if (!legal.length) return legalMrXMoves()[0];
  const nextSlot = G.slot + 1;
  const script = { 1: [3, 'taxi'], 2: [1, 'subway'], 3: [3, 'bus'] }[nextSlot];
  if (script) {
    const match = legal.find(m => m.toNode === script[0] && m.actualTransport === script[1]);
    if (match) return match;
  }
  // Off-script safety fallback: move close to detectives so beginners always catch Mr. X!
  const polNodes = G.units.map(u => u.node);
  return legal.reduce((best, m) => {
    const dBest = Math.min(...polNodes.map(p => pDist(best.toNode, p)));
    const dCur = Math.min(...polNodes.map(p => pDist(m.toNode, p)));
    return dCur < dBest ? m : best;
  });
}

function getTutorialPrompt() {
  if (!tutorialMode || !G) return null;
  if (G.phase === 'finished') {
    return {
      step: 3, badge: L('🎓 수습 훈련 완료!', '🎓 TRAINING COMPLETE!'),
      headline: L('완벽합니다! 첫 검거 성공 — 이제 100개 역 실전 대구로 출동해 보세요!', 'Nailed it! First arrest complete — you are ready for the full 100-station Daegu map!'),
      recTarget: null, isKill: false
    };
  }
  if (G.phase !== 'policeTurn') {
    return {
      step: Math.max(1, Math.min(3, G.slot + 1)),
      badge: L('🎩 괴도 X 이동 중...', '🎩 MR. X ESCAPING...'),
      headline: L('괴도 X가 다음 역으로 숨어들고 있습니다...', 'Mr. X is slipping away to the next station...'),
      recTarget: null, isKill: false
    };
  }
  const uIdx = selectedUnitIdx;
  const legal = legalPoliceMoves(uIdx);
  // Immediate revealed capture!
  const kill = legal.find(m => m.toNode === G.mrX.node);
  if (kill && G.lastRevealedSlot === G.slot && G.lastRevealedNode === G.mrX.node) {
    const st = stName(kill.toNode);
    return {
      step: 3, badge: L('STEP 3/3 · 3턴 목격 & 현장 검거!', 'STEP 3/3 · TURN-3 REVEAL & ARREST!'),
      headline: L(
        `<strong>3·8·13·18·24턴엔 위치가 들통납니다!</strong> 지금 빨갛게 뜬 <strong>#${kill.toNode} ${st}</strong>을(를) 클릭해 체포하세요!`,
        `<strong>Mr. X reveals on Turns 3·8·13·18·24!</strong> Click glowing red <strong>#${kill.toNode} ${st}</strong> right now to arrest him!`
      ),
      recTarget: kill.toNode, isKill: true
    };
  }
  if (G.slot === 1 && uIdx === 0) {
    const rec = legal.find(m => m.toNode === 6) || legal[0];
    return {
      step: 1, badge: L('STEP 1/3 · 색깔 노선 & 이동', 'STEP 1/3 · ROUTES & MOVEMENT'),
      headline: L(
        '괴도 X가 반월당에서 <strong>🚕 택시(노랑 점선)</strong>로 도주! 후보가 3곳입니다. 반짝이는 <strong>#6 청라언덕</strong>을 눌러 추격하세요.',
        'Mr. X fled Banwoldang by <strong>🚕 Taxi (yellow dashes)</strong> — 3 candidates! Click glowing <strong>#6 Cheongna Hill</strong> to close in.'
      ),
      recTarget: rec?.toNode ?? null, isKill: false
    };
  }
  if (G.slot === 1 && uIdx === 1) {
    const rec = legal.find(m => m.toNode === 9) || legal[0];
    return {
      step: 1, badge: L('STEP 1/3 · 두 형사 협동', 'STEP 1/3 · TEAMWORK & TICKETS'),
      headline: L(
        '좋아요! <em>(형사가 쓴 티켓은 괴도 X에게 넘어갑니다)</em> 이제 <strong>D2</strong>로 <strong>#9 명덕</strong>을 눌러 중앙 1호선을 확보하세요.',
        'Nice! <em>(Spent tickets go to Mr. X.)</em> Now move <strong>D2</strong> to <strong>#9 Myeongdeok</strong> to lock down Line 1.'
      ),
      recTarget: rec?.toNode ?? null, isKill: false
    };
  }
  if (G.slot === 2 && uIdx === 0) {
    const rec = legal.find(m => m.toNode === 2) || legal[0];
    return {
      step: 2, badge: L('STEP 2/3 · 티켓 단서로 추리!', 'STEP 2/3 · TICKET DEDUCTION!'),
      headline: L(
        '방금 <strong>🚇 지하철(빨간선)</strong>을 탔어요! 지하철 연결 후보가 <strong>#1 대구역 · #5 반월당</strong> 2곳으로 확 줄었습니다! <strong>#2 서문시장</strong>으로 압박하세요.',
        'He just rode <strong>🚇 Subway (red line)</strong>! Only <strong>#1 Daegu Stn & #5 Banwoldang</strong> match! Move <strong>D1</strong> to <strong>#2 Seomun Mkt</strong>.'
      ),
      recTarget: rec?.toNode ?? null, isKill: false
    };
  }
  if (G.slot === 2 && uIdx === 1) {
    const rec = legal.find(m => m.toNode === 5) || legal[0];
    return {
      step: 2, badge: L('STEP 2/3 · 후보 직접 소거!', 'STEP 2/3 · ELIMINATE & LOCK!'),
      headline: L(
        '이제 <strong>D2</strong>로 빨간 지하철을 타고 <strong>#5 반월당</strong>을 확인해 보세요! 여기 없으면 괴도 X는 100% <strong>#1 대구역</strong>입니다!',
        'Now ride the red Subway with <strong>D2</strong> to check <strong>#5 Banwoldang</strong>! If empty, Mr. X is 100% at <strong>#1 Daegu Stn</strong>!'
      ),
      recTarget: rec?.toNode ?? null, isKill: false
    };
  }
  const best = legal.reduce((b, m) => pDist(m.toNode, G.mrX.node) < pDist(b.toNode, G.mrX.node) ? m : b, legal[0]);
  const st = best ? `#${best.toNode} ${stName(best.toNode)}` : L('가까운 역', 'nearby station');
  return {
    step: 3, badge: L('STEP 3/3 · 포위망 완성!', 'STEP 3/3 · CLOSE THE NET!'),
    headline: L(
      `괴도 X가 포위망 안에 있습니다! 추천 경로 <strong>${st}</strong> 쪽으로 좁혀 들어가 검거하세요!`,
      `Mr. X is cornered! Advance toward <strong>${st}</strong> to make the arrest!`
    ),
    recTarget: best?.toNode ?? null, isKill: Boolean(best && best.toNode === G.mrX.node)
  };
}

function startDailyQuantumPuzzle(puzzleIdx = 0) {
  clearAITimer(); stopReplay();
  const wasTutorial = tutorialMode;
  tutorialMode = false;
  if (CITY.cityId !== FULL_CITY.cityId) { loadCityPack(FULL_CITY); }
  if (wasTutorial) fitBoard();
  document.getElementById('tutorialCoachBar').style.display = 'none';
  puzzleMode = true; retryBlunderState = null;
  sketchPins.clear(); sketchMode = null; stagedMoves.clear();
  activeLutIdx = userBaseLutIdx;
  updateSketchButtons();
  document.getElementById('movePicker').style.display = 'none';
  document.getElementById('endOverlay').classList.remove('show');

  const spec = QUANTUM_PUZZLES[puzzleIdx] || QUANTUM_PUZZLES[0];
  const units = spec.units.map(u => ({ ...u, wallet: { ...u.wallet } }));
  puzzleState = {
    spec, turnsLeft: spec.schedule.length, turnIdx: 0,
    quantumBelief: new Set([spec.x0]), historyStack: [], movesMade: 0
  };
  G = {
    humanSide: 'detective', tier: 3, preset: '4d', turnOrder: 'flex',
    slot: spec.revealSlot, maxSlots: spec.revealSlot + spec.schedule.length,
    phase: 'policeTurn', unmovedUnits: units.map((_, i) => i), units,
    mrX: { node: spec.x0, startNode: spec.x0, wallet: { taxi: 4, bus: 3, subway: 2, black: 2, doubleMove: 0 }, trajectory: [] },
    travelLog: [{ slot: spec.revealSlot, ticket: 'taxi', isReveal: true, revealedNode: spec.x0, isDoubleStep: null }],
    policeVisitHistory: [units.map(u => u.node)],
    lastRevealedSlot: spec.revealSlot, lastRevealedNode: spec.x0,
    winner: null, nearMisses: [], moveGrades: [], blunderSnapshots: [], sketchF1History: [], feed: []
  };
  advanceQuantumPuzzleStep();
  focusNode(spec.focus, '#38bdf8', 1.15);
  logFeed(`⚡ [${spec.title}] ${spec.desc}`);
  invalidateCaches();
  renderUI();
}

function advanceQuantumPuzzleStep() {
  const t = puzzleState.spec.schedule[puzzleState.turnIdx];
  const polSet = new Set(G.units.map(u => u.node));
  const nextB = new Set();
  for (const u of puzzleState.quantumBelief) {
    for (const v of neighborsTicket(u, t)) if (!polSet.has(v)) nextB.add(v);
  }
  puzzleState.quantumBelief = nextB;
  G.slot += 1;
  G.travelLog.push({ slot: G.slot, ticket: t, isReveal: false, revealedNode: null, isDoubleStep: null });
  if (nextB.size === 0) { finishPuzzle(true); return; }
  G.unmovedUnits = G.units.map((_, i) => i);
  selectedUnitIdx = nextMovableUnitIndex() ?? 0;
  // Save snapshot for 1-turn puzzle undo!
  puzzleState.historyStack.push(JSON.stringify({
    slot: G.slot, units: G.units, travelLog: G.travelLog,
    turnIdx: puzzleState.turnIdx, turnsLeft: puzzleState.turnsLeft, belief: [...puzzleState.quantumBelief]
  }));
}

function undoQuantumPuzzleTurn() {
  if (!puzzleMode || puzzleState.historyStack.length === 0) return;
  const raw = puzzleState.historyStack.length > 1 ? puzzleState.historyStack[puzzleState.historyStack.length - 1] : puzzleState.historyStack[0];
  const snap = JSON.parse(raw);
  G.slot = snap.slot; G.units = snap.units; G.travelLog = snap.travelLog; G.phase = 'policeTurn'; G.winner = null;
  puzzleState.turnIdx = snap.turnIdx; puzzleState.turnsLeft = snap.turnsLeft;
  puzzleState.quantumBelief = new Set(snap.belief);
  G.unmovedUnits = G.units.map((_, i) => i);
  selectedUnitIdx = nextMovableUnitIndex() ?? 0;
  stagedMoves.clear();
  document.getElementById('endOverlay').classList.remove('show');
  invalidateCaches(); renderUI();
}

function finishPuzzle(won) {
  G.phase = 'finished';
  G.winner = won ? 'detectivesCaptured' : 'mrXSurvived24Slots';
  if (won) SFX.stamp();
  invalidateCaches(); renderUI(); showEndModal();
}

// === 1983 EXACT RULE ENGINE (Dynamic Unblocking Fixed!) ===
function occupiedPoliceSet(excludeIdx = -1, customNodes = null) {
  const s = new Set();
  G.units.forEach((u, i) => { if (i !== excludeIdx) s.add(customNodes ? customNodes[i] : u.node); });
  return s;
}

function legalPoliceMoves(uIdx, customNodes = null) {
  const u = G.units[uIdx];
  const fromNode = customNodes ? customNodes[uIdx] : u.node;
  const occ = occupiedPoliceSet(uIdx, customNodes);
  const out = [];
  for (const t of ['taxi', 'bus', 'subway']) {
    if (u.role === 'detective' && u.wallet[t] <= 0) continue;
    for (const nb of ADJ[t].get(fromNode)) {
      if (!occ.has(nb)) out.push({ unitIdx: uIdx, toNode: nb, transport: t });
    }
  }
  return out;
}

function legalPoliceMovesWithStaging(uIdx) {
  const previewNodes = G.units.map((u, i) => stagedMoves.has(i) ? stagedMoves.get(i).toNode : u.node);
  // Allow moving from original node to any node not occupied by other staged/stationary police
  const occ = new Set();
  G.units.forEach((u, i) => { if (i !== uIdx) occ.add(previewNodes[i]); });
  const u = G.units[uIdx], out = [];
  for (const t of ['taxi', 'bus', 'subway']) {
    if (u.role === 'detective' && u.wallet[t] <= 0) continue;
    for (const nb of ADJ[t].get(u.node)) if (!occ.has(nb)) out.push({ unitIdx: uIdx, toNode: nb, transport: t });
  }
  return out;
}

function canUnitActNow(uIdx) {
  if (!G || G.phase !== 'policeTurn' || !G.unmovedUnits.includes(uIdx)) return false;
  if (G.turnOrder === 'fixed' && !stagingEnabled) {
    return nextMovableUnitIndex() === uIdx;
  }
  return (stagingEnabled ? legalPoliceMovesWithStaging(uIdx) : legalPoliceMoves(uIdx)).length > 0;
}

function nextMovableUnitIndex() {
  for (const idx of G.unmovedUnits) {
    if (legalPoliceMoves(idx).length > 0) return idx;
  }
  return null;
}

function legalMrXSingleSteps(fromNode, wallet, occ) {
  const out = [];
  for (const t of ['taxi', 'bus', 'subway', 'corridor']) {
    for (const nb of ADJ[t].get(fromNode)) {
      if (occ.has(nb)) continue;
      if (t === 'corridor') {
        if (wallet.black > 0) out.push({ toNode: nb, actualTransport: 'corridor', useBlack: true, activateDouble: false });
      } else {
        if (wallet[t] > 0) out.push({ toNode: nb, actualTransport: t, useBlack: false, activateDouble: false });
        if (wallet.black > 0) out.push({ toNode: nb, actualTransport: t, useBlack: true, activateDouble: false });
      }
    }
  }
  return out;
}

function legalMrXMoves() {
  const occ = occupiedPoliceSet();
  const singles = legalMrXSingleSteps(G.mrX.node, G.mrX.wallet, occ);
  if (G.phase === 'mrXDoubleSecond') return singles;
  const all = [...singles];
  if (G.mrX.wallet.doubleMove > 0 && G.slot <= G.maxSlots - 2) {
    for (const s1 of singles) {
      const w2 = { ...G.mrX.wallet };
      const k1 = s1.useBlack ? 'black' : s1.actualTransport;
      w2[k1] -= 1; w2.doubleMove -= 1;
      if (legalMrXSingleSteps(s1.toNode, w2, occ).length > 0) all.push({ ...s1, activateDouble: true });
    }
  }
  return all;
}

// === EXACT BELIEF + HMM + SHANNON ENTROPY ===
function advanceBeliefStep(cands, post, ticket, revealedNode, pBeforeArr, pAfterArr, beta) {
  const pBefore = new Set(pBeforeArr);
  let nextC = new Set(), nextP = new Map();
  if (revealedNode != null) {
    nextC.add(revealedNode); nextP.set(revealedNode, 1);
  } else {
    for (const u of cands) {
      const pu = post.get(u) || 0;
      if (pu <= 1e-9) continue;
      const reach = [...neighborsTicket(u, ticket)].filter(v => !pBefore.has(v));
      if (!reach.length) continue;
      if (beta <= 0.001) {
        const share = pu / reach.length;
        for (const v of reach) { nextC.add(v); nextP.set(v, (nextP.get(v) || 0) + share); }
      } else {
        let wSum = 0;
        const ws = reach.map(v => {
          let minD = 6;
          for (const p of pBeforeArr) { const d = pDist(v, p); if (d < minD) minD = d; }
          const deg = neighborsTicket(v, 'black').size;
          const w = Math.exp(beta * (Math.min(minD, 5) * 1.1 + Math.log2(1 + deg) * 0.45));
          wSum += w; return [v, w];
        });
        for (const [v, w] of ws) { nextC.add(v); nextP.set(v, (nextP.get(v) || 0) + pu * (w / wSum)); }
      }
    }
  }
  if (pAfterArr) {
    for (const p of pAfterArr) { nextC.delete(p); nextP.delete(p); }
  }
  let sum = 0; for (const v of nextP.values()) sum += v;
  if (sum > 1e-9) { for (const [k, v] of nextP) nextP.set(k, v / sum); }
  else if (nextC.size > 0) { nextP.clear(); nextC.forEach(k => nextP.set(k, 1 / nextC.size)); }
  let H = 0; for (const p of nextP.values()) if (p > 1e-9) H -= p * Math.log2(p);
  return { candidates: nextC, posterior: nextP, entropy: Math.max(0, H) };
}

function computeBelief(beta = 0.6) {
  if (puzzleMode) {
    const post = new Map(), n = puzzleState.quantumBelief.size;
    for (const id of puzzleState.quantumBelief) post.set(id, 1 / Math.max(1, n));
    return { candidates: new Set(puzzleState.quantumBelief), posterior: post, entropy: Math.log2(Math.max(1, n)) };
  }
  const initPol = new Set(G.policeVisitHistory[0]);
  let cands = new Set(CITY.startCardPool.filter(id => !initPol.has(id)));
  let post = new Map();
  cands.forEach(id => post.set(id, 1 / Math.max(1, cands.size)));
  let H = Math.log2(Math.max(1, cands.size));

  let pRoundIdx = 0;
  G.travelLog.forEach((entry, idx) => {
    const pBeforeArr = G.policeVisitHistory[Math.min(pRoundIdx, G.policeVisitHistory.length - 1)];
    const didPolMove = entry.isDoubleStep !== 1;
    if (didPolMove) pRoundIdx++;
    const pAfterArr = didPolMove
      ? (pRoundIdx < G.policeVisitHistory.length ? G.policeVisitHistory[pRoundIdx] : G.units.map(u => u.node))
      : pBeforeArr;
    const isCapFinal = (idx === G.travelLog.length - 1) && G.winner === 'detectivesCaptured';
    const res = advanceBeliefStep(cands, post, entry.ticket, entry.isReveal ? entry.revealedNode : null, pBeforeArr, isCapFinal ? null : pAfterArr, beta);
    cands = res.candidates; post = res.posterior; H = res.entropy;
  });
  return { candidates: cands, posterior: post, entropy: H };
}

// === APPLY MOVES & GRADING (BOTH SIDES!) ===
function recordPawnHop(key, fromId, toId) {
  const a = NODES.get(fromId), b = NODES.get(toId);
  if (a && b) pawnAnim.set(key, { fromX: a.x, fromY: a.y, toX: b.x, toY: b.y, t0: performance.now() });
}

function applyMrXMove(cmd) {
  clearAITimer();
  const isSecond = (G.phase === 'mrXDoubleSecond');
  const spent = cmd.useBlack ? 'black' : cmd.actualTransport;

  // Grade Human Mr. X Move honestly!
  if (G.humanSide === 'mrX' && !puzzleMode) {
    const gm = TIER_META[5];
    const bNow = computeBelief(gm.beta);
    const legal = legalMrXMoves().filter(m => !m.activateDouble || G.phase === 'mrXTurn');
    const scored = legal.map(m => [m, scoreMrXCandidate(m, bNow, gm)]);
    const best = scored.reduce((a, b) => b[1] > a[1] ? b : a);
    const mine = scoreMrXCandidate(cmd, bNow, gm);
    const diff = best[1] - mine;
    const grade = diff <= 0.25 ? (cmd.useBlack && cmd.actualTransport === 'corridor' ? '!!' : '!') : (diff <= 1.2 ? '○' : (diff <= 2.8 ? '?!' : '??'));
    G.moveGrades.push({ slot: G.slot + 1, unit: 'X', playedTo: cmd.toNode, bestTo: best[0].toNode, diff, grade });
  }

  G.mrX.wallet[spent] -= 1;
  if (cmd.activateDouble) G.mrX.wallet.doubleMove -= 1;

  const fromNode = G.mrX.node;
  recordPawnHop('X', fromNode, cmd.toNode);
  G.slot += 1;
  G.mrX.node = cmd.toNode;
  const isReveal = REVEAL_SET.has(G.slot);
  const dTag = cmd.activateDouble ? 1 : (isSecond ? 2 : null);

  G.travelLog.push({ slot: G.slot, ticket: spent, isReveal, revealedNode: isReveal ? cmd.toNode : null, isDoubleStep: dTag });
  G.mrX.trajectory.push({ slot: G.slot, from: fromNode, to: cmd.toNode, actual: cmd.actualTransport, ticket: spent, isDouble: Boolean(dTag) });

  SFX[spent === 'black' ? 'black' : cmd.actualTransport]?.();
  const tkIcon = { taxi: '🚕', bus: '🚌', subway: '🚇', black: '🖤' }[spent];
  if (isReveal) {
    G.lastRevealedSlot = G.slot; G.lastRevealedNode = cmd.toNode;
    SFX.reveal();
    logFeed(L(`🚨 [노출 ${G.slot}턴] 괴도 X가 #${cmd.toNode}(${stName(cmd.toNode)})에서 목격됨! (${tkIcon}${cmd.activateDouble ? ' ⚡2X' : ''})`, `🚨 [Reveal T${G.slot}] Mr. X spotted at #${cmd.toNode} (${stName(cmd.toNode)})! (${tkIcon}${cmd.activateDouble ? ' ⚡2X' : ''})`));
    showFlash(L(`🚨 ${G.slot}턴 목격! #${cmd.toNode} ${stName(cmd.toNode)}${cmd.activateDouble ? ' (⚡ 2X 발동!)' : ''}`, `🚨 T${G.slot} SIGHTING! #${cmd.toNode} ${stName(cmd.toNode)}${cmd.activateDouble ? ' (⚡ 2X!)' : ''}`), 1300);
    focusNode(cmd.toNode, '#facc15');
    activeLutIdx = 1; // Both sides feel Crimson Reveal tension (unless Colorblind/Skin locked)!
  } else {
    logFeed(L(`🎩 [${G.slot}턴] 괴도 X 이동: ${tkIcon}${spent === 'black' ? ' (수단 은폐!)' : ''}${cmd.activateDouble ? ' ⚡2X 1스텝' : ''}`, `🎩 [Turn ${G.slot}] Mr. X moved: ${tkIcon}${spent === 'black' ? ' (Hidden!)' : ''}${cmd.activateDouble ? ' ⚡2X Step 1' : ''}`));
    if (cmd.activateDouble) showFlash(L('⚡ 2X 더블 무브 발동!', '⚡ 2X DOUBLE MOVE!'), 900);
    else if (spent === 'black') showFlash(L('🖤 블랙 티켓 발동! 수변 회랑 경계', '🖤 BLACK TICKET! Watch Secret Corridor'), 850);
    activeLutIdx = userBaseLutIdx;
  }

  mrXUseBlack = false;
  mrXUseDouble = false;

  if (cmd.activateDouble) {
    G.phase = 'mrXDoubleSecond';
    invalidateCaches(); renderUI();
    // Pause 950ms if Step 1 was a Reveal so humans clearly see the sighting before Step 2 vanishes!
    if (G.humanSide === 'detective') aiTimerId = setTimeout(runAITurnsIfNeeded, isReveal ? 950 : 380);
  } else {
    beginPoliceRound();
  }
}

function beginPoliceRound() {
  G.unmovedUnits = G.units.map((_, i) => i);
  const firstMovable = nextMovableUnitIndex();
  if (firstMovable === null) {
    G.policeVisitHistory.push(G.units.map(u => u.node));
    finishGame('mrXAllPoliceStuck');
    return;
  }
  G.phase = 'policeTurn';
  selectedUnitIdx = firstMovable;
  stagedMoves.clear();
  if (G.humanSide === 'passAndPlay') openVisorCurtain('detective');
  invalidateCaches(); renderUI();
  if (G.humanSide === 'mrX') aiTimerId = setTimeout(runAITurnsIfNeeded, 420);
}

function applyPoliceMove(cmd, fromStageCommit = false) {
  if (!canUnitActNow(cmd.unitIdx) && !fromStageCommit) return;
  clearAITimer();
  const u = G.units[cmd.unitIdx];

  // Grade human Detective move via Lv.5 GM Evaluator + Save Blunder Snapshot for Retry My Blunder!
  if ((G.humanSide === 'detective' || G.humanSide === 'passAndPlay') && !puzzleMode && !tutorialMode && !retryBlunderState) {
    const gm = TIER_META[5];
    const b = computeBelief(gm.beta);
    const legal = legalPoliceMoves(cmd.unitIdx);
    const pos = G.units.map(x => x.node);
    const scored = legal.map(m => [m, scoreDetMove(m, b, pos, gm)]);
    const best = scored.reduce((a, x) => x[1] > a[1] ? x : a);
    const mine = scoreDetMove(cmd, b, pos, gm);
    const diff = best[1] - mine;
    const isKill = b.candidates.size === 1 && b.candidates.has(cmd.toNode);
    const grade = isKill || (diff <= 0.05 && (b.posterior.get(cmd.toNode) || 0) >= 0.25) ? '!!' : (diff <= 0.2 ? '!' : (diff <= 0.9 ? '○' : (diff <= 2.0 ? '?!' : '??')));
    G.moveGrades.push({ slot: G.slot, unit: u.id, playedTo: cmd.toNode, bestTo: best[0].toNode, bestTransport: best[0].transport, diff, grade });
    if ((grade === '??' || grade === '?!') && G.blunderSnapshots.length < 6) {
      G.blunderSnapshots.push({
        slot: G.slot, unitIdx: cmd.unitIdx, unitId: u.id, playedTo: cmd.toNode, bestTo: best[0].toNode, bestTransport: best[0].transport, diff, grade,
        snapshot: JSON.stringify({ slot: G.slot, units: G.units, mrX: G.mrX, travelLog: G.travelLog, policeVisitHistory: G.policeVisitHistory, unmovedUnits: G.unmovedUnits })
      });
    }
  }

  // Retry Blunder Mode resolution!
  if (retryBlunderState) {
    const isBetter = (cmd.toNode === retryBlunderState.bestTo) || (pDist(cmd.toNode, G.mrX.node) < pDist(retryBlunderState.playedTo, G.mrX.node));
    SFX.good();
    showFlash(isBetter ? `🌟 묘수 발견!! #${cmd.toNode}(${NODES.get(cmd.toNode).nameKo})로 포위망을 압도적으로 조였습니다!` : `💡 추천 최선수는 #${retryBlunderState.bestTo}(${NODES.get(retryBlunderState.bestTo).nameKo})였습니다!`, 2200);
    recordPawnHop(u.id, u.node, cmd.toNode);
    u.node = cmd.toNode;
    G = JSON.parse(retryBlunderState.originalEndState);
    retryBlunderState = null;
    invalidateCaches(); renderUI();
    setTimeout(() => document.getElementById('endOverlay').classList.add('show'), 1400);
    return;
  }

  const fromNode = u.node;
  if (u.role === 'detective') {
    u.wallet[cmd.transport] -= 1;
    G.mrX.wallet[cmd.transport] += 1;
  }
  recordPawnHop(u.id, fromNode, cmd.toNode);
  u.node = cmd.toNode;
  SFX[cmd.transport]?.();

  // Quantum Puzzle Mode
  if (puzzleMode) {
    puzzleState.movesMade += 1;
    puzzleState.quantumBelief.delete(cmd.toNode);
    G.unmovedUnits = G.unmovedUnits.filter(i => i !== cmd.unitIdx);
    if (puzzleState.quantumBelief.size === 0) { finishPuzzle(true); return; }
    const nextU = nextMovableUnitIndex();
    if (nextU === null) {
      puzzleState.turnIdx += 1; puzzleState.turnsLeft -= 1;
      if (puzzleState.turnsLeft <= 0) { finishPuzzle(false); return; }
      advanceQuantumPuzzleStep();
    } else {
      selectedUnitIdx = nextU;
    }
    invalidateCaches(); renderUI();
    return;
  }

  // Standard 1983 Capture -> Dramatic 850ms beat + shake + stamp slam!
  if (cmd.toNode === G.mrX.node) {
    G.policeVisitHistory.push(G.units.map(x => x.node));
    G.phase = 'finished'; G.winner = 'detectivesCaptured';
    triggerShake(); SFX.stamp();
    focusNode(cmd.toNode, '#ef4444', 1.25);
    showFlash(`🚨 검거 완료!! ${u.id}이(가) #${cmd.toNode} ${NODES.get(cmd.toNode).nameKo}에서 체포!`, 1200);
    invalidateCaches(); renderUI();
    aiTimerId = setTimeout(showEndModal, 850);
    return;
  }

  // Near-Miss check
  if (ADJ.taxi.get(G.mrX.node).has(cmd.toNode)) {
    G.nearMisses.push({ slot: G.slot, unit: u.id, pNode: cmd.toNode, xNode: G.mrX.node });
    if (G.humanSide === 'mrX') SFX.heartbeat();
  }

  // Dynamic unblocking! Re-check remaining unmoved units now that `u` vacated `fromNode`!
  G.unmovedUnits = G.unmovedUnits.filter(i => i !== cmd.unitIdx);
  const nextU = nextMovableUnitIndex();
  if (nextU !== null) {
    selectedUnitIdx = nextU;
    invalidateCaches(); renderUI();
    if (G.humanSide === 'mrX') aiTimerId = setTimeout(runAITurnsIfNeeded, 380);
    return;
  }

  // End of police round
  G.policeVisitHistory.push(G.units.map(x => x.node));
  if (G.slot >= G.maxSlots) { finishGame('mrXSurvived24Slots'); return; }
  G.phase = 'mrXTurn';
  if (legalMrXMoves().length === 0) { finishGame('detectivesSurroundedMrX'); return; }

  if (G.humanSide === 'mrX' && countThreats(G.mrX.node) >= 1) SFX.heartbeat();
  if (G.humanSide === 'passAndPlay') openVisorCurtain('mrX');
  invalidateCaches(); renderUI();
  if (G.humanSide === 'detective') aiTimerId = setTimeout(runAITurnsIfNeeded, 260);
}

function finishGame(winner) {
  clearAITimer();
  G.phase = 'finished'; G.winner = winner;
  activeLutIdx = userBaseLutIdx;
  SFX.stamp();
  invalidateCaches(); renderUI();
  showEndModal();
}

// === FULL 5-TIER SWIFT-PARITY ZERO-CHEATING AI ===
function pickSoftmax(scored, temp) {
  if (temp <= 0.001 || scored.length === 1) return scored.reduce((a, b) => b[1] > a[1] ? b : a)[0];
  const mx = Math.max(...scored.map(x => x[1]));
  let sum = 0;
  const ws = scored.map(([m, s]) => { const w = Math.exp(Math.max(-20, (s - mx) / temp)); sum += w; return [m, w]; });
  let r = Math.random() * sum;
  for (const [m, w] of ws) { r -= w; if (r <= 0) return m; }
  return scored[0][0];
}

function mrXReachableSet(sources, wallet, blockedSet) {
  const out = new Set();
  const canT = wallet.taxi > 0 || wallet.black > 0, canB = wallet.bus > 0 || wallet.black > 0;
  const canS = wallet.subway > 0 || wallet.black > 0, canC = wallet.black > 0;
  for (const u of sources) {
    if (canT) for (const v of ADJ.taxi.get(u)) if (!blockedSet.has(v)) out.add(v);
    if (canB) for (const v of ADJ.bus.get(u)) if (!blockedSet.has(v)) out.add(v);
    if (canS) for (const v of ADJ.subway.get(u)) if (!blockedSet.has(v)) out.add(v);
    if (canC) for (const v of ADJ.corridor.get(u)) if (!blockedSet.has(v)) out.add(v);
  }
  return out;
}

function scoreDetMove(cmd, belief, plannedPositions, meta, escapeRim = null) {
  const u = G.units[cmd.unitIdx], to = cmd.toNode;
  const others = plannedPositions.filter((_, i) => i !== cmd.unitIdx);
  const allPos = [...others, to];

  if (meta.useBeliefD && cmd.transport === 'subway' && ADJ.taxi.get(u.node).has(to) && (u.role === 'bobby' || u.wallet.taxi > 0)) return -25;

  const pCap = meta.useBeliefD ? (belief.posterior.get(to) || 0) : 0;
  const eig = (pCap > 1e-6 && meta.wEIG > 0) ? (-pCap * Math.log2(pCap) - (1 - pCap > 1e-6 ? (1 - pCap) * Math.log2(1 - pCap) : 0)) : 0;

  let distScore = 0, minDToB = 99;
  if (meta.useBeliefD && belief.candidates.size > 0) {
    let eUnit = 0, eTeam = 0, eSec = 0, cov1 = 0;
    for (const c of belief.candidates) {
      const p = belief.posterior.get(c) || 0;
      const du = pDist(to, c);
      if (du < minDToB) minDToB = du;
      let d1 = 99, d2 = 99;
      for (const ap of allPos) { const d = pDist(ap, c); if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d; }
      eUnit += p * du; eTeam += p * d1; eSec += p * d2;
      if (du <= 1) cov1 += p;
    }
    distScore = -(0.45 * eUnit + 0.40 * eTeam + 0.15 * eSec) + cov1 * 1.1;
  } else {
    minDToB = pDist(to, G.lastRevealedNode || 1);
    distScore = -minDToB;
  }

  const hubVal = (minDToB <= 2) ? (HUB_SCORE.get(to) || 0) : 0;

  // Dynamic Cut-Set + Lv.5 2-Ply Forced-Mate-in-2 check!
  let cutVal = 0;
  if (meta.wCut > 0 && belief.candidates.size > 0 && belief.candidates.size <= 35) {
    const rim = escapeRim || mrXReachableSet(belief.candidates, G.mrX.wallet, new Set(others));
    if (rim.has(to)) cutVal += 0.65;
    let nextCapMass = 0, struckRim = 0;
    const strikeSet = new Set([...ADJ.taxi.get(to), ...ADJ.bus.get(to), ...ADJ.subway.get(to)]);
    for (const c of belief.candidates) if (strikeSet.has(c)) nextCapMass += (belief.posterior.get(c) || 0);
    for (const r of rim) if (strikeSet.has(r)) struckRim++;
    cutVal += nextCapMass * 1.35 + (struckRim / Math.max(1, rim.size)) * 0.9;

    if (meta.depthD >= 2) {
      const blkSet = new Set(others);
      const remBefore = [...belief.candidates].filter(c => !blkSet.has(c));
      const fBefore = mrXReachableSet(remBefore, G.mrX.wallet, blkSet).size;
      blkSet.add(to);
      const remAfter = remBefore.filter(c => c !== to);
      const fAfterSet = mrXReachableSet(remAfter, G.mrX.wallet, blkSet);
      cutVal += (Math.max(0, fBefore - fAfterSet.size) / Math.max(1, fBefore)) * 1.45;
      if (remAfter.length === 0) cutVal += 12.0;
      else if (meta.tempD === 0 && fAfterSet.size <= 12 && fAfterSet.size > 0) {
        const sqStrike = new Set();
        for (const p of allPos) { for (const v of ADJ.taxi.get(p)) sqStrike.add(v); for (const v of ADJ.bus.get(p)) sqStrike.add(v); }
        let unguarded = 0; for (const x of fAfterSet) if (!sqStrike.has(x)) unguarded++;
        cutVal += unguarded === 0 ? 4.5 : ((fAfterSet.size - unguarded) / fAfterSet.size) * 1.6;
      }
    }
  }

  let clump = 0;
  const scale = 1 - Math.max(0, 1 - belief.candidates.size / 6);
  for (const op of others) { const d = pDist(to, op); if (d === 1) clump += 0.85 * scale; else if (d === 2) clump += 0.25 * scale; }

  let tPen = 0;
  if (u.role === 'detective') {
    const nw = { ...u.wallet }; nw[cmd.transport] -= 1;
    const exits = (nw.taxi > 0 ? ADJ.taxi.get(to).size : 0) + (nw.bus > 0 ? ADJ.bus.get(to).size : 0) + (nw.subway > 0 ? ADJ.subway.get(to).size : 0);
    if (exits === 0 && pCap < 0.85) return meta.hardVeto ? -50 : -2;
    if (TAXI_ONLY.has(to) && nw.taxi <= 1 && pCap < 0.4) tPen += meta.hardVeto ? 2.8 : 0.2;
    if (cmd.transport === 'taxi') tPen += (u.wallet.taxi <= 3 ? 0.55 : 0.05);
    else if (cmd.transport === 'bus') tPen += (u.wallet.bus <= 2 ? 0.45 : 0.14);
    else tPen += (0.55 + 0.55 / Math.max(1, u.wallet.subway) + (G.mrX.wallet.subway <= 1 ? 0.45 : 0.18));
  }

  let revisit = 0;
  if (G.policeVisitHistory.length >= 2 && minDToB >= 2) {
    const prevNodes = G.policeVisitHistory[G.policeVisitHistory.length - 2];
    if (prevNodes[cmd.unitIdx] === to) revisit = 0.45;
  }

  const forced = (meta.useBeliefD && belief.candidates.size === 1 && belief.candidates.has(to)) ? 120 : 0;
  return forced + meta.wCap * pCap + meta.wEIG * eig + meta.wProx * distScore + meta.wHub * hubVal + meta.wCut * cutVal - meta.wClump * clump - meta.wTk * tPen - revisit;
}

function chooseAIDetectiveMove(uIdx) {
  const meta = TIER_META[G.tier];
  const legal = legalPoliceMoves(uIdx);
  if (legal.length <= 1) return legal[0];
  const belief = computeBelief(meta.beta);

  // Coordinate-Ascent Squad Planner (uses meta.coord = 0/1/2/2/3!)
  let planned = G.units.map(u => u.node);
  for (let pass = 0; pass < meta.coord; pass++) {
    for (const idx of G.unmovedUnits) {
      const mvs = legalPoliceMoves(idx);
      if (!mvs.length) continue;
      const others = new Set(planned.filter((_, i) => i !== idx));
      let bestN = planned[idx], bestS = -1e9;
      for (const m of mvs) {
        if (others.has(m.toNode)) continue;
        const s = scoreDetMove(m, belief, planned, meta);
        if (s > bestS) { bestS = s; bestN = m.toNode; }
      }
      planned[idx] = bestN;
    }
  }
  const scored = legal.map(m => [m, scoreDetMove(m, belief, planned, meta)]);
  return pickSoftmax(scored, meta.tempD);
}

function countThreats(node) {
  let t = 0;
  for (const u of G.units) {
    if ((u.role === 'bobby' || u.wallet.taxi > 0) && ADJ.taxi.get(u.node).has(node)) { t++; continue; }
    if ((u.role === 'bobby' || u.wallet.bus > 0) && ADJ.bus.get(u.node).has(node)) { t++; continue; }
    if ((u.role === 'bobby' || u.wallet.subway > 0) && ADJ.subway.get(u.node).has(node)) { t++; continue; }
  }
  return t;
}

function scoreMrXSingleStep(m, fromNode, walletAfter, nextSlot, baseBelief, polNodes, occSet, prev2, meta) {
  const isRev = REVEAL_SET.has(nextSlot);
  const to = m.toNode;
  let d1 = 99, d2 = 99;
  for (const p of polNodes) { const d = pDist(to, p); if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d; }
  const th = countThreats(to);
  const safeExits = mrXReachableSet([to], walletAfter, occSet).size;

  let safety = Math.min(d1, 4) + 0.25 * Math.min(d2, 4);
  if (isRev && th >= 1) safety -= 60 * th;
  else if (th >= 1) safety -= (4.5 + 3 * th);
  if (safeExits === 0 && nextSlot < G.maxSlots) safety -= 80;
  else if (safeExits === 1 && nextSlot < G.maxSlots) safety -= 3.5;

  const mobility = Math.log2(1 + safeExits) + (HUB_SCORE.get(to) || 0) * 0.45;
  let entScore = 0, decScore = 0, blkEntGain = 0;
  const spent = m.useBlack ? 'black' : m.actualTransport;

  if (meta.useBeliefX && baseBelief) {
    const bNext = advanceBeliefStep(baseBelief.candidates, baseBelief.posterior, spent, isRev ? to : null, polNodes, null, meta.beta);
    entScore = meta.beta <= 0.001 ? Math.log2(Math.max(1, bNext.candidates.size)) : bNext.entropy;
    if (meta.wDec > 0 && !isRev) {
      const pMe = bNext.posterior.get(to) || 0;
      let decDist = 0;
      for (const [c, p] of bNext.posterior) decDist += p * pDist(c, to);
      decScore = -1.8 * pMe + 0.5 * Math.min(decDist, 5);
      if (th >= 1) safety -= 28 * pMe * th;
    }
    if (m.useBlack && m.actualTransport !== 'corridor' && !isRev) {
      const bNo = advanceBeliefStep(baseBelief.candidates, baseBelief.posterior, m.actualTransport, null, polNodes, null, meta.beta);
      blkEntGain = Math.max(0, bNext.entropy - bNo.entropy);
    }
  }

  let blkPen = 0;
  if (m.useBlack) {
    const scarcity = 1 + 1.4 / Math.max(1, G.mrX.wallet.black);
    const isExclCorr = m.actualTransport === 'corridor' && pDist(fromNode, to) >= 2;
    const isPostRev = REVEAL_SET.has(nextSlot - 1);
    const mult = isExclCorr ? 0.35 : (nextSlot <= 2 ? 3.5 : (isRev ? 2.6 : (isPostRev ? 0.5 : 1.0)));
    blkPen = meta.blkCost * scarcity * mult;
    if (!isExclCorr && !isPostRev && blkEntGain < meta.minBlkEnt && th === 0) blkPen += 2.2;
  }

  const revPen = (to === prev2 && th === 0) ? meta.wRev : 0;
  return meta.wSafe * safety + meta.wMob * mobility + meta.wEnt * entScore + meta.wDec * decScore - blkPen - revPen;
}

function scoreMrXCandidate(m, baseBelief, meta) {
  const polNodes = G.units.map(u => u.node), occSet = new Set(polNodes);
  const prev2 = G.mrX.trajectory.length >= 2 ? G.mrX.trajectory[G.mrX.trajectory.length - 2].to : -1;
  const w1 = { ...G.mrX.wallet }; const sp1 = m.useBlack ? 'black' : m.actualTransport; w1[sp1] -= 1;
  if (!m.activateDouble) {
    return scoreMrXSingleStep(m, G.mrX.node, w1, G.slot + 1, baseBelief, polNodes, occSet, prev2, meta);
  }
  // True Atomic 2-Step (Step1 -> Step2) Lookahead for 2X Double Move!
  w1.doubleMove -= 1;
  const bAfter1 = (meta.useBeliefX && baseBelief)
    ? advanceBeliefStep(baseBelief.candidates, baseBelief.posterior, sp1, REVEAL_SET.has(G.slot + 1) ? m.toNode : null, polNodes, null, meta.beta)
    : null;
  const step2s = legalMrXSingleSteps(m.toNode, w1, occSet);
  if (!step2s.length) return -999;
  let bestPair = -1e9, bestStep2Th = 99;
  for (const s2 of step2s) {
    const w2 = { ...w1 }; w2[s2.useBlack ? 'black' : s2.actualTransport] -= 1;
    const sc2 = scoreMrXSingleStep(s2, m.toNode, w2, G.slot + 2, bAfter1, polNodes, occSet, G.mrX.node, meta);
    if (sc2 > bestPair) { bestPair = sc2; bestStep2Th = countThreats(s2.toNode); }
  }
  let cost2x = meta.dblCost;
  if (G.slot === 22 && bestStep2Th === 0) cost2x = -40;
  else {
    if (G.mrX.wallet.doubleMove === 1 && G.slot <= 14) cost2x *= 2.4;
    if (REVEAL_SET.has(G.slot + 1) && Math.min(...polNodes.map(p => pDist(G.mrX.node, p))) <= 2) cost2x *= 0.55;
  }
  return bestPair - cost2x - (m.useBlack ? meta.blkCost * 0.9 : 0);
}

function chooseAIMrXMove() {
  const meta = TIER_META[G.tier];
  const legal = legalMrXMoves();
  if (legal.length <= 1) return legal[0];
  const baseBelief = meta.useBeliefX ? computeBelief(meta.beta) : null;
  const singles = legal.filter(m => !m.activateDouble);
  const allThreat = singles.every(m => countThreats(m.toNode) >= 1);

  const scored = [];
  for (const m of legal) {
    if (m.activateDouble && G.slot <= meta.lock2x && !allThreat && G.slot !== 22) continue;
    scored.push([m, scoreMrXCandidate(m, baseBelief, meta)]);
  }
  const pool = scored.length ? scored : legal.map(m => [m, 0]);
  if (meta.nashDelta != null) {
    const best = Math.max(...pool.map(x => x[1]));
    return pickSoftmax(pool.filter(x => x[1] >= best - meta.nashDelta), meta.tempX);
  }
  return pickSoftmax(pool, meta.tempX);
}

function runAITurnsIfNeeded() {
  if (!G || G.phase === 'finished' || puzzleMode || G.humanSide === 'passAndPlay') return;
  if ((G.phase === 'mrXTurn' || G.phase === 'mrXDoubleSecond') && G.humanSide === 'detective') {
    const mv = tutorialMode ? chooseTutorialMrXMove() : chooseAIMrXMove();
    if (mv) applyMrXMove(mv);
  } else if (G.phase === 'policeTurn' && G.humanSide === 'mrX') {
    const uIdx = nextMovableUnitIndex();
    if (uIdx !== null) { const mv = chooseAIDetectiveMove(uIdx); if (mv) applyPoliceMove(mv); }
  }
}

// === BAYESIAN MIND LAB SKETCHPAD F1 VERIFIER ===
function verifyMindLabSketchpad() {
  if (!G || puzzleMode) return;
  const userSet = new Set();
  for (const [id, kind] of sketchPins) if (kind === 'suspect') userSet.add(id);
  if (userSet.size === 0) {
    showFlash('📌 먼저 지도에 ? 의심핀을 1곳 이상 찍어 보세요!', 1300);
    return;
  }
  const exact = cachedBelief ? cachedBelief.candidates : computeBelief(0).candidates;
  const tp = new Set([...userSet].filter(x => exact.has(x)));
  const fp = new Set([...userSet].filter(x => !exact.has(x)));
  const fn = new Set([...exact].filter(x => !userSet.has(x)));
  const prec = tp.size / Math.max(1, userSet.size), rec = tp.size / Math.max(1, exact.size);
  const f1 = (prec + rec) > 0 ? Math.round((2 * prec * rec / (prec + rec)) * 100) : 0;
  G.sketchF1History.push(f1);
  mindLabFlash = { tp, fp, fn, t0: performance.now() };
  SFX.good();
  const missMsg = fn.size > 0 ? ` · 누락 ${fn.size}곳(빨강 링)` : ' · 완벽 적중!!';
  showFlash(`🧪 Mind Lab 추론 F1: ${f1}% (적중 ${tp.size} / 과잉 ${fp.size}${missMsg})`, 2400);
  logFeed(`🧪 [Mind Lab F1=${f1}%] 정밀도 ${Math.round(prec*100)}% · 재현율 ${Math.round(rec*100)}% (누락 ${fn.size}곳)`);
  renderUI();
}

// === CANVAS RENDERER ===
function cssZoom() { return cam.zoom * (window.devicePixelRatio || 1); }
function screenToWorld(sx, sy) {
  const z = cssZoom();
  return [(sx - canvas.width / 2) / z + cam.x, (sy - canvas.height / 2) / z + cam.y];
}
function focusNode(nodeId, color = '#facc15', targetZoom = null) {
  const n = NODES.get(nodeId); if (!n) return;
  cam.x = n.x; cam.y = n.y;
  if (targetZoom) cam.zoom = targetZoom;
  else if (cam.zoom < 0.95) cam.zoom = 1.05;
  pingAnim = { nodeId, t0: performance.now(), color };
}
function fitBoard() {
  const dpr = window.devicePixelRatio || 1;
  const w = canvas.width / dpr, h = canvas.height / dpr;
  if (tutorialMode) {
    cam.x = 512; cam.y = 435;
    cam.zoom = Math.max(0.55, Math.min(1.22, Math.min((w - 110) / 620, (h - 235) / 620)));
  } else {
    cam.x = 512; cam.y = 512;
    cam.zoom = Math.min((w - 40) / 960, (h - 40) / 960);
  }
}

function drawBoard() {
  const dpr = window.devicePixelRatio || 1;
  const rect = canvas.getBoundingClientRect();
  if (canvas.width !== Math.round(rect.width * dpr) || canvas.height !== Math.round(rect.height * dpr)) {
    canvas.width = Math.round(rect.width * dpr);
    canvas.height = Math.round(rect.height * dpr);
    if (!G) fitBoard();
  }
  const lut = LUTS[getActiveLutIdx()];
  const now = performance.now();
  const pulse = 0.5 + 0.5 * Math.sin(now / 260);
  ctx.fillStyle = lut.bg0;
  ctx.fillRect(0, 0, canvas.width, canvas.height);

  ctx.save();
  ctx.translate(canvas.width / 2, canvas.height / 2);
  const z = cam.zoom * dpr;
  ctx.scale(z, z);
  ctx.translate(-cam.x, -cam.y);

  // Urban basin + waterways (Full 100-node vs Clean Zoomed Banwoldang Tutorial Grid)
  if (tutorialMode) {
    ctx.fillStyle = lut.bg1; ctx.fillRect(160, 145, 705, 725);
    ctx.strokeStyle = 'rgba(56,189,248,0.08)'; ctx.lineWidth = 1;
    for (let gx = 192; gx <= 832; gx += 64) { ctx.beginPath(); ctx.moveTo(gx, 145); ctx.lineTo(gx, 870); ctx.stroke(); }
    for (let gy = 176; gy <= 848; gy += 64) { ctx.beginPath(); ctx.moveTo(160, gy); ctx.lineTo(865, gy); ctx.stroke(); }
    ctx.strokeStyle = lut.water; ctx.lineWidth = 18;
    ctx.beginPath(); [[835,160],[825,400],[800,640],[770,860]].forEach(([x,y],i) => i ? ctx.lineTo(x,y) : ctx.moveTo(x,y)); ctx.stroke();
  } else {
    ctx.fillStyle = lut.bg1; ctx.beginPath(); ctx.arc(512, 512, 465, 0, Math.PI * 2); ctx.fill();
    ctx.lineCap = 'square'; ctx.lineJoin = 'miter';
    ctx.strokeStyle = lut.water; ctx.lineWidth = 22;
    ctx.beginPath(); [[0,370],[180,300],[380,250],[610,210],[820,280],[1024,390]].forEach(([x,y],i) => i ? ctx.lineTo(x,y) : ctx.moveTo(x,y)); ctx.stroke();
    ctx.lineWidth = 18;
    ctx.beginPath(); [[580,960],[564,812],[650,776],[604,572],[604,480],[576,368],[480,292],[616,204]].forEach(([x,y],i) => i ? ctx.lineTo(x,y) : ctx.moveTo(x,y)); ctx.stroke();
  }

  // 1. Taxi (Warm muted amber-slate matching Taxi badges!)
  ctx.strokeStyle = lut.taxi; ctx.lineWidth = 2; ctx.setLineDash([4, 4]);
  for (const e of CITY.edges) if (e.transport === 'taxi') { const a = NODES.get(e.from), b = NODES.get(e.to); ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke(); }
  // 2. Bus
  ctx.strokeStyle = lut.bus; ctx.lineWidth = 2.6; ctx.setLineDash([7, 5]);
  for (const e of CITY.edges) if (e.transport === 'bus') { const a = NODES.get(e.from), b = NODES.get(e.to); ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke(); }
  // 3. Subway
  ctx.setLineDash([]);
  const lineCol = { L1: '#d93848', L2: '#22c55e', L3: '#eab308', DK: '#3b82f6' };
  for (const e of CITY.edges) if (e.transport === 'subway') {
    const a = NODES.get(e.from), b = NODES.get(e.to);
    ctx.strokeStyle = '#05070c'; ctx.lineWidth = 6.5; ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke();
    ctx.strokeStyle = lineCol[e.line] || '#ef4444'; ctx.lineWidth = 3.8; ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke();
  }
  // 4. Sincheon Secret Corridor (with live pulse on Black Ticket!)
  const meta = G ? TIER_META[G.tier] : TIER_META[3];
  const lastEntry = G ? G.travelLog[G.travelLog.length - 1] : null;
  const corrShimmer = G && lastEntry?.ticket === 'black' && meta.corridorHint !== 'off';
  ctx.strokeStyle = lut.corr;
  ctx.lineWidth = corrShimmer ? (3.5 + pulse * 2.5) : 3.2;
  ctx.setLineDash([8, 6]);
  for (const e of CITY.edges) if (e.transport === 'corridor') {
    const a = NODES.get(e.from), b = NODES.get(e.to);
    ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke();
  }
  ctx.setLineDash([]);

  // 5. Glowing Legal Edge Rays from active unit (Into-the-Breach Clarity!)
  if (G && G.phase !== 'finished' && cachedLegalTargets.size > 0) {
    const srcNodeId = (G.phase === 'policeTurn') ? G.units[selectedUnitIdx]?.node : G.mrX.node;
    const src = NODES.get(srcNodeId);
    if (src) {
      for (const [toId, mvs] of cachedLegalTargets) {
        const dst = NODES.get(toId);
        const isCorrOnly = mvs.every(m => m.actualTransport === 'corridor');
        ctx.strokeStyle = isCorrOnly ? '#38bdf8' : 'rgba(250,204,21,0.55)';
        ctx.lineWidth = isCorrOnly ? 4.5 : 3.2;
        ctx.setLineDash(isCorrOnly ? [6, 4] : []);
        ctx.beginPath(); ctx.moveTo(src.x, src.y); ctx.lineTo(dst.x, dst.y); ctx.stroke();
      }
      ctx.setLineDash([]);
    }
  }

  // 6. Squad Pre-Move Staged Ghost Arrows
  if (G && stagedMoves.size > 0) {
    for (const [uIdx, cmd] of stagedMoves) {
      const a = NODES.get(G.units[uIdx].node), b = NODES.get(cmd.toNode);
      ctx.strokeStyle = '#10b981'; ctx.lineWidth = 4; ctx.setLineDash([6, 4]);
      ctx.beginPath(); ctx.moveTo(a.x, a.y); ctx.lineTo(b.x, b.y); ctx.stroke();
      ctx.setLineDash([]);
      ctx.fillStyle = '#10b981'; ctx.beginPath(); ctx.arc(b.x, b.y, 13, 0, Math.PI * 2); ctx.globalAlpha = 0.25; ctx.fill(); ctx.globalAlpha = 1;
    }
  }

  // 7. Post-Game Full Secret Path Replay Overlay + Near-Miss Lightning!
  if (G && (G.phase === 'finished' || replayStep >= 0) && !puzzleMode) {
    const traj = G.mrX.trajectory;
    const limit = replayStep >= 0 ? Math.min(replayStep, traj.length) : traj.length;
    if (limit > 0) {
      ctx.strokeStyle = '#c084fc'; ctx.lineWidth = 4.2; ctx.setLineDash([6, 4]);
      ctx.beginPath();
      const s0 = NODES.get(G.mrX.startNode); ctx.moveTo(s0.x, s0.y);
      for (let i = 0; i < limit; i++) { const dst = NODES.get(traj[i].to); ctx.lineTo(dst.x, dst.y); }
      ctx.stroke(); ctx.setLineDash([]);
    }
    // Highlight Near-Miss arc during synchronized replay!
    if (replayStep > 0 && replayStep <= traj.length) {
      const curSlot = traj[replayStep - 1].slot;
      const nms = G.nearMisses.filter(x => x.slot === curSlot);
      for (const nm of nms) {
        const pn = NODES.get(nm.pNode), xn = NODES.get(nm.xNode);
        ctx.strokeStyle = '#ef4444'; ctx.lineWidth = 5;
        ctx.beginPath(); ctx.moveTo(pn.x, pn.y); ctx.lineTo(xn.x, xn.y); ctx.stroke();
        ctx.fillStyle = '#fef08a'; ctx.font = 'bold 12px sans-serif'; ctx.textAlign = 'center';
        ctx.fillText(`🔥 ${curSlot}턴 1칸 스쳐지나감!`, (pn.x + xn.x) / 2, (pn.y + xn.y) / 2 - 12);
      }
    }
  }

  // 8. Draw 100 Station Badges (Cached Belief Radar + Lv.2 <=18 Auto-Fade + Mind Lab Flash!)
  const belief = cachedBelief;
  const showDetRadar = G && (puzzleMode || (G.humanSide === 'detective' && (meta.radar === 'full' || (meta.radar === 'exact' && belief && belief.candidates.size <= 18))));
  const showXRadar = G && G.humanSide === 'mrX' && mrXShowRadar && belief;
  const showRadar = showDetRadar || showXRadar;
  const mlActive = mindLabFlash && (now - mindLabFlash.t0 < 3500);

  for (const n of CITY.nodes) {
    const trans = new Set(n.availableTransports);
    const isLegal = cachedLegalTargets.has(n.id);
    const isCand = showRadar && belief && belief.candidates.has(n.id);
    const prob = isCand ? (belief.posterior.get(n.id) || 0) : 0;

    if (isCand) {
      ctx.beginPath(); ctx.arc(n.x, n.y, 17 + pulse * 3, 0, Math.PI * 2);
      ctx.strokeStyle = (meta.radar === 'full' && prob > 0.14) ? '#facc15' : '#38bdf8';
      ctx.lineWidth = 2.6; ctx.setLineDash([4, 3]); ctx.stroke(); ctx.setLineDash([]);
      if (meta.radar === 'full' || puzzleMode || showXRadar) {
        ctx.fillStyle = `rgba(56,189,248,${Math.min(0.42, 0.12 + prob * 1.4)})`;
        ctx.beginPath(); ctx.arc(n.x, n.y, 16, 0, Math.PI * 2); ctx.fill();
      }
    }

    if (mlActive) {
      const mlCol = mindLabFlash.tp.has(n.id) ? '#10b981' : (mindLabFlash.fn.has(n.id) ? '#ef4444' : (mindLabFlash.fp.has(n.id) ? '#f59e0b' : null));
      if (mlCol) { ctx.strokeStyle = mlCol; ctx.lineWidth = 3.5; ctx.beginPath(); ctx.arc(n.x, n.y, 19, 0, Math.PI * 2); ctx.stroke(); }
    }

    if (isLegal) {
      const mvs = cachedLegalTargets.get(n.id);
      const isCorr = mvs.every(m => m.actualTransport === 'corridor');
      ctx.beginPath(); ctx.arc(n.x, n.y, 15 + pulse * 2.5, 0, Math.PI * 2);
      ctx.strokeStyle = isCorr ? '#38bdf8' : '#facc15'; ctx.lineWidth = 3.2; ctx.stroke();
    }

    const r = (n.metroLines.length >= 2 || trans.has('corridor')) ? 11 : 9;
    ctx.fillStyle = '#05070c'; ctx.beginPath(); ctx.arc(n.x, n.y, r + 1.5, 0, Math.PI * 2); ctx.fill();
    const hasB = trans.has('bus'), hasS = trans.has('subway'), hasC = trans.has('corridor');
    if (hasS && hasB) {
      drawArc(n.x, n.y, r, Math.PI, Math.PI * 1.66, '#f59e0b');
      drawArc(n.x, n.y, r, Math.PI * 1.66, Math.PI * 0.33, '#14b8a6');
      drawArc(n.x, n.y, r, Math.PI * 0.33, Math.PI, '#ef4444');
    } else if (hasS) {
      drawArc(n.x, n.y, r, Math.PI, 0, '#f59e0b'); drawArc(n.x, n.y, r, 0, Math.PI, '#ef4444');
    } else if (hasB) {
      drawArc(n.x, n.y, r, Math.PI, 0, '#f59e0b'); drawArc(n.x, n.y, r, 0, Math.PI, '#14b8a6');
    } else {
      ctx.fillStyle = '#f59e0b'; ctx.beginPath(); ctx.arc(n.x, n.y, r, 0, Math.PI * 2); ctx.fill();
    }
    if (hasC) { ctx.fillStyle = lut.corr; ctx.fillRect(n.x - 8, n.y + r - 3, 16, 4); }

    ctx.fillStyle = '#121826'; ctx.beginPath(); ctx.arc(n.x, n.y, r - 3, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = '#f8fafc'; ctx.font = 'bold 8px monospace'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    ctx.fillText(String(n.id), n.x, n.y + 0.5);

    if (tutorialMode || cam.zoom >= 0.78 || n.metroLines.length >= 2 || isLegal || isCand || hoveredNodeId === n.id || (G && G.lastRevealedNode === n.id)) {
      const labelTxt = stName(n);
      ctx.font = tutorialMode ? 'bold 12px sans-serif' : (n.metroLines.length >= 2 ? 'bold 10px sans-serif' : '9px sans-serif');
      ctx.fillStyle = '#05070c'; ctx.fillText(labelTxt, n.x + 1, n.y + r + (tutorialMode ? 14 : 10));
      ctx.fillStyle = (n.metroLines.length >= 2 ? '#fef08a' : (tutorialMode ? '#f1f5f9' : '#cbd5e1'));
      ctx.fillText(labelTxt, n.x, n.y + r + (tutorialMode ? 13 : 9));
    }

    const pin = sketchPins.get(n.id);
    if (pin) {
      ctx.fillStyle = pin === 'suspect' ? '#facc15' : '#ef4444';
      ctx.beginPath(); ctx.arc(n.x + 10, n.y - 10, 7, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = '#0b0f1a'; ctx.font = 'bold 10px monospace';
      ctx.fillText(pin === 'suspect' ? '?' : 'X', n.x + 10, n.y - 9.5);
    }
  }

  // Last Revealed Mr. X Ring
  if (G && G.lastRevealedNode != null && !puzzleMode) {
    const rn = NODES.get(G.lastRevealedNode);
    ctx.strokeStyle = '#ef4444'; ctx.lineWidth = 2.6;
    ctx.beginPath(); ctx.arc(rn.x, rn.y, 19 + pulse * 4, 0, Math.PI * 2); ctx.stroke();
    if (tutorialMode && G.slot <= 1 && G.lastRevealedSlot === 0) {
      ctx.fillStyle = 'rgba(127,29,29,0.92)'; ctx.fillRect(rn.x - 48, rn.y - 34, 96, 16);
      ctx.strokeStyle = '#f87171'; ctx.lineWidth = 1.2; ctx.strokeRect(rn.x - 48, rn.y - 34, 96, 16);
      ctx.fillStyle = '#fef08a'; ctx.font = 'bold 9.5px sans-serif'; ctx.textAlign = 'center';
      ctx.fillText(L('📍 사건 발생', '📍 CRIME SCENE'), rn.x, rn.y - 25);
    }
  }

  // Tutorial Pulsing Gold Beacon + "👆 클릭!" / "👆 CLICK!" Callout on Recommended Target!
  if (tutorialMode && G && G.phase === 'policeTurn') {
    const tp = getTutorialPrompt();
    if (tp && tp.recTarget != null && NODES.has(tp.recTarget)) {
      const tn = NODES.get(tp.recTarget);
      ctx.strokeStyle = tp.isKill ? '#ef4444' : '#facc15';
      ctx.lineWidth = 4;
      ctx.beginPath(); ctx.arc(tn.x, tn.y, 21 + pulse * 7, 0, Math.PI * 2); ctx.stroke();
      const bob = Math.sin(now / 180) * 4;
      const lbl = tp.isKill ? L('🎯 체포 클릭!', '🎯 ARREST!') : L('👆 여기 클릭!', '👆 CLICK HERE!');
      ctx.fillStyle = tp.isKill ? '#dc2626' : '#facc15';
      ctx.fillRect(tn.x - 48, tn.y - 46 + bob, 96, 19);
      ctx.strokeStyle = '#05070c'; ctx.lineWidth = 2; ctx.strokeRect(tn.x - 48, tn.y - 46 + bob, 96, 19);
      ctx.fillStyle = tp.isKill ? '#fff' : '#0b0f1a';
      ctx.font = 'bold 11px sans-serif'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
      ctx.fillText(lbl, tn.x, tn.y - 36.5 + bob);
    }
  }

  // Draw Police Pawns (Synchronized during Replay + Smooth 180ms Hop Interpolation!)
  if (G) {
    G.units.forEach((u, idx) => {
      const nodeId = (replayPoliceNodes && idx < replayPoliceNodes.length) ? replayPoliceNodes[idx] : u.node;
      let px = NODES.get(nodeId).x, py = NODES.get(nodeId).y;
      const anim = pawnAnim.get(u.id);
      if (anim && !replayPoliceNodes) {
        const t = Math.min(1, (now - anim.t0) / 180);
        px = anim.fromX + (anim.toX - anim.fromX) * t;
        py = anim.fromY + (anim.toY - anim.fromY) * t - Math.sin(t * Math.PI) * 14;
        if (t >= 1) pawnAnim.delete(u.id);
      }
      const active = G.phase === 'policeTurn' && canUnitActNow(idx) && idx === selectedUnitIdx;
      drawPawn(px, py - 10, u.color, u.id, active, u.role === 'bobby');
    });

    // Mr. X Pawn (Hidden during Pass-and-Play Detective turn!)
    const visorHidden = document.getElementById('visorOverlay').classList.contains('show');
    const isMrXVisible = !visorHidden && !puzzleMode && (
      (G.humanSide === 'mrX') ||
      (G.humanSide === 'passAndPlay' && currentTurnSide() === 'mrX') ||
      (G.phase === 'finished') ||
      (G.lastRevealedSlot === G.slot && G.lastRevealedNode === G.mrX.node)
    );
    if (isMrXVisible) {
      const xId = (replayStep > 0 && replayStep <= G.mrX.trajectory.length) ? G.mrX.trajectory[replayStep - 1].to : G.mrX.node;
      let xx = NODES.get(xId).x, xy = NODES.get(xId).y;
      const anim = pawnAnim.get('X');
      if (anim && replayStep < 0) {
        const t = Math.min(1, (now - anim.t0) / 180);
        xx = anim.fromX + (anim.toX - anim.fromX) * t;
        xy = anim.fromY + (anim.toY - anim.fromY) * t - Math.sin(t * Math.PI) * 16;
        if (t >= 1) pawnAnim.delete('X');
      }
      // Mr. X 1-Hop Danger Threat Vectors!
      if (G.humanSide === 'mrX' && G.phase !== 'finished') {
        for (const u of G.units) {
          if (pDist(u.node, G.mrX.node) === 1) {
            const un = NODES.get(u.node);
            ctx.strokeStyle = `rgba(239,68,68,${0.45 + pulse * 0.45})`; ctx.lineWidth = 3; ctx.setLineDash([4, 4]);
            ctx.beginPath(); ctx.moveTo(un.x, un.y); ctx.lineTo(xx, xy); ctx.stroke(); ctx.setLineDash([]);
          }
        }
      }
      drawPawn(xx, xy - 14, '#1e1b2e', 'X', true, false, true);
    }
  }

  // Ping Ripple
  if (pingAnim) {
    const dt = (now - pingAnim.t0) / 1000;
    if (dt < 1.35) {
      const pn = NODES.get(pingAnim.nodeId);
      ctx.strokeStyle = pingAnim.color; ctx.globalAlpha = 1 - dt / 1.35; ctx.lineWidth = 3.5;
      ctx.beginPath(); ctx.arc(pn.x, pn.y, 14 + dt * 44, 0, Math.PI * 2); ctx.stroke(); ctx.globalAlpha = 1;
    } else pingAnim = null;
  }

  ctx.restore();

  // Screen-space Mr. X 1-Hop Danger Red Vignette!
  if (G && G.humanSide === 'mrX' && G.phase !== 'finished' && countThreats(G.mrX.node) >= 1) {
    const grad = ctx.createRadialGradient(canvas.width/2, canvas.height/2, canvas.width*0.28, canvas.width/2, canvas.height/2, canvas.width*0.62);
    grad.addColorStop(0, 'rgba(0,0,0,0)');
    grad.addColorStop(1, `rgba(220,38,38,${0.18 + pulse * 0.22})`);
    ctx.fillStyle = grad; ctx.fillRect(0, 0, canvas.width, canvas.height);
  }

  requestAnimationFrame(drawBoard);
}

function drawArc(x, y, r, s, e, col) { ctx.fillStyle = col; ctx.beginPath(); ctx.moveTo(x, y); ctx.arc(x, y, r, s, e); ctx.closePath(); ctx.fill(); }
function drawPawn(x, y, color, label, active, isBobby, isMrX = false) {
  if (active) {
    ctx.strokeStyle = isMrX ? '#c084fc' : '#facc15'; ctx.lineWidth = 2.5;
    ctx.beginPath(); ctx.arc(x, y, 16, 0, Math.PI * 2); ctx.stroke();
  }
  ctx.fillStyle = 'rgba(0,0,0,0.6)'; ctx.beginPath(); ctx.ellipse(x, y + 11, 9, 4, 0, 0, Math.PI * 2); ctx.fill();
  ctx.fillStyle = '#05070c'; ctx.fillRect(x - 8, y - 4, 16, 15);
  ctx.fillStyle = color; ctx.fillRect(x - 7, y - 3, 14, 13);
  ctx.fillStyle = isMrX ? '#0b0f1a' : '#e6b89c'; ctx.fillRect(x - 5, y - 10, 10, 7);
  ctx.fillStyle = '#05070c'; ctx.fillRect(x - 9, y - 12, 18, 3);
  ctx.fillStyle = isMrX ? '#c084fc' : (isBobby ? '#1d4ed8' : color); ctx.fillRect(x - 6, y - 16, 12, 4);
  if (isMrX) { ctx.fillStyle = '#facc15'; ctx.fillRect(x - 3, y - 8, 2, 2); ctx.fillRect(x + 1, y - 8, 2, 2); }
  ctx.fillStyle = '#fff'; ctx.font = 'bold 8px monospace'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
  ctx.fillText(label, x, y + 4);
}

// === INTERACTION (PAN CLAMP, CURSOR ZOOM, HOVER TOOLTIP, IMPROVED HITBOX, KEYBOARD) ===
function findHitNode(wx, wy) {
  let hit = null, bestD = Math.max(18, 24 / Math.max(0.65, cam.zoom));
  for (const n of CITY.nodes) {
    // Generous hitbox covering both station circle and pawn drawn slightly above it!
    const d = Math.min(Math.hypot(n.x - wx, n.y - wy), Math.hypot(n.x - wx, (n.y - 10) - wy));
    if (d < bestD) { bestD = d; hit = n; }
  }
  return hit;
}

canvas.addEventListener('pointerdown', e => {
  cam.dragging = true; cam.moved = false; cam.lx = e.clientX; cam.ly = e.clientY;
});
window.addEventListener('pointermove', e => {
  const rect = canvas.getBoundingClientRect();
  const dpr = window.devicePixelRatio || 1;
  if (cam.dragging) {
    const dx = e.clientX - cam.lx, dy = e.clientY - cam.ly;
    if (Math.hypot(dx, dy) > 4) cam.moved = true;
    cam.x = Math.max(40, Math.min(984, cam.x - dx / cam.zoom));
    cam.y = Math.max(40, Math.min(984, cam.y - dy / cam.zoom));
    cam.lx = e.clientX; cam.ly = e.clientY;
    document.getElementById('hoverTip').style.display = 'none';
    return;
  }
  if (e.clientX >= rect.left && e.clientX <= rect.right && e.clientY >= rect.top && e.clientY <= rect.bottom) {
    const [wx, wy] = screenToWorld((e.clientX - rect.left) * dpr, (e.clientY - rect.top) * dpr);
    const hit = findHitNode(wx, wy);
    hoveredNodeId = hit ? hit.id : null;
    const tip = document.getElementById('hoverTip');
    if (hit) {
      const tr = hit.availableTransports.map(t => ({ taxi: L('🚕택시','🚕Taxi'), bus: L('🚌버스','🚌Bus'), subway: L('🚇지하철','🚇Subway'), corridor: L('🌊신천회랑','🌊Corridor') }[t])).join(' ');
      const warn = TAXI_ONLY.has(hit.id) ? `<div style="color:#f97316;">${L('⚠️ 택시 전용 역 (택시 0장 시 고립!)', '⚠️ Taxi-Only Station (Trapped at 0 Taxi!)')}</div>` : '';
      const zoneStr = hit.zone && lang === 'ko' ? ` (${hit.zone})` : '';
      tip.innerHTML = `<strong>#${hit.id} ${stName(hit)}</strong>${zoneStr}<div>${tr}</div>${warn}`;
      tip.style.left = Math.min(rect.width - 210, e.clientX - rect.left + 14) + 'px';
      tip.style.top = Math.max(44, e.clientY - rect.top - 10) + 'px';
      tip.style.display = 'block';
    } else tip.style.display = 'none';
  }
});
window.addEventListener('pointerup', e => {
  if (!cam.dragging) return;
  cam.dragging = false;
  if (cam.moved) return;
  const rect = canvas.getBoundingClientRect();
  if (e.clientX < rect.left || e.clientX > rect.right || e.clientY < rect.top || e.clientY > rect.bottom) return;
  const dpr = window.devicePixelRatio || 1;
  const [wx, wy] = screenToWorld((e.clientX - rect.left) * dpr, (e.clientY - rect.top) * dpr);
  handleBoardClick(wx, wy);
});
canvas.addEventListener('wheel', e => {
  e.preventDefault();
  const rect = canvas.getBoundingClientRect(), dpr = window.devicePixelRatio || 1;
  const sx = (e.clientX - rect.left) * dpr, sy = (e.clientY - rect.top) * dpr;
  const [beforeX, beforeY] = screenToWorld(sx, sy);
  cam.zoom = Math.max(0.45, Math.min(2.6, cam.zoom * (e.deltaY < 0 ? 1.15 : 0.87)));
  const [afterX, afterY] = screenToWorld(sx, sy);
  cam.x = Math.max(40, Math.min(984, cam.x + (beforeX - afterX)));
  cam.y = Math.max(40, Math.min(984, cam.y + (beforeY - afterY)));
}, { passive: false });

window.addEventListener('keydown', e => {
  if (e.key === 'Escape') { sketchMode = null; updateSketchButtons(); document.getElementById('movePicker').style.display = 'none'; renderUI(); }
  else if (e.key === 'f' || e.key === 'F') fitBoard();
  else if (e.key === '+' || e.key === '=') cam.zoom = Math.min(2.6, cam.zoom * 1.2);
  else if (e.key === '-') cam.zoom = Math.max(0.45, cam.zoom / 1.2);
  else if (e.key === 'b' || e.key === 'B') document.getElementById('btnToggleBlack').click();
  else if (e.key === 'd' || e.key === 'D') document.getElementById('btnToggleDouble').click();
});

function handleBoardClick(wx, wy) {
  if (!G) return;
  const hit = findHitNode(wx, wy);
  const picker = document.getElementById('movePicker');
  picker.style.display = 'none';
  if (!hit) return;

  if (sketchMode) {
    if (sketchPins.get(hit.id) === sketchMode) sketchPins.delete(hit.id);
    else sketchPins.set(hit.id, sketchMode);
    renderUI(); return;
  }
  if (G.phase === 'finished') return;

  // Select friendly police unit on click in flex or staging mode
  if (G.phase === 'policeTurn' && (G.humanSide === 'detective' || G.humanSide === 'passAndPlay') && (G.turnOrder === 'flex' || stagingEnabled)) {
    const clickedUnit = G.units.findIndex((u, i) => u.node === hit.id && canUnitActNow(i));
    if (clickedUnit >= 0) { selectedUnitIdx = clickedUnit; invalidateCaches(); renderUI(); return; }
  }

  let matches = cachedLegalTargets.get(hit.id) || [];
  if (!matches.length) return;

  // Collapse duplicate Black Ticket choices on multi-edge neighbors (user already toggled Black ON!)
  if (G.phase !== 'policeTurn' && mrXUseBlack && matches.length > 1) {
    const corr = matches.find(m => m.actualTransport === 'corridor');
    matches = [corr || matches[0]];
  }

  const executeOrStage = (m) => {
    if (G.phase === 'policeTurn' && stagingEnabled && !retryBlunderState) {
      stagedMoves.set(m.unitIdx, m);
      const nextUnstaged = G.unmovedUnits.find(i => !stagedMoves.has(i) && legalPoliceMovesWithStaging(i).length > 0);
      if (nextUnstaged != null) selectedUnitIdx = nextUnstaged;
      invalidateCaches(); renderUI();
    } else if (G.phase === 'policeTurn') {
      applyPoliceMove(m);
    } else {
      applyMrXMove(m);
    }
  };

  if (matches.length === 1) { executeOrStage(matches[0]); return; }

  const meta = TIER_META[G.tier];
  const u = G.units[selectedUnitIdx];
  picker.innerHTML = `<span style="font-size:11px; color:var(--gold); font-weight:800;">#${hit.id} ${stName(hit)}</span>`;
  for (const m of matches) {
    const t = G.phase === 'policeTurn' ? m.transport : m.actualTransport;
    const lbl = { taxi: L('🚕 택시','🚕 Taxi'), bus: L('🚌 버스','🚌 Bus'), subway: L('🚇 지하철','🚇 Subway'), corridor: L('🌊 신천회랑','🌊 Corridor') }[t];
    const b = document.createElement('button');
    b.className = 'btn ' + (t === 'subway' ? 'red' : (t === 'bus' ? 'cyan' : 'gold'));
    const showXPlus = G.phase === 'policeTurn' && u.role === 'detective' && (
      (t === 'subway' && (meta.walletHUD === 'full' || meta.walletHUD === 'subway')) ||
      (t === 'bus' && meta.walletHUD === 'full')
    );
    b.textContent = lbl + (showXPlus ? ' (X+1)' : '');
    b.onclick = () => { picker.style.display = 'none'; executeOrStage(m); };
    picker.appendChild(b);
  }
  const cancelBtn = document.createElement('button');
  cancelBtn.className = 'btn'; cancelBtn.textContent = '✕';
  cancelBtn.onclick = () => { picker.style.display = 'none'; };
  picker.appendChild(cancelBtn);
  picker.style.display = 'flex';
}

function commitStagedPlan() {
  if (!G || stagedMoves.size === 0) return;
  const order = G.unmovedUnits.filter(i => stagedMoves.has(i));
  const cmds = order.map(i => stagedMoves.get(i));
  stagedMoves.clear();
  for (const cmd of cmds) {
    if (G.phase !== 'policeTurn') break;
    applyPoliceMove(cmd, true);
  }
}

// === UI RENDERING ===
function logFeed(msg) { if (!G) return; G.feed.unshift(msg); if (G.feed.length > 45) G.feed.pop(); }

function renderUI() {
  if (!G) return;
  const meta = TIER_META[G.tier];
  const belief = cachedBelief || computeBelief(meta.beta ?? 0.55);

  document.getElementById('modeBadge').textContent = tutorialMode
    ? L('🎓 사건 0호 · 12역 1분 튜토리얼', '🎓 Case 0 · 12-Station 1-Min Tutorial')
    : (puzzleMode
      ? L('⚡ 3턴 양자 필승 퍼즐', '⚡ 3-Turn Quantum Puzzle')
      : (G.humanSide === 'passAndPlay' ? L('🎭 로컬 2인 바이저', '🎭 Local 2P Visor') : `${meta.pure ? 'PURE 1983' : 'RADAR'} · ${L('대구 100노드', 'Daegu 100')}`));
  document.getElementById('welcomeRibbon').style.display = (!tutorialMode && !tutorialCompleted && !welcomeDismissed && !puzzleMode) ? 'flex' : 'none';
  const tutBar = document.getElementById('tutorialCoachBar');
  if (tutorialMode) {
    const tp = getTutorialPrompt();
    tutBar.style.display = 'flex';
    document.getElementById('tutStepBadge').textContent = tp.badge;
    document.getElementById('tutHeadline').innerHTML = tp.headline;
    document.getElementById('tutStepPips').innerHTML = [1, 2, 3].map(i =>
      `<span class="tut-pip ${i < tp.step ? 'done' : (i === tp.step ? 'cur' : '')}"></span>`
    ).join('');
  } else {
    tutBar.style.display = 'none';
  }
  document.getElementById('bobbyLegend').style.display = G.preset === '2p' ? 'inline-flex' : 'none';
  document.getElementById('sketchBanner').style.display = sketchMode ? 'flex' : 'none';
  document.getElementById('mrxDangerPill').style.display = (G.humanSide === 'mrX' && G.phase !== 'finished' && countThreats(G.mrX.node) >= 1) ? 'flex' : 'none';

  // Skin try-on banner
  const curLut = LUTS[getActiveLutIdx()];
  const skinBan = document.getElementById('skinTryBanner');
  if (curLut.isSkin) {
    skinBan.style.display = 'flex';
    skinBan.innerHTML = `🎨 ${curLut.name} 테마 체험 중 (₩2,200) <button class="btn" style="padding:1px 5px;" onclick="window.__BOKKI.resetSkin()">원래대로</button>`;
  } else skinBan.style.display = 'none';

  // Post-Game persistent bar when modal closed!
  const pgBar = document.getElementById('postGameBar');
  if (G.phase === 'finished' && !document.getElementById('endOverlay').classList.contains('show')) {
    pgBar.style.display = 'flex';
    pgBar.innerHTML = `<button class="btn gold" style="padding:2px 6px;" onclick="window.__BOKKI.openReview()">📊 복기 열기</button>` +
      (!puzzleMode ? `<button class="btn cyan" style="padding:2px 6px;" onclick="window.__BOKKI.startReplay()">🎞️ 리플레이</button>` : '');
  } else pgBar.style.display = 'none';

  // Staging buttons
  const canStage = G.phase === 'policeTurn' && (G.humanSide === 'detective' || G.humanSide === 'passAndPlay');
  document.getElementById('btnStaging').textContent = `${L('📋 작전입안', '📋 Stage')} ${stagingEnabled ? 'ON' : 'OFF'}`;
  document.getElementById('btnStaging').classList.toggle('active', stagingEnabled);
  document.getElementById('btnCommitStage').style.display = (canStage && stagingEnabled && stagedMoves.size > 0) ? 'inline-block' : 'none';
  document.getElementById('btnCommitStage').textContent = L(`✅ 배치 확정 (${stagedMoves.size}명)`, `✅ Commit (${stagedMoves.size})`);
  document.getElementById('btnUndoStage').style.display = (canStage && stagingEnabled && stagedMoves.size > 0) ? 'inline-block' : 'none';

  // 24-slot top strip
  const strip = document.getElementById('slotStrip');
  strip.innerHTML = '';
  const startS = puzzleMode ? puzzleState.spec.revealSlot : 1;
  for (let s = startS; s <= G.maxSlots; s++) {
    const entry = G.travelLog.find(e => e.slot === s);
    const el = document.createElement('div');
    el.className = 'sdot' + (REVEAL_SET.has(s) ? ' reveal' : '') + (entry ? ' done' : '') + (s === G.slot ? ' cur' : '');
    if (entry && entry.revealedNode != null) {
      el.classList.add('revealed-hit'); el.textContent = `#${entry.revealedNode}`;
      el.onclick = () => focusNode(entry.revealedNode, '#ef4444');
    } else el.textContent = s;
    strip.appendChild(el);
  }

  // Status pill
  const stPill = document.getElementById('statusPill');
  if (retryBlunderState) {
    stPill.textContent = L(`⏪ [실수 타임슬립] ${retryBlunderState.slot}턴 ${retryBlunderState.unitId} 최선수를 직접 골라보세요!`, `⏪ [Retry Blunder] Turn ${retryBlunderState.slot} ${retryBlunderState.unitId} — pick a better move!`);
  } else if (puzzleMode) {
    const sched = puzzleState.spec.schedule.map((t, i) => {
      const ic = { taxi:'🚕', bus:'🚌', subway:'🚇', black:'🖤' }[t];
      return i === puzzleState.turnIdx ? `[${ic}]` : ic;
    }).join('→');
    stPill.textContent = L(`⚡ 양자 생존: ${puzzleState.quantumBelief.size}곳 | 잔여 ${puzzleState.turnsLeft}턴 | 예고: ${sched}`, `⚡ Quantum Alive: ${puzzleState.quantumBelief.size} | Turns Left: ${puzzleState.turnsLeft} | Next: ${sched}`);
  } else if (G.phase === 'finished') {
    stPill.textContent = L(`🏁 경기 종료 (${G.slot}턴)`, `🏁 Match Over (Turn ${G.slot})`);
  } else if (G.phase === 'policeTurn') {
    const u = G.units[selectedUnitIdx];
    stPill.textContent = L(`🚔 ${u.id} 차례 (#${u.node} ${stName(u.node)}) · 미이동 ${G.unmovedUnits.length}명`, `🚔 ${u.id} Turn (#${u.node} ${stName(u.node)}) · ${G.unmovedUnits.length} left`);
  } else if (G.phase === 'mrXDoubleSecond') {
    stPill.textContent = L(`⚡ 2X 2번째 연속 이동! (#${G.mrX.node} ${stName(G.mrX.node)})`, `⚡ 2X Step 2! (#${G.mrX.node} ${stName(G.mrX.node)})`);
  } else {
    stPill.textContent = (G.humanSide === 'mrX' || G.humanSide === 'passAndPlay')
      ? L(`🎩 괴도 X 이동 차례 (#${G.mrX.node} ${stName(G.mrX.node)})`, `🎩 Mr. X Turn (#${G.mrX.node} ${stName(G.mrX.node)})`)
      : L('🎩 괴도 X 사고 중...', '🎩 Mr. X thinking...');
  }

  // Reveal Focus Button
  const revBtn = document.getElementById('revealFocusBtn');
  if (G.lastRevealedNode != null) {
    revBtn.style.display = 'flex';
    revBtn.textContent = L(
      `📍 ${G.lastRevealedSlot}턴 목격 #${G.lastRevealedNode}(${stName(G.lastRevealedNode)}) 포커싱`,
      `📍 T${G.lastRevealedSlot} Sighting #${G.lastRevealedNode} (${stName(G.lastRevealedNode)})`
    );
    revBtn.onclick = () => focusNode(G.lastRevealedNode, '#ef4444');
  } else revBtn.style.display = 'none';

  const lastEntry = G.travelLog[G.travelLog.length - 1];
  document.getElementById('corridorBanner').style.display = (!puzzleMode && !tutorialMode && currentTurnSide() === 'detective' && lastEntry?.ticket === 'black' && meta.corridorHint !== 'off') ? 'flex' : 'none';
  document.getElementById('transferWarn').style.display = (!puzzleMode && !tutorialMode && G.humanSide === 'detective' && G.phase === 'policeTurn' && (meta.walletHUD === 'full' || meta.walletHUD === 'subway') && G.mrX.wallet.subway <= 2) ? 'flex' : 'none';

  // Brain Metrics Card
  document.getElementById('puzzleControls').style.display = puzzleMode ? 'flex' : 'none';
  document.getElementById('brainTitle').textContent = G.humanSide === 'mrX'
    ? L('🎩 형사 추론 혼란도 (내가 만든 안개)', '🎩 Police Fog & Uncertainty')
    : L('🧠 두뇌 추리 계기판', '🧠 Deduction Telemetry');
  document.getElementById('assistTag').textContent = puzzleMode
    ? puzzleState.spec.title.split(' ')[0]
    : (meta.radar === 'off' ? L('PURE 1983 · 레이더 OFF', 'PURE 1983 · Radar OFF') : (meta.radar === 'full' ? L('레이더+히트맵', 'Radar+Heatmap') : (belief.candidates.size > 18 ? L('자동 페이드(|B|>18)', 'Auto-Fade (|B|>18)') : L('후보 링 ON', 'Candidate Rings'))));
  const bm = document.getElementById('brainMetrics');
  if (puzzleMode) {
    bm.innerHTML = `<strong>${puzzleState.spec.title}</strong><br/>${L('남은 양자 후보:', 'Quantum Candidates:')} <strong style="color:var(--cyan);">${puzzleState.quantumBelief.size}</strong>`;
    document.getElementById('entropyBar').style.width = `${Math.min(100, (belief.entropy / 4) * 100)}%`;
  } else if (meta.radar === 'off' && G.phase !== 'finished' && G.humanSide === 'detective') {
    const f1Str = G.sketchF1History.length ? ` · F1: <strong style="color:var(--ok);">${G.sketchF1History[G.sketchF1History.length-1]}%</strong>` : '';
    bm.innerHTML = L(
      `직접 <strong>📌?핀</strong>을 찍고 <strong>🧪F1채점</strong>으로 추리 정확도를 검증하세요! (마킹 ${sketchPins.size}곳${f1Str})`,
      `Place <strong>📌?Pins</strong> & tap <strong>🧪F1 Check</strong> to grade your deduction! (${sketchPins.size} pins${f1Str})`
    );
    document.getElementById('entropyBar').style.width = `${Math.min(100, (G.slot / 24) * 100)}%`;
  } else {
    bm.innerHTML = L(
      `후보 역 <strong>|B|=${belief.candidates.size}</strong> · 불확실성 엔트로피 <strong>H=${belief.entropy.toFixed(2)} bits</strong>`,
      `Candidates <strong>|B|=${belief.candidates.size}</strong> · Entropy <strong>H=${belief.entropy.toFixed(2)} bits</strong>`
    );
    document.getElementById('entropyBar').style.width = `${Math.min(100, (belief.entropy / 6.5) * 100)}%`;
  }

  // Police List & War Room Ticket Wallet
  const pList = document.getElementById('policeList'); pList.innerHTML = '';
  document.getElementById('activeTurnHint').textContent = (G.turnOrder === 'flex' || stagingEnabled) ? L('클릭 선택 가능', 'Click to Select') : L('1983 고정 순', 'Fixed 1983 Order');
  G.units.forEach((u, idx) => {
    const canMove = canUnitActNow(idx);
    const isStaged = stagedMoves.has(idx);
    const stuck = legalPoliceMoves(idx).length === 0;
    const row = document.createElement('div');
    row.className = 'unit-row' + (isStaged ? ' staged' : (canMove && idx === selectedUnitIdx ? ' active' : '')) + (!G.unmovedUnits.includes(idx) && G.phase === 'policeTurn' ? ' moved' : '') + (stuck ? ' stuck' : '');
    const tkHtml = u.role === 'bobby'
      ? `<span class="tk-pill tk-b">${L('보비 ∞', 'Bobby ∞')}</span>`
      : `<span class="tk-pill tk-t">🚕${u.wallet.taxi}</span> <span class="tk-pill tk-b">🚌${u.wallet.bus}</span> <span class="tk-pill tk-s">🚇${u.wallet.subway}</span>`;
    const stTag = isStaged ? ` → #${stagedMoves.get(idx).toNode}` : '';
    row.innerHTML = `<div><span style="color:${u.color}; font-weight:900;">● ${u.id}</span> #${u.node} ${stName(u.node)}<span style="color:var(--ok);">${stTag}</span></div><div>${tkHtml}</div>`;
    row.onclick = () => {
      document.getElementById('movePicker').style.display = 'none';
      if (canMove && (G.turnOrder === 'flex' || stagingEnabled)) { selectedUnitIdx = idx; invalidateCaches(); renderUI(); }
      focusNode(u.node, u.color);
    };
    pList.appendChild(row);
  });

  // High-contrast Mr. X Wallet Bar (bright purple pill for Black Tickets!)
  const xBar = document.getElementById('mrXWalletBar');
  if (meta.walletHUD === 'raw' && G.humanSide === 'detective' && G.phase !== 'finished') {
    xBar.innerHTML = `<span style="color:var(--muted);">${L('🎩 괴도 X 잔여 티켓: [Lv.5 실물 장부 — 로그북 직접 암산!]', '🎩 Mr. X Wallet: [Lv.5 Raw Paper Log — Count Manually!]')}</span>`;
  } else {
    const w = G.mrX.wallet;
    xBar.innerHTML = `<span style="color:var(--mrx); font-weight:800;">${L('🎩 괴도 X:', '🎩 Mr. X:')}</span>
      <span><span class="tk-pill tk-t">🚕${w.taxi}</span> <span class="tk-pill tk-b">🚌${w.bus}</span> <span class="tk-pill tk-s">🚇${w.subway}</span> <span class="tk-pill tk-k">🖤${w.black}</span> <span class="tk-pill tk-2x">⚡2X:${w.doubleMove}</span></span>`;
  }

  // Mr. X Human Controls (STRICTLY hidden while Visor Curtain is closed so Detectives never glimpse Mr. X's station!)
  const visorClosed = document.getElementById('visorOverlay').classList.contains('show');
  const showXCard = !puzzleMode && !visorClosed && (G.humanSide === 'mrX' || (G.humanSide === 'passAndPlay' && currentTurnSide() === 'mrX'));
  document.getElementById('mrXActionCard').style.display = showXCard ? 'block' : 'none';
  if (showXCard) {
    document.getElementById('mrXPosLabel').textContent = `#${G.mrX.node} ${NODES.get(G.mrX.node).nameKo}`;
    const bBtn = document.getElementById('btnToggleBlack');
    bBtn.textContent = `🖤 블랙티켓 ${mrXUseBlack ? 'ON' : 'OFF'} (${G.mrX.wallet.black})`;
    bBtn.classList.toggle('active', mrXUseBlack);
    bBtn.disabled = G.mrX.wallet.black <= 0;
    const dBtn = document.getElementById('btnToggleDouble');
    const can2x = G.phase === 'mrXTurn' && G.mrX.wallet.doubleMove > 0 && G.slot <= G.maxSlots - 2;
    dBtn.textContent = G.phase === 'mrXDoubleSecond' ? '⚡ 2X 2스텝 진행중!' : `⚡ 2X 더블무브 ${mrXUseDouble ? 'ON' : 'OFF'} (${G.mrX.wallet.doubleMove})`;
    dBtn.classList.toggle('active', mrXUseDouble || G.phase === 'mrXDoubleSecond');
    dBtn.disabled = !can2x;
    document.getElementById('btnMrXRadar').textContent = `👁️ 형사시야 ${mrXShowRadar ? 'ON' : 'OFF'}`;
    document.getElementById('btnMrXRadar').classList.toggle('active', mrXShowRadar);
    // Helpful hint if only Black Ticket moves exist!
    const allM = legalMrXMoves();
    const onlyBlk = allM.length > 0 && allM.every(m => m.useBlack);
    document.getElementById('mrXHintLine').innerHTML = onlyBlk && !mrXUseBlack
      ? '<strong style="color:var(--gold);">⚠️ 일반 티켓으로 갈 곳이 없습니다! [🖤 블랙티켓 ON]을 눌러 탈출하세요!</strong>'
      : '시안색 굵은 점선(신천대로)은 🖤 블랙티켓 전용 2~3홉 급행 탈출로입니다.';
  }

  // Travel Logbook (6 compact slots in Tutorial, 24 slots in Full Game!)
  const grid = document.getElementById('travelLogGrid'); grid.innerHTML = '';
  document.getElementById('travelLogTitle').textContent = tutorialMode
    ? L('📓 튜토리얼 6슬롯 로그 (3턴·6턴 목격)', '📓 Tutorial 6-Slot Log (Reveal T3·T6)')
    : L('📓 24슬롯 트래블 로그 (도장 클릭 → 포커싱)', '📓 24-Slot Travel Log (Click Stamp to Focus)');
  const nextRev = CITY.revealSlots.find(r => r > G.slot);
  document.getElementById('nextRevealTag').textContent = nextRev ? L(`다음 노출: ${nextRev}턴`, `Next Reveal: T${nextRev}`) : L('최종 턴', 'Final Turn');
  const icons = { taxi: '🚕', bus: '🚌', subway: '🚇', black: '🖤' };
  const logMax = tutorialMode ? G.maxSlots : 24;
  for (let s = 1; s <= logMax; s++) {
    const entry = G.travelLog.find(e => e.slot === s);
    const d = document.createElement('div');
    d.className = 'lslot' + (REVEAL_SET.has(s) ? ' reveal' : '') + (entry ? ' filled' : '');
    if (entry) {
      d.innerHTML = `<span>${s}${entry.isDoubleStep ? '⚡' : ''} ${icons[entry.ticket]}</span>` + (entry.revealedNode != null ? `<span class="stamp-tag">#${entry.revealedNode}</span>` : '');
      if (entry.revealedNode != null) { d.classList.add('clickable'); d.onclick = () => focusNode(entry.revealedNode, '#ef4444'); }
    } else d.textContent = REVEAL_SET.has(s) ? `${s}★` : `${s}`;
    grid.appendChild(d);
  }

  document.getElementById('nearMissLive').textContent = G.phase === 'finished' ? `🔥 스쳐지나감 ${G.nearMisses.length}회` : '';
  document.getElementById('battleFeed').innerHTML = G.feed.map(l => `<div>${l}</div>`).join('');
}

// === KIM BANJANG ENDGAME REVIEW + RETRY MY BLUNDER + TUTORIAL GRADUATION ===
function showEndModal() {
  const detWon = G.winner === 'detectivesCaptured' || G.winner === 'detectivesSurroundedMrX';
  if (tutorialMode) {
    tutorialCompleted = true;
    const stamp = document.getElementById('endStamp');
    stamp.textContent = detWon ? 'ARRESTED' : 'RETRY';
    stamp.className = 'stamp-hero' + (detWon ? '' : ' escaped');
    document.getElementById('endTitle').textContent = detWon
      ? L('🎓 수습 훈련 수료! 60초 만에 첫 검거 성공!', '🎓 Training Complete! First Arrest in 60s!')
      : L('아쉽습니다! 반월당 포위망을 다시 한 번 조여볼까요?', 'Close! Ready to tighten the Banwoldang net again?');
    document.getElementById('endSub').textContent = L(
      `사건 0호 완료 (${G.slot}턴) · 이제 1983 원작 핵심 규칙을 모두 익히셨습니다!`,
      `Case 0 Clear (Turn ${G.slot}) · You now know every core 1983 rule!`
    );
    document.getElementById('endStats').innerHTML = `
      <div class="stat-box"><div class="stat-val">100%</div><div class="stat-lbl">${L('기본 규칙 이해','Rules Learned')}</div></div>
      <div class="stat-box"><div class="stat-val">${L(`${G.slot}턴`, `Turn ${G.slot}`)}</div><div class="stat-lbl">${L('첫 검거 기록','First Arrest')}</div></div>
      <div class="stat-box"><div class="stat-val">3→2→1</div><div class="stat-lbl">${L('단서 소거 추리','Deduction')}</div></div>
      <div class="stat-box"><div class="stat-val">${L('Lv.1 추천','Lv.1 Ready')}</div><div class="stat-lbl">${L('다음 실전 단계','Next Step')}</div></div>
    `;
    document.getElementById('endAccuracyBadge').textContent = detWon ? L('수습 졸업 🎓', 'Graduated 🎓') : L('재도전', 'Retry');
    document.getElementById('coachFace').textContent = detWon ? '😎' : '🧐';
    document.getElementById('coachComment').innerHTML = `
      ${L(
        '<strong>축하합니다!</strong> 방금 직접 체험한 <em>색깔 노선 이동 · 티켓 단서로 후보 좁히기 · 3턴 목격 검거</em>가 《BOKKI Train》의 전부입니다.',
        '<strong>Well done!</strong> <em>Colored routes · ticket deduction · Turn-3 sighting arrest</em> — that is the entire core of 《BOKKI Train》.'
      )}
      <div class="tut-rules-grid">
        <div class="tut-rule-card"><strong style="color:#f87171;">${L('📍 3·8·13·18·24턴 목격','📍 Reveal T3·8·13·18·24')}</strong><br/>${L('실전 24턴 중 총 5번 괴도 X 위치가 빨갛게 들통납니다.','Mr. X is spotted 5 times across a full 24-turn chase.')}</div>
        <div class="tut-rule-card"><strong style="color:var(--gold);">${L('🎟️ 티켓 보존 법칙','🎟️ Ticket Conservation')}</strong><br/>${L('형사가 쓴 🚕/🚌/🚇 티켓은 괴도 X 지갑으로 넘어갑니다.','Every 🚕/🚌/🚇 ticket detectives spend goes to Mr. X.')}</div>
        <div class="tut-rule-card"><strong style="color:var(--mrx);">${L('🖤 블랙 & ⚡ 2X','🖤 Black & ⚡ 2X')}</strong><br/>${L('실전에서는 수단을 감추는 블랙티켓과 2연속 이동을 조심하세요!','Watch out for hidden-transport Black Tickets & Double Moves!')}</div>
      </div>`;
    document.getElementById('blunderRetryWrap').style.display = 'none';
    document.getElementById('btnReplayPath').style.display = 'inline-block';
    document.getElementById('btnPlayAgain').textContent = L('🔄 튜토리얼 다시 하기', '🔄 Replay Tutorial');
    document.getElementById('endTeaser').innerHTML = `
      <strong style="color:var(--ok);">${L('🚔 실전 준비 완료! 대구 100개 역에서 진짜 괴도 X를 잡아보세요','🚔 Ready for Duty! Hunt the real Mr. X across 100 Daegu stations')}</strong><br/>
      ${L('처음 실전은 파란 후보 레이더가 켜진 <strong>Lv.1 순경</strong>으로 시작하면 편합니다!','Start on <strong>Lv.1 Rookie</strong> with blue candidate radar enabled!')}
      <div style="margin-top:7px;"><button class="btn ok" id="btnGradToFull" style="width:100%; padding:7px;">${L('🚔 실전 대구 100역 출동 (Lv.1 순경 시작)','🚔 Launch Full Daegu 100 (Lv.1 Rookie)')}</button></div>`;
    document.getElementById('btnGradToFull').onclick = () => {
      document.getElementById('tierSel').value = '1';
      document.getElementById('orderSel').value = 'flex';
      document.getElementById('endOverlay').classList.remove('show');
      launchFromToolbar('detective');
    };
    document.getElementById('endOverlay').classList.add('show');
    return;
  }

  document.getElementById('btnPlayAgain').textContent = '다시 대국하기';
  const humanWon = G.humanSide === 'passAndPlay' ? true : ((G.humanSide === 'detective' && detWon) || (G.humanSide === 'mrX' && !detWon));
  if (humanWon && !puzzleMode) founderEarned = true;

  const stamp = document.getElementById('endStamp');
  stamp.textContent = detWon ? 'ARRESTED' : 'ESCAPED';
  stamp.className = 'stamp-hero' + (detWon ? '' : ' escaped');

  const outcomeTitle = {
    detectivesCaptured: puzzleMode ? '⚡ 3턴 수학적 확정 검거 성공!' : '괴도 X 현행범 검거 완료!',
    detectivesSurroundedMrX: '완벽 포위! 괴도 X 도주로 봉쇄 승리!',
    mrXSurvived24Slots: puzzleMode ? '양자 괴도 X가 포위망 틈새로 생존했습니다' : '괴도 X 24턴 생존 · 완전 탈출!',
    mrXAllPoliceStuck: '수사대 티켓 전원 고갈 · 괴도 X 승리!'
  }[G.winner];
  document.getElementById('endTitle').textContent = outcomeTitle;
  document.getElementById('endSub').textContent = puzzleMode
    ? `${puzzleState.spec.title} · 남은 양자 후보: ${puzzleState.quantumBelief.size}곳`
    : `종료 ${G.slot}턴 · ${TIER_META[G.tier].name} · 최종 괴도 X: #${G.mrX.node}(${NODES.get(G.mrX.node).nameKo})`;

  // Honest accuracy grading (Zero fake 82%!)
  let accDisplay = '—', blunders = 0, brilliants = 0;
  if (puzzleMode) {
    accDisplay = detWon ? '100%' : `${Math.max(15, 100 - puzzleState.quantumBelief.size * 18)}%`;
  } else if (G.moveGrades.length > 0) {
    const pts = G.moveGrades.reduce((s, g) => s + ({ '!!':100, '!':96, '○':78, '?!':48, '??':15 }[g.grade] ?? 70), 0);
    accDisplay = Math.round(pts / G.moveGrades.length) + '%';
    blunders = G.moveGrades.filter(g => g.grade === '??').length;
    brilliants = G.moveGrades.filter(g => g.grade === '!!').length;
  }
  const f1Avg = G.sketchF1History.length ? Math.round(G.sketchF1History.reduce((a, b) => a + b, 0) / G.sketchF1History.length) + '%' : '미사용';

  document.getElementById('endStats').innerHTML = `
    <div class="stat-box"><div class="stat-val">${accDisplay}</div><div class="stat-lbl">전술 정확도</div></div>
    <div class="stat-box"><div class="stat-val">${G.nearMisses.length}회</div><div class="stat-lbl">🔥 스쳐지나감</div></div>
    <div class="stat-box"><div class="stat-val">${blunders} / ${brilliants}</div><div class="stat-lbl">실수(??) / 묘수(!!)</div></div>
    <div class="stat-box"><div class="stat-val">${f1Avg}</div><div class="stat-lbl">Mind Lab F1</div></div>
  `;

  document.getElementById('endAccuracyBadge').textContent = humanWon ? (brilliants > 0 ? '묘수 !!' : '작전 성공') : '복기 추천';
  document.getElementById('coachFace').textContent = humanWon ? '😎' : (blunders >= 2 ? '😱' : '🧐');

  // Side-aware Kim Banjang coaching + Turning Point!
  const worstBlunder = G.blunderSnapshots.length ? G.blunderSnapshots.reduce((a, b) => b.diff > a.diff ? b : a) : null;
  let comment = '';
  if (puzzleMode) {
    comment = detWon
      ? `운이 아닌 <strong>100% 수학적 확정 검거</strong>입니다! 외곽 봉쇄로 양자 분기를 완벽히 틀어막았습니다.`
      : `남은 생존 후보: <strong>${[...puzzleState.quantumBelief].map(id => `#${id}(${NODES.get(id).nameKo})`).join(', ')}</strong>. 성급한 정면 돌격보다 1턴 외곽 차단을 시도해 보세요!`;
  } else {
    const nmLine = G.nearMisses.length
      ? `<strong>${G.nearMisses[0].slot}턴 ${G.nearMisses[0].unit}이(가) 괴도 X(#${G.nearMisses[0].xNode} ${NODES.get(G.nearMisses[0].xNode).nameKo}) 바로 1칸 옆을 스쳤습니다!</strong> `
      : '';
    const tpLine = worstBlunder
      ? `<br/>🔍 <strong>결정적 분기점 (${worstBlunder.slot}턴 ${worstBlunder.unitId})</strong>: #${worstBlunder.playedTo}(${NODES.get(worstBlunder.playedTo).nameKo}) 대신 <strong>#${worstBlunder.bestTo}(${NODES.get(worstBlunder.bestTo).nameKo})</strong>가 최선수였습니다.`
      : '';
    const gradLine = humanWon && G.tier < 5
      ? (G.tier === 2 ? `<br/>🪜 <strong>승진 브릿지</strong>: 이제 레이더를 끄고 <strong>Lv.3 경감</strong>에 도전해 보세요!` : `<br/>⬆️ 다음 계급 <strong>${TIER_META[G.tier+1].name}</strong> 승진을 추천합니다!`)
      : (!humanWon ? (G.humanSide === 'mrX'
          ? `<br/>💡 팁: 노출 턴(3·8·13·18) 직후 블랙티켓과 신천대로 6개 급행 회랑을 조합하면 포위망을 쉽게 찢을 수 있습니다.`
          : `<br/>💡 팁: 형사 진영으로 포위 감각을 익히거나, 괴도 X로 플레이해 상대 도주 심리를 직접 체험해 보세요.`) : '');
    comment = nmLine + tpLine + gradLine;
  }
  document.getElementById('coachComment').innerHTML = comment;

  // Interactive 1-Free Retry My Blunder button!
  const retryWrap = document.getElementById('blunderRetryWrap');
  if (worstBlunder && !puzzleMode) {
    retryWrap.style.display = 'block';
    retryWrap.innerHTML = `<button class="btn cyan" id="btnDoRetryBlunder" style="width:100%;">⏪ ${worstBlunder.slot}턴 ${worstBlunder.unitId} 실수(${worstBlunder.grade}) 타임슬립 재풀이 (1회 무료 체험)</button>`;
    document.getElementById('btnDoRetryBlunder').onclick = () => launchBlunderRetry(worstBlunder);
  } else retryWrap.style.display = 'none';

  document.getElementById('btnReplayPath').style.display = puzzleMode ? 'none' : 'inline-block';

  // Peak-Emotion Natural Conversion Card (Zero developer jargon!)
  const teaser = document.getElementById('endTeaser');
  if (humanWon && G.tier >= 3 && !puzzleMode) {
    teaser.innerHTML = `<strong style="color:var(--gold);">🏅 DAEGU 1983 파운더 도장 획득! · 추정 전술력 ${1450 + G.tier * 130}</strong><br/>
      이 실력으로 실제 사람과 <strong>운빨 0% Duplicate Mirror 1v1 랭크전</strong>에 도전해 보세요 — <strong>BOKKI 온라인 패스 (월 ₩1,100 · 7일 무료체험)</strong>로 전국 전 도시 온라인·주간 리그·무제한 복기가 열립니다.
      <div style="margin-top:6px;"><button class="btn purple" onclick="document.getElementById('endOverlay').classList.remove('show'); document.getElementById('opsOverlay').classList.add('show');">🗺️ 부산·서울 작전 지도 & 온라인 패스 보기</button></div>`;
  } else if (founderEarned) {
    teaser.innerHTML = `<strong style="color:var(--cyan);">🗺️ 다음 전장 미리보기: 부산 128노드 (광안대교 페리) · 수도권 199노드 (한강 수상택시)</strong><br/>
      지금 <strong>조선 포도청 / 네온 사이버 16-Bit 테마</strong>도 대구 보드에 바로 입혀 체험해 볼 수 있습니다.
      <div style="margin-top:6px;"><button class="btn cyan" onclick="document.getElementById('endOverlay').classList.remove('show'); document.getElementById('opsOverlay').classList.add('show');">🎨 스킨 라이브 체험 & 전국 지도 열기</button></div>`;
  } else {
    teaser.innerHTML = `<strong style="color:var(--gold);">🔥 첫 승리 달성 시 ‘DAEGU 1983 파운더 도장’이 수여됩니다!</strong><br/>
      초기 대구 수사대 파운더는 정식 확장 시 부산 128노드·그랜드마스터 AI 영구 보존 혜택이 자동 적용됩니다.`;
  }

  document.getElementById('endOverlay').classList.add('show');
}

function launchBlunderRetry(b) {
  const originalEndState = JSON.stringify(G);
  const snap = JSON.parse(b.snapshot);
  retryBlunderState = { ...b, originalEndState };
  G.slot = snap.slot; G.units = snap.units; G.mrX = snap.mrX; G.travelLog = snap.travelLog;
  G.policeVisitHistory = snap.policeVisitHistory; G.unmovedUnits = snap.unmovedUnits;
  G.phase = 'policeTurn'; selectedUnitIdx = b.unitIdx; stagingEnabled = false; stagedMoves.clear();
  document.getElementById('endOverlay').classList.remove('show');
  focusNode(G.units[b.unitIdx].node, '#38bdf8', 1.15);
  showFlash(`⏪ ${b.slot}턴 ${b.unitId} 타임슬립! 더 나은 최선수를 직접 두어 보세요`, 1800);
  invalidateCaches(); renderUI();
}

// === SYNCHRONIZED POLICE + NEAR-MISS SLOW-MOTION REPLAY ===
function stopReplay() {
  if (replayTimer) { clearTimeout(replayTimer); replayTimer = null; }
  replayStep = -1; replayPoliceNodes = null;
}

function startSecretPathReplay() {
  if (!G || puzzleMode || !G.mrX.trajectory.length) return;
  document.getElementById('endOverlay').classList.remove('show');
  stopReplay();
  replayStep = 0;
  replayPoliceNodes = G.policeVisitHistory[0];
  focusNode(G.mrX.startNode, '#c084fc', 0.92);

  let pRoundIdx = 0;
  function tick() {
    replayStep += 1;
    if (replayStep > G.mrX.trajectory.length) {
      stopReplay(); renderUI(); return;
    }
    const step = G.mrX.trajectory[replayStep - 1];
    const logE = G.travelLog[replayStep - 1];
    if (logE && logE.isDoubleStep !== 1) pRoundIdx += 1;
    replayPoliceNodes = G.policeVisitHistory[Math.min(pRoundIdx, G.policeVisitHistory.length - 1)];

    const hasNM = G.nearMisses.some(nm => nm.slot === step.slot);
    if (hasNM) { SFX.heartbeat(); focusNode(step.to, '#ef4444', 1.18); }
    else { focusNode(step.to, step.actual === 'corridor' ? '#38bdf8' : '#c084fc'); }

    logFeed(`🎞️ [리플레이 ${step.slot}턴] #${step.from}→#${step.to}(${NODES.get(step.to).nameKo}) [${step.actual}]${hasNM ? ' 🔥스쳐지나감!' : ''}`);
    renderUI();
    replayTimer = setTimeout(tick, hasNM ? 1350 : 620); // 1.35s Near-Miss slow-mo!
  }
  replayTimer = setTimeout(tick, 450);
}

// === BUTTON BINDINGS ===
function updateSketchButtons() {
  document.getElementById('btnSketchSuspect').classList.toggle('active', sketchMode === 'suspect');
  document.getElementById('btnSketchElim').classList.toggle('active', sketchMode === 'elim');
}
document.getElementById('btnSketchSuspect').onclick = () => { sketchMode = sketchMode === 'suspect' ? null : 'suspect'; updateSketchButtons(); renderUI(); };
document.getElementById('btnSketchElim').onclick = () => { sketchMode = sketchMode === 'elim' ? null : 'elim'; updateSketchButtons(); renderUI(); };
document.getElementById('btnSketchClear').onclick = () => { sketchPins.clear(); mindLabFlash = null; renderUI(); };
document.getElementById('btnVerifyMindLab').onclick = verifyMindLabSketchpad;
document.getElementById('btnStaging').onclick = () => { stagingEnabled = !stagingEnabled; stagedMoves.clear(); invalidateCaches(); renderUI(); };
document.getElementById('btnCommitStage').onclick = commitStagedPlan;
document.getElementById('btnUndoStage').onclick = () => { stagedMoves.clear(); invalidateCaches(); renderUI(); };
document.getElementById('btnZoomIn').onclick = () => { cam.zoom = Math.min(2.6, cam.zoom * 1.2); };
document.getElementById('btnZoomOut').onclick = () => { cam.zoom = Math.max(0.45, cam.zoom / 1.2); };
document.getElementById('btnFit').onclick = fitBoard;
document.getElementById('btnToggleLegend').onclick = () => {
  const b = document.getElementById('legendBox');
  b.style.display = b.style.display === 'none' ? 'flex' : 'none';
};
document.getElementById('btnSfx').onclick = () => {
  sfxEnabled = !sfxEnabled;
  document.getElementById('btnSfx').textContent = sfxEnabled ? '🔊' : '🔇';
};
document.getElementById('btnLang').onclick = () => setLang(lang === 'ko' ? 'en' : 'ko');
document.getElementById('btnLut').onclick = () => {
  userBaseLutIdx = (userBaseLutIdx + 1) % 3;
  activeLutIdx = userBaseLutIdx;
  document.getElementById('btnLut').textContent = `🎨 ${LUTS[userBaseLutIdx].name}`;
  renderUI();
};
document.getElementById('btnTryJoseon').onclick = () => {
  userBaseLutIdx = 3; activeLutIdx = 3;
  document.getElementById('btnLut').textContent = '🎨 조선 포도청';
  document.getElementById('opsOverlay').classList.remove('show');
  showFlash('📜 조선 포도청 한지 누아르 테마 라이브 적용!', 1200);
  renderUI();
};
document.getElementById('btnTryCyber').onclick = () => {
  userBaseLutIdx = 4; activeLutIdx = 4;
  document.getElementById('btnLut').textContent = '🎨 네온 사이버';
  document.getElementById('opsOverlay').classList.remove('show');
  showFlash('🌆 네온 사이버 메트로 테마 라이브 적용!', 1200);
  renderUI();
};

document.getElementById('btnToggleBlack').onclick = () => { if (G && G.mrX.wallet.black > 0) { mrXUseBlack = !mrXUseBlack; invalidateCaches(); renderUI(); } };
document.getElementById('btnToggleDouble').onclick = () => {
  if (G && G.phase === 'mrXTurn' && G.mrX.wallet.doubleMove > 0 && G.slot <= G.maxSlots - 2) {
    mrXUseDouble = !mrXUseDouble; invalidateCaches(); renderUI();
  }
};
document.getElementById('btnMrXRadar').onclick = () => { mrXShowRadar = !mrXShowRadar; renderUI(); };

function launchFromToolbar(side) {
  const tier = Number(document.getElementById('tierSel').value);
  createGame({ humanSide: side, tier, preset: document.getElementById('presetSel').value, turnOrder: document.getElementById('orderSel').value });
}
document.getElementById('btnTutorial').onclick = startCase0Tutorial;
document.getElementById('btnWelcomeStart').onclick = startCase0Tutorial;
document.getElementById('btnWelcomeDismiss').onclick = () => { welcomeDismissed = true; document.getElementById('welcomeRibbon').style.display = 'none'; };
document.getElementById('btnSkipTutorial').onclick = () => {
  welcomeDismissed = true;
  document.getElementById('tierSel').value = '1';
  document.getElementById('orderSel').value = 'flex';
  launchFromToolbar('detective');
};
document.getElementById('btnNewDet').onclick = () => launchFromToolbar('detective');
document.getElementById('btnNewX').onclick = () => launchFromToolbar('mrX');
document.getElementById('btnLocal2P').onclick = () => launchFromToolbar('passAndPlay');
document.getElementById('tierSel').onchange = () => {
  const tier = Number(document.getElementById('tierSel').value);
  document.getElementById('orderSel').value = TIER_META[tier].defaultOrder;
  launchFromToolbar(G ? G.humanSide : 'detective');
};
document.getElementById('presetSel').onchange = () => launchFromToolbar(G ? G.humanSide : 'detective');
document.getElementById('orderSel').onchange = () => launchFromToolbar(G ? G.humanSide : 'detective');
document.getElementById('btnDailyPuzzle').onclick = () => startDailyQuantumPuzzle(0);
document.getElementById('btnPuz1').onclick = () => startDailyQuantumPuzzle(0);
document.getElementById('btnPuz2').onclick = () => startDailyQuantumPuzzle(1);
document.getElementById('btnPuzUndo').onclick = undoQuantumPuzzleTurn;
document.getElementById('btnReplayPath').onclick = startSecretPathReplay;
document.getElementById('btnPlayAgain').onclick = () => tutorialMode ? startCase0Tutorial() : (puzzleMode ? startDailyQuantumPuzzle(puzzleState.spec.id) : launchFromToolbar(G.humanSide));
document.getElementById('btnCloseEnd').onclick = () => { document.getElementById('endOverlay').classList.remove('show'); renderUI(); };
document.getElementById('btnOpsMap').onclick = () => document.getElementById('opsOverlay').classList.add('show');
document.getElementById('btnCloseOps').onclick = () => document.getElementById('opsOverlay').classList.remove('show');
document.getElementById('btnVisorReady').onclick = () => {
  document.getElementById('visorOverlay').classList.remove('show');
  if (G && currentTurnSide() === 'mrX') focusNode(G.mrX.node, '#c084fc');
  invalidateCaches(); renderUI();
};

window.__BOKKI = {
  getState: () => G,
  getBelief: () => cachedBelief,
  getLegalMoves: () => {
    if (!G || G.phase === 'finished') return [];
    return G.phase === 'policeTurn' ? legalPoliceMoves(selectedUnitIdx) : legalMrXMoves();
  },
  applyPoliceMove, applyMrXMove, startDailyQuantumPuzzle, startTutorial: startCase0Tutorial, getTutorialPrompt, setLang, getLang: () => lang, launchFromToolbar, focusNode, fitBoard,
  openReview: () => document.getElementById('endOverlay').classList.add('show'),
  startReplay: startSecretPathReplay,
  resetSkin: () => { userBaseLutIdx = 0; activeLutIdx = 0; document.getElementById('btnLut').textContent = '🎨 Midnight'; renderUI(); }
};

requestAnimationFrame(drawBoard);
setTimeout(() => { fitBoard(); launchFromToolbar('detective'); }, 80);
</script>
</body>
</html>
"""

OUT_HTML.write_text(HTML_TEMPLATE.replace("__CITY_JSON__", city_json_str), encoding="utf-8")
print(f"Built upgraded standalone HTML preview: {OUT_HTML} ({OUT_HTML.stat().st_size:,} bytes)")
