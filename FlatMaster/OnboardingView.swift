import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    @State private var currentPage = 0
    @State private var dragOffset: CGFloat = 0
    
    let pages = OnboardingPage.all
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Skip button
                HStack {
                    Spacer()
                    Button("Skip") {
                        finishOnboarding()
                    }
                    .font(.appBody())
                    .foregroundColor(.textInactive)
                    .padding()
                }
                
                // Pages
                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { i in
                        OnboardingPageView(page: pages[i])
                            .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: currentPage)
                
                // Bottom controls
                VStack(spacing: 24) {
                    // Dots
                    HStack(spacing: 8) {
                        ForEach(0..<pages.count, id: \.self) { i in
                            Capsule()
                                .fill(i == currentPage ? Color.accentGreen : Color.bgDivider)
                                .frame(width: i == currentPage ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentPage)
                        }
                    }
                    
                    // Buttons
                    HStack(spacing: 12) {
                        if currentPage > 0 {
                            Button("Back") {
                                withAnimation { currentPage -= 1 }
                                HapticManager.impact(.light)
                            }
                            .buttonStyle(SecondaryButtonStyle())
                            .frame(width: 100)
                        }
                        
                        Button(currentPage == pages.count - 1 ? "Get Started" : "Next") {
                            if currentPage == pages.count - 1 {
                                finishOnboarding()
                            } else {
                                withAnimation { currentPage += 1 }
                            }
                            HapticManager.impact(.medium)
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
    }
    
    private func finishOnboarding() {
        withAnimation {
            appState.hasCompletedOnboarding = true
        }
    }
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    @State private var appeared = false
    @State private var interacted = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            // Illustration
            ZStack {
                Circle()
                    .fill(page.color.opacity(0.1))
                    .frame(width: 220, height: 220)
                Circle()
                    .stroke(page.color.opacity(0.2), lineWidth: 1)
                    .frame(width: 220, height: 220)
                    .scaleEffect(appeared ? 1.1 : 1.0)
                    .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: appeared)
                
                page.illustration
                    .scaleEffect(appeared ? 1.0 : 0.7)
                    .animation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.2), value: appeared)
            }
            .scaleEffect(interacted ? 1.05 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.5), value: interacted)
            .onTapGesture {
                withAnimation { interacted = true }
                HapticManager.impact(.light)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    interacted = false
                }
            }
            
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.appTitle(28))
                    .foregroundColor(.textPrimary)
                    .multilineTextAlignment(.center)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
                    .animation(.easeOut(duration: 0.4).delay(0.3), value: appeared)
                
                Text(page.description)
                    .font(.appBody())
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .padding(.horizontal, 20)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
                    .animation(.easeOut(duration: 0.4).delay(0.45), value: appeared)
            }
            
            Spacer()
        }
        .padding(.horizontal, 24)
        .onAppear { appeared = true }
        .onDisappear { appeared = false }
    }
}

struct OnboardingPage {
    let title: String
    let description: String
    let color: Color
    let illustration: AnyView
    
    static var all: [OnboardingPage] = [
        OnboardingPage(
            title: "Check wall alignment",
            description: "Use your phone as a precision level tool. Detect even tiny deviations in walls, floors, and ceilings instantly.",
            color: .accentGreen,
            illustration: AnyView(
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.accentGreen, lineWidth: 3)
                        .frame(width: 80, height: 120)
                    Rectangle().fill(Color.accentGreen.opacity(0.3)).frame(width: 3, height: 120)
                    Image(systemName: "level").font(.system(size: 40, weight: .bold)).foregroundColor(.accentGreen)
                }
            )
        ),
        OnboardingPage(
            title: "Measure angles",
            description: "Instantly measure room corners and wall angles. Catch misaligned tiles, crooked frames, and uneven joins.",
            color: .accentBlue,
            illustration: AnyView(
                ZStack {
                    Path { p in
                        p.move(to: CGPoint(x: 60, y: 80))
                        p.addLine(to: CGPoint(x: -60, y: 80))
                        p.move(to: CGPoint(x: 60, y: 80))
                        p.addLine(to: CGPoint(x: 30, y: -50))
                    }
                    .stroke(Color.accentBlue, lineWidth: 3)
                    
                    Text("90°").font(.appDisplay(28)).foregroundColor(.accentBlue).offset(y: -20)
                    
                    Path { p in
                        p.move(to: CGPoint(x: 60, y: 80))
                        p.addQuadCurve(to: CGPoint(x: 30, y: 80), control: CGPoint(x: 45, y: 60))
                    }
                    .stroke(Color.accentBlueSoft, lineWidth: 2)
                }
            )
        ),
        OnboardingPage(
            title: "Avoid repair mistakes",
            description: "Save measurements, generate reports, and track deviations room by room. Fix it right the first time.",
            color: .accentGreenLight,
            illustration: AnyView(
                ZStack {
                    ForEach(0..<3) { row in
                        ForEach(0..<3) { col in
                            RoundedRectangle(cornerRadius: 4)
                                .fill(row == 1 && col == 1 ? Color.statusError.opacity(0.3) : Color.accentGreen.opacity(0.1))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .stroke(row == 1 && col == 1 ? Color.statusError : Color.accentGreen.opacity(0.3), lineWidth: 1)
                                )
                                .frame(width: 36, height: 36)
                                .offset(x: CGFloat(col - 1) * 44, y: CGFloat(row - 1) * 44)
                        }
                    }
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.statusError)
                }
            )
        )
    ]
}
