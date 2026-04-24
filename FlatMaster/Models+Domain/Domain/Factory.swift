import Foundation

final class FlatMasterFactory: ComponentFactory {
    
    static let shared = FlatMasterFactory()
    
    private init() {}
    
    func makeTrackingRepository() -> TrackingRepository {
        return TransactionalRepository()
    }
    
    func makeGuardService() -> GuardService {
        return SupabaseGuard()
    }
    
    func makeAttributionService() -> AttributionService {
        return AppsFlyerAttribution()
    }
    
    func makeEndpointService() -> EndpointService {
        return RemoteEndpointResolver()
    }
    
    func makePermissionService() -> PermissionService {
        return NotificationPermissionService()
    }
}
