//
//  TrackForceApp.swift
//  TrackForce
//

import SwiftUI

@main
struct TrackForceApp: App {
    // We use StateObject to ensure the ViewModel lives for the life of the app
    @StateObject private var viewModel = ContentViewModel()
    
    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}
