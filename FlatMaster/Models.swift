import SwiftUI
import Foundation

// MARK: - Measurement Model
struct Measurement: Identifiable, Codable {
    var id = UUID()
    var type: MeasurementType
    var value: Double          // primary value (degrees or deviation mm)
    var secondaryValue: Double? // additional value if needed
    var room: String
    var surface: String
    var notes: String
    var timestamp: Date
    var status: DeviationStatusCode
    var deviationPoints: [DeviationPoint]
    
    init(type: MeasurementType, value: Double, secondaryValue: Double? = nil,
         room: String = "", surface: String = "", notes: String = "",
         status: DeviationStatusCode = .ok, deviationPoints: [DeviationPoint] = []) {
        self.type = type
        self.value = value
        self.secondaryValue = secondaryValue
        self.room = room
        self.surface = surface
        self.notes = notes
        self.timestamp = Date()
        self.status = status
        self.deviationPoints = deviationPoints
    }
}

enum MeasurementType: String, Codable, CaseIterable {
    case level = "Level"
    case angle = "Angle"
    case surface = "Surface"
    case vertical = "Vertical"
    case horizontal = "Horizontal"
    
    var icon: String {
        switch self {
        case .level: return "level"
        case .angle: return "angle"
        case .surface: return "square.grid.3x3"
        case .vertical: return "rectangle.portrait"
        case .horizontal: return "rectangle"
        }
    }
    var color: Color {
        switch self {
        case .level, .horizontal: return .accentGreen
        case .angle: return .accentBlue
        case .surface, .vertical: return .accentBlueSoft
        }
    }
}

enum DeviationStatusCode: String, Codable {
    case ok, warning, error
    var deviationStatus: DeviationStatus {
        switch self { case .ok: return .ok; case .warning: return .warning; case .error: return .error }
    }
}

struct DeviationPoint: Codable, Identifiable {
    var id = UUID()
    var x: Double  // 0..1
    var y: Double  // 0..1
    var deviation: Double // mm
}

// MARK: - Room Model
struct Room: Identifiable, Codable {
    var id = UUID()
    var name: String
    var icon: String
    var measurementCount: Int
    var lastChecked: Date?
    var overallStatus: DeviationStatusCode
}

// MARK: - Task Model
struct RepairTask: Identifiable, Codable {
    var id = UUID()
    var title: String
    var description: String
    var room: String
    var isCompleted: Bool
    var priority: TaskPriority
    var createdAt: Date
    
    init(title: String, description: String = "", room: String = "", priority: TaskPriority = .medium) {
        self.title = title
        self.description = description
        self.room = room
        self.isCompleted = false
        self.priority = priority
        self.createdAt = Date()
    }
}

enum TaskPriority: String, Codable, CaseIterable {
    case low, medium, high
    var color: Color {
        switch self { case .low: return .accentGreen; case .medium: return .statusWarning; case .high: return .statusError }
    }
    var label: String { rawValue.capitalized }
}

// MARK: - Report Model
struct Report: Identifiable, Codable {
    var id = UUID()
    var title: String
    var room: String
    var createdAt: Date
    var measurements: [Measurement]
    var summary: String
    var status: DeviationStatusCode
    
    var okCount: Int { measurements.filter { $0.status == .ok }.count }
    var warningCount: Int { measurements.filter { $0.status == .warning }.count }
    var errorCount: Int { measurements.filter { $0.status == .error }.count }
}

// MARK: - User Model
struct AppUser: Codable {
    var name: String
    var email: String
    var avatarEmoji: String
    var joinDate: Date
}

// MARK: - Notification Model
struct AppNotification: Identifiable, Codable {
    var id = UUID()
    var title: String
    var body: String
    var type: NotificationType
    var timestamp: Date
    var isRead: Bool = false
}

enum NotificationType: String, Codable {
    case deviation, task, reminder, system
    var icon: String {
        switch self {
        case .deviation: return "exclamationmark.triangle.fill"
        case .task: return "checkmark.circle.fill"
        case .reminder: return "bell.fill"
        case .system: return "info.circle.fill"
        }
    }
    var color: Color {
        switch self {
        case .deviation: return .statusError
        case .task: return .accentGreen
        case .reminder: return .accentBlue
        case .system: return .textSecondary
        }
    }
}
