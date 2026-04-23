import SwiftUI

struct AngleToolView: View {
    @StateObject private var motion = MotionManager()
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var measurementStore: MeasurementStore
    @State private var lockedAngle: Double? = nil
    @State private var showResult = false
    @State private var showSaveSheet = false
    @Environment(\.presentationMode) var presentationMode
    
    var currentAngle: Double {
        let raw = motion.pitch * 180 / .pi
        return max(0, min(180, abs(raw) + 90))
    }
    
    var angleDeviation: Double { abs(currentAngle - 90) }
    var status: DeviationStatus { DeviationStatus.from(deviation: angleDeviation, tolerance: appState.toleranceLevel.maxDeviation) }
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            VStack(spacing: 24) {
                FMNavBar(title: "Angle Tool", onBack: { presentationMode.wrappedValue.dismiss() })
                
                FMCard {
                    HStack(spacing: 12) {
                        Image(systemName: "info.circle.fill").foregroundColor(.accentBlue)
                        Text("Hold phone in the corner between two surfaces to measure the angle")
                            .font(.appCaption())
                            .foregroundColor(.textSecondary)
                    }
                }
                .padding(.horizontal, 24)
                
                Spacer()
                
                // Angle visualizer
                AngleDisplayView(angle: lockedAngle ?? currentAngle, status: status)
                
                Spacer()
                
                // Readout
                FMCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Current Angle").font(.appCaption()).foregroundColor(.textInactive)
                            Text(String(format: "%.1f°", lockedAngle ?? currentAngle))
                                .font(.appDisplay(36))
                                .foregroundColor(.textPrimary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 6) {
                            StatusBadge(status: status)
                            Text(angleLabel(lockedAngle ?? currentAngle))
                                .font(.appCaption())
                                .foregroundColor(.textInactive)
                        }
                    }
                }
                .padding(.horizontal, 24)
                
                // Action buttons
                HStack(spacing: 12) {
                    Button(lockedAngle == nil ? "Lock Angle" : "Unlock") {
                        if lockedAngle == nil {
                            lockedAngle = currentAngle
                            HapticManager.notification(.success)
                        } else {
                            lockedAngle = nil
                            HapticManager.impact(.light)
                        }
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    
                    Button("Save Result") {
                        showSaveSheet = true
                        HapticManager.impact(.medium)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .navigationBarHidden(true)
        .onAppear { motion.startUpdates() }
        .onDisappear { motion.stopUpdates() }
        .sheet(isPresented: $showSaveSheet) {
            AngleResultView(angle: lockedAngle ?? currentAngle, status: status, onSave: { m in
                measurementStore.addMeasurement(m)
            })
        }
    }
    
    func angleLabel(_ angle: Double) -> String {
        if abs(angle - 90) < 2 { return "Right angle" }
        if abs(angle - 45) < 2 { return "45° angle" }
        if abs(angle - 180) < 2 { return "Flat" }
        return angle < 90 ? "Acute" : "Obtuse"
    }
}

struct AngleDisplayView: View {
    let angle: Double
    let status: DeviationStatus
    
    var arm1Angle: Double { -(angle / 2) }
    var arm2Angle: Double { angle / 2 }
    
    var body: some View {
        ZStack {
            // Background arc
            Circle()
                .trim(from: 0, to: CGFloat(angle / 360))
                .stroke(status.color.opacity(0.15), lineWidth: 60)
                .frame(width: 200, height: 200)
                .rotationEffect(.degrees(-90 - angle/2))
            
            // Angle arc
            Path { path in
                path.addArc(center: CGPoint(x: 110, y: 110), radius: 60,
                            startAngle: .degrees(-90 + arm1Angle),
                            endAngle: .degrees(-90 + arm2Angle), clockwise: false)
            }
            .stroke(status.color, lineWidth: 3)
            .frame(width: 220, height: 220)
            
            // Arm 1
            Rectangle()
                .fill(Color.accentBlue)
                .frame(width: 100, height: 3)
                .cornerRadius(2)
                .offset(x: 50)
                .rotationEffect(.degrees(arm1Angle))
            
            // Arm 2
            Rectangle()
                .fill(Color.accentBlue)
                .frame(width: 100, height: 3)
                .cornerRadius(2)
                .offset(x: 50)
                .rotationEffect(.degrees(arm2Angle))
            
            // Center dot
            Circle()
                .fill(status.color)
                .frame(width: 16, height: 16)
                .shadow(color: status.color.opacity(0.6), radius: 8)
            
            // Degree label
            Text(String(format: "%.0f°", angle))
                .font(.appMono(18))
                .foregroundColor(status.color)
                .offset(y: -80)
        }
        .frame(width: 220, height: 220)
    }
}

struct AngleResultView: View {
    let angle: Double
    let status: DeviationStatus
    let onSave: (Measurement) -> Void
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var measurementStore: MeasurementStore
    @State private var room = ""
    @State private var surface = ""
    @State private var notes = ""
    @State private var saved = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Big result display
                        FMCard {
                            VStack(spacing: 16) {
                                AngleDisplayView(angle: angle, status: status)
                                
                                HStack(spacing: 24) {
                                    VStack(spacing: 4) {
                                        Text("Angle").font(.appCaption()).foregroundColor(.textInactive)
                                        Text(String(format: "%.1f°", angle)).font(.appDisplay(28)).foregroundColor(.textPrimary)
                                    }
                                    Divider().frame(height: 40)
                                    VStack(spacing: 4) {
                                        Text("From 90°").font(.appCaption()).foregroundColor(.textInactive)
                                        Text(String(format: "%.1f°", abs(angle - 90))).font(.appDisplay(28)).foregroundColor(status.color)
                                    }
                                }
                                
                                StatusBadge(status: status)
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // Save form
                        VStack(spacing: 12) {
                            FMTextField(placeholder: "Room name (e.g. Living Room)", text: $room, icon: "house")
                            FMTextField(placeholder: "Surface (e.g. North wall)", text: $surface, icon: "rectangle")
                            FMTextField(placeholder: "Notes (optional)", text: $notes, icon: "note.text")
                        }
                        .padding(.horizontal, 24)
                        
                        Button(saved ? "✓ Saved!" : "Save Measurement") {
                            let statusCode: DeviationStatusCode = status == .ok ? .ok : status == .warning ? .warning : .error
                            let m = Measurement(type: .angle, value: angle, room: room, surface: surface, notes: notes, status: statusCode)
                            onSave(m)
                            saved = true
                            HapticManager.notification(.success)
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                                presentationMode.wrappedValue.dismiss()
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.horizontal, 24)
                        .disabled(saved)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Angle Result")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                        .foregroundColor(.textSecondary)
                }
            }
        }
    }
}
