//
//  ContentView.swift
//  ShodoDrum
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        DrumGrooveboxSequencerView()
    }
}

#if DEBUG
#Preview {
    ContentView()
        .environmentObject(DrumGrooveboxState())
        .environmentObject(DrumGrooveboxAudioEngine())
}
#endif
