import Network
import SwiftUI
import Combine

struct SplashView: View {
    
    @State private var tiltX: Double = 0  // pitch
    @State private var tiltY: Double = 0  // roll
    
    // Target tilt (where plane is trying to get to / perturbed to)
    @State private var targetTiltX: Double = 0
    @State private var targetTiltY: Double = 0
    
    // Bubble physics (position on plane surface, normalized -1...1)
    @State private var bubbleX: Double = 0
    @State private var bubbleY: Double = 0
    @State private var bubbleVX: Double = 0
    @State private var bubbleVY: Double = 0
    
    // UI state
    @State private var titleVisible = false
    @State private var subtitleVisible = false
    @State private var hudVisible = false
    @State private var networkMonitor = NWPathMonitor()
    @State private var cancellables = Set<AnyCancellable>()
    @State private var lockFlash: Double = 0
    @State private var progressValue: Double = 0
    @State private var ambientPhase: Double = 0
    
    // Cycle control
    @State private var cycleCount = 0
    @State private var phase: AnimPhase = .perturb
    
    // Timing
    private let startTime = Date()
    
    enum AnimPhase {
        case perturb       // plane tilts to new angle
        case seeking       // plane searches for level
        case locked        // at rest
        case drifting      // slow drift into next cycle
    }
    
    @StateObject private var viewModel: FlatMasterViewModel
    
    init() {
        let store = FlatMasterStore(factory: FlatMasterFactory.shared)
        _viewModel = StateObject(wrappedValue: FlatMasterViewModel(store: store))
    }
    
    var body: some View {
        NavigationView {
            TimelineView(.animation(minimumInterval: 1.0/60.0)) { timeline in
                let now = timeline.date.timeIntervalSince(startTime)
                
                ZStack {
                    // Deep background
                    backgroundLayer
                    
                    // Ambient floating glows
                    ambientLayer(time: now)
                    
                    // The plane (immersive, fills screen)
                    planeLayer
                    
                    // Bubble on the plane surface
                    bubbleLayer
                    
                    NavigationLink(
                        destination: FlatMasterWebView().navigationBarHidden(true),
                        isActive: $viewModel.navigateToWeb
                    ) { EmptyView() }
                    
                    NavigationLink(
                        destination: RootView().navigationBarBackButtonHidden(true),
                        isActive: $viewModel.navigateToMain
                    ) { EmptyView() }
                    
                    // Lock flash overlay
                    Color.accentGreen
                        .opacity(lockFlash * 0.15)
                        .ignoresSafeArea()
                        .blendMode(.screen)
                        .allowsHitTesting(false)
                    
                    // HUD overlay
                    hudOverlay
                    
                    // Title + subtitle
                    titleOverlay
                    
                    // Progress bar at bottom
                    progressBarOverlay
                }
                .onAppear {
                    startAnimationLoop()
                    startProgressLoop()
                    startAmbientLoop()
                }
            }
            .fullScreenCover(isPresented: $viewModel.showPermissionPrompt) {
                FlatMasterPermissionView(viewModel: viewModel)
            }
            .fullScreenCover(isPresented: $viewModel.showOfflineView) {
                OfflineView()
            }
            .onAppear {
                setupStreams()
                setupNetworkMonitoring()
                viewModel.bootUp()
            }
            .onDisappear {
                needToRecycler = false
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    // MARK: - Background
    
    private var backgroundLayer: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            // Subtle radial vignette
            RadialGradient(
                colors: [Color.accentGreen.opacity(0.08), Color.clear],
                center: .center,
                startRadius: 0,
                endRadius: 400
            )
            .ignoresSafeArea()
            .blendMode(.screen)
        }
    }
    
    private func setupStreams() {
        NotificationCenter.default.publisher(for: Notification.Name("ConversionDataReceived"))
            .compactMap { $0.userInfo?["conversionData"] as? [String: Any] }
            .sink { data in
                viewModel.receiveAttribution(data)
            }
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: Notification.Name("deeplink_values"))
            .compactMap { $0.userInfo?["deeplinksData"] as? [String: Any] }
            .sink { data in
                viewModel.receiveDeeplinks(data)
            }
            .store(in: &cancellables)
    }
    
    private func setupNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { path in
            Task { @MainActor in
                viewModel.networkChanged(path.status == .satisfied)
            }
        }
        networkMonitor.start(queue: .global(qos: .background))
    }
    
    private func ambientLayer(time: TimeInterval) -> some View {
        ZStack {
            // Two slow-drifting glow blobs
            Circle()
                .fill(Color.accentGreen.opacity(0.12))
                .frame(width: 280, height: 280)
                .blur(radius: 80)
                .offset(
                    x: CGFloat(sin(time * 0.3) * 80),
                    y: CGFloat(cos(time * 0.25) * 120) - 200
                )
            
            Circle()
                .fill(Color.accentBlue.opacity(0.08))
                .frame(width: 320, height: 320)
                .blur(radius: 90)
                .offset(
                    x: CGFloat(cos(time * 0.2) * 100),
                    y: CGFloat(sin(time * 0.35) * 100) + 250
                )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
    
    // MARK: - Plane (immersive 3D grid)
    
    private var planeLayer: some View {
        GeometryReader { geo in
            ZStack {
                // Plane consists of several depth-stacked layers
                // to simulate thickness and dimensionality
                
                // Shadow/base layer
                planeGrid(
                    strokeColor: Color.accentGreen.opacity(0.15),
                    lineWidth: 1.0,
                    spacing: 40
                )
                .rotation3DEffect(
                    .degrees(tiltX),
                    axis: (x: 1, y: 0, z: 0),
                    perspective: 0.8
                )
                .rotation3DEffect(
                    .degrees(tiltY),
                    axis: (x: 0, y: 1, z: 0),
                    perspective: 0.8
                )
                .rotation3DEffect(.degrees(60), axis: (x: 1, y: 0, z: 0), perspective: 0.8)
                
                // Main grid
                planeGrid(
                    strokeColor: Color.accentGreen.opacity(0.55),
                    lineWidth: 1.2,
                    spacing: 40
                )
                .rotation3DEffect(
                    .degrees(tiltX),
                    axis: (x: 1, y: 0, z: 0),
                    perspective: 0.8
                )
                .rotation3DEffect(
                    .degrees(tiltY),
                    axis: (x: 0, y: 1, z: 0),
                    perspective: 0.8
                )
                .rotation3DEffect(.degrees(60), axis: (x: 1, y: 0, z: 0), perspective: 0.8)
                
                // Highlight grid (denser, brighter on top)
                planeGrid(
                    strokeColor: Color.accentGreenLight.opacity(0.4),
                    lineWidth: 0.6,
                    spacing: 20
                )
                .rotation3DEffect(
                    .degrees(tiltX),
                    axis: (x: 1, y: 0, z: 0),
                    perspective: 0.8
                )
                .rotation3DEffect(
                    .degrees(tiltY),
                    axis: (x: 0, y: 1, z: 0),
                    perspective: 0.8
                )
                .rotation3DEffect(.degrees(60), axis: (x: 1, y: 0, z: 0), perspective: 0.8)
                .blur(radius: 0.5)
                
                // Horizon line (glowing when near level)
                Rectangle()
                    .fill(Color.accentGreen)
                    .frame(height: 2)
                    .shadow(color: Color.glowGreen, radius: 8)
                    .shadow(color: Color.glowGreen, radius: 16)
                    .opacity(levelness)
                    .frame(width: geo.size.width)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
    
    private func planeGrid(strokeColor: Color, lineWidth: CGFloat, spacing: CGFloat) -> some View {
        Canvas { context, size in
            let midX = size.width / 2
            let midY = size.height / 2
            let extent: CGFloat = max(size.width, size.height) * 1.6
            
            // Vertical lines
            var x: CGFloat = midX - extent
            while x <= midX + extent {
                var path = Path()
                path.move(to: CGPoint(x: x, y: midY - extent))
                path.addLine(to: CGPoint(x: x, y: midY + extent))
                context.stroke(path, with: .color(strokeColor), lineWidth: lineWidth)
                x += spacing
            }
            
            // Horizontal lines
            var y: CGFloat = midY - extent
            while y <= midY + extent {
                var path = Path()
                path.move(to: CGPoint(x: midX - extent, y: y))
                path.addLine(to: CGPoint(x: midX + extent, y: y))
                context.stroke(path, with: .color(strokeColor), lineWidth: lineWidth)
                y += spacing
            }
        }
    }
    
    // MARK: - Bubble
    
    private var bubbleLayer: some View {
        
        GeometryReader { geo in
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let maxOffset: CGFloat = 110
            let px = center.x + CGFloat(bubbleX) * maxOffset
            let py = center.y + CGFloat(bubbleY) * maxOffset
            
            ZStack {
                Text("🏠")
                    .font(.system(size: 92))
//                // Outer halo
//                Circle()
//                    .fill(Color.accentGreen.opacity(0.2))
//                    .frame(width: 90, height: 90)
//                    .blur(radius: 12)
//                
//                // Main bubble
//                Circle()
//                    .fill(
//                        RadialGradient(
//                            colors: [
//                                Color.accentGreenLight,
//                                Color.accentGreen,
//                                Color.accentGreen.opacity(0.8)
//                            ],
//                            center: UnitPoint(x: 0.35, y: 0.3),
//                            startRadius: 2,
//                            endRadius: 22
//                        )
//                    )
//                    .frame(width: 44, height: 44)
//                    .overlay(
//                        Circle()
//                            .stroke(Color.accentGreenLight.opacity(0.9), lineWidth: 1)
//                    )
//                    .shadow(color: Color.glowGreen, radius: 20)
//                    .shadow(color: Color.glowGreen.opacity(0.5), radius: 30)
//                
//                // Specular highlight
//                Circle()
//                    .fill(Color.white.opacity(0.5))
//                    .frame(width: 10, height: 10)
//                    .offset(x: -8, y: -8)
//                    .blur(radius: 2)
            }
            .position(x: px, y: py)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
    
    // MARK: - HUD
    
    private var hudOverlay: some View {
        VStack {
            HStack(alignment: .top) {
                // Top-left: X axis
                VStack(alignment: .leading, spacing: 4) {
                    Text("X-AXIS")
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .foregroundColor(.textInactive)
                        .tracking(2)
                    Text(formatAngle(tiltY))
                        .font(.system(size: 22, weight: .light, design: .monospaced))
                        .foregroundColor(nearZero(tiltY) ? .accentGreen : .textPrimary)
                        .contentTransition(.numericText())
                }
                
                Spacer()
                
                // Top-right: Y axis
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Y-AXIS")
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .foregroundColor(.textInactive)
                        .tracking(2)
                    Text(formatAngle(tiltX))
                        .font(.system(size: 22, weight: .light, design: .monospaced))
                        .foregroundColor(nearZero(tiltX) ? .accentGreen : .textPrimary)
                        .contentTransition(.numericText())
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 60)
            .opacity(hudVisible ? 1 : 0)
            
            Spacer()
        }
    }
    
    // MARK: - Title
    
    private var titleOverlay: some View {
        VStack {
            Spacer()
            
            VStack(spacing: 10) {
                Text("Flat Master")
                    .font(.appDisplay(46))
                    .foregroundColor(.textPrimary)
                    .shadow(color: Color.black.opacity(0.4), radius: 8)
                    .opacity(titleVisible ? 1 : 0)
                    .offset(y: titleVisible ? 0 : 16)
                
                Text("Check your surfaces precisely")
                    .font(.appBody())
                    .foregroundColor(.textInactive)
                    .shadow(color: Color.black.opacity(0.3), radius: 4)
                    .opacity(subtitleVisible ? 1 : 0)
                    .offset(y: subtitleVisible ? 0 : 8)
            }
            
            Spacer()
                .frame(height: 140)
        }
    }
    
    // MARK: - Progress bar
    
    private var progressBarOverlay: some View {
        VStack {
            Spacer()
            
            ZStack(alignment: .leading) {
                // Track
                Capsule()
                    .fill(Color.bgDivider.opacity(0.4))
                    .frame(height: 2)
                
                // Fill
                GeometryReader { geo in
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color.accentGreen, Color.accentGreenLight],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * CGFloat(progressValue), height: 2)
                        .shadow(color: Color.glowGreen, radius: 4)
                }
                .frame(height: 2)
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 50)
        }
    }
    
    // MARK: - Computed
    
    /// 0 = fully tilted, 1 = perfectly level
    private var levelness: Double {
        let mag = sqrt(tiltX * tiltX + tiltY * tiltY)
        return max(0, 1 - mag / 15.0)
    }
    
    private func nearZero(_ v: Double) -> Bool {
        abs(v) < 0.3
    }
    
    private func formatAngle(_ v: Double) -> String {
        let sign = v >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.1f", v))°"
    }
    
    // MARK: - Animation loops
    
    private func startAnimationLoop() {
        runCycle()
    }
    
    private func runCycle() {
        guard needToRecycler else { return }
        
        // Randomize next perturbation direction so cycles don't feel repetitive
        let angle = Double.random(in: 0..<(2 * .pi))
        let magnitude = Double.random(in: 8...14)
        targetTiltX = cos(angle) * magnitude
        targetTiltY = sin(angle) * magnitude
        
        // Phase 1: Perturbation (0.0 - 1.2s) — plane tilts to new angle
        withAnimation(.easeInOut(duration: 1.0)) {
            tiltX = targetTiltX
            tiltY = targetTiltY
        }
        
        // HUD + bubble physics kick in
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if !hudVisible {
                withAnimation(.easeOut(duration: 0.6)) {
                    hudVisible = true
                }
            }
        }
        
        // Simulate bubble rolling to low point during tilt
        animateBubbleToLowPoint(duration: 1.0)
        
        // Phase 2: Seeking balance (1.2 - 3.5s) — with gentle overshoot
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation(.interpolatingSpring(stiffness: 30, damping: 6)) {
                tiltX = 0
                tiltY = 0
            }
            animateBubbleToCenter(duration: 2.3)
        }
        
        // Phase 3: Lock (3.5 - 4.5s) — flash + first-cycle title reveal
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.6) {
            // Lock flash
            withAnimation(.easeOut(duration: 0.15)) {
                lockFlash = 1.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.easeOut(duration: 0.6)) {
                    lockFlash = 0
                }
            }
            
            // First cycle only: reveal title
            if cycleCount == 0 {
                withAnimation(.spring(response: 0.7, dampingFraction: 0.75)) {
                    titleVisible = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                        subtitleVisible = true
                    }
                }
            }
        }
        
        // Phase 4: Drift + next cycle (4.5 - 6.0s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.8) {
            // Gentle drift — no snap, flows into next perturbation
            let driftAngle = Double.random(in: 0..<(2 * .pi))
            withAnimation(.easeInOut(duration: 1.2)) {
                tiltX = cos(driftAngle) * 2.5
                tiltY = sin(driftAngle) * 2.5
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
            cycleCount += 1
            runCycle()
        }
    }
    
    @State private var needToRecycler = true
    
    /// Bubble rolls toward the "low" side of the plane based on tilt direction
    private func animateBubbleToLowPoint(duration: Double) {
        // Gravity projects onto plane: negative tiltY pushes bubble right, etc.
        let targetX = -tiltY / 12.0  // normalized -1...1 range
        let targetY = tiltX / 12.0
        let clampedX = max(-0.9, min(0.9, targetX))
        let clampedY = max(-0.9, min(0.9, targetY))
        
        withAnimation(.easeIn(duration: duration * 0.7)) {
            bubbleX = clampedX
            bubbleY = clampedY
        }
        // Small settle wobble at edge
        DispatchQueue.main.asyncAfter(deadline: .now() + duration * 0.7) {
            withAnimation(.interpolatingSpring(stiffness: 80, damping: 5)) {
                bubbleX = clampedX * 0.95
                bubbleY = clampedY * 0.95
            }
        }
    }
    
    private func animateBubbleToCenter(duration: Double) {
        // Bubble follows plane back to level with slight lag + overshoot
        withAnimation(.interpolatingSpring(stiffness: 25, damping: 7).delay(0.1)) {
            bubbleX = 0
            bubbleY = 0
        }
    }
    
    private func startProgressLoop() {
        withAnimation(.linear(duration: 15.0).repeatForever(autoreverses: false)) {
            progressValue = 1.0
        }
    }
    
    private func startAmbientLoop() {
        withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
            ambientPhase = 2 * .pi
        }
    }
}

#if DEBUG
struct SplashView_Previews: PreviewProvider {
    static var previews: some View {
        OfflineView()
    }
}
#endif

struct FlatMasterPermissionView: View {
    let viewModel: FlatMasterViewModel
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                Image("n")
                    .resizable().scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea().opacity(0.9)
                
                if geometry.size.width < geometry.size.height {
                    VStack(spacing: 12) {
                        Spacer()
                        titleText
                            .multilineTextAlignment(.center)
                        subtitleText
                            .multilineTextAlignment(.center)
                        actionButtons
                    }
                    .padding(.bottom, 24)
                } else {
                    HStack {
                        Spacer()
                        VStack(alignment: .leading, spacing: 12) {
                            Spacer()
                            titleText
                            subtitleText
                        }
                        Spacer()
                        VStack {
                            Spacer()
                            actionButtons
                        }
                        Spacer()
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
    }
    
    private var titleText: some View {
        Text("ALLOW NOTIFICATIONS ABOUT\nBONUSES AND PROMOS")
            .font(.system(size: 24, weight: .black, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 12)
    }
    
    private var subtitleText: some View {
        Text("Stay Tuned With Best Offers From\nOur Casino")
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .foregroundColor(.white.opacity(0.7))
            .padding(.horizontal, 12)
    }
    
    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                viewModel.grantPermission()
                print("grantPermission")
            } label: {
                Image("nb")
                    .resizable()
                    .frame(width: 300, height: 55)
            }
            
            Button {
                viewModel.postponePermission()
            } label: {
                Image("nb2")
                    .resizable()
                    .frame(width: 280, height: 40)
            }
        }
        .padding(.horizontal, 12)
    }
}

struct OfflineView: View {
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                Image("offline")
                    .resizable().scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea()
                    .blur(radius: 8)
                    .opacity(0.8)
                
                Image("offlinea")
                    .resizable()
                    .frame(width: 250, height: 220)
            }
        }
        .ignoresSafeArea()
    }
}
