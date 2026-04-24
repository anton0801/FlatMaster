import Foundation
import AppsFlyerLib

final class FlatMasterStore {
 
    private(set) var tracking: TrackingRecord = .blank
    private(set) var endpoint: EndpointRecord = .blank
    private(set) var permission: PermissionRecord = .blank
    private(set) var organicProcessed: Bool = false
    
    private let repository: TrackingRepository
    private let guardService: GuardService
    private let attributionService: AttributionService
    private let endpointService: EndpointService
    private let permissionService: PermissionService
    
    init(factory: ComponentFactory) {
        self.repository = factory.makeTrackingRepository()
        self.guardService = factory.makeGuardService()
        self.attributionService = factory.makeAttributionService()
        self.endpointService = factory.makeEndpointService()
        self.permissionService = factory.makePermissionService()
    }
    
    // MARK: - Command Dispatcher
    
    @discardableResult
    func dispatch(_ command: FlatMasterCommand) async throws -> FlowOutcome? {
        switch command {
        case .boot:
            await handleBoot()
            return nil
            
        case .recordAttribution(let data):
            handleRecordAttribution(data)
            return nil
            
        case .recordDeeplinks(let data):
            handleRecordDeeplinks(data)
            return nil
            
        case .runFlow:
            return try await handleRunFlow()
            
        case .grantPermission:
            return await handleGrantPermission()
            
        case .postponePermission:
            handlePostponePermission()
            return .showWeb
        }
    }
    
    // MARK: - Command Handlers
    
    private func handleBoot() async {
        let snapshot = repository.readSnapshot()
        
        tracking.attribution = snapshot.attribution
        tracking.deeplinks = snapshot.deeplinks
        
        endpoint.resource = snapshot.resource
        endpoint.stage = snapshot.stage
        endpoint.untouched = snapshot.untouched
        
        permission.accepted = snapshot.accepted
        permission.declined = snapshot.declined
        permission.lastAsked = snapshot.lastAsked
    }
    
    private func handleRecordAttribution(_ data: [String: Any]) {
        let stringified = data.mapValues { "\($0)" }
        tracking.attribution = stringified
        
        repository.beginTransaction()
        repository.writeAttribution(stringified)
        repository.commit()
    }
    
    private func handleRecordDeeplinks(_ data: [String: Any]) {
        let stringified = data.mapValues { "\($0)" }
        tracking.deeplinks = stringified
        
        repository.beginTransaction()
        repository.writeDeeplinks(stringified)
        repository.commit()
    }
    
    var passedAllFlow = false
    
    private func handleRunFlow() async throws -> FlowOutcome {
        guard !passedAllFlow else {
            return .clear
        }
        
        if let tempURL = UserDefaults.standard.string(forKey: StorageKey.temporaryURL.rawValue),
           !tempURL.isEmpty {
            return try await finalizeWithURL(tempURL)
        }
        
        guard tracking.populated else {
            return .awaitingData
        }
        
        do {
            try await guardService.challenge()
        } catch {
            print("\(FlatMasterParams.logTag) Guard failed: \(error)")
            return .showMain
        }
        
        if tracking.organic && endpoint.untouched && !organicProcessed {
            organicProcessed = true
            try await processOrganicFlow()
        }
        
        guard !endpoint.sealed else {
            throw FlatMasterError.endpointFrozen
        }
        
        let contextDict = tracking.attribution.mapValues { $0 as Any }
        
        passedAllFlow = true
        do {
            let resource = try await endpointService.resolveResource(context: contextDict)
            return try await finalizeWithURL(resource)
        } catch FlatMasterError.serverRejected {
            return .showMain
        } catch {
            print("\(FlatMasterParams.logTag) Resolve failed: \(error)")
            return .showMain
        }
    }
    
    private func handleGrantPermission() async -> FlowOutcome {
        var localPermission = permission
        
        let granted = await permissionService.askUser()
        
        if granted {
            localPermission.accepted = true
            localPermission.declined = false
            localPermission.lastAsked = Date()
            permissionService.enablePush()
        } else {
            localPermission.accepted = false
            localPermission.declined = true
            localPermission.lastAsked = Date()
        }
        
        permission = localPermission
        
        repository.beginTransaction()
        repository.writePermission(localPermission)
        repository.commit()
        
        return .showWeb
    }
    
    private func handlePostponePermission() {
        permission.lastAsked = Date()
        
        repository.beginTransaction()
        repository.writePermission(permission)
        repository.commit()
    }
    
    private func processOrganicFlow() async throws {
        try? await Task.sleep(nanoseconds: 5_000_000_000)
        
        // ✅ FIX #3: проверка после задержки
        guard !endpoint.sealed else { return }
        
        let deviceID = AppsFlyerLib.shared().getAppsFlyerUID()
        
        do {
            var fetched = try await attributionService.fetchInstall(deviceID: deviceID)
            
            for (key, value) in tracking.deeplinks {
                if fetched[key] == nil {
                    fetched[key] = value
                }
            }
            
            let stringified = fetched.mapValues { "\($0)" }
            tracking.attribution = stringified
            
            repository.beginTransaction()
            repository.writeAttribution(stringified)
            repository.commit()
        } catch {
            print("\(FlatMasterParams.logTag) Organic fetch failed: \(error)")
        }
    }
    
    private func finalizeWithURL(_ url: String) async throws -> FlowOutcome {
        let needsPermission = permission.canRequest
        
        endpoint.resource = url
        endpoint.stage = "Active"
        endpoint.untouched = false
        endpoint.sealed = true
        
        repository.beginTransaction()
        repository.writeEndpoint(resource: url, stage: "Active")
        repository.markBooted()
        repository.commit()
        
        UserDefaults.standard.removeObject(forKey: StorageKey.temporaryURL.rawValue)
        
        return needsPermission ? .showPermission : .showWeb
    }
}
