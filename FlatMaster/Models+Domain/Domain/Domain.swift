import Foundation

struct TrackingRecord {
    var attribution: [String: String]
    var deeplinks: [String: String]
    
    static var blank: TrackingRecord {
        TrackingRecord(attribution: [:], deeplinks: [:])
    }
    
    var populated: Bool {
        !attribution.isEmpty
    }
    
    var organic: Bool {
        attribution["af_status"] == "Organic"
    }
}

struct EndpointRecord {
    var resource: String?
    var stage: String?
    var untouched: Bool
    var sealed: Bool
    
    static var blank: EndpointRecord {
        EndpointRecord(
            resource: nil,
            stage: nil,
            untouched: true,
            sealed: false
        )
    }
}

struct PermissionRecord {
    var accepted: Bool
    var declined: Bool
    var lastAsked: Date?
    
    static var blank: PermissionRecord {
        PermissionRecord(
            accepted: false,
            declined: false,
            lastAsked: nil
        )
    }
    
    var canRequest: Bool {
        guard !accepted && !declined else { return false }
        
        if let date = lastAsked {
            let days = Date().timeIntervalSince(date) / 86400
            return days >= 3
        }
        return true
    }
}

// MARK: - Snapshot (для восстановления)

struct PersistedSnapshot {
    let attribution: [String: String]
    let deeplinks: [String: String]
    let resource: String?
    let stage: String?
    let untouched: Bool
    let accepted: Bool
    let declined: Bool
    let lastAsked: Date?
}

// MARK: - Command Types

enum FlatMasterCommand {
    case boot
    case recordAttribution([String: Any])
    case recordDeeplinks([String: Any])
    case runFlow
    case grantPermission
    case postponePermission
}

// MARK: - Command Outcomes

enum FlowOutcome {
    case awaitingData
    case showMain
    case showPermission
    case showWeb
    case showOffline
    case clear
}

// MARK: - Error Types

enum FlatMasterError: Error {
    case emptyAttribution
    case endpointFrozen
    case malformedResponse
    case networkDown
    case serverRejected
    case deadlineExceeded
    case rateLimited
    case validationDenied
}

struct FlatMasterParams {
    static let identifier = "6763281344"
    static let distributionKey = "JKP9zzDwB6pN2CUzW5cifj"
    static let suiteName = "com.fmaslat.FlatMaster"
    static let cookieJar = "flatmaster_jar"
    static let backend = "https://fllatmaster.com/config.php"
    static let logTag = "🏠 [FlatMaster]"
}

enum StorageKey: String {
    case attribution = "fm_attr"
    case deeplinks = "fm_deep"
    case resource = "fm_res"
    case stage = "fm_stage"
    case bootFlag = "fm_boot"
    case permAccepted = "fm_perm_yes"
    case permDeclined = "fm_perm_no"
    case permTimestamp = "fm_perm_ts"
    case temporaryURL = "temp_url"
    case pushToken = "push_token"
    case fcmToken = "fcm_token"
}
