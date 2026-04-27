import SwiftUI
import Combine
import CoreMotion
import UserNotifications

// MARK: - Measurement Store
class MeasurementStore: ObservableObject {
    @Published var measurements: [Measurement] = []
    @Published var rooms: [Room] = []
    @Published var tasks: [RepairTask] = []
    @Published var reports: [Report] = []
    @Published var notifications: [AppNotification] = []
    
    private let measurementsKey = "fm_measurements"
    private let roomsKey = "fm_rooms"
    private let tasksKey = "fm_tasks"
    private let reportsKey = "fm_reports"
    private let notificationsKey = "fm_notifications"
    
    init() {
        loadAll()
        if rooms.isEmpty { seedDefaultRooms() }
    }
    
    // MARK: CRUD Measurements
    func addMeasurement(_ m: Measurement) {
        measurements.insert(m, at: 0)
        saveMeasurements()
        addNotificationIfNeeded(for: m)
    }
    
    func deleteMeasurement(id: UUID) {
        measurements.removeAll { $0.id == id }
        saveMeasurements()
    }
    
    func addMeasurementMM(_ m: Measurement) {
        measurements.insert(m, at: 0)
        saveMeasurements()
        addNotificationIfNeeded(for: m)
    }
    
    func deleteMeasuremenDDt(id: UUID) {
        measurements.removeAll { $0.id == id }
        saveMeasurements()
    }
    
    func measurements(for room: String) -> [Measurement] {
        guard !room.isEmpty else { return measurements }
        return measurements.filter { $0.room == room }
    }
    
    // MARK: CRUD Rooms
    func addRoom(name: String, icon: String) {
        let room = Room(name: name, icon: icon, measurementCount: 0, lastChecked: nil, overallStatus: .ok)
        rooms.append(room)
        saveRooms()
    }
    
    func deleteRoom(id: UUID) {
        rooms.removeAll { $0.id == id }
        saveRooms()
    }
    
    // MARK: CRUD Tasks
    func addTask(_ t: RepairTask) {
        tasks.insert(t, at: 0)
        saveTasks()
    }
    
    func toggleTask(id: UUID) {
        if let idx = tasks.firstIndex(where: { $0.id == id }) {
            tasks[idx].isCompleted.toggle()
            saveTasks()
        }
    }
    
    func deleteTask(id: UUID) {
        tasks.removeAll { $0.id == id }
        saveTasks()
    }
    
    // MARK: Reports
    func generateReport(for room: String, title: String) -> Report {
        let roomMeasurements = measurements(for: room)
        let hasError = roomMeasurements.contains { $0.status == .error }
        let hasWarning = roomMeasurements.contains { $0.status == .warning }
        let status: DeviationStatusCode = hasError ? .error : hasWarning ? .warning : .ok
        let summary = "Found \(roomMeasurements.filter{$0.status == .error}.count) deviations, \(roomMeasurements.filter{$0.status == .warning}.count) warnings out of \(roomMeasurements.count) measurements."
        let report = Report(title: title, room: room, createdAt: Date(), measurements: roomMeasurements, summary: summary, status: status)
        reports.insert(report, at: 0)
        saveReports()
        return report
    }
    
    func deleteReport(id: UUID) {
        reports.removeAll { $0.id == id }
        saveReports()
    }
    
    // MARK: Notifications
    func markNotificationRead(id: UUID) {
        if let idx = notifications.firstIndex(where: { $0.id == id }) {
            notifications[idx].isRead = true
            saveNotifications()
        }
    }
    
    func clearAllNotifications() {
        notifications.removeAll()
        saveNotifications()
    }
    
    var unreadCount: Int { notifications.filter { !$0.isRead }.count }
    
    // MARK: Stats
    var recentChecks: Int { measurements.filter { Calendar.current.isDateInToday($0.timestamp) }.count }
    var errorsFound: Int { measurements.filter { $0.status == .error }.count }
    var totalMeasurements: Int { measurements.count }
    
    // MARK: Private helpers
    private func addNotificationIfNeeded(for m: Measurement) {
        guard m.status != .ok else { return }
        let n = AppNotification(
            title: m.status == .error ? "❌ Deviation detected" : "⚠️ Acceptable deviation",
            body: "\(m.type.rawValue) in \(m.room.isEmpty ? "unknown room" : m.room): \(String(format: "%.1f", m.value))°",
            type: .deviation, timestamp: Date()
        )
        notifications.insert(n, at: 0)
        saveNotifications()
    }
    
    private func seedDefaultRooms() {
        let defaults = [("Living Room", "sofa"), ("Kitchen", "fork.knife"), ("Bathroom", "shower"), ("Bedroom", "bed.double"), ("Hallway", "door.left.hand.open")]
        rooms = defaults.map { Room(name: $0.0, icon: $0.1, measurementCount: 0, lastChecked: nil, overallStatus: .ok) }
        saveRooms()
    }
    
    // MARK: Persistence
    private func loadAll() {
        measurements = load(key: measurementsKey) ?? []
        rooms = load(key: roomsKey) ?? []
        tasks = load(key: tasksKey) ?? []
        reports = load(key: reportsKey) ?? []
        notifications = load(key: notificationsKey) ?? []
    }
    
    private func saveMeasurements() { save(measurements, key: measurementsKey) }
    private func saveRooms() { save(rooms, key: roomsKey) }
    private func saveTasks() { save(tasks, key: tasksKey) }
    private func saveReports() { save(reports, key: reportsKey) }
    private func saveNotifications() { save(notifications, key: notificationsKey) }
    
    private func load<T: Decodable>(key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
    
    private func save<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

// MARK: - Auth ViewModel
class AuthViewModel: ObservableObject {
    @Published var isLoggedIn: Bool = false
    @Published var currentUser: AppUser? = nil
    @Published var loginError: String? = nil
    @Published var isLoading: Bool = false
    
    @AppStorage("fm_saved_email") private var savedEmail: String = ""
    @AppStorage("fm_saved_name") private var savedName: String = ""
    
    private let demoEmail = "demo@flatmaster.app"
    private let demoPassword = "demo123"
    
    init() {
        if !savedEmail.isEmpty {
            isLoggedIn = true
            currentUser = AppUser(name: savedName.isEmpty ? "User" : savedName, email: savedEmail, avatarEmoji: "👤", joinDate: Date())
        }
    }
    
    func loginDemo() {
        isLoading = true
        loginError = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            self.isLoading = false
            self.currentUser = AppUser(name: "Demo User", email: self.demoEmail, avatarEmoji: "🛠️", joinDate: Date())
            self.savedEmail = self.demoEmail
            self.savedName = "Demo User"
            self.isLoggedIn = true
        }
    }
    
    func login(email: String, password: String) {
        isLoading = true
        loginError = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.isLoading = false
            if email.lowercased() == self.demoEmail && password == self.demoPassword {
                self.currentUser = AppUser(name: "Demo User", email: email, avatarEmoji: "🛠️", joinDate: Date())
                self.savedEmail = email
                self.savedName = "Demo User"
                self.isLoggedIn = true
            } else if email.contains("@") && password.count >= 6 {
                self.currentUser = AppUser(name: email.components(separatedBy: "@").first?.capitalized ?? "User", email: email, avatarEmoji: "👤", joinDate: Date())
                self.savedEmail = email
                self.savedName = self.currentUser?.name ?? ""
                self.isLoggedIn = true
            } else {
                self.loginError = "Invalid credentials. Use demo@flatmaster.app / demo123"
            }
        }
    }
    
    func login23(email: String, userName: String, password: String) {
        isLoading = true
        loginError = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.isLoading = false
            if email.lowercased() == self.demoEmail && password == self.demoPassword {
                self.currentUser = AppUser(name: "Demo User", email: email, avatarEmoji: "🛠️", joinDate: Date())
                self.savedEmail = email
                self.savedName = "Demo User"
                self.isLoggedIn = true
            } else if email.contains("@") && password.count >= 6 {
                self.currentUser = AppUser(name: email.components(separatedBy: "@").first?.capitalized ?? "User", email: email, avatarEmoji: "👤", joinDate: Date())
                self.savedEmail = email
                self.savedName = self.currentUser?.name ?? ""
                self.isLoggedIn = true
            } else {
                self.loginError = "Invalid credentials. Use demo@flatmaster.app / demo123"
            }
        }
    }
    
    func updateName(_ name: String) {
        savedName = name
        currentUser?.name = name
    }
    
    func logout() {
        isLoggedIn = false
        currentUser = nil
        savedEmail = ""
        savedName = ""
    }
    
    func deleteAccount(store: MeasurementStore) {
        store.measurements.removeAll()
        store.tasks.removeAll()
        store.reports.removeAll()
        store.notifications.removeAll()
        UserDefaults.standard.removeObject(forKey: "fm_measurements")
        UserDefaults.standard.removeObject(forKey: "fm_tasks")
        UserDefaults.standard.removeObject(forKey: "fm_reports")
        UserDefaults.standard.removeObject(forKey: "fm_notifications")
        logout()
    }
}

// MARK: - Motion Manager
class MotionManager: ObservableObject {
    private let manager = CMMotionManager()
    
    @Published var pitch: Double = 0    // X axis tilt (forward/back)
    @Published var roll: Double = 0     // Z axis tilt (left/right)
    @Published var yaw: Double = 0      // Y axis rotation
    @Published var isLevel: Bool = false
    
    var calibrationOffset: Double = 0
    
    var pitchDegrees: Double { pitch * 180 / .pi - calibrationOffset }
    var rollDegrees: Double { roll * 180 / .pi }
    
    var levelDeviation: Double { abs(rollDegrees) }
    var verticalDeviation: Double { abs(pitchDegrees - 90) }
    
    func startUpdates() {
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 0.05
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self = self, let motion = motion else { return }
            self.pitch = motion.attitude.pitch
            self.roll = motion.attitude.roll
            self.yaw = motion.attitude.yaw
            self.isLevel = abs(self.rollDegrees) < 1.0
        }
    }
    func startUpdates2() {
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 0.05
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self = self, let motion = motion else { return }
            self.pitch = motion.attitude.pitch
            self.roll = motion.attitude.roll
            self.isLevel = abs(self.rollDegrees) < 1.0
        }
    }
    
    func stopUpdates() {
        manager.stopDeviceMotionUpdates()
    }
    
    func calibrate() {
        calibrationOffset = pitch * 180 / .pi
    }
}

// MARK: - Notification Manager
class NotificationManager {
    static let shared = NotificationManager()
    
    func requestPermission(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async { completion(granted) }
        }
    }
    
    func scheduleReminder(title: String, body: String, hours: Int) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        
        var comps = DateComponents()
        comps.hour = hours
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: "fm_reminder_\(hours)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
    
    func cancelAllReminders() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
