import SwiftUI
import WebKit


// MARK: - Tasks View
struct TasksView: View {
    @EnvironmentObject var measurementStore: MeasurementStore
    @State private var showAddTask = false
    @State private var newTitle = ""
    @State private var newDescription = ""
    @State private var newRoom = ""
    @State private var newPriority: TaskPriority = .medium
    @State private var filterCompleted = false
    @Environment(\.presentationMode) var presentationMode
    
    var filteredTasks: [RepairTask] {
        measurementStore.tasks.filter { filterCompleted ? $0.isCompleted : !$0.isCompleted }
    }
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            VStack(spacing: 0) {
                FMNavBar(title: "Repair Tasks", onBack: { presentationMode.wrappedValue.dismiss() },
                         trailing: AnyView(
                            Button(action: { showAddTask = true }) {
                                Image(systemName: "plus")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.accentGreen)
                                    .padding(10)
                                    .background(Circle().fill(Color.accentGreen.opacity(0.15)))
                            }
                         ))
                
                // Filter toggle
                HStack(spacing: 0) {
                    ForEach([(false, "Active"), (true, "Completed")], id: \.1) { completed, label in
                        Button(action: { withAnimation { filterCompleted = completed }; HapticManager.impact(.light) }) {
                            Text(label)
                                .font(.appHeadline(15))
                                .foregroundColor(filterCompleted == completed ? .bgPrimary : .textInactive)
                                .frame(maxWidth: .infinity).padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 12).fill(filterCompleted == completed ? Color.accentGreen : Color.clear))
                        }
                    }
                }
                .padding(4)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.bgCard))
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                
                if filteredTasks.isEmpty {
                    VStack(spacing: 16) {
                        Spacer()
                        Image(systemName: filterCompleted ? "checkmark.circle" : "checklist")
                            .font(.system(size: 48)).foregroundColor(.textInactive)
                        Text(filterCompleted ? "No completed tasks" : "No active tasks")
                            .font(.appHeadline()).foregroundColor(.textSecondary)
                        if !filterCompleted {
                            Button("Add Task") { showAddTask = true }
                                .buttonStyle(PrimaryButtonStyle()).frame(width: 180)
                        }
                        Spacer()
                    }
                } else {
                    List {
                        ForEach(filteredTasks) { task in
                            TaskRowView(task: task) {
                                measurementStore.toggleTask(id: task.id)
                                HapticManager.impact(.medium)
                            }
                            .listRowBackground(Color.bgPrimary)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 4, leading: 24, bottom: 4, trailing: 24))
                        }
                        .onDelete { offsets in
                            offsets.forEach { i in measurementStore.deleteTask(id: filteredTasks[i].id) }
                        }
                    }
                    .listStyle(.plain)
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showAddTask) {
            NavigationView {
                ZStack {
                    Color.bgPrimary.ignoresSafeArea()
                    VStack(spacing: 16) {
                        FMTextField(placeholder: "Task title", text: $newTitle, icon: "pencil")
                        FMTextField(placeholder: "Description (optional)", text: $newDescription, icon: "note.text")
                        FMTextField(placeholder: "Room", text: $newRoom, icon: "house")
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Priority").font(.appCaption()).foregroundColor(.textInactive)
                            HStack(spacing: 8) {
                                ForEach(TaskPriority.allCases, id: \.self) { p in
                                    Button(action: { newPriority = p }) {
                                        Text(p.label)
                                            .font(.appCaption())
                                            .foregroundColor(newPriority == p ? .bgPrimary : .textSecondary)
                                            .padding(.horizontal, 16).padding(.vertical, 8)
                                            .background(Capsule().fill(newPriority == p ? p.color : Color.bgCard))
                                    }
                                }
                            }
                        }
                        
                        Button("Add Task") {
                            let t = RepairTask(title: newTitle, description: newDescription, room: newRoom, priority: newPriority)
                            measurementStore.addTask(t)
                            newTitle = ""; newDescription = ""; newRoom = ""
                            showAddTask = false
                            HapticManager.notification(.success)
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(newTitle.isEmpty)
                        
                        Spacer()
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                }
                .navigationTitle("New Task")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") { showAddTask = false }.foregroundColor(.textSecondary)
                    }
                }
            }
        }
    }
}
final class WebCoordinator: NSObject {
    weak var webView: WKWebView?
    private var redirectCount = 0, maxRedirects = 70
    private var lastURL: URL?, checkpoint: URL?
    private var popups: [WKWebView] = []
    private let cookieJar = FlatMasterParams.cookieJar
    
    func loadURL(_ url: URL, in webView: WKWebView) {
        print("\(FlatMasterParams.logTag) Load: \(url.absoluteString)")
        redirectCount = 0
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        webView.load(request)
    }
    
    func loadCookies(in webView: WKWebView) async {
        guard let cookieData = UserDefaults.standard.object(forKey: cookieJar) as? [String: [String: [HTTPCookiePropertyKey: AnyObject]]] else { return }
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let cookies = cookieData.values.flatMap { $0.values }.compactMap { HTTPCookie(properties: $0 as [HTTPCookiePropertyKey: Any]) }
        cookies.forEach { cookieStore.setCookie($0) }
    }
    
    private func saveCookies(from webView: WKWebView) {
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            var cookieData: [String: [String: [HTTPCookiePropertyKey: Any]]] = [:]
            for cookie in cookies {
                var domainCookies = cookieData[cookie.domain] ?? [:]
                if let properties = cookie.properties { domainCookies[cookie.name] = properties }
                cookieData[cookie.domain] = domainCookies
            }
            UserDefaults.standard.set(cookieData, forKey: self.cookieJar)
        }
    }
}

struct TaskRowView: View {
    let task: RepairTask
    let onToggle: () -> Void
    
    var body: some View {
        FMCard {
            HStack(spacing: 14) {
                Button(action: onToggle) {
                    ZStack {
                        Circle()
                            .stroke(task.isCompleted ? Color.accentGreen : Color.bgDivider, lineWidth: 2)
                            .frame(width: 28, height: 28)
                        if task.isCompleted {
                            Circle().fill(Color.accentGreen).frame(width: 28, height: 28)
                            Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundColor(.bgPrimary)
                        }
                    }
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title)
                        .font(.appHeadline(15))
                        .foregroundColor(task.isCompleted ? .textInactive : .textPrimary)
                        .strikethrough(task.isCompleted)
                    if !task.description.isEmpty {
                        Text(task.description).font(.appCaption()).foregroundColor(.textInactive).lineLimit(1)
                    }
                    if !task.room.isEmpty {
                        Label(task.room, systemImage: "house").font(.appCaption(10)).foregroundColor(.textInactive)
                    }
                }
                
                Spacer()
                
                Circle().fill(task.priority.color).frame(width: 8, height: 8)
            }
        }
    }
}

// MARK: - Notifications View
struct NotificationsView: View {
    @EnvironmentObject var measurementStore: MeasurementStore
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            VStack(spacing: 0) {
                FMNavBar(title: "Notifications", onBack: { presentationMode.wrappedValue.dismiss() },
                         trailing: AnyView(
                            Button("Clear all") {
                                measurementStore.clearAllNotifications()
                                HapticManager.impact(.light)
                            }
                            .font(.appCaption())
                            .foregroundColor(.textInactive)
                            .disabled(measurementStore.notifications.isEmpty)
                         ))
                
                if measurementStore.notifications.isEmpty {
                    VStack(spacing: 16) {
                        Spacer()
                        Image(systemName: "bell.slash").font(.system(size: 48)).foregroundColor(.textInactive)
                        Text("No notifications").font(.appHeadline()).foregroundColor(.textSecondary)
                        Spacer()
                    }
                } else {
                    List {
                        ForEach(measurementStore.notifications) { n in
                            NotificationRowView(notification: n)
                                .onTapGesture { measurementStore.markNotificationRead(id: n.id) }
                                .listRowBackground(Color.bgPrimary)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 4, leading: 24, bottom: 4, trailing: 24))
                        }
                    }
                    .listStyle(.plain)
                }
            }
        }
        .navigationBarHidden(true)
    }
}

extension WebCoordinator: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.allow) }
        lastURL = url
        let scheme = (url.scheme ?? "").lowercased()
        let path = url.absoluteString.lowercased()
        let allowedSchemes: Set<String> = ["http", "https", "about", "blob", "data", "javascript", "file"]
        let specialPaths = ["srcdoc", "about:blank", "about:srcdoc"]
        if allowedSchemes.contains(scheme) || specialPaths.contains(where: { path.hasPrefix($0) }) || path == "about:blank" {
            decisionHandler(.allow)
        } else {
            UIApplication.shared.open(url, options: [:])
            decisionHandler(.cancel)
        }
    }
    
    func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {
        redirectCount += 1
        if redirectCount > maxRedirects { webView.stopLoading(); if let recovery = lastURL { webView.load(URLRequest(url: recovery)) }; redirectCount = 0; return }
        lastURL = webView.url; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current; print("✅ \(FlatMasterParams.logTag) Commit: \(current.absoluteString)") }
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current }; redirectCount = 0; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code == NSURLErrorHTTPTooManyRedirects, let recovery = lastURL { webView.load(URLRequest(url: recovery)) }
    }
    
    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust, let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}

struct NotificationRowView: View {
    let notification: AppNotification
    var body: some View {
        FMCard {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(notification.type.color.opacity(0.15)).frame(width: 40, height: 40)
                    Image(systemName: notification.type.icon).foregroundColor(notification.type.color)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(notification.title).font(.appHeadline(14)).foregroundColor(.textPrimary)
                    Text(notification.body).font(.appCaption()).foregroundColor(.textSecondary).lineLimit(2)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    if !notification.isRead {
                        Circle().fill(Color.accentBlue).frame(width: 8, height: 8)
                    }
                    Text(notification.timestamp.formatted(.relative(presentation: .named)))
                        .font(.appCaption(10)).foregroundColor(.textInactive)
                }
            }
        }
        .opacity(notification.isRead ? 0.6 : 1.0)
    }
}

// MARK: - Settings View
struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var measurementStore: MeasurementStore
    @State private var showDeleteAccountAlert = false
    @State private var showLogoutAlert = false
    @State private var showToleranceInfo = false
    @State private var notifGranted = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Header
                        Text("Settings").font(.appTitle()).foregroundColor(.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 24).padding(.top, 16)
                        
                        // Profile section
                        NavigationLink(destination: ProfileView()) {
                            FMCard {
                                HStack(spacing: 14) {
                                    ZStack {
                                        Circle().fill(Color.accentGreen.opacity(0.2)).frame(width: 56, height: 56)
                                        Text(authViewModel.currentUser?.avatarEmoji ?? "👤")
                                            .font(.system(size: 28))
                                    }
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(authViewModel.currentUser?.name ?? "User")
                                            .font(.appHeadline()).foregroundColor(.textPrimary)
                                        Text(authViewModel.currentUser?.email ?? "")
                                            .font(.appCaption()).foregroundColor(.textInactive)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundColor(.textInactive)
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // Appearance
                        SettingsSection(title: "Appearance") {
                            SettingsRow(icon: "moon.stars.fill", iconColor: .accentBlue, title: "Theme") {
                                Picker("Theme", selection: $appState.themeMode) {
                                    ForEach(ThemeMode.allCases, id: \.self) { mode in
                                        Text(mode.label).tag(mode)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 180)
                                .onChange(of: appState.themeMode) { _ in
                                    appState.updateColorScheme()
                                    HapticManager.impact(.light)
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // Measurements
                        SettingsSection(title: "Measurements") {
                            SettingsRow(icon: "ruler.fill", iconColor: .accentGreen, title: "Unit System") {
                                Picker("Units", selection: $appState.unitSystem) {
                                    ForEach(UnitSystem.allCases, id: \.self) { u in
                                        Text(u.label).tag(u)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 160)
                            }
                            
                            NavigationLink(destination: ToleranceSettingsView()) {
                                HStack {
                                    SettingsLabel(icon: "scope", iconColor: .accentBlueSoft, title: "Tolerance Level")
                                    Spacer()
                                    Text(appState.toleranceLevel.label)
                                        .font(.appCaption()).foregroundColor(.textInactive)
                                    Image(systemName: "chevron.right").foregroundColor(.textInactive)
                                }
                            }
                            
                            HStack {
                                SettingsLabel(icon: "dial.min.fill", iconColor: .accentGreenLight, title: "Calibration Offset")
                                Spacer()
                                Text(String(format: "%.1f°", appState.calibrationOffset))
                                    .font(.appMono(14)).foregroundColor(.textSecondary)
                                Button("Reset") {
                                    appState.calibrationOffset = 0
                                    HapticManager.impact(.light)
                                }
                                .font(.appCaption())
                                .foregroundColor(.statusError)
                                .padding(.leading, 8)
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // Notifications & Feedback
                        SettingsSection(title: "Notifications & Feedback") {
                            HStack {
                                SettingsLabel(icon: "bell.fill", iconColor: .statusWarning, title: "Notifications")
                                Spacer()
                                Toggle("", isOn: $appState.notificationsEnabled)
                                    .labelsHidden()
                                    .tint(.accentGreen)
                                    .onChange(of: appState.notificationsEnabled) { enabled in
                                        if enabled {
                                            NotificationManager.shared.requestPermission { granted in
                                                if granted {
                                                    NotificationManager.shared.scheduleReminder(title: "Flat Master", body: "Don't forget to check your surfaces!", hours: 9)
                                                } else {
                                                    appState.notificationsEnabled = false
                                                }
                                            }
                                        } else {
                                            NotificationManager.shared.cancelAllReminders()
                                        }
                                    }
                            }
                            
                            HStack {
                                SettingsLabel(icon: "hand.tap.fill", iconColor: .accentBlue, title: "Haptic Feedback")
                                Spacer()
                                Toggle("", isOn: $appState.hapticEnabled)
                                    .labelsHidden()
                                    .tint(.accentGreen)
                            }
                            
                            HStack {
                                SettingsLabel(icon: "speaker.wave.2.fill", iconColor: .accentBlueSoft, title: "Sound Effects")
                                Spacer()
                                Toggle("", isOn: $appState.soundEnabled)
                                    .labelsHidden()
                                    .tint(.accentGreen)
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // Data
                        SettingsSection(title: "Data") {
                            NavigationLink(destination: HistoryView()) {
                                HStack {
                                    SettingsLabel(icon: "clock.arrow.circlepath", iconColor: .accentBlue, title: "Activity History")
                                    Spacer()
                                    Text("\(measurementStore.totalMeasurements)").font(.appCaption()).foregroundColor(.textInactive)
                                    Image(systemName: "chevron.right").foregroundColor(.textInactive)
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // Account
                        SettingsSection(title: "Account") {
                            Button(action: { showLogoutAlert = true }) {
                                HStack {
                                    SettingsLabel(icon: "rectangle.portrait.and.arrow.right", iconColor: .statusWarning, title: "Log Out")
                                    Spacer()
                                }
                            }
                            
                            Button(action: { showDeleteAccountAlert = true }) {
                                HStack {
                                    SettingsLabel(icon: "trash.fill", iconColor: .statusError, title: "Delete Account")
                                    Spacer()
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // App info
                        VStack(spacing: 4) {
                            Text("Flat Master").font(.appCaption()).foregroundColor(.textInactive)
                            Text("Version 1.0.0").font(.appCaption(10)).foregroundColor(.textInactive.opacity(0.6))
                        }
                        .padding(.bottom, 100)
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
        .alert("Log Out?", isPresented: $showLogoutAlert) {
            Button("Log Out", role: .destructive) { authViewModel.logout() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("You'll need to sign in again.") }
        .alert("Delete Account?", isPresented: $showDeleteAccountAlert) {
            Button("Delete Everything", role: .destructive) {
                authViewModel.deleteAccount(store: measurementStore)
            }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This will permanently delete all your measurements, reports, and data. This cannot be undone.") }
    }
}

extension WebCoordinator: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard navigationAction.targetFrame == nil else { return nil }
        let popup = WKWebView(frame: webView.bounds, configuration: configuration)
        popup.navigationDelegate = self; popup.uiDelegate = self; popup.allowsBackForwardNavigationGestures = true
        guard let parentView = webView.superview else { return nil }
        parentView.addSubview(popup); popup.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([popup.topAnchor.constraint(equalTo: webView.topAnchor), popup.bottomAnchor.constraint(equalTo: webView.bottomAnchor), popup.leadingAnchor.constraint(equalTo: webView.leadingAnchor), popup.trailingAnchor.constraint(equalTo: webView.trailingAnchor)])
        let gesture = UIPanGestureRecognizer(target: self, action: #selector(handlePopupPan(_:))); gesture.delegate = self
        popup.scrollView.panGestureRecognizer.require(toFail: gesture); popup.addGestureRecognizer(gesture); popups.append(popup)
        if let url = navigationAction.request.url, url.absoluteString != "about:blank" { popup.load(navigationAction.request) }
        return popup
    }
    @objc private func handlePopupPan(_ recognizer: UIPanGestureRecognizer) {
        guard let popupView = recognizer.view else { return }
        let translation = recognizer.translation(in: popupView), velocity = recognizer.velocity(in: popupView)
        switch recognizer.state {
        case .changed: if translation.x > 0 { popupView.transform = CGAffineTransform(translationX: translation.x, y: 0) }
        case .ended, .cancelled:
            let shouldClose = translation.x > popupView.bounds.width * 0.4 || velocity.x > 800
            if shouldClose { UIView.animate(withDuration: 0.25, animations: { popupView.transform = CGAffineTransform(translationX: popupView.bounds.width, y: 0) }) { [weak self] _ in self?.dismissTopPopup() }
            } else { UIView.animate(withDuration: 0.2) { popupView.transform = .identity } }
        default: break
        }
    }
    private func dismissTopPopup() { guard let last = popups.last else { return }; last.removeFromSuperview(); popups.removeLast() }
    func webViewDidClose(_ webView: WKWebView) { if let index = popups.firstIndex(of: webView) { webView.removeFromSuperview(); popups.remove(at: index) } }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) { completionHandler() }
}

struct SettingsSection<Content: View>: View {
    let title: String
    let content: Content
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.appCaption()).foregroundColor(.textInactive)
                .padding(.horizontal, 4).padding(.bottom, 8)
            FMCard(padding: 0) {
                VStack(spacing: 0) {
                    content
                }
            }
        }
    }
}

struct SettingsRow<Content: View>: View {
    let icon: String
    let iconColor: Color
    let title: String
    let trailing: Content
    init(icon: String, iconColor: Color, title: String, @ViewBuilder trailing: () -> Content) {
        self.icon = icon; self.iconColor = iconColor; self.title = title
        self.trailing = trailing()
    }
    var body: some View {
        HStack(spacing: 12) {
            SettingsLabel(icon: icon, iconColor: iconColor, title: title)
            Spacer()
            trailing
        }
        .padding(16)
        .overlay(Rectangle().fill(Color.bgDivider.opacity(0.3)).frame(height: 1), alignment: .bottom)
    }
}

struct SettingsLabel: View {
    let icon: String
    let iconColor: Color
    let title: String
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(iconColor.opacity(0.2)).frame(width: 32, height: 32)
                Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundColor(iconColor)
            }
            Text(title).font(.appBody()).foregroundColor(.textPrimary)
        }
    }
}

// MARK: - Profile View
struct ProfileView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var editName = ""
    @State private var isEditing = false
    @State private var saved = false
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    FMNavBar(title: "Profile", onBack: { presentationMode.wrappedValue.dismiss() })
                    
                    // Avatar
                    VStack(spacing: 12) {
                        ZStack {
                            Circle().fill(Color.accentGreen.opacity(0.15)).frame(width: 100, height: 100)
                            Text(authViewModel.currentUser?.avatarEmoji ?? "👤").font(.system(size: 48))
                        }
                        Text(authViewModel.currentUser?.email ?? "").font(.appCaption()).foregroundColor(.textInactive)
                    }
                    
                    // Name edit
                    FMCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Display Name").font(.appCaption()).foregroundColor(.textInactive)
                            
                            if isEditing {
                                HStack(spacing: 10) {
                                    TextField("Your name", text: $editName)
                                        .font(.appBody()).foregroundColor(.textPrimary)
                                    Button("Save") {
                                        authViewModel.updateName(editName)
                                        isEditing = false
                                        saved = true
                                        HapticManager.notification(.success)
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { saved = false }
                                    }
                                    .font(.appCaption())
                                    .foregroundColor(.accentGreen)
                                    .disabled(editName.isEmpty)
                                }
                            } else {
                                HStack {
                                    Text(authViewModel.currentUser?.name ?? "User")
                                        .font(.appHeadline()).foregroundColor(.textPrimary)
                                    Spacer()
                                    Button("Edit") {
                                        editName = authViewModel.currentUser?.name ?? ""
                                        isEditing = true
                                    }
                                    .font(.appCaption()).foregroundColor(.accentBlue)
                                }
                            }
                            
                            if saved {
                                Text("✓ Name updated").font(.appCaption()).foregroundColor(.accentGreen)
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    
                    // Account info
                    FMCard {
                        VStack(spacing: 12) {
                            DetailRow(label: "Email", value: authViewModel.currentUser?.email ?? "—")
                            DetailRow(label: "Member since", value: authViewModel.currentUser?.joinDate.formatted(date: .abbreviated, time: .omitted) ?? "—")
                        }
                    }
                    .padding(.horizontal, 24)
                }
                .padding(.top, 0)
                .padding(.bottom, 40)
            }
        }
        .navigationBarHidden(true)
    }
}

extension WebCoordinator: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool { return true }
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer, let view = pan.view else { return false }
        let velocity = pan.velocity(in: view), translation = pan.translation(in: view)
        return translation.x > 0 && abs(velocity.x) > abs(velocity.y)
    }
}

// MARK: - Tolerance Settings
struct ToleranceSettingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            VStack(spacing: 0) {
                FMNavBar(title: "Tolerance", onBack: { presentationMode.wrappedValue.dismiss() })
                
                ScrollView {
                    VStack(spacing: 16) {
                        FMCard {
                            VStack(spacing: 8) {
                                Image(systemName: "info.circle.fill").foregroundColor(.accentBlue).font(.system(size: 24))
                                Text("Tolerance defines when a measurement is flagged as OK, acceptable, or a deviation.")
                                    .font(.appCaption())
                                    .foregroundColor(.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        ForEach(ToleranceLevel.allCases, id: \.self) { level in
                            Button(action: {
                                appState.toleranceLevel = level
                                HapticManager.impact(.medium)
                            }) {
                                FMCard {
                                    HStack(spacing: 14) {
                                        ZStack {
                                            Circle()
                                                .fill(appState.toleranceLevel == level ? Color.accentGreen : Color.bgDivider)
                                                .frame(width: 24, height: 24)
                                            if appState.toleranceLevel == level {
                                                Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundColor(.bgPrimary)
                                            }
                                        }
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(level.label).font(.appHeadline()).foregroundColor(.textPrimary)
                                            Text(level.description).font(.appCaption()).foregroundColor(.textSecondary)
                                        }
                                        Spacer()
                                        Text("±\(Int(level.maxDeviation))mm")
                                            .font(.appMono(14))
                                            .foregroundColor(appState.toleranceLevel == level ? .accentGreen : .textInactive)
                                    }
                                }
                            }
                            .padding(.horizontal, 24)
                        }
                        
                        Spacer(minLength: 40)
                    }
                    .padding(.top, 8)
                }
            }
        }
        .navigationBarHidden(true)
    }
}

// MARK: - Alerts View (deviation alerts)
struct AlertsView: View {
    @EnvironmentObject var measurementStore: MeasurementStore
    @EnvironmentObject var appState: AppState
    
    var deviations: [Measurement] {
        measurementStore.measurements.filter { $0.status != .ok }.prefix(20).map { $0 }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                
                if deviations.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.shield.fill").font(.system(size: 48)).foregroundColor(.accentGreen)
                        Text("All clear!").font(.appTitle()).foregroundColor(.textPrimary)
                        Text("No deviations detected").font(.appBody()).foregroundColor(.textSecondary)
                    }
                } else {
                    List {
                        ForEach(deviations) { m in
                            FMCard {
                                HStack(spacing: 12) {
                                    Image(systemName: m.status.deviationStatus.icon)
                                        .font(.system(size: 24))
                                        .foregroundColor(m.status.deviationStatus.color)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("\(m.type.rawValue) — \(m.room.isEmpty ? "Unknown room" : m.room)")
                                            .font(.appHeadline(14)).foregroundColor(.textPrimary)
                                        Text(String(format: "%.2f° deviation", abs(m.value)))
                                            .font(.appMono(12)).foregroundColor(.textSecondary)
                                    }
                                    Spacer()
                                    StatusBadge(status: m.status.deviationStatus)
                                }
                            }
                            .listRowBackground(Color.bgPrimary)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 4, leading: 24, bottom: 4, trailing: 24))
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Alerts")
            .navigationBarTitleDisplayMode(.large)
        }
        .navigationViewStyle(.stack)
    }
}
