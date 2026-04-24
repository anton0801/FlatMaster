import Foundation
import Supabase

final class SupabaseGuard: GuardService {
    
    private let client: SupabaseClient
    
    init() {
        self.client = SupabaseClient(
            supabaseURL: URL(string: "https://mnjepveprroipcwhkypz.supabase.co")!,
            supabaseKey: "sb_publishable_4SNjF1jmNNBH4QcK89fxpQ_3FPKYgl4"
        )
    }
    
    func challenge() async throws {
        do {
            let rows: [GuardRow] = try await client
                .from("validation")
                .select()
                .limit(1)
                .execute()
                .value
            
            guard let row = rows.first else {
                throw FlatMasterError.validationDenied
            }
            
            if !row.isValid {
                throw FlatMasterError.validationDenied
            }
        } catch let error as FlatMasterError {
            throw error
        } catch {
            print("\(FlatMasterParams.logTag) Guard challenge failed: \(error)")
            throw FlatMasterError.validationDenied
        }
    }
}

struct GuardRow: Codable {
    let id: Int?
    let isValid: Bool
    let createdAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case isValid = "is_valid"
        case createdAt = "created_at"
    }
}
