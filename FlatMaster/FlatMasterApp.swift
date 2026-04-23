import SwiftUI

@main
struct FlatMasterApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var measurementStore = MeasurementStore()
    @StateObject private var authViewModel = AuthViewModel()
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(measurementStore)
                .environmentObject(authViewModel)
                .preferredColorScheme(appState.colorScheme)
        }
    }
}
