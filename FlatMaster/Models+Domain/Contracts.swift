import Foundation

protocol TrackingRepository {
    func beginTransaction()
    func writeAttribution(_ data: [String: String])
    func writeDeeplinks(_ data: [String: String])
    func writeEndpoint(resource: String, stage: String)
    func writePermission(_ permission: PermissionRecord)
    func markBooted()
    func commit()
    func rollback()
    func readSnapshot() -> PersistedSnapshot
}

protocol GuardService {
    func challenge() async throws
}

protocol AttributionService {
    func fetchInstall(deviceID: String) async throws -> [String: Any]
}

protocol EndpointService {
    func resolveResource(context: [String: Any]) async throws -> String
}

protocol PermissionService {
    func askUser() async -> Bool
    func enablePush()
}

protocol ComponentFactory {
    func makeTrackingRepository() -> TrackingRepository
    func makeGuardService() -> GuardService
    func makeAttributionService() -> AttributionService
    func makeEndpointService() -> EndpointService
    func makePermissionService() -> PermissionService
}
