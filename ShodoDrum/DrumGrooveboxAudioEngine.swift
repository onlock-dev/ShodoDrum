//
//  DrumGrooveboxAudioEngine.swift
//  ShodoDrum
//
//  AVAudioEngine with five placeholder drum voices (no external samples).
//

import AVFoundation
import Combine
import Foundation

@MainActor
final class DrumGrooveboxAudioEngine: ObservableObject {

    private let engine = AVAudioEngine()
    private var players: [DrumInstrumentKind: AVAudioPlayerNode] = [:]
    private var format: AVAudioFormat?

    @Published private(set) var isRunning = false
    @Published var lastError: String?

    init() {
        setup()
    }

    func startIfNeeded() {
        guard !engine.isRunning else {
            isRunning = true
            return
        }
        do {
            try engine.start()
            isRunning = true
            lastError = nil
        } catch {
            isRunning = false
            lastError = error.localizedDescription
        }
    }

    func trigger(_ kind: DrumInstrumentKind, velocity: Float) {
        startIfNeeded()
        guard let player = players[kind], let fmt = format else { return }
        let v = min(1, max(0, velocity))
        guard v > 0.01 else { return }
        let buffer: AVAudioPCMBuffer?
        switch kind {
        case .kick: buffer = Self.makeKickBuffer(format: fmt, velocity: v)
        case .hat: buffer = Self.makeHatBuffer(format: fmt, velocity: v)
        case .snare: buffer = Self.makeSnareBuffer(format: fmt, velocity: v)
        case .tom: buffer = Self.makeTomBuffer(format: fmt, velocity: v)
        case .ride: buffer = Self.makeRideBuffer(format: fmt, velocity: v)
        }
        guard let buffer else { return }
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }

    private func setup() {
        engine.prepare()
        var sampleRate = engine.mainMixerNode.outputFormat(forBus: 0).sampleRate
        if !sampleRate.isFinite || sampleRate <= 0 {
            sampleRate = 44100
        }
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else {
            lastError = "Could not create audio format."
            return
        }
        format = fmt

        for kind in DrumInstrumentKind.allCases {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: fmt)
            players[kind] = node
        }
        engine.mainMixerNode.outputVolume = 0.85
    }

    // MARK: - Generators (mono float)

    private static func makeKickBuffer(format: AVAudioFormat, velocity: Float) -> AVAudioPCMBuffer? {
        let duration: Double = 0.22
        let frameCount = AVAudioFrameCount(duration * format.sampleRate)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buf.frameLength = frameCount
        guard let data = buf.floatChannelData else { return nil }
        let n = Int(frameCount)
        let amp = Double(velocity) * 0.9
        for i in 0..<n {
            let t = Double(i) / format.sampleRate
            let env = exp(-t * 18)
            let f0 = 58 + 95 * exp(-t * 38)
            let ph = 2 * Double.pi * f0 * t
            let sample = amp * env * sin(ph)
            data[0][i] = Float(sample)
        }
        return buf
    }

    private static func makeHatBuffer(format: AVAudioFormat, velocity: Float) -> AVAudioPCMBuffer? {
        let duration: Double = 0.07
        let frameCount = AVAudioFrameCount(duration * format.sampleRate)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buf.frameLength = frameCount
        guard let data = buf.floatChannelData else { return nil }
        let n = Int(frameCount)
        var rng = UInt64(0xC0FFEE_D00D)
        let amp = Double(velocity) * 0.32
        for i in 0..<n {
            rng = rng &* 6364136223846793005 &+ 1
            let u = Double(Int64(bitPattern: rng)) / Double(Int64.max)
            let noise = u * 2 - 1
            let t = Double(i) / format.sampleRate
            let env = exp(-t * 70)
            let tone = 0.15 * sin(2 * Double.pi * 9400 * t)
            data[0][i] = Float((noise * 0.85 + tone) * amp * env)
        }
        return buf
    }

    private static func makeSnareBuffer(format: AVAudioFormat, velocity: Float) -> AVAudioPCMBuffer? {
        let duration: Double = 0.16
        let frameCount = AVAudioFrameCount(duration * format.sampleRate)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buf.frameLength = frameCount
        guard let data = buf.floatChannelData else { return nil }
        let n = Int(frameCount)
        var rng = UInt64(0xDEAD_BEEF)
        let amp = Double(velocity) * 0.55
        for i in 0..<n {
            rng = rng &* 6364136223846793005 &+ 1
            let u = Double(Int64(bitPattern: rng)) / Double(Int64.max)
            let noise = (u * 2 - 1) * 0.72
            let t = Double(i) / format.sampleRate
            let body = exp(-t * 26) * sin(2 * Double.pi * 185 * t)
            let snap = exp(-t * 110)
            data[0][i] = Float((noise * snap + body * 0.35) * amp)
        }
        return buf
    }

    private static func makeTomBuffer(format: AVAudioFormat, velocity: Float) -> AVAudioPCMBuffer? {
        let duration: Double = 0.2
        let frameCount = AVAudioFrameCount(duration * format.sampleRate)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buf.frameLength = frameCount
        guard let data = buf.floatChannelData else { return nil }
        let n = Int(frameCount)
        let amp = Double(velocity) * 0.65
        for i in 0..<n {
            let t = Double(i) / format.sampleRate
            let env = exp(-t * 11)
            let f0 = 155 * exp(-t * 12)
            let ph = 2 * Double.pi * f0 * t
            data[0][i] = Float(amp * env * sin(ph))
        }
        return buf
    }

    private static func makeRideBuffer(format: AVAudioFormat, velocity: Float) -> AVAudioPCMBuffer? {
        let duration: Double = 0.35
        let frameCount = AVAudioFrameCount(duration * format.sampleRate)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return nil }
        buf.frameLength = frameCount
        guard let data = buf.floatChannelData else { return nil }
        let n = Int(frameCount)
        let freqs: [Double] = [4020, 9450, 12340, 15100]
        let amps: [Double] = [0.45, 0.22, 0.12, 0.08]
        let master = Double(velocity) * 0.22
        for i in 0..<n {
            let t = Double(i) / format.sampleRate
            var s = 0.0
            for (k, f) in freqs.enumerated() {
                let ring = exp(-t * (2.8 + Double(k) * 0.45))
                s += amps[k] * ring * sin(2 * Double.pi * f * t + Double(k) * 0.7)
            }
            data[0][i] = Float(s * master)
        }
        return buf
    }
}
