import Foundation

final class TransactionalRepository: TrackingRepository {
    
    private let sharedDefaults: UserDefaults
    private let localDefaults: UserDefaults
    
    private var transactionActive: Bool = false
    private var stagedWrites: [StorageKey: Any] = [:]
    
    init() {
        self.sharedDefaults = UserDefaults(suiteName: FlatMasterParams.suiteName) ?? UserDefaults.standard
        self.localDefaults = UserDefaults.standard
    }
    
    func beginTransaction() {
        transactionActive = true
        stagedWrites.removeAll()
    }
    
    func commit() {
        guard transactionActive else { return }
        
        for (key, value) in stagedWrites {
            sharedDefaults.set(value, forKey: key.rawValue)
            
            if key == .resource {
                localDefaults.set(value, forKey: key.rawValue)
            }
        }
        
        stagedWrites.removeAll()
        transactionActive = false
    }
    
    func rollback() {
        stagedWrites.removeAll()
        transactionActive = false
    }
    
    // MARK: - Write Operations
    
    func writeAttribution(_ data: [String: String]) {
        guard let serialized = serialize(data) else { return }
        stageOrWrite(key: .attribution, value: serialized)
    }
    
    func writeDeeplinks(_ data: [String: String]) {
        guard let serialized = serialize(data) else { return }
        let scrambled = scramble(serialized)
        stageOrWrite(key: .deeplinks, value: scrambled)
    }
    
    func writeEndpoint(resource: String, stage: String) {
        stageOrWrite(key: .resource, value: resource)
        stageOrWrite(key: .stage, value: stage)
    }
    
    func writePermission(_ permission: PermissionRecord) {
        stageOrWrite(key: .permAccepted, value: permission.accepted)
        stageOrWrite(key: .permDeclined, value: permission.declined)
        
        if let date = permission.lastAsked {
            let ms = date.timeIntervalSince1970 * 1000
            stageOrWrite(key: .permTimestamp, value: ms)
        }
    }
    
    func markBooted() {
        stageOrWrite(key: .bootFlag, value: true)
    }
    
    // MARK: - Read Operations
    
    func readSnapshot() -> PersistedSnapshot {
        let attrSerialized = sharedDefaults.string(forKey: StorageKey.attribution.rawValue) ?? ""
        let attribution = deserialize(attrSerialized) ?? [:]
        
        let deepScrambled = sharedDefaults.string(forKey: StorageKey.deeplinks.rawValue) ?? ""
        let deepSerialized = descramble(deepScrambled) ?? ""
        let deeplinks = deserialize(deepSerialized) ?? [:]
        
        let resource = sharedDefaults.string(forKey: StorageKey.resource.rawValue)
        let stage = sharedDefaults.string(forKey: StorageKey.stage.rawValue)
        let booted = sharedDefaults.bool(forKey: StorageKey.bootFlag.rawValue)
        
        let accepted = sharedDefaults.bool(forKey: StorageKey.permAccepted.rawValue)
        let declined = sharedDefaults.bool(forKey: StorageKey.permDeclined.rawValue)
        
        let tsMs = sharedDefaults.double(forKey: StorageKey.permTimestamp.rawValue)
        let lastAsked = tsMs > 0 ? Date(timeIntervalSince1970: tsMs / 1000) : nil
        
        return PersistedSnapshot(
            attribution: attribution,
            deeplinks: deeplinks,
            resource: resource,
            stage: stage,
            untouched: !booted,
            accepted: accepted,
            declined: declined,
            lastAsked: lastAsked
        )
    }
    
    // MARK: - Internal
    
    private func stageOrWrite(key: StorageKey, value: Any) {
        if transactionActive {
            stagedWrites[key] = value
        } else {
            sharedDefaults.set(value, forKey: key.rawValue)
            if key == .resource {
                localDefaults.set(value, forKey: key.rawValue)
            }
        }
    }
    
    // MARK: - Serialization
    
    private func serialize(_ dict: [String: String]) -> String? {
        let anyDict = dict.mapValues { $0 as Any }
        guard let data = try? JSONSerialization.data(withJSONObject: anyDict),
              let text = String(data: data, encoding: .utf8) else {
            return nil
        }
        return text
    }
    
    private func deserialize(_ text: String) -> [String: String]? {
        guard let data = text.data(using: .utf8),
              let anyDict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return anyDict.mapValues { "\($0)" }
    }
    
    // MARK: - Scrambling (обфускация deeplinks)
    
    private func scramble(_ input: String) -> String {
        let b64 = Data(input.utf8).base64EncodedString()
        return b64
            .replacingOccurrences(of: "=", with: "~")
            .replacingOccurrences(of: "+", with: "|")
    }
    
    private func descramble(_ input: String) -> String? {
        let b64 = input
            .replacingOccurrences(of: "~", with: "=")
            .replacingOccurrences(of: "|", with: "+")
        
        guard let data = Data(base64Encoded: b64),
              let text = String(data: data, encoding: .utf8) else {
            return nil
        }
        return text
    }
}
