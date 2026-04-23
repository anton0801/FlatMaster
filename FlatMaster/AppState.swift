import SwiftUI
import Combine

class AppState: ObservableObject {
    @AppStorage("themeMode") var themeMode: ThemeMode = .dark {
        didSet { updateColorScheme() }
    }
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @AppStorage("unitSystem") var unitSystem: UnitSystem = .metric
    @AppStorage("toleranceLevel") var toleranceLevel: ToleranceLevel = .standard
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = false
    @AppStorage("hapticEnabled") var hapticEnabled: Bool = true
    @AppStorage("soundEnabled") var soundEnabled: Bool = false
    @AppStorage("calibrationOffset") var calibrationOffset: Double = 0.0
    
    @Published var colorScheme: ColorScheme? = .dark
    
    init() {
        updateColorScheme()
    }
    
    func updateColorScheme() {
        switch themeMode {
        case .dark: colorScheme = .dark
        case .light: colorScheme = .light
        case .system: colorScheme = nil
        }
    }
}

enum ThemeMode: String, CaseIterable, Codable {
    case dark, light, system
    var label: String {
        switch self {
        case .dark: return "Dark"
        case .light: return "Light"
        case .system: return "System"
        }
    }
}

enum UnitSystem: String, CaseIterable, Codable {
    case metric, imperial
    var label: String { rawValue.capitalized }
    var degreeSymbol: String { "°" }
    var distanceUnit: String { self == .metric ? "mm" : "in" }
}

enum ToleranceLevel: String, CaseIterable, Codable {
    case strict = "strict"
    case standard = "standard"
    case relaxed = "relaxed"
    
    var label: String { rawValue.capitalized }
    var maxDeviation: Double {
        switch self {
        case .strict: return 1.0
        case .standard: return 3.0
        case .relaxed: return 5.0
        }
    }
    var description: String {
        switch self {
        case .strict: return "±1mm — Professional grade"
        case .standard: return "±3mm — Standard renovation"
        case .relaxed: return "±5mm — General check"
        }
    }
}
