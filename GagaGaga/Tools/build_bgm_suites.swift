#!/usr/bin/env swift
// Original Multi-Suite K-Noir & Pursuit Soundtrack Synthesizer for 《가가 가가?》 (v21)
// Compiles cleanly with `swiftc -O` for ultra-fast native ARM64 synthesis (~1-2s total!),
// then masters every loop via ffmpeg equal-power crossfade + EBU R128 loudness norm (-16 LUFS).

import Foundation

let sr: Double = 44100.0
let twoPi: Double = 2.0 * .pi
let rootDir = "/Users/u_mo_c/Documents/BOKKI Train/GagaGaga/App/Resources/Audio"
let ffmpegPath = "/opt/homebrew/bin/ffmpeg"

// MARK: - DSP Primitives

@inline(__always) func clamp(_ x: Double, _ lo: Double = -1.0, _ hi: Double = 1.0) -> Double {
    x < lo ? lo : (x > hi ? hi : x)
}

@inline(__always) func midiToHz(_ note: Double) -> Double {
    440.0 * pow(2.0, (note - 69.0) / 12.0)
}

@inline(__always) func softClip(_ x: Double, drive: Double = 1.4) -> Double {
    tanh(x * drive) / tanh(drive)
}

struct Rng {
    var s: UInt64
    mutating func nextDouble() -> Double {
        s = s &* 6364136223846793005 &+ 1442695040888963407
        return Double((s >> 11) & ((1 << 53) - 1)) / Double(1 << 53) * 2.0 - 1.0
    }
}

final class Biquad {
    var b0 = 1.0, b1 = 0.0, b2 = 0.0, a1 = 0.0, a2 = 0.0
    var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0

    func setLowPass(cutoff: Double, q: Double = 0.707) {
        let f = clamp(cutoff, 28.0, sr * 0.44)
        let w = twoPi * f / sr
        let cw = cos(w), sw = sin(w)
        let alpha = sw / (2.0 * max(0.25, q))
        let a0 = 1.0 + alpha
        b0 = ((1.0 - cw) * 0.5) / a0
        b1 = (1.0 - cw) / a0
        b2 = b0
        a1 = (-2.0 * cw) / a0
        a2 = (1.0 - alpha) / a0
    }

    func setHighPass(cutoff: Double, q: Double = 0.707) {
        let f = clamp(cutoff, 20.0, sr * 0.44)
        let w = twoPi * f / sr
        let cw = cos(w), sw = sin(w)
        let alpha = sw / (2.0 * max(0.25, q))
        let a0 = 1.0 + alpha
        b0 = ((1.0 + cw) * 0.5) / a0
        b1 = -(1.0 + cw) / a0
        b2 = b0
        a1 = (-2.0 * cw) / a0
        a2 = (1.0 - alpha) / a0
    }

    func setBandPass(cutoff: Double, q: Double = 1.2) {
        let f = clamp(cutoff, 40.0, sr * 0.44)
        let w = twoPi * f / sr
        let cw = cos(w), sw = sin(w)
        let alpha = sw / (2.0 * max(0.25, q))
        let a0 = 1.0 + alpha
        b0 = alpha / a0
        b1 = 0.0
        b2 = -alpha / a0
        a1 = (-2.0 * cw) / a0
        a2 = (1.0 - alpha) / a0
    }

    @inline(__always) func process(_ x: Double) -> Double {
        let y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2 = x1; x1 = x
        y2 = y1; y1 = y
        return y
    }
}

@inline(__always) func polySaw(_ phase: Double) -> Double {
    let p = phase - floor(phase)
    return p * 2.0 - 1.0
}

// Fast stereo Schroeder-style lush hall reverb (4 parallel combs + stereo cross-delay)
func applyStereoReverb(_ L: inout [Double], _ R: inout [Double], wet: Double) {
    let n = L.count
    let delaysL = [1557, 1933, 2269, 2749]
    let delaysR = [1601, 1999, 2341, 2819]
    let fb = 0.72
    var bufL = delaysL.map { [Double](repeating: 0.0, count: $0) }
    var bufR = delaysR.map { [Double](repeating: 0.0, count: $0) }
    var idxL = [Int](repeating: 0, count: delaysL.count)
    var idxR = [Int](repeating: 0, count: delaysR.count)
    let lpL = Biquad(); lpL.setLowPass(cutoff: 4200, q: 0.7)
    let lpR = Biquad(); lpR.setLowPass(cutoff: 4000, q: 0.7)

    for i in 0..<n {
        let inL = L[i], inR = R[i]
        var sumL = 0.0, sumR = 0.0
        for c in 0..<delaysL.count {
            let yl = bufL[c][idxL[c]]
            let yr = bufR[c][idxR[c]]
            sumL += yl
            sumR += yr
            bufL[c][idxL[c]] = inL + yl * fb
            bufR[c][idxR[c]] = inR + yr * fb
            idxL[c] = (idxL[c] + 1) % delaysL[c]
            idxR[c] = (idxR[c] + 1) % delaysR[c]
        }
        let wL = lpL.process(sumL * 0.25)
        let wR = lpR.process(sumR * 0.25)
        L[i] = inL * (1.0 - wet * 0.45) + (wL * 0.72 + wR * 0.28) * wet
        R[i] = inR * (1.0 - wet * 0.45) + (wR * 0.72 + wL * 0.28) * wet
    }
}

func writeWAV(path: String, left: [Double], right: [Double], peakDb: Double = -2.0) throws {
    let n = left.count
    var peak = 1e-6
    for i in 0..<n {
        let a = abs(left[i]); let b = abs(right[i])
        if a > peak { peak = a }
        if b > peak { peak = b }
    }
    let gain = pow(10.0, peakDb / 20.0) / peak
    var data = Data(capacity: 44 + n * 4)
    func putU32(_ v: UInt32) { var le = v.littleEndian; data.append(Data(bytes: &le, count: 4)) }
    func putU16(_ v: UInt16) { var le = v.littleEndian; data.append(Data(bytes: &le, count: 2)) }
    data.append("RIFF".data(using: .ascii)!)
    putU32(UInt32(36 + n * 4))
    data.append("WAVE".data(using: .ascii)!)
    data.append("fmt ".data(using: .ascii)!)
    putU32(16); putU16(1); putU16(2); putU32(UInt32(sr))
    putU32(UInt32(sr) * 4); putU16(4); putU16(16)
    data.append("data".data(using: .ascii)!)
    putU32(UInt32(n * 4))
    for i in 0..<n {
        var li = Int16(clamp(left[i] * gain) * 32767.0).littleEndian
        var ri = Int16(clamp(right[i] * gain) * 32767.0).littleEndian
        data.append(Data(bytes: &li, count: 2))
        data.append(Data(bytes: &ri, count: 2))
    }
    try data.write(to: URL(fileURLWithPath: path))
}

func runFFmpeg(_ args: [String]) throws {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: ffmpegPath)
    p.standardInput = FileHandle.nullDevice
    p.arguments = ["-nostdin", "-y", "-hide_banner", "-loglevel", "error"] + args
    try p.run()
    p.waitUntilExit()
    guard p.terminationStatus == 0 else {
        throw NSError(domain: "ffmpeg", code: Int(p.terminationStatus), userInfo: [NSLocalizedDescriptionKey: "ffmpeg failed: \(args.joined(separator: " "))"])
    }
}

func masterLoopToM4A(left: [Double], right: [Double], dstName: String, targetLUFS: Double, xfadeSec: Double = 3.0) throws {
    let xfadeN = min(left.count / 4, max(1, Int(xfadeSec * sr)))
    let loopN = left.count - xfadeN
    let loopLen = Double(loopN) / sr
    var outL = [Double](repeating: 0.0, count: loopN)
    var outR = [Double](repeating: 0.0, count: loopN)
    // Equal-power qsin seamless crossfade: tail[0..xfadeN] fades out, head[0..xfadeN] fades in
    for i in 0..<xfadeN {
        let p = Double(i) / Double(xfadeN)
        let gHead = sin(p * .pi * 0.5)
        let gTail = cos(p * .pi * 0.5)
        outL[i] = left[loopN + i] * gTail + left[i] * gHead
        outR[i] = right[loopN + i] * gTail + right[i] * gHead
    }
    for i in xfadeN..<loopN {
        outL[i] = left[i]
        outR[i] = right[i]
    }

    let loopWav = "/tmp/gagagaga_loop_\(dstName).wav"
    let dst = "\(rootDir)/\(dstName)"
    defer { try? FileManager.default.removeItem(atPath: loopWav) }
    try writeWAV(path: loopWav, left: outL, right: outR, peakDb: -2.0)
    try runFFmpeg([
        "-i", loopWav,
        "-af", "loudnorm=I=\(targetLUFS):TP=-1.5:LRA=9,alimiter=limit=0.88:attack=5:release=50",
        "-c:a", "aac", "-b:a", "128k", "-ar", "44100", "-ac", "2", "-movflags", "+faststart",
        dst
    ])
    let attrs = try FileManager.default.attributesOfItem(atPath: dst)
    let kb = Double(attrs[.size] as? Int ?? 0) / 1024.0
    let padded = dstName.padding(toLength: 24, withPad: " ", startingAt: 0)
    print(String(format: "  [BGM] %@ dur=%.1fs  target=%.1f LUFS  size=%.1f KB", padded, loopLen, targetLUFS, kb))
    fflush(stdout)
}

// MARK: - Musical Instrument Builders

func addPadChord(_ L: inout [Double], _ R: inout [Double], start: Double, dur: Double, notes: [Double], amp: Double, cutoff: Double, detuneCents: Double = 7.0) {
    let s0 = Int(start * sr)
    let count = Int(dur * sr)
    let lpL = Biquad(); lpL.setLowPass(cutoff: cutoff, q: 0.72)
    let lpR = Biquad(); lpR.setLowPass(cutoff: cutoff * 0.96, q: 0.72)
    let ratios = [pow(2.0, -detuneCents / 1200.0), 1.0, pow(2.0, detuneCents / 1200.0)]
    var ph = Array(repeating: Array(repeating: 0.0, count: ratios.count), count: notes.count)
    for j in 0..<count {
        let i = s0 + j
        if i >= L.count { break }
        let t = Double(j) / sr
        let env = min(1.0, t / min(0.65, dur * 0.25)) * min(1.0, (dur - t) / min(0.85, dur * 0.30))
        if env <= 0 { continue }
        var sumL = 0.0, sumR = 0.0
        for ni in 0..<notes.count {
            let f = midiToHz(notes[ni])
            for ri in 0..<ratios.count {
                ph[ni][ri] += (f * ratios[ri]) / sr
                let s = polySaw(ph[ni][ri])
                if ri == 0 { sumL += s }
                else if ri == 2 { sumR += s }
                else { sumL += s * 0.5; sumR += s * 0.5 }
            }
        }
        let scale = amp * env / Double(max(1, notes.count))
        L[i] += lpL.process(sumL * 0.55) * scale
        R[i] += lpR.process(sumR * 0.55) * scale
    }
}

func addRhodesNote(_ L: inout [Double], _ R: inout [Double], start: Double, dur: Double, midi: Double, amp: Double, pan: Double) {
    let f = midiToHz(midi)
    let s0 = Int(start * sr)
    let count = Int(dur * sr)
    let gL = cos(pan * .pi * 0.5), gR = sin(pan * .pi * 0.5)
    for j in 0..<count {
        let i = s0 + j
        if i >= L.count { break }
        let t = Double(j) / sr
        let env = (1.0 - exp(-t * 95.0)) * exp(-t * 1.45)
        let mod = sin(twoPi * f * 2.0 * t) * 0.55 * exp(-t * 6.5)
        let bell = sin(twoPi * f * 3.0 * t) * 0.16 * exp(-t * 12.0)
        let trem = 0.90 + 0.10 * sin(twoPi * 4.2 * t)
        let v = (sin(twoPi * f * t + mod) + bell) * env * trem * amp
        L[i] += v * gL
        R[i] += v * gR
    }
}

func addPluckZither(_ L: inout [Double], _ R: inout [Double], start: Double, dur: Double, midi: Double, amp: Double, pan: Double, rng: inout Rng) {
    let f = max(80.0, midiToHz(midi))
    let N = max(16, Int(sr / f))
    var line = (0..<N).map { _ in rng.nextDouble() }
    var idx = 0
    let s0 = Int(start * sr)
    let count = Int(dur * sr)
    let gL = cos(pan * .pi * 0.5), gR = sin(pan * .pi * 0.5)
    let damp = 0.9925
    for j in 0..<count {
        let i = s0 + j
        if i >= L.count { break }
        let nextIdx = (idx + 1) % N
        let cur = line[idx]
        let out = 0.5 * (cur + line[nextIdx]) * damp
        line[idx] = out
        idx = nextIdx
        let t = Double(j) / sr
        let vibrato = 1.0 + 0.004 * sin(twoPi * 5.2 * t)
        let env = min(1.0, t / 0.004) * exp(-t * 1.1)
        let v = cur * env * amp * (0.95 + 0.05 * vibrato)
        L[i] += v * gL
        R[i] += v * gR
    }
}

func addBassNote(_ L: inout [Double], _ R: inout [Double], start: Double, dur: Double, midi: Double, amp: Double, cutoff: Double, grit: Double = 1.25) {
    let f = midiToHz(midi)
    let s0 = Int(start * sr)
    let count = Int(dur * sr)
    let lp = Biquad()
    var p1 = 0.0, p2 = 0.0
    for j in 0..<count {
        let i = s0 + j
        if i >= L.count { break }
        let t = Double(j) / sr
        let env = min(1.0, t / 0.008) * exp(-t / max(0.14, dur * 0.85))
        if (j & 31) == 0 {
            lp.setLowPass(cutoff: cutoff * (0.35 + 1.65 * exp(-t * 6.5)), q: 2.0)
        }
        p1 += f / sr
        p2 += (f * 1.005) / sr
        let raw = polySaw(p1) * 0.45 + polySaw(p2) * 0.35 + sin(twoPi * p1 * 0.5) * 0.55
        let v = softClip(lp.process(raw), drive: grit) * env * amp
        L[i] += v
        R[i] += v
    }
}

func addStringLead(_ L: inout [Double], _ R: inout [Double], start: Double, dur: Double, midi: Double, amp: Double, pan: Double) {
    let f = midiToHz(midi)
    let s0 = Int(start * sr)
    let count = Int(dur * sr)
    let lp = Biquad(); lp.setLowPass(cutoff: 2400, q: 0.9)
    let gL = cos(pan * .pi * 0.5), gR = sin(pan * .pi * 0.5)
    var p1 = 0.0, p2 = 0.0
    for j in 0..<count {
        let i = s0 + j
        if i >= L.count { break }
        let t = Double(j) / sr
        let vib = 1.0 + 0.006 * sin(twoPi * 5.8 * t) * min(1.0, t / 0.3)
        let env = min(1.0, t / 0.06) * min(1.0, (dur - t) / min(0.18, dur * 0.25))
        p1 += (f * vib) / sr
        p2 += (f * 1.007 * vib) / sr
        let raw = polySaw(p1) * 0.5 + polySaw(p2) * 0.5
        let v = lp.process(raw) * env * amp
        L[i] += v * gL
        R[i] += v * gR
    }
}

func addKick(_ L: inout [Double], _ R: inout [Double], start: Double, amp: Double, punch: Double = 140.0) {
    let s0 = Int(start * sr)
    let count = Int(0.32 * sr)
    var ph = 0.0
    for j in 0..<count {
        let i = s0 + j
        if i >= L.count { break }
        let t = Double(j) / sr
        let f = 44.0 + punch * exp(-t * 28.0)
        ph += f / sr
        let env = exp(-t * 8.5)
        let v = softClip(sin(twoPi * ph) * env, drive: 1.8) * amp
        L[i] += v; R[i] += v
    }
}

func addSnare(_ L: inout [Double], _ R: inout [Double], start: Double, amp: Double, rng: inout Rng) {
    let s0 = Int(start * sr)
    let count = Int(0.19 * sr)
    let bp = Biquad(); bp.setBandPass(cutoff: 1850, q: 0.9)
    for j in 0..<count {
        let i = s0 + j
        if i >= L.count { break }
        let t = Double(j) / sr
        let noise = bp.process(rng.nextDouble()) * exp(-t * 17.5)
        let body = sin(twoPi * (175.0 + 70.0 * exp(-t * 32.0)) * t) * exp(-t * 24.0) * 0.55
        let v = (noise * 0.85 + body) * amp
        L[i] += v * 0.96; R[i] += v * 1.04
    }
}

func addHat(_ L: inout [Double], _ R: inout [Double], start: Double, amp: Double, open: Bool, rng: inout Rng, pan: Double = 0.5) {
    let s0 = Int(start * sr)
    let dur = open ? 0.20 : 0.048
    let count = Int(dur * sr)
    let hp = Biquad(); hp.setHighPass(cutoff: 7200, q: 0.9)
    let gL = cos(pan * .pi * 0.5), gR = sin(pan * .pi * 0.5)
    for j in 0..<count {
        let i = s0 + j
        if i >= L.count { break }
        let t = Double(j) / sr
        let v = hp.process(rng.nextDouble()) * exp(-t * (open ? 14.0 : 58.0)) * amp
        L[i] += v * gL; R[i] += v * gR
    }
}

func addTaiko(_ L: inout [Double], _ R: inout [Double], start: Double, amp: Double) {
    let s0 = Int(start * sr)
    let count = Int(0.55 * sr)
    var ph = 0.0
    for j in 0..<count {
        let i = s0 + j
        if i >= L.count { break }
        let t = Double(j) / sr
        let f = 58.0 + 64.0 * exp(-t * 14.0)
        ph += f / sr
        let v = softClip(sin(twoPi * ph) + 0.35 * sin(twoPi * ph * 1.52), drive: 1.5) * exp(-t * 5.2) * amp
        L[i] += v; R[i] += v
    }
}

// MARK: - Suite Composer

struct SuiteSpec {
    let name: String
    let bpm: Double
    let bars: Int
    let chords: [[Double]]   // 4 chords cycling
    let bassRoots: [Double]
    let leadScale: [Double]
    let useZither: Bool
    let useTaiko: Bool
    let intensity: Int       // 0 = calm, 1 = chase, 2 = climax
    let reverbWet: Double
    let seed: UInt64
    let dst: String
    let targetLUFS: Double
}

func renderSuite(_ spec: SuiteSpec) throws {
    let beat = 60.0 / spec.bpm
    let bar = beat * 4.0
    let xfadeSec = 3.0
    let totalSec = Double(spec.bars) * bar + xfadeSec
    let n = Int(totalSec * sr)
    var L = [Double](repeating: 0.0, count: n)
    var R = [Double](repeating: 0.0, count: n)
    var rng = Rng(s: spec.seed)

    let totalPlayBars = spec.bars + Int(ceil(xfadeSec / bar))
    for b in 0..<totalPlayBars {
        let ci = b % spec.chords.count
        let chord = spec.chords[ci]
        let root = spec.bassRoots[ci]
        let t0 = Double(b) * bar

        // Atmospheric pad bed
        let padCut = spec.intensity == 0 ? 920.0 : (spec.intensity == 1 ? 1450.0 : 1950.0)
        addPadChord(&L, &R, start: t0, dur: bar + 0.35, notes: chord, amp: spec.intensity == 0 ? 0.24 : 0.19, cutoff: padCut)

        // Rhodes Noir comping
        if spec.intensity == 0 {
            addRhodesNote(&L, &R, start: t0, dur: bar * 0.9, midi: chord[0], amp: 0.20, pan: 0.38)
            addRhodesNote(&L, &R, start: t0 + beat * 1.5, dur: bar * 0.65, midi: chord[min(2, chord.count - 1)], amp: 0.18, pan: 0.64)
            addRhodesNote(&L, &R, start: t0 + beat * 2.75, dur: bar * 0.45, midi: chord[min(3, chord.count - 1)] + 12.0, amp: 0.13, pan: 0.46)
        } else {
            for st in [0.0, 1.5, 2.5, 3.5] {
                let note = chord[Int(st) % chord.count]
                addRhodesNote(&L, &R, start: t0 + beat * st, dur: beat * 0.72, midi: note, amp: 0.15, pan: (st == 1.5 || st == 3.5) ? 0.68 : 0.32)
            }
        }

        // Korean Pentatonic Zither (Historic & Title themes)
        if spec.useZither {
            let steps = spec.intensity == 0 ? [0.0, 1.5, 3.0] : [0.0, 0.5, 1.0, 1.5, 2.5, 3.0, 3.5]
            for (k, st) in steps.enumerated() {
                let note = spec.leadScale[(b * 3 + k) % spec.leadScale.count]
                addPluckZither(&L, &R, start: t0 + beat * st, dur: beat * (spec.intensity == 0 ? 2.4 : 1.1),
                               midi: note, amp: spec.intensity == 0 ? 0.20 : 0.17, pan: k % 2 == 0 ? 0.30 : 0.72, rng: &rng)
            }
        }

        // Analog Sub / Driving Bassline
        if spec.intensity == 0 {
            addBassNote(&L, &R, start: t0, dur: beat * 3.4, midi: root, amp: 0.28, cutoff: 340, grit: 1.15)
        } else if spec.intensity == 1 {
            // Driving 8th-note neo-noir chase ostinato
            let pat: [Double] = [0, 0, 12, 0, 7, 0, 10, 0]
            for step in 0..<8 {
                addBassNote(&L, &R, start: t0 + beat * 0.5 * Double(step), dur: beat * 0.44,
                            midi: root + pat[step], amp: step % 2 == 0 ? 0.34 : 0.24, cutoff: 580, grit: 1.45)
            }
        } else {
            // Climax pulsing 16th-drive bassline + octave hook
            let pat: [Double] = [0, 0, 12, 0, 0, 7, 10, 12, 0, 0, 12, 0, 3, 7, 10, 0]
            for step in 0..<16 {
                let strong = (step % 4 == 0)
                addBassNote(&L, &R, start: t0 + beat * 0.25 * Double(step), dur: beat * 0.22,
                            midi: root + pat[step], amp: strong ? 0.34 : 0.20, cutoff: strong ? 880 : 620, grit: 1.75)
            }
        }

        // Cinematic String / Noir Melody Hook (every 2 bars on chase/climax, sparse on calm)
        if spec.intensity >= 1 || (b % 2 == 0) {
            let motif: [(Double, Double, Int)] = spec.intensity == 2
                ? [(0.0, 0.75, 4), (0.75, 0.75, 3), (1.5, 1.0, 2), (2.5, 0.5, 3), (3.0, 1.0, 5)]
                : [(0.0, 1.5, 2), (1.5, 1.0, 4), (2.5, 1.5, 1)]
            for (st, lenBeats, si) in motif {
                let note = spec.leadScale[(si + b) % spec.leadScale.count] + (spec.intensity == 2 ? 12.0 : 0.0)
                addStringLead(&L, &R, start: t0 + beat * st, dur: beat * lenBeats,
                              midi: note, amp: spec.intensity == 0 ? 0.09 : (spec.intensity == 1 ? 0.12 : 0.14),
                              pan: (b % 2 == 0) ? 0.42 : 0.58)
            }
        }

        // Percussion Layer
        if spec.intensity == 0 {
            if b % 2 == 0 { addKick(&L, &R, start: t0, amp: 0.26, punch: 90) }
            addHat(&L, &R, start: t0 + beat * 2.0, amp: 0.045, open: false, rng: &rng, pan: 0.6)
        } else if spec.intensity == 1 {
            for st in [0.0, 1.5, 2.0] { addKick(&L, &R, start: t0 + beat * st, amp: 0.44) }
            addSnare(&L, &R, start: t0 + beat * 1.0, amp: 0.30, rng: &rng)
            addSnare(&L, &R, start: t0 + beat * 3.0, amp: 0.32, rng: &rng)
            for s in 0..<8 {
                addHat(&L, &R, start: t0 + beat * 0.5 * Double(s), amp: s % 2 == 0 ? 0.10 : 0.075,
                       open: s == 7, rng: &rng, pan: s % 2 == 0 ? 0.35 : 0.65)
            }
            if spec.useTaiko {
                addTaiko(&L, &R, start: t0, amp: 0.30)
                addTaiko(&L, &R, start: t0 + beat * 2.5, amp: 0.24)
            }
        } else {
            for st in [0.0, 1.0, 2.0, 3.0] { addKick(&L, &R, start: t0 + beat * st, amp: 0.50, punch: 175) }
            addSnare(&L, &R, start: t0 + beat * 1.0, amp: 0.36, rng: &rng)
            addSnare(&L, &R, start: t0 + beat * 3.0, amp: 0.38, rng: &rng)
            for s in 0..<16 {
                let isAcc = (s % 4 == 2)
                addHat(&L, &R, start: t0 + beat * 0.25 * Double(s), amp: isAcc ? 0.12 : 0.065,
                       open: s == 14, rng: &rng, pan: s % 2 == 0 ? 0.28 : 0.72)
            }
            addTaiko(&L, &R, start: t0, amp: spec.useTaiko ? 0.40 : 0.26)
            addTaiko(&L, &R, start: t0 + beat * 1.5, amp: spec.useTaiko ? 0.28 : 0.18)
            addTaiko(&L, &R, start: t0 + beat * 3.5, amp: spec.useTaiko ? 0.32 : 0.20)
        }
    }

    applyStereoReverb(&L, &R, wet: spec.reverbWet)
    try masterLoopToM4A(left: L, right: R, dstName: spec.dst, targetLUFS: spec.targetLUFS, xfadeSec: xfadeSec)
}

// MARK: - 3 New Crisp Pursuit & Transit WAV SFX

func writeMonoWAV(path: String, samples: [Double], peakDb: Double = -1.2) throws {
    let n = samples.count
    var peak = 1e-6
    for s in samples { if abs(s) > peak { peak = abs(s) } }
    let gain = pow(10.0, peakDb / 20.0) / peak
    var data = Data(capacity: 44 + n * 2)
    func putU32(_ v: UInt32) { var le = v.littleEndian; data.append(Data(bytes: &le, count: 4)) }
    func putU16(_ v: UInt16) { var le = v.littleEndian; data.append(Data(bytes: &le, count: 2)) }
    data.append("RIFF".data(using: .ascii)!)
    putU32(UInt32(36 + n * 2))
    data.append("WAVE".data(using: .ascii)!)
    data.append("fmt ".data(using: .ascii)!)
    putU32(16); putU16(1); putU16(1); putU32(UInt32(sr))
    putU32(UInt32(sr) * 2); putU16(2); putU16(16)
    data.append("data".data(using: .ascii)!)
    putU32(UInt32(n * 2))
    for s in samples {
        var v = Int16(clamp(s * gain) * 32767.0).littleEndian
        data.append(Data(bytes: &v, count: 2))
    }
    try data.write(to: URL(fileURLWithPath: path))
}

func buildNewSFX() throws {
    print("Synthesizing 3 new transit & vehicle pursuit SFX...")
    // 1) sfx_metro_depart.wav: Iconic Korean two-tone door chime + ascending VVVF inverter hum
    do {
        let dur = 1.65
        let n = Int(dur * sr)
        var out = [Double](repeating: 0.0, count: n)
        var pV = 0.0
        for i in 0..<n {
            let t = Double(i) / sr
            var s = 0.0
            if t < 0.42 {
                s += (sin(twoPi * 659.25 * t) + 0.25 * sin(twoPi * 1318.5 * t)) * exp(-t * 5.2) * 0.65 // E5
            }
            if t >= 0.30 && t < 0.90 {
                let tt = t - 0.30
                s += (sin(twoPi * 523.25 * tt) + 0.22 * sin(twoPi * 1046.5 * tt)) * exp(-tt * 4.5) * 0.65 // C5
            }
            if t >= 0.55 {
                let tt = t - 0.55
                let f = 220.0 + 480.0 * pow(tt / 1.1, 1.35)
                pV += f / sr
                let inv = (sin(twoPi * pV) * 0.5 + sin(twoPi * pV * 1.5) * 0.22 + polySaw(pV) * 0.14)
                s += inv * min(1.0, tt / 0.18) * min(1.0, (1.10 - tt) / 0.25) * 0.36
            }
            out[i] = softClip(s, drive: 1.2)
        }
        try writeMonoWAV(path: "\(rootDir)/sfx_metro_depart.wav", samples: out)
    }

    // 2) sfx_tire_screech.wav: Wet-asphalt drift screech + low chassis thump
    do {
        let dur = 0.78
        let n = Int(dur * sr)
        var out = [Double](repeating: 0.0, count: n)
        var rng = Rng(s: 90125)
        let bp1 = Biquad(); let bp2 = Biquad()
        for i in 0..<n {
            let t = Double(i) / sr
            if (i & 31) == 0 {
                bp1.setBandPass(cutoff: 1620.0 + 380.0 * sin(twoPi * 9.5 * t), q: 7.5)
                bp2.setBandPass(cutoff: 2420.0 + 420.0 * cos(twoPi * 7.2 * t), q: 6.5)
            }
            let noise = rng.nextDouble()
            let screech = (bp1.process(noise) * 0.8 + bp2.process(noise) * 0.55) * min(1.0, t / 0.04) * exp(-t * 2.8)
            let thump = sin(twoPi * (72.0 + 60.0 * exp(-t * 20.0)) * t) * exp(-t * 10.0) * 0.35
            out[i] = softClip(screech * 1.45 + thump, drive: 1.5)
        }
        try writeMonoWAV(path: "\(rootDir)/sfx_tire_screech.wav", samples: out)
    }

    // 3) sfx_engine_surge.wav: Sport patrol throttle surge
    do {
        let dur = 0.68
        let n = Int(dur * sr)
        var out = [Double](repeating: 0.0, count: n)
        let lp = Biquad()
        var ph = 0.0
        for i in 0..<n {
            let t = Double(i) / sr
            let rpm = 72.0 + 185.0 * pow(min(1.0, t / 0.42), 0.72) * exp(-max(0.0, t - 0.42) * 2.5)
            ph += rpm / sr
            if (i & 31) == 0 { lp.setLowPass(cutoff: 260.0 + rpm * 4.2, q: 1.8) }
            let raw = polySaw(ph) * 0.55 + polySaw(ph * 2.01) * 0.32 + sin(twoPi * ph * 0.5) * 0.45
            let env = min(1.0, t / 0.03) * min(1.0, (dur - t) / 0.16)
            out[i] = softClip(lp.process(raw) * env * 1.4, drive: 1.8)
        }
        try writeMonoWAV(path: "\(rootDir)/sfx_engine_surge.wav", samples: out)
    }
    print("  [SFX] sfx_metro_depart.wav, sfx_tire_screech.wav, sfx_engine_surge.wav ready!")
}

// MARK: - Build All 13 Original K-Noir BGM Tracks

print("Synthesizing 13 original K-Noir & Pursuit BGM tracks...")
let metroChords: [[Double]] = [[57, 60, 64, 67], [53, 57, 60, 64], [55, 59, 62, 65], [52, 55, 59, 62]]
let metroBass: [Double] = [33, 29, 31, 28]
let metroScale: [Double] = [69, 72, 74, 76, 79, 81]

let harborChords: [[Double]] = [[50, 53, 57, 60], [46, 50, 53, 57], [48, 52, 55, 58], [45, 49, 52, 55]]
let harborBass: [Double] = [26, 22, 24, 21]
let harborScale: [Double] = [62, 65, 67, 69, 72, 74]

let histChords: [[Double]] = [[52, 55, 59, 62], [48, 52, 55, 59], [50, 54, 57, 62], [47, 50, 54, 59]]
let histBass: [Double] = [28, 24, 26, 23]
let histScale: [Double] = [64, 67, 69, 71, 74, 76] // E minor Korean pentatonic feel

let finaleChords: [[Double]] = [[55, 58, 62, 65], [51, 55, 58, 62], [53, 57, 60, 63], [50, 54, 57, 62]]
let finaleBass: [Double] = [31, 27, 29, 26]
let finaleScale: [Double] = [67, 70, 72, 74, 77, 79]

let suites: [SuiteSpec] = [
    // Title Noir Suite (56s)
    SuiteSpec(name: "Title", bpm: 84, bars: 20, chords: harborChords, bassRoots: harborBass, leadScale: harborScale,
              useZither: true, useTaiko: false, intensity: 0, reverbWet: 0.42, seed: 1001, dst: "bgm_title_noir.m4a", targetLUFS: -17.0),

    // Suite A — Metro Downtown Cyber-Noir (Am)
    SuiteSpec(name: "Metro Calm", bpm: 96, bars: 18, chords: metroChords, bassRoots: metroBass, leadScale: metroScale,
              useZither: false, useTaiko: false, intensity: 0, reverbWet: 0.36, seed: 2001, dst: "bgm_metro_calm.m4a", targetLUFS: -18.0),
    SuiteSpec(name: "Metro Chase", bpm: 128, bars: 24, chords: metroChords, bassRoots: metroBass, leadScale: metroScale,
              useZither: false, useTaiko: false, intensity: 1, reverbWet: 0.24, seed: 2002, dst: "bgm_metro_chase.m4a", targetLUFS: -16.0),
    SuiteSpec(name: "Metro Climax", bpm: 138, bars: 24, chords: metroChords, bassRoots: metroBass, leadScale: metroScale,
              useZither: false, useTaiko: true, intensity: 2, reverbWet: 0.22, seed: 2003, dst: "bgm_metro_climax.m4a", targetLUFS: -15.5),

    // Suite B — Harbor & Island Storm Noir (Dm)
    SuiteSpec(name: "Harbor Calm", bpm: 88, bars: 16, chords: harborChords, bassRoots: harborBass, leadScale: harborScale,
              useZither: false, useTaiko: false, intensity: 0, reverbWet: 0.44, seed: 3001, dst: "bgm_harbor_calm.m4a", targetLUFS: -18.0),
    SuiteSpec(name: "Harbor Chase", bpm: 122, bars: 22, chords: harborChords, bassRoots: harborBass, leadScale: harborScale,
              useZither: false, useTaiko: true, intensity: 1, reverbWet: 0.28, seed: 3002, dst: "bgm_harbor_chase.m4a", targetLUFS: -16.0),
    SuiteSpec(name: "Harbor Climax", bpm: 134, bars: 24, chords: harborChords, bassRoots: harborBass, leadScale: harborScale,
              useZither: false, useTaiko: true, intensity: 2, reverbWet: 0.25, seed: 3003, dst: "bgm_harbor_climax.m4a", targetLUFS: -15.5),

    // Suite C — Historic & Mountain Shadow (Em, Korean pentatonic zither)
    SuiteSpec(name: "Historic Calm", bpm: 92, bars: 18, chords: histChords, bassRoots: histBass, leadScale: histScale,
              useZither: true, useTaiko: false, intensity: 0, reverbWet: 0.42, seed: 4001, dst: "bgm_historic_calm.m4a", targetLUFS: -18.0),
    SuiteSpec(name: "Historic Chase", bpm: 124, bars: 24, chords: histChords, bassRoots: histBass, leadScale: histScale,
              useZither: true, useTaiko: true, intensity: 1, reverbWet: 0.26, seed: 4002, dst: "bgm_historic_chase.m4a", targetLUFS: -16.0),
    SuiteSpec(name: "Historic Climax", bpm: 136, bars: 24, chords: histChords, bassRoots: histBass, leadScale: histScale,
              useZither: true, useTaiko: true, intensity: 2, reverbWet: 0.24, seed: 4003, dst: "bgm_historic_climax.m4a", targetLUFS: -15.5),

    // Suite D — Act 4 Seoul Grand Finale (Gm)
    SuiteSpec(name: "Finale Calm", bpm: 98, bars: 20, chords: finaleChords, bassRoots: finaleBass, leadScale: finaleScale,
              useZither: true, useTaiko: false, intensity: 0, reverbWet: 0.40, seed: 5001, dst: "bgm_finale_calm.m4a", targetLUFS: -17.5),
    SuiteSpec(name: "Finale Chase", bpm: 132, bars: 26, chords: finaleChords, bassRoots: finaleBass, leadScale: finaleScale,
              useZither: false, useTaiko: true, intensity: 1, reverbWet: 0.25, seed: 5002, dst: "bgm_finale_chase.m4a", targetLUFS: -16.0),
    SuiteSpec(name: "Finale Climax", bpm: 144, bars: 28, chords: finaleChords, bassRoots: finaleBass, leadScale: finaleScale,
              useZither: true, useTaiko: true, intensity: 2, reverbWet: 0.22, seed: 5003, dst: "bgm_finale_climax.m4a", targetLUFS: -15.2)
]

for s in suites {
    try renderSuite(s)
}
try buildNewSFX()
print("ALL 13 BGM SUITES + 3 TRANSIT/VEHICLE SFX COMPLETE!")
