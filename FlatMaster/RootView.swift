import SwiftUI

struct RootView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var showSplash = true
    
    var body: some View {
        Group {
            if showSplash {
                SplashView()
                    .transition(.opacity)
            } else if !appState.hasCompletedOnboarding {
                OnboardingView()
                    .transition(.opacity)
            } else if !authViewModel.isLoggedIn {
                WelcomeView()
                    .transition(.opacity)
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.5), value: showSplash)
        .animation(.easeInOut(duration: 0.4), value: appState.hasCompletedOnboarding)
        .animation(.easeInOut(duration: 0.4), value: authViewModel.isLoggedIn)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) {
                withAnimation { showSplash = false }
            }
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var measurementStore: MeasurementStore
    @State private var selectedTab = 0
    
    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                DashboardView()
                    .tag(0)
                LevelToolView()
                    .tag(1)
                MeasurementsListView()
                    .tag(2)
                ReportsView()
                    .tag(3)
                SettingsView()
                    .tag(4)
            }
            
            FMTabBar(selectedTab: $selectedTab, unreadCount: measurementStore.unreadCount)
        }
        .background(Color.bgPrimary.ignoresSafeArea())
    }
}

struct FMTabBar: View {
    @Binding var selectedTab: Int
    var unreadCount: Int
    
    let tabs: [(icon: String, label: String)] = [
        ("house.fill", "Home"),
        ("level", "Level"),
        ("list.bullet", "Checks"),
        ("doc.text.fill", "Reports"),
        ("gearshape.fill", "Settings")
    ]
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<tabs.count, id: \.self) { i in
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedTab = i
                    }
                    HapticManager.impact(.light)
                }) {
                    VStack(spacing: 4) {
                        ZStack {
                            if selectedTab == i {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.accentGreen.opacity(0.15))
                                    .frame(width: 48, height: 32)
                            }
                            Image(systemName: tabs[i].icon)
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundColor(selectedTab == i ? .accentGreen : .textInactive)
                                .frame(width: 48, height: 32)
                            // Badge for notifications on home
                            if i == 0 && unreadCount > 0 {
                                Text("\(unreadCount)").font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(3)
                                    .background(Circle().fill(Color.statusError))
                                    .offset(x: 12, y: -8)
                            }
                        }
                        Text(tabs[i].label)
                            .font(.appCaption(10))
                            .foregroundColor(selectedTab == i ? .accentGreen : .textInactive)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(
            Color.bgCard
                .overlay(Rectangle().fill(Color.bgDivider.opacity(0.5)).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
