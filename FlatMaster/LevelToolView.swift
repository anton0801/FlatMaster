import SwiftUI

struct LevelToolView: View {
    @StateObject private var motion = MotionManager()
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var measurementStore: MeasurementStore
    @State private var mode: LevelMode = .horizontal
    @State private var showSaveSheet = false
    @State private var showVertical = false
    @State private var showAngle = false
    
    var currentDeviation: Double {
        switch mode {
        case .horizontal: return motion.rollDegrees
        case .vertical: return motion.pitchDegrees
        }
    }
    
    var status: DeviationStatus {
        DeviationStatus.from(deviation: currentDeviation, tolerance: appState.toleranceLevel.maxDeviation)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Text("Level Tool")
                            .font(.appTitle())
                            .foregroundColor(.textPrimary)
                        Spacer()
                        Button(action: { motion.calibrate() }) {
                            Label("Calibrate", systemImage: "target")
                                .font(.appCaption())
                                .foregroundColor(.accentBlue)
                                .padding(.horizontal, 12).padding(.vertical, 6)
                                .background(Capsule().fill(Color.accentBlue.opacity(0.15)))
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    
                    // Mode selector
                    HStack(spacing: 0) {
                        ForEach(LevelMode.allCases, id: \.self) { m in
                            Button(action: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { mode = m }
                                HapticManager.impact(.light)
                            }) {
                                Text(m.label)
                                    .font(.appHeadline(15))
                                    .foregroundColor(mode == m ? .bgPrimary : .textInactive)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(mode == m ? Color.accentGreen : Color.clear)
                                    )
                            }
                        }
                    }
                    .padding(4)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.bgCard))
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    
                    Spacer()
                    
                    // Main Level Display
                    LevelBubbleView(deviation: currentDeviation, status: status, mode: mode)
                    
                    Spacer()
                    
                    // Status indicator
                    VStack(spacing: 12) {
                        HStack(spacing: 8) {
                            Image(systemName: status.icon)
                                .foregroundColor(status.color)
                                .font(.system(size: 20))
                            Text(statusMessage)
                                .font(.appHeadline())
                                .foregroundColor(status.color)
                        }
                        
                        Text(String(format: "Deviation: %.2f°", abs(currentDeviation)))
                            .font(.appMono())
                            .foregroundColor(.textSecondary)
                    }
                    .padding(20)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color.bgCard))
                    .padding(.horizontal, 24)
                    
                    // Action buttons
                    HStack(spacing: 12) {
                        NavigationLink(destination: VerticalCheckView()) {
                            Label("Wall", systemImage: "rectangle.portrait")
                                .font(.appHeadline(14))
                                .foregroundColor(.textPrimary)
                                .frame(maxWidth: .infinity).frame(height: 48)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.bgCard))
                        }
                        
                        Button(action: { showSaveSheet = true; HapticManager.impact(.medium) }) {
                            Label("Save", systemImage: "square.and.arrow.down")
                                .font(.appHeadline(14))
                                .foregroundColor(.bgPrimary)
                                .frame(maxWidth: .infinity).frame(height: 48)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.accentGreen))
                        }
                        
                        NavigationLink(destination: HorizontalCheckView()) {
                            Label("Floor", systemImage: "rectangle")
                                .font(.appHeadline(14))
                                .foregroundColor(.textPrimary)
                                .frame(maxWidth: .infinity).frame(height: 48)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.bgCard))
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    .padding(.bottom, 100)
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
        .onAppear { motion.startUpdates(); motion.calibrationOffset = appState.calibrationOffset }
        .onDisappear { motion.stopUpdates() }
        .sheet(isPresented: $showSaveSheet) {
            MeasurementSaveView(
                type: mode == .horizontal ? .horizontal : .vertical,
                value: currentDeviation,
                status: status,
                onSave: { m in measurementStore.addMeasurement(m) }
            )
        }
    }
    
    var statusMessage: String {
        switch status {
        case .ok: return motion.isLevel ? "Perfectly Level ✓" : "Level"
        case .warning: return "Slight Deviation"
        case .error: return "Not Level!"
        }
    }
}

struct LevelBubbleView: View {
    let deviation: Double
    let status: DeviationStatus
    let mode: LevelMode
    
    // Bubble position: deviation in degrees → pixel offset (clamped)
    var bubbleOffset: CGFloat {
        let maxOffset: CGFloat = 80
        let scale: CGFloat = 8
        return max(-maxOffset, min(maxOffset, CGFloat(deviation) * scale))
    }
    
    @State private var glowPulse = false
    
    var body: some View {
        ZStack {
            // Outer ring with graduation marks
            ZStack {
                Circle()
                    .stroke(Color.bgCard, lineWidth: 4)
                    .frame(width: 280, height: 280)
                
                // Graduation marks
                ForEach(0..<36, id: \.self) { i in
                    let angle = Double(i) * 10
                    Rectangle()
                        .fill(i % 9 == 0 ? Color.accentGreen : Color.bgDivider)
                        .frame(width: i % 9 == 0 ? 2 : 1, height: i % 9 == 0 ? 12 : 6)
                        .offset(y: -130)
                        .rotationEffect(.degrees(angle))
                }
                
                // Center level track
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.bgCard)
                    .frame(width: 200, height: 24)
                
                // Center zone
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.accentGreen.opacity(0.4), lineWidth: 1)
                    .frame(width: 40, height: 24)
                
                // Bubble
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                gradient: Gradient(colors: [status.color.opacity(0.9), status.color]),
                                center: .init(x: 0.35, y: 0.35),
                                startRadius: 0,
                                endRadius: 18
                            )
                        )
                        .frame(width: 36, height: 36)
                        .shadow(color: status.color.opacity(glowPulse ? 0.7 : 0.3), radius: 16, x: 0, y: 0)
                    
                    // Inner highlight
                    Circle()
                        .fill(Color.white.opacity(0.3))
                        .frame(width: 10, height: 10)
                        .offset(x: -5, y: -5)
                }
                .offset(x: mode == .horizontal ? bubbleOffset : 0,
                        y: mode == .vertical ? -bubbleOffset : 0)
                .animation(.spring(response: 0.2, dampingFraction: 0.6), value: bubbleOffset)
            }
            .frame(width: 280, height: 280)
            
            // Degree readout
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Text(String(format: "%.1f°", abs(deviation)))
                        .font(.appMono(14))
                        .foregroundColor(.textInactive)
                        .padding(8)
                }
            }
            .frame(width: 280, height: 280)
        }
        .onAppear { withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) { glowPulse = true } }
    }
}

enum LevelMode: String, CaseIterable {
    case horizontal, vertical
    var label: String { rawValue.capitalized }
}
