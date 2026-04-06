//
//  ShodoDrumApp.swift
//  ShodoDrum
//

import SwiftUI

@main
struct ShodoDrumApp: App {
    @StateObject private var groove = DrumGrooveboxState()
    @StateObject private var drums = DrumGrooveboxAudioEngine()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(groove)
                .environmentObject(drums)
        }
    }
}
