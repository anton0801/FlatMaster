import SwiftUI

struct VerticalCheckView: View {
    @StateObject private var motion = MotionManager()
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var measurementStore: MeasurementStore
    @State private var showSaveSheet = false
    @Environment(\.presentationMode) var presentationMode
    
    var deviation: Double { motion.pitchDegrees - 90 }
    var status: DeviationStatus { DeviationStatus.from(deviation: deviation, tolerance: appState.toleranceLevel.maxDeviation) }
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            VStack(spacing: 24) {
                FMNavBar(title: "Wall Check", onBack: { presentationMode.wrappedValue.dismiss() })
                
                // Instructions
                FMCard {
                    HStack(spacing: 12) {
                        Image(systemName: "info.circle.fill").foregroundColor(.accentBlue)
                        Text("Hold phone flat against the wall with the screen facing you")
                            .font(.appCaption())
                            .foregroundColor(.textSecondary)
                    }
                }
                .padding(.horizontal, 24)
                
                Spacer()
                
                // Vertical level display
                ZStack {
                    // Track
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.bgCard)
                        .frame(width: 60, height: 300)
                    
                    // Center indicator
                    Rectangle()
                        .fill(Color.accentGreen.opacity(0.3))
                        .frame(width: 60, height: 40)
                    
                    // Graduations
                    ForEach(-5...5, id: \.self) { i in
                        HStack {
                            Rectangle()
                                .fill(i == 0 ? Color.accentGreen : Color.bgDivider)
                                .frame(width: i == 0 ? 30 : 16, height: i == 0 ? 2 : 1)
                            Spacer()
                        }
                        .frame(width: 60)
                        .offset(y: CGFloat(i) * 26)
                    }
                    
                    // Bubble
                    let offset = max(-110.0, min(110.0, deviation * 20))
                    Circle()
                        .fill(
                            RadialGradient(colors: [status.color.opacity(0.9), status.color], center: .init(x: 0.35, y: 0.35), startRadius: 0, endRadius: 18)
                        )
                        .frame(width: 36, height: 36)
                        .shadow(color: status.color.opacity(0.5), radius: 12)
                        .offset(y: CGFloat(offset))
                        .animation(.spring(response: 0.2, dampingFraction: 0.6), value: offset)
                }
                
                Spacer()
                
                // Result
                VStack(spacing: 16) {
                    DeviationReadout(label: "Wall deviation", value: deviation, status: status)
                    
                    HStack(spacing: 12) {
                        Button("Calibrate") { motion.calibrate(); HapticManager.impact(.light) }
                            .buttonStyle(SecondaryButtonStyle())
                        Button("Save Result") { showSaveSheet = true; HapticManager.impact(.medium) }
                            .buttonStyle(PrimaryButtonStyle())
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .navigationBarHidden(true)
        .onAppear { motion.startUpdates() }
        .onDisappear { motion.stopUpdates() }
        .sheet(isPresented: $showSaveSheet) {
            MeasurementSaveView(type: .vertical, value: deviation, status: status) { m in
                measurementStore.addMeasurement(m)
            }
        }
    }
}

struct HorizontalCheckView: View {
    @StateObject private var motion = MotionManager()
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var measurementStore: MeasurementStore
    @State private var showSaveSheet = false
    @Environment(\.presentationMode) var presentationMode
    
    var deviation: Double { motion.rollDegrees }
    var status: DeviationStatus { DeviationStatus.from(deviation: deviation, tolerance: appState.toleranceLevel.maxDeviation) }
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            VStack(spacing: 24) {
                FMNavBar(title: "Floor Check", onBack: { presentationMode.wrappedValue.dismiss() })
                
                FMCard {
                    HStack(spacing: 12) {
                        Image(systemName: "info.circle.fill").foregroundColor(.accentBlue)
                        Text("Place phone flat on the floor or surface to measure horizontal deviation")
                            .font(.appCaption())
                            .foregroundColor(.textSecondary)
                    }
                }
                .padding(.horizontal, 24)
                
                Spacer()
                
                // Circular level
                LevelBubbleView(deviation: deviation, status: status, mode: .horizontal)
                
                Spacer()
                
                VStack(spacing: 16) {
                    DeviationReadout(label: "Floor deviation", value: deviation, status: status)
                    
                    HStack(spacing: 12) {
                        Button("Calibrate") { motion.calibrate(); HapticManager.impact(.light) }
                            .buttonStyle(SecondaryButtonStyle())
                        Button("Save Result") { showSaveSheet = true; HapticManager.impact(.medium) }
                            .buttonStyle(PrimaryButtonStyle())
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .navigationBarHidden(true)
        .onAppear { motion.startUpdates() }
        .onDisappear { motion.stopUpdates() }
        .sheet(isPresented: $showSaveSheet) {
            MeasurementSaveView(type: .horizontal, value: deviation, status: status) { m in
                measurementStore.addMeasurement(m)
            }
        }
    }
}

// MARK: - Reusable components
struct DeviationReadout: View {
    let label: String
    let value: Double
    let status: DeviationStatus
    
    var body: some View {
        FMCard {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(label).font(.appCaption()).foregroundColor(.textInactive)
                    Text(String(format: "%.2f°", abs(value)))
                        .font(.appDisplay(32))
                        .foregroundColor(.textPrimary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 6) {
                    StatusBadge(status: status)
                    Text(value >= 0 ? "Right tilt" : "Left tilt")
                        .font(.appCaption())
                        .foregroundColor(.textInactive)
                }
            }
        }
    }
}

struct FMNavBar: View {
    let title: String
    var onBack: (() -> Void)? = nil
    var trailing: AnyView? = nil
    
    var body: some View {
        HStack {
            if let onBack = onBack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.textPrimary)
                        .padding(10)
                        .background(Circle().fill(Color.bgCard))
                }
            }
            
            Text(title)
                .font(.appTitle(24))
                .foregroundColor(.textPrimary)
            
            Spacer()
            
            if let trailing = trailing {
                trailing
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
    }
}
