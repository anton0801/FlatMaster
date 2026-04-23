import SwiftUI

struct SurfaceCheckView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var measurementStore: MeasurementStore
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var motion = MotionManager()
    @State private var points: [DeviationPoint] = []
    @State private var tapPosition: CGPoint = .zero
    @State private var showDeviationMap = false
    @State private var room = ""
    @State private var showSavedAlert = false
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            VStack(spacing: 24) {
                FMNavBar(title: "Surface Check", onBack: { presentationMode.wrappedValue.dismiss() })
                
                FMCard {
                    VStack(spacing: 8) {
                        HStack {
                            Text("Tap on the surface map to record a measurement point. Place phone on the surface first.")
                                .font(.appCaption())
                                .foregroundColor(.textSecondary)
                            Spacer()
                        }
                        
                        FMTextField(placeholder: "Room name", text: $room, icon: "house")
                    }
                }
                .padding(.horizontal, 24)
                
                // Surface grid / tap map
                SurfaceMapView(points: points, onTap: { pos, relX, relY in
                    let deviation = motion.rollDegrees
                    let statusCode: DeviationStatusCode = abs(deviation) <= appState.toleranceLevel.maxDeviation ? .ok :
                        abs(deviation) <= appState.toleranceLevel.maxDeviation * 2 ? .warning : .error
                    let p = DeviationPoint(x: relX, y: relY, deviation: deviation)
                    points.append(p)
                    HapticManager.impact(.medium)
                })
                .frame(height: 280)
                .padding(.horizontal, 24)
                
                // Stats
                if !points.isEmpty {
                    FMCard {
                        HStack(spacing: 24) {
                            VStack(spacing: 4) {
                                Text("\(points.count)").font(.appDisplay(24)).foregroundColor(.textPrimary)
                                Text("Points").font(.appCaption()).foregroundColor(.textInactive)
                            }
                            Divider().frame(height: 40)
                            VStack(spacing: 4) {
                                let maxDev = points.map { abs($0.deviation) }.max() ?? 0
                                Text(String(format: "%.1f°", maxDev)).font(.appDisplay(24)).foregroundColor(DeviationStatus.from(deviation: maxDev, tolerance: appState.toleranceLevel.maxDeviation).color)
                                Text("Max deviation").font(.appCaption()).foregroundColor(.textInactive)
                            }
                            Divider().frame(height: 40)
                            VStack(spacing: 4) {
                                let badCount = points.filter { abs($0.deviation) > appState.toleranceLevel.maxDeviation }.count
                                Text("\(badCount)").font(.appDisplay(24)).foregroundColor(badCount > 0 ? .statusError : .accentGreen)
                                Text("Deviations").font(.appCaption()).foregroundColor(.textInactive)
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                }
                
                // Buttons
                HStack(spacing: 12) {
                    if !points.isEmpty {
                        Button("Clear") {
                            points.removeAll()
                            HapticManager.impact(.light)
                        }
                        .buttonStyle(SecondaryButtonStyle())
                        
                        Button("View Map") {
                            showDeviationMap = true
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
                
                Spacer()
            }
        }
        .navigationBarHidden(true)
        .onAppear { motion.startUpdates() }
        .onDisappear { motion.stopUpdates() }
        .sheet(isPresented: $showDeviationMap) {
            DeviationMapView(points: points, room: room)
        }
    }
}

struct SurfaceMapView: View {
    let points: [DeviationPoint]
    let onTap: (CGPoint, Double, Double) -> Void
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Grid background
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.bgCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.bgDivider, lineWidth: 1)
                    )
                
                // Grid lines
                let cols = 5
                let rows = 4
                ForEach(0...cols, id: \.self) { i in
                    Rectangle()
                        .fill(Color.bgDivider.opacity(0.5))
                        .frame(width: 1)
                        .offset(x: CGFloat(i) * geo.size.width / CGFloat(cols) - geo.size.width/2)
                }
                ForEach(0...rows, id: \.self) { i in
                    Rectangle()
                        .fill(Color.bgDivider.opacity(0.5))
                        .frame(height: 1)
                        .offset(y: CGFloat(i) * geo.size.height / CGFloat(rows) - geo.size.height/2)
                }
                
                // Tap hint
                if points.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 32))
                            .foregroundColor(.textInactive)
                        Text("Tap points to measure")
                            .font(.appCaption())
                            .foregroundColor(.textInactive)
                    }
                }
                
                // Deviation points
                ForEach(points) { pt in
                    let x = (pt.x * geo.size.width) - geo.size.width / 2
                    let y = (pt.y * geo.size.height) - geo.size.height / 2
                    let status = DeviationStatus.from(deviation: pt.deviation, tolerance: 3.0)
                    
                    ZStack {
                        Circle()
                            .fill(status.color.opacity(0.2))
                            .frame(width: 30, height: 30)
                        Circle()
                            .fill(status.color)
                            .frame(width: 14, height: 14)
                        Text(String(format: "%.0f°", abs(pt.deviation)))
                            .font(.appCaption(8))
                            .foregroundColor(.white)
                            .offset(y: 16)
                    }
                    .offset(x: x, y: y)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { location in
                let relX = location.x / geo.size.width
                let relY = location.y / geo.size.height
                onTap(location, relX, relY)
            }
        }
    }
}

struct DeviationMapView: View {
    let points: [DeviationPoint]
    let room: String
    @EnvironmentObject var measurementStore: MeasurementStore
    @EnvironmentObject var appState: AppState
    @Environment(\.presentationMode) var presentationMode
    @State private var saved = false
    
    var maxDeviation: Double { points.map { abs($0.deviation) }.max() ?? 0 }
    var avgDeviation: Double {
        guard !points.isEmpty else { return 0 }
        return points.map { abs($0.deviation) }.reduce(0, +) / Double(points.count)
    }
    var overallStatus: DeviationStatus { DeviationStatus.from(deviation: maxDeviation, tolerance: appState.toleranceLevel.maxDeviation) }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Header stats
                        HStack(spacing: 12) {
                            StatCard(title: "Points", value: "\(points.count)", icon: "mappin.circle", color: .accentBlue)
                            StatCard(title: "Max dev.", value: String(format: "%.1f°", maxDeviation), icon: "exclamationmark.triangle", color: overallStatus.color)
                            StatCard(title: "Avg dev.", value: String(format: "%.1f°", avgDeviation), icon: "chart.bar", color: .accentGreen)
                        }
                        .padding(.horizontal, 24)
                        
                        // Heatmap
                        FMCard(padding: 8) {
                            VStack(spacing: 8) {
                                Text("Deviation Heatmap")
                                    .font(.appHeadline())
                                    .foregroundColor(.textPrimary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 8)
                                    .padding(.top, 8)
                                
                                HeatmapView(points: points)
                                    .frame(height: 220)
                                
                                // Legend
                                HStack(spacing: 16) {
                                    ForEach([("OK", Color.accentGreen), ("Warning", Color.statusWarning), ("Error", Color.statusError)], id: \.0) { item in
                                        HStack(spacing: 6) {
                                            Circle().fill(item.1).frame(width: 8, height: 8)
                                            Text(item.0).font(.appCaption()).foregroundColor(.textInactive)
                                        }
                                    }
                                }
                                .padding(.horizontal, 8).padding(.bottom, 8)
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // Deviation list
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Measurement Points")
                                .font(.appHeadline())
                                .foregroundColor(.textPrimary)
                                .padding(.horizontal, 24)
                            
                            ForEach(Array(points.enumerated()), id: \.offset) { i, pt in
                                let status = DeviationStatus.from(deviation: pt.deviation, tolerance: appState.toleranceLevel.maxDeviation)
                                FMCard {
                                    HStack {
                                        ZStack {
                                            Circle().fill(status.color.opacity(0.15)).frame(width: 36, height: 36)
                                            Text("\(i+1)").font(.appHeadline(14)).foregroundColor(status.color)
                                        }
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(String(format: "%.1f°", abs(pt.deviation)))
                                                .font(.appMono()).foregroundColor(.textPrimary)
                                            Text(String(format: "Position: (%.0f%%, %.0f%%)", pt.x*100, pt.y*100))
                                                .font(.appCaption()).foregroundColor(.textInactive)
                                        }
                                        Spacer()
                                        StatusBadge(status: status)
                                    }
                                }
                                .padding(.horizontal, 24)
                            }
                        }
                        
                        // Save
                        Button(saved ? "✓ Saved!" : "Save Surface Report") {
                            let statusCode: DeviationStatusCode = overallStatus == .ok ? .ok : overallStatus == .warning ? .warning : .error
                            var m = Measurement(type: .surface, value: maxDeviation, room: room, status: statusCode, deviationPoints: points)
                            measurementStore.addMeasurement(m)
                            saved = true
                            HapticManager.notification(.success)
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.horizontal, 24)
                        .disabled(saved || points.isEmpty)
                        .padding(.bottom, 40)
                    }
                    .padding(.top, 8)
                }
            }
            .navigationTitle("Deviation Map")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { presentationMode.wrappedValue.dismiss() }
                        .foregroundColor(.accentGreen)
                }
            }
        }
    }
}

struct HeatmapView: View {
    let points: [DeviationPoint]
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.bgPrimary)
                
                // Gradient blobs for each point
                ForEach(points) { pt in
                    let x = pt.x * geo.size.width
                    let y = pt.y * geo.size.height
                    let intensity = min(1.0, abs(pt.deviation) / 10.0)
                    let color: Color = abs(pt.deviation) < 3 ? .accentGreen : abs(pt.deviation) < 6 ? .statusWarning : .statusError
                    
                    RadialGradient(
                        gradient: Gradient(colors: [color.opacity(0.5 * intensity), color.opacity(0)]),
                        center: .center,
                        startRadius: 0, endRadius: 50
                    )
                    .frame(width: 100, height: 100)
                    .position(x: x, y: y)
                }
                
                // Point markers
                ForEach(Array(points.enumerated()), id: \.offset) { i, pt in
                    let x = pt.x * geo.size.width
                    let y = pt.y * geo.size.height
                    let status = DeviationStatus.from(deviation: pt.deviation, tolerance: 3.0)
                    
                    Circle()
                        .fill(status.color)
                        .frame(width: 10, height: 10)
                        .position(x: x, y: y)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}
