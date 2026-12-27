import AVFoundation

/// Real-time procedural soundscapes. Runs on the audio render thread, so it avoids
/// allocations and locks. Parameter writes from the main thread are plain stores
/// of small values, which is fine for this use.
final class SoundGenerator {
    var kind: Soundscape = .binaural
    var carrier: Double = 200      // Hz, binaural base tone
    var beat: Double = 10          // Hz, difference between ears
    var volume: Float = 0.5
    var sampleRate: Double = 44100

    private var phaseL = 0.0
    private var phaseR = 0.0
    private var lfoPhase = 0.0
    private var b0: Float = 0, b1: Float = 0, b2: Float = 0, b3: Float = 0, b4: Float = 0, b5: Float = 0, b6: Float = 0
    private var brownL: Float = 0, brownR: Float = 0
    private var lpL: Float = 0, lpR: Float = 0
    private var dropEnv: Float = 0
    private var rng: UInt32 = 22222

    @inline(__always) private func white() -> Float {
        // xorshift32 – cheap and allocation free
        rng ^= rng << 13
        rng ^= rng >> 17
        rng ^= rng << 5
        return Float(rng) / Float(UInt32.max) * 2 - 1
    }

    @inline(__always) private func pink() -> Float {
        let w = white()
        b0 = 0.99886 * b0 + w * 0.0555179
        b1 = 0.99332 * b1 + w * 0.0750759
        b2 = 0.96900 * b2 + w * 0.1538520
        b3 = 0.86650 * b3 + w * 0.3104856
        b4 = 0.55000 * b4 + w * 0.5329522
        b5 = -0.7616 * b5 - w * 0.0168980
        let out = b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362
        b6 = w * 0.115926
        return out * 0.11
    }

    func render(frameCount: Int, buffers: UnsafeMutableAudioBufferListPointer) {
        guard buffers.count >= 2,
              let left = buffers[0].mData?.assumingMemoryBound(to: Float.self),
              let right = buffers[1].mData?.assumingMemoryBound(to: Float.self) else {
            for b in buffers { if let d = b.mData { memset(d, 0, Int(b.mDataByteSize)) } }
            return
        }
        let vol = volume
        let twoPi = 2.0 * Double.pi
        let sr = sampleRate

        switch kind {
        case .silence:
            for i in 0..<frameCount { left[i] = 0; right[i] = 0 }

        case .binaural:
            let incL = twoPi * carrier / sr
            let incR = twoPi * (carrier + beat) / sr
            for i in 0..<frameCount {
                let bed = pink() * 0.12
                left[i] = (Float(sin(phaseL)) * 0.32 + bed) * vol
                right[i] = (Float(sin(phaseR)) * 0.32 + bed) * vol
                phaseL += incL; if phaseL > twoPi { phaseL -= twoPi }
                phaseR += incR; if phaseR > twoPi { phaseR -= twoPi }
            }

        case .pinkNoise:
            for i in 0..<frameCount {
                left[i] = pink() * vol
                right[i] = pink() * vol
            }

        case .brownNoise:
            for i in 0..<frameCount {
                brownL = (brownL + 0.02 * white()) / 1.02
                brownR = (brownR + 0.02 * white()) / 1.02
                left[i] = brownL * 3.2 * vol
                right[i] = brownR * 3.2 * vol
            }

        case .ocean:
            // Brown noise swelling with a slow ~9 second wave cycle.
            let lfoInc = twoPi * 0.11 / sr
            for i in 0..<frameCount {
                brownL = (brownL + 0.02 * white()) / 1.02
                brownR = (brownR + 0.02 * white()) / 1.02
                let s = Float(sin(lfoPhase)) * 0.5 + 0.5
                let swell = 0.25 + 0.75 * s * s
                let hiss = pink() * 0.25 * s * s
                left[i] = (brownL * 3.0 * swell + hiss) * vol
                right[i] = (brownR * 3.0 * (0.85 * swell + 0.15) + hiss) * vol
                lfoPhase += lfoInc; if lfoPhase > twoPi { lfoPhase -= twoPi }
            }

        case .rain:
            // Low-passed white noise + random droplet transients.
            for i in 0..<frameCount {
                lpL += 0.35 * (white() - lpL)
                lpR += 0.35 * (white() - lpR)
                if white() > 0.9993 { dropEnv = 1 }
                dropEnv *= 0.993
                let drop = white() * dropEnv * 0.5
                left[i] = (lpL * 0.45 + drop) * vol
                right[i] = (lpR * 0.45 + drop * 0.6) * vol
            }
        }
    }
}
