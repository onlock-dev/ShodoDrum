//
//  WashiPaperBackground.swift
//  ShodoDrum
//
//  Cream “washi” base layer with light grain for Shodo screens.
//

import SwiftUI

struct WashiPaperBackground: View {
    var body: some View {
        ZStack {
            Color(red: 0.96, green: 0.935, blue: 0.885)
            WashiNoiseGrain()
                .blendMode(.multiply)
                .opacity(0.11)
        }
        .ignoresSafeArea()
    }
}

private struct WashiNoiseGrain: View {
    var body: some View {
        Canvas { context, size in
            var rng = LCG(seed: 0x6D_6F_7A_75)
            let samples = min(14_000, max(800, Int(size.width * size.height * 0.035)))
            for _ in 0..<samples {
                let x = rng.nextF01() * size.width
                let y = rng.nextF01() * size.height
                let d = 0.35 + rng.nextF01() * 0.9
                let o = 0.035 + rng.nextF01() * 0.1
                let r = CGRect(x: x, y: y, width: d, height: d)
                context.fill(Path(ellipseIn: r), with: .color(.black.opacity(o)))
            }
        }
        .allowsHitTesting(false)
    }
}

private struct LCG {
    private var state: UInt64
    init(seed: UInt64) { state = seed | 1 }
    mutating func nextF01() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1
        return CGFloat(Double(state >> 33) / Double(UInt32.max))
    }
}

#if DEBUG
#Preview {
    WashiPaperBackground()
}
#endif
