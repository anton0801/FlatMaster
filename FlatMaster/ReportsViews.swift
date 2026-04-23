import SwiftUI

// MARK: - Reports View
struct ReportsView: View {
    @EnvironmentObject var measurementStore: MeasurementStore
    @State private var showGenerateSheet = false
    @State private var reportTitle = ""
    @State private var selectedRoom = ""
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    HStack {
                        Text("Reports")
                            .font(.appTitle())
                            .foregroundColor(.textPrimary)
                        Spacer()
                        Button(action: { showGenerateSheet = true }) {
                            Image(systemName: "plus")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.accentGreen)
                                .padding(10)
                                .background(Circle().fill(Color.accentGreen.opacity(0.15)))
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    .padding(.bottom, 16)
                    
                    if measurementStore.reports.isEmpty {
                        VStack(spacing: 16) {
                            Spacer()
                            Image(systemName: "doc.text")
                                .font(.system(size: 48))
                                .foregroundColor(.textInactive)
                            Text("No reports yet")
                                .font(.appHeadline())
                                .foregroundColor(.textSecondary)
                            Text("Generate a report from your measurements")
                                .font(.appCaption())
                                .foregroundColor(.textInactive)
                            Button("Generate Report") { showGenerateSheet = true }
                                .buttonStyle(PrimaryButtonStyle())
                                .frame(width: 200)
                            Spacer()
                        }
                    } else {
                        List {
                            ForEach(measurementStore.reports) { report in
                                NavigationLink(destination: ReportDetailView(report: report)) {
                                    ReportRowView(report: report)
                                }
                                .listRowBackground(Color.bgPrimary)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 4, leading: 24, bottom: 4, trailing: 24))
                            }
                            .onDelete { offsets in
                                offsets.forEach { i in
                                    measurementStore.deleteReport(id: measurementStore.reports[i].id)
                                }
                            }
                        }
                        .listStyle(.plain)
                    }
                    
                    Spacer(minLength: 100)
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
        .sheet(isPresented: $showGenerateSheet) {
            GenerateReportSheet(onGenerate: { title, room in
                let _ = measurementStore.generateReport(for: room, title: title)
                showGenerateSheet = false
                HapticManager.notification(.success)
            })
        }
    }
}

struct ReportRowView: View {
    let report: Report
    var body: some View {
        FMCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(report.title).font(.appHeadline()).foregroundColor(.textPrimary)
                        Text(report.room.isEmpty ? "All rooms" : report.room)
                            .font(.appCaption()).foregroundColor(.textInactive)
                    }
                    Spacer()
                    StatusBadge(status: report.status.deviationStatus)
                }
                
                HStack(spacing: 16) {
                    Label("\(report.okCount) OK", systemImage: "checkmark.circle.fill")
                        .font(.appCaption()).foregroundColor(.statusOK)
                    Label("\(report.warningCount) warn", systemImage: "exclamationmark.triangle.fill")
                        .font(.appCaption()).foregroundColor(.statusWarning)
                    Label("\(report.errorCount) err", systemImage: "xmark.circle.fill")
                        .font(.appCaption()).foregroundColor(.statusError)
                    Spacer()
                    Text(report.createdAt.formatted(date: .abbreviated, time: .omitted))
                        .font(.appCaption()).foregroundColor(.textInactive)
                }
            }
        }
    }
}

struct ReportDetailView: View {
    let report: Report
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 20) {
                    // Summary card
                    FMCard {
                        VStack(spacing: 16) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(report.title).font(.appTitle(24)).foregroundColor(.textPrimary)
                                    Text(report.room.isEmpty ? "All rooms" : report.room).font(.appCaption()).foregroundColor(.textInactive)
                                }
                                Spacer()
                                StatusBadge(status: report.status.deviationStatus)
                            }
                            
                            Text(report.summary).font(.appBody()).foregroundColor(.textSecondary).lineSpacing(4)
                            
                            // Bar chart
                            HStack(spacing: 8) {
                                let total = max(1, report.measurements.count)
                                VStack(spacing: 4) {
                                    Capsule().fill(Color.statusOK)
                                        .frame(width: 32, height: max(4, CGFloat(report.okCount) / CGFloat(total) * 80))
                                    Text("\(report.okCount)").font(.appCaption()).foregroundColor(.statusOK)
                                    Text("OK").font(.appCaption(10)).foregroundColor(.textInactive)
                                }
                                VStack(spacing: 4) {
                                    Capsule().fill(Color.statusWarning)
                                        .frame(width: 32, height: max(4, CGFloat(report.warningCount) / CGFloat(total) * 80))
                                    Text("\(report.warningCount)").font(.appCaption()).foregroundColor(.statusWarning)
                                    Text("Warn").font(.appCaption(10)).foregroundColor(.textInactive)
                                }
                                VStack(spacing: 4) {
                                    Capsule().fill(Color.statusError)
                                        .frame(width: 32, height: max(4, CGFloat(report.errorCount) / CGFloat(total) * 80))
                                    Text("\(report.errorCount)").font(.appCaption()).foregroundColor(.statusError)
                                    Text("Error").font(.appCaption(10)).foregroundColor(.textInactive)
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 24)
                    
                    // Measurements
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Measurements (\(report.measurements.count))")
                            .font(.appHeadline()).foregroundColor(.textPrimary)
                            .padding(.horizontal, 24)
                        
                        ForEach(report.measurements) { m in
                            MeasurementRowView(measurement: m)
                                .padding(.horizontal, 24)
                        }
                    }
                    .padding(.bottom, 40)
                }
                .padding(.top, 8)
            }
        }
        .navigationTitle("Report")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct GenerateReportSheet: View {
    let onGenerate: (String, String) -> Void
    @EnvironmentObject var measurementStore: MeasurementStore
    @Environment(\.presentationMode) var presentationMode
    @State private var title = "Surface Report"
    @State private var selectedRoom = ""
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                VStack(spacing: 20) {
                    FMTextField(placeholder: "Report title", text: $title, icon: "doc.text")
                        .padding(.horizontal, 24)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Room (optional)").font(.appCaption()).foregroundColor(.textInactive)
                            .padding(.horizontal, 24)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                FilterChip(label: "All rooms", isSelected: selectedRoom.isEmpty) { selectedRoom = "" }
                                ForEach(measurementStore.rooms) { r in
                                    FilterChip(label: r.name, isSelected: selectedRoom == r.name) { selectedRoom = r.name }
                                }
                            }
                            .padding(.horizontal, 24)
                        }
                    }
                    
                    let count = measurementStore.measurements(for: selectedRoom).count
                    Text("\(count) measurement\(count == 1 ? "" : "s") will be included")
                        .font(.appCaption()).foregroundColor(.textInactive)
                    
                    Button("Generate Report") {
                        onGenerate(title, selectedRoom)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(title.isEmpty || count == 0)
                    .padding(.horizontal, 24)
                    
                    Spacer()
                }
                .padding(.top, 8)
            }
            .navigationTitle("New Report")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
                }
            }
        }
    }
}

// MARK: - History View
struct HistoryView: View {
    @EnvironmentObject var measurementStore: MeasurementStore
    
    var groupedByDate: [(String, [Measurement])] {
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .none
        let grouped = Dictionary(grouping: measurementStore.measurements) { df.string(from: $0.timestamp) }
        return grouped.sorted { $0.key > $1.key }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                
                if measurementStore.measurements.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "clock.arrow.circlepath").font(.system(size: 48)).foregroundColor(.textInactive)
                        Text("No history yet").font(.appHeadline()).foregroundColor(.textSecondary)
                    }
                } else {
                    List {
                        ForEach(groupedByDate, id: \.0) { date, items in
                            Section {
                                ForEach(items) { m in
                                    MeasurementRowView(measurement: m)
                                        .listRowBackground(Color.bgPrimary)
                                        .listRowSeparator(.hidden)
                                }
                            } header: {
                                Text(date)
                                    .font(.appCaption())
                                    .foregroundColor(.textInactive)
                                    .textCase(nil)
                            }
                        }
                    }
                    .listStyle(.grouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.large)
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - Comparison View
struct ComparisonView: View {
    @EnvironmentObject var measurementStore: MeasurementStore
    @State private var leftIndex = 0
    @State private var rightIndex = 1
    @Environment(\.presentationMode) var presentationMode
    
    var measurements: [Measurement] { measurementStore.measurements }
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            VStack(spacing: 24) {
                FMNavBar(title: "Compare", onBack: { presentationMode.wrappedValue.dismiss() })
                
                if measurements.count < 2 {
                    VStack(spacing: 16) {
                        Spacer()
                        Image(systemName: "arrow.left.arrow.right").font(.system(size: 48)).foregroundColor(.textInactive)
                        Text("Need at least 2 measurements to compare")
                            .font(.appHeadline()).foregroundColor(.textSecondary)
                            .multilineTextAlignment(.center).padding(.horizontal, 40)
                        Spacer()
                    }
                } else {
                    HStack(spacing: 16) {
                        // Left picker
                        ComparisonSide(
                            label: "Before",
                            measurements: measurements,
                            selectedIndex: $leftIndex
                        )
                        
                        VStack {
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.system(size: 24))
                                .foregroundColor(.accentBlue)
                        }
                        
                        // Right picker
                        ComparisonSide(
                            label: "After",
                            measurements: measurements,
                            selectedIndex: $rightIndex
                        )
                    }
                    .padding(.horizontal, 24)
                    
                    // Diff display
                    if leftIndex < measurements.count && rightIndex < measurements.count {
                        let a = measurements[leftIndex]
                        let b = measurements[rightIndex]
                        let diff = b.value - a.value
                        
                        FMCard {
                            VStack(spacing: 12) {
                                Text("Difference")
                                    .font(.appCaption())
                                    .foregroundColor(.textInactive)
                                
                                HStack(spacing: 8) {
                                    Image(systemName: diff < 0 ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                                        .foregroundColor(abs(diff) < 1 ? .accentGreen : .statusWarning)
                                    Text(String(format: "%+.2f°", diff))
                                        .font(.appDisplay(28))
                                        .foregroundColor(abs(diff) < 1 ? .accentGreen : .statusWarning)
                                }
                                
                                Text(abs(diff) < 0.5 ? "✓ No significant change" : diff < 0 ? "↓ Improved" : "↑ Worsened")
                                    .font(.appBody())
                                    .foregroundColor(abs(diff) < 0.5 ? .accentGreen : diff < 0 ? .accentGreen : .statusWarning)
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                    
                    Spacer()
                }
            }
        }
        .navigationBarHidden(true)
    }
}

struct ComparisonSide: View {
    let label: String
    let measurements: [Measurement]
    @Binding var selectedIndex: Int
    
    var body: some View {
        VStack(spacing: 8) {
            Text(label).font(.appCaption()).foregroundColor(.textInactive)
            
            if selectedIndex < measurements.count {
                let m = measurements[selectedIndex]
                FMCard {
                    VStack(spacing: 8) {
                        Text(m.type.rawValue).font(.appCaption()).foregroundColor(.textInactive)
                        Text(String(format: "%.2f°", m.value)).font(.appMono(20)).foregroundColor(.textPrimary)
                        StatusBadge(status: m.status.deviationStatus)
                        Text(m.room.isEmpty ? "—" : m.room).font(.appCaption()).foregroundColor(.textInactive)
                    }
                }
            }
            
            Picker("", selection: $selectedIndex) {
                ForEach(0..<measurements.count, id: \.self) { i in
                    Text("#\(i+1)").tag(i)
                }
            }
            .pickerStyle(.wheel)
            .frame(height: 100)
            .clipped()
        }
        .frame(maxWidth: .infinity)
    }
}
