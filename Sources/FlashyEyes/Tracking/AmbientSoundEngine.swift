import Foundation
import AVFoundation
import SwiftUI

public enum AmbientSoundType: String, CaseIterable, Codable, Identifiable {
    case off = "Off"
    case brownNoise = "Brown Noise"
    case rain = "Rainfall"
    case cafe = "Cafe"
    case lofi = "Lo-Fi Drone"

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .off: return "speaker.slash"
        case .brownNoise: return "waveform"
        case .rain: return "cloud.rain.fill"
        case .cafe: return "cup.and.saucer.fill"
        case .lofi: return "headphones"
        }
    }

    public var description: String {
        switch self {
        case .off: return "Muted ambience"
        case .brownNoise: return "Deep, soothing low-frequency noise"
        case .rain: return "Gentle continuous rainfall"
        case .cafe: return "Muffled coffee shop murmur"
        case .lofi: return "Calming harmonic focus drone"
        }
    }
}

public class AmbientSoundEngine: ObservableObject {
    public static let shared = AmbientSoundEngine()

    @Published public var currentSound: AmbientSoundType = .off
    @Published public var volume: Float = 0.5 {
        didSet {
            engine?.mainMixerNode.outputVolume = volume
        }
    }

    private var engine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?

    // Audio state
    private var lastRandom: Float = 0.0
    private var phase: Float = 0.0
    private var filterState: Float = 0.0

    private init() {
        setupEngine()
    }

    private func setupEngine() {
        let eng = AVAudioEngine()
        let sampleRate: Double = 44100.0

        let src = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self = self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let sound = self.currentSound

            if sound == .off {
                for buffer in ablPointer {
                    memset(buffer.mData, 0, Int(buffer.mDataByteSize))
                }
                return noErr
            }

            for frame in 0..<Int(frameCount) {
                var sample: Float = 0.0

                switch sound {
                case .off:
                    sample = 0.0

                case .brownNoise:
                    // Brown noise: integrated white noise (random walk with leak)
                    let white = Float.random(in: -1.0...1.0)
                    self.filterState = (self.filterState + (0.02 * white)) / 1.02
                    sample = self.filterState * 2.8

                case .rain:
                    // Rain: gentle filtered noise + soft random drop spikes
                    let white = Float.random(in: -1.0...1.0)
                    self.filterState = 0.88 * self.filterState + 0.12 * white
                    var droplet: Float = 0.0
                    if Float.random(in: 0.0...1.0) < 0.003 {
                        droplet = Float.random(in: 0.2...0.6)
                    }
                    sample = (self.filterState * 1.5) + droplet

                case .cafe:
                    // Cafe: very mellow low-pass murmur with slow breathing modulation
                    let white = Float.random(in: -1.0...1.0)
                    self.filterState = 0.96 * self.filterState + 0.04 * white
                    self.phase += 0.0003
                    let modulation = 0.7 + 0.3 * sin(self.phase)
                    sample = self.filterState * 4.0 * modulation

                case .lofi:
                    // Lo-Fi Drone: warm dual harmonic sine tones + soft pink background
                    self.phase += (432.0 / Float(sampleRate)) * 2.0 * Float.pi
                    if self.phase > 2.0 * Float.pi { self.phase -= 2.0 * Float.pi }
                    let tone1 = sin(self.phase) * 0.15
                    let tone2 = sin(self.phase * 1.5) * 0.08 // Perfect fifth
                    let white = Float.random(in: -1.0...1.0)
                    self.filterState = 0.94 * self.filterState + 0.06 * white
                    sample = tone1 + tone2 + (self.filterState * 0.5)
                }

                // Clamp to prevent any digital clipping
                sample = max(-0.95, min(0.95, sample * 0.35))

                for buffer in ablPointer {
                    let buf: UnsafeMutableBufferPointer<Float> = UnsafeMutableBufferPointer(buffer)
                    buf[frame] = sample
                }
            }
            return noErr
        }

        eng.attach(src)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2)!
        eng.connect(src, to: eng.mainMixerNode, format: format)
        eng.mainMixerNode.outputVolume = volume

        self.engine = eng
        self.sourceNode = src
    }

    public func selectSound(_ sound: AmbientSoundType) {
        guard currentSound != sound else { return }
        currentSound = sound

        guard let eng = engine else { return }

        if sound == .off {
            if eng.isRunning {
                eng.pause()
            }
        } else {
            if !eng.isRunning {
                try? eng.start()
            }
        }
    }

    public func stop() {
        selectSound(.off)
    }
}
