import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var measurementStore: MeasurementStore
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var appeared = false
    @State private var selectedTool: DashboardTool? = nil
    
    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Hello, \(authViewModel.currentUser?.name.components(separatedBy: " ").first ?? "User") 👋")
                                .font(.appCaption())
                                .foregroundColor(.textInactive)
                            Text("Dashboard")
                                .font(.appTitle())
                                .foregroundColor(.textPrimary)
                        }
                        Spacer()
                        NavigationLink(destination: NotificationsView()) {
                            ZStack {
                                Circle()
                                    .fill(Color.bgCard)
                                    .frame(width: 44, height: 44)
                                Image(systemName: "bell.fill")
                                    .font(.system(size: 18))
                                    .foregroundColor(.textSecondary)
                                if measurementStore.unreadCount > 0 {
                                    Circle().fill(Color.statusError).frame(width: 8, height: 8)
                                        .offset(x: 8, y: -8)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    
                    // Stats row
                    HStack(spacing: 12) {
                        StatCard(title: "Today", value: "\(measurementStore.recentChecks)", icon: "calendar", color: .accentGreen)
                        StatCard(title: "Errors", value: "\(measurementStore.errorsFound)", icon: "xmark.circle.fill", color: .statusError)
                        StatCard(title: "Total", value: "\(measurementStore.totalMeasurements)", icon: "list.bullet", color: .accentBlue)
                    }
                    .padding(.horizontal, 24)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
                    .animation(.easeOut(duration: 0.4).delay(0.1), value: appeared)
                    
                    // Quick tools
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Quick Tools").font(.appHeadline()).foregroundColor(.textPrimary)
                            .padding(.horizontal, 24)
                        
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ForEach(DashboardTool.all) { tool in
                                NavigationLink(destination: tool.destination) {
                                    ToolCard(tool: tool)
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
                    .animation(.easeOut(duration: 0.4).delay(0.2), value: appeared)
                    
                    // Recent checks
                    if !measurementStore.measurements.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("Recent Checks").font(.appHeadline()).foregroundColor(.textPrimary)
                                Spacer()
                                NavigationLink(destination: MeasurementsListView()) {
                                    Text("See all").font(.appCaption()).foregroundColor(.accentGreen)
                                }
                            }
                            .padding(.horizontal, 24)
                            
                            VStack(spacing: 8) {
                                ForEach(measurementStore.measurements.prefix(3)) { m in
                                    MeasurementRowView(measurement: m)
                                        .padding(.horizontal, 24)
                                }
                            }
                        }
                        .opacity(appeared ? 1 : 0)
                        .animation(.easeOut(duration: 0.4).delay(0.3), value: appeared)
                    }
                    
                    // Room overview
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("Rooms").font(.appHeadline()).foregroundColor(.textPrimary)
                            Spacer()
                            NavigationLink(destination: RoomMappingView()) {
                                Text("Manage").font(.appCaption()).foregroundColor(.accentGreen)
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(measurementStore.rooms) { room in
                                    RoomPillView(room: room)
                                }
                            }
                            .padding(.horizontal, 24)
                        }
                    }
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(0.4), value: appeared)
                    
                    Spacer(minLength: 100)
                }
                .padding(.top, 16)
            }
            .background(Color.bgPrimary.ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
        .onAppear { appeared = true }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        FMCard {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(color)
                Text(value)
                    .font(.appDisplay(28))
                    .foregroundColor(.textPrimary)
                    .minimumScaleFactor(0.7)
                Text(title)
                    .font(.appCaption())
                    .foregroundColor(.textInactive)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct ToolCard: View {
    let tool: DashboardTool
    
    var body: some View {
        FMCard {
            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(tool.color.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: tool.icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(tool.color)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(tool.name)
                        .font(.appHeadline(15))
                        .foregroundColor(.textPrimary)
                    Text(tool.subtitle)
                        .font(.appCaption(11))
                        .foregroundColor(.textInactive)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct FlatMasterWebView: View {
    @State private var targetURL: String? = ""
    @State private var isActive = false
    
    var body: some View {
        ZStack {
            if isActive, let urlString = targetURL, let url = URL(string: urlString) {
                WebContainer(url: url).ignoresSafeArea(.keyboard, edges: .bottom)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { initialize() }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("LoadTempURL"))) { _ in reload() }
    }
    
    private func initialize() {
        let temp = UserDefaults.standard.string(forKey: StorageKey.temporaryURL.rawValue)
        let stored = UserDefaults.standard.string(forKey: StorageKey.resource.rawValue) ?? ""
        targetURL = temp ?? stored
        isActive = true
        if temp != nil { UserDefaults.standard.removeObject(forKey: StorageKey.temporaryURL.rawValue) }
    }
    
    private func reload() {
        if let temp = UserDefaults.standard.string(forKey: StorageKey.temporaryURL.rawValue), !temp.isEmpty {
            isActive = false
            targetURL = temp
            UserDefaults.standard.removeObject(forKey: StorageKey.temporaryURL.rawValue)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { isActive = true }
        }
    }
}

struct DashboardTool: Identifiable {
    let id = UUID()
    let name: String
    let subtitle: String
    let icon: String
    let color: Color
    let destination: AnyView
    
    static var all: [DashboardTool] = [
        DashboardTool(name: "Level", subtitle: "Check horizontal & vertical", icon: "level", color: .accentGreen, destination: AnyView(LevelToolView())),
        DashboardTool(name: "Angle Tool", subtitle: "Measure corners & joints", icon: "angle", color: .accentBlue, destination: AnyView(AngleToolView())),
        DashboardTool(name: "Surface", subtitle: "Map surface deviations", icon: "square.grid.3x3", color: .accentBlueSoft, destination: AnyView(SurfaceCheckView())),
        DashboardTool(name: "Tasks", subtitle: "Track repair tasks", icon: "checkmark.circle", color: .statusWarning, destination: AnyView(TasksView()))
    ]
}

struct MeasurementRowView: View {
    let measurement: Measurement
    var body: some View {
        FMCard {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(measurement.type.color.opacity(0.15))
                        .frame(width: 40, height: 40)
                    Image(systemName: measurement.type.icon)
                        .font(.system(size: 16))
                        .foregroundColor(measurement.type.color)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(measurement.type.rawValue)
                        .font(.appHeadline(15))
                        .foregroundColor(.textPrimary)
                    Text(measurement.room.isEmpty ? "No room" : measurement.room)
                        .font(.appCaption())
                        .foregroundColor(.textInactive)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text(String(format: "%.1f°", measurement.value))
                        .font(.appMono(14))
                        .foregroundColor(.textPrimary)
                    StatusBadge(status: measurement.status.deviationStatus)
                }
            }
        }
    }
}

struct RoomPillView: View {
    let room: Room
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(Color.bgCard2)
                    .frame(width: 56, height: 56)
                Image(systemName: room.icon)
                    .font(.system(size: 22))
                    .foregroundColor(.accentGreen)
            }
            Text(room.name).font(.appCaption(11)).foregroundColor(.textSecondary)
                .lineLimit(1)
                .frame(width: 70)
        }
    }
}
