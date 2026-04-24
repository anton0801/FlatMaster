import Foundation
import Combine

@MainActor
final class FlatMasterViewModel: ObservableObject {
    
    @Published var showPermissionPrompt = false
    @Published var showOfflineView = false
    @Published var navigateToMain = false
    @Published var navigateToWeb = false
    
    private let store: FlatMasterStore
    private var deadlineTask: Task<Void, Never>?
    
    init(store: FlatMasterStore) {
        self.store = store
    }
    
    func bootUp() {
        Task {
            try? await store.dispatch(.boot)
            armDeadline()
        }
    }
    
    func receiveAttribution(_ data: [String: Any]) {
        Task {
            try? await store.dispatch(.recordAttribution(data))
            await triggerFlow()
        }
    }
    
    func receiveDeeplinks(_ data: [String: Any]) {
        Task {
            try? await store.dispatch(.recordDeeplinks(data))
        }
    }
    
    func grantPermission() {
        Task {
            let outcome = try? await store.dispatch(.grantPermission)
            showPermissionPrompt = false
            applyOutcome(outcome ?? .showWeb)
        }
    }
    
    func postponePermission() {
        Task {
            let outcome = try? await store.dispatch(.postponePermission)
            showPermissionPrompt = false
            applyOutcome(outcome ?? .showWeb)
        }
    }
    
    func networkChanged(_ connected: Bool) {
        showOfflineView = !connected
    }
    
    func forceTimeout() {
        if !store.passedAllFlow {
            deadlineTask?.cancel()
            navigateToMain = true
        }
    }
    
    private func triggerFlow() async {
        do {
            let outcome = try await store.dispatch(.runFlow)
            
            if let outcome = outcome, outcome != .awaitingData {
                deadlineTask?.cancel()
                applyOutcome(outcome)
            }
        } catch {
            deadlineTask?.cancel()
            navigateToMain = true
        }
    }
    
    private func applyOutcome(_ outcome: FlowOutcome) {
        switch outcome {
        case .awaitingData:
            break
        case .showMain:
            if !navigateToWeb {
                navigateToMain = true
            }
        case .showPermission:
            showPermissionPrompt = true
        case .showWeb:
            navigateToWeb = true
        case .showOffline:
            showOfflineView = true
        case .clear:
            print("")
        }
    }
    
    private func armDeadline() {
        deadlineTask = Task {
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            await forceTimeout()
        }
    }
}
