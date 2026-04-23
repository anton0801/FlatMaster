import SwiftUI

// MARK: - Measurement Save Sheet
struct MeasurementSaveView: View {
    let type: MeasurementType
    let value: Double
    let status: DeviationStatus
    let onSave: (Measurement) -> Void
    
    @EnvironmentObject var measurementStore: MeasurementStore
    @Environment(\.presentationMode) var presentationMode
    @State private var room = ""
    @State private var surface = ""
    @State private var notes = ""
    @State private var selectedRoomName = ""
    @State private var saved = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Result preview
                        FMCard {
                            HStack(spacing: 16) {
                                ZStack {
                                    Circle().fill(status.color.opacity(0.15)).frame(width: 56, height: 56)
                                    Image(systemName: status.icon).font(.system(size: 24)).foregroundColor(status.color)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(type.rawValue + " Check").font(.appHeadline()).foregroundColor(.textPrimary)
                                    Text(String(format: "%.2f° deviation", abs(value))).font(.appMono()).foregroundColor(.textSecondary)
                                }
                                Spacer()
                                StatusBadge(status: status)
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // Room picker
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Room").font(.appCaption()).foregroundColor(.textInactive)
                                .padding(.horizontal, 24)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(measurementStore.rooms) { r in
                                        Button(action: {
                                            room = r.name
                                            HapticManager.impact(.light)
                                        }) {
                                            HStack(spacing: 6) {
                                                Image(systemName: r.icon).font(.system(size: 12))
                                                Text(r.name).font(.appCaption())
                                            }
                                            .foregroundColor(room == r.name ? .bgPrimary : .textSecondary)
                                            .padding(.horizontal, 12).padding(.vertical, 8)
                                            .background(Capsule().fill(room == r.name ? Color.accentGreen : Color.bgCard))
                                        }
                                    }
                                }
                                .padding(.horizontal, 24)
                            }
                            
                            FMTextField(placeholder: "Or type room name", text: $room, icon: "house")
                                .padding(.horizontal, 24)
                        }
                        
                        // Details
                        VStack(spacing: 12) {
                            FMTextField(placeholder: "Surface (e.g. East wall, Floor)", text: $surface, icon: "rectangle")
                            FMTextField(placeholder: "Notes (optional)", text: $notes, icon: "note.text")
                        }
                        .padding(.horizontal, 24)
                        
                        // Save button
                        Button(saved ? "✓ Saved!" : "Save Measurement") {
                            let statusCode: DeviationStatusCode = status == .ok ? .ok : status == .warning ? .warning : .error
                            let m = Measurement(type: type, value: value, room: room, surface: surface, notes: notes, status: statusCode)
                            onSave(m)
                            saved = true
                            HapticManager.notification(.success)
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                                presentationMode.wrappedValue.dismiss()
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(saved)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 40)
                    }
                    .padding(.top, 8)
                }
            }
            .navigationTitle("Save Measurement")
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

// MARK: - Measurements List
struct MeasurementsListView: View {
    @EnvironmentObject var measurementStore: MeasurementStore
    @State private var filterType: MeasurementType? = nil
    @State private var filterRoom = ""
    @State private var searchText = ""
    @State private var showComparison = false
    
    var filtered: [Measurement] {
        measurementStore.measurements.filter { m in
            let matchesType = filterType == nil || m.type == filterType
            let matchesRoom = filterRoom.isEmpty || m.room.lowercased().contains(filterRoom.lowercased())
            let matchesSearch = searchText.isEmpty || m.type.rawValue.lowercased().contains(searchText.lowercased()) || m.room.lowercased().contains(searchText.lowercased())
            return matchesType && matchesRoom && matchesSearch
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Text("Measurements")
                            .font(.appTitle())
                            .foregroundColor(.textPrimary)
                        Spacer()
                        NavigationLink(destination: ComparisonView()) {
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.system(size: 18))
                                .foregroundColor(.accentBlue)
                                .padding(10)
                                .background(Circle().fill(Color.bgCard))
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                    .padding(.bottom, 12)
                    
                    // Search
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass").foregroundColor(.textInactive)
                        TextField("Search measurements", text: $searchText)
                            .font(.appBody())
                            .foregroundColor(.textPrimary)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.bgCard))
                    .padding(.horizontal, 24)
                    
                    // Type filter chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            FilterChip(label: "All", isSelected: filterType == nil) {
                                filterType = nil
                            }
                            ForEach(MeasurementType.allCases, id: \.self) { t in
                                FilterChip(label: t.rawValue, isSelected: filterType == t) {
                                    filterType = filterType == t ? nil : t
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                    }
                    
                    if filtered.isEmpty {
                        VStack(spacing: 16) {
                            Spacer()
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 40))
                                .foregroundColor(.textInactive)
                            Text("No measurements yet")
                                .font(.appHeadline())
                                .foregroundColor(.textSecondary)
                            Text("Use Level, Angle, or Surface tools to record measurements")
                                .font(.appCaption())
                                .foregroundColor(.textInactive)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                            Spacer()
                        }
                    } else {
                        List {
                            ForEach(filtered) { m in
                                NavigationLink(destination: MeasurementDetailView(measurement: m)) {
                                    MeasurementRowView(measurement: m)
                                }
                                .listRowBackground(Color.bgPrimary)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 4, leading: 24, bottom: 4, trailing: 24))
                            }
                            .onDelete { offsets in
                                offsets.forEach { i in
                                    measurementStore.deleteMeasurement(id: filtered[i].id)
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
    }
}

struct FilterChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: { action(); HapticManager.impact(.light) }) {
            Text(label)
                .font(.appCaption())
                .foregroundColor(isSelected ? .bgPrimary : .textSecondary)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(Capsule().fill(isSelected ? Color.accentGreen : Color.bgCard))
        }
    }
}

struct MeasurementDetailView: View {
    let measurement: Measurement
    @EnvironmentObject var measurementStore: MeasurementStore
    @Environment(\.presentationMode) var presentationMode
    @State private var showDeleteConfirm = false
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 20) {
                    // Big value display
                    FMCard {
                        VStack(spacing: 16) {
                            ZStack {
                                Circle().fill(measurement.type.color.opacity(0.1)).frame(width: 80, height: 80)
                                Image(systemName: measurement.type.icon).font(.system(size: 32)).foregroundColor(measurement.type.color)
                            }
                            Text(String(format: "%.2f°", measurement.value))
                                .font(.appDisplay(48))
                                .foregroundColor(.textPrimary)
                            StatusBadge(status: measurement.status.deviationStatus)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 24)
                    
                    // Details
                    FMCard {
                        VStack(spacing: 12) {
                            DetailRow(label: "Type", value: measurement.type.rawValue)
                            DetailRow(label: "Room", value: measurement.room.isEmpty ? "—" : measurement.room)
                            DetailRow(label: "Surface", value: measurement.surface.isEmpty ? "—" : measurement.surface)
                            DetailRow(label: "Notes", value: measurement.notes.isEmpty ? "—" : measurement.notes)
                            DetailRow(label: "Date", value: measurement.timestamp.formatted(date: .abbreviated, time: .shortened))
                        }
                    }
                    .padding(.horizontal, 24)
                    
                    // Deviation points if surface
                    if !measurement.deviationPoints.isEmpty {
                        FMCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Deviation Map").font(.appHeadline()).foregroundColor(.textPrimary)
                                HeatmapView(points: measurement.deviationPoints).frame(height: 180)
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                    
                    // Delete
                    Button(action: { showDeleteConfirm = true }) {
                        Label("Delete Measurement", systemImage: "trash")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)
                }
                .padding(.top, 8)
            }
        }
        .navigationTitle("\(measurement.type.rawValue) Detail")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Delete Measurement?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) {
                measurementStore.deleteMeasurement(id: measurement.id)
                presentationMode.wrappedValue.dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack {
            Text(label).font(.appCaption()).foregroundColor(.textInactive)
            Spacer()
            Text(value).font(.appBody()).foregroundColor(.textPrimary)
        }
    }
}

// MARK: - Room Mapping
struct RoomMappingView: View {
    @EnvironmentObject var measurementStore: MeasurementStore
    @State private var showAddRoom = false
    @State private var newRoomName = ""
    @State private var newRoomIcon = "house"
    @Environment(\.presentationMode) var presentationMode
    
    let iconOptions = ["house", "fork.knife", "shower", "bed.double", "door.left.hand.open", "wrench.and.screwdriver", "tv", "car.garage", "stairs", "square.grid.2x2"]
    
    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            
            VStack(spacing: 0) {
                FMNavBar(title: "Rooms", onBack: { presentationMode.wrappedValue.dismiss() },
                         trailing: AnyView(
                            Button(action: { showAddRoom = true }) {
                                Image(systemName: "plus")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.accentGreen)
                                    .padding(10)
                                    .background(Circle().fill(Color.accentGreen.opacity(0.15)))
                            }
                         ))
                
                List {
                    ForEach(measurementStore.rooms) { room in
                        FMCard {
                            HStack(spacing: 14) {
                                ZStack {
                                    Circle().fill(Color.accentGreen.opacity(0.1)).frame(width: 44, height: 44)
                                    Image(systemName: room.icon).font(.system(size: 20)).foregroundColor(.accentGreen)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(room.name).font(.appHeadline()).foregroundColor(.textPrimary)
                                    let count = measurementStore.measurements(for: room.name).count
                                    Text("\(count) measurement\(count == 1 ? "" : "s")")
                                        .font(.appCaption()).foregroundColor(.textInactive)
                                }
                                Spacer()
                                StatusBadge(status: room.overallStatus.deviationStatus)
                            }
                        }
                        .listRowBackground(Color.bgPrimary)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 4, leading: 24, bottom: 4, trailing: 24))
                    }
                    .onDelete { offsets in
                        offsets.forEach { i in
                            measurementStore.deleteRoom(id: measurementStore.rooms[i].id)
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showAddRoom) {
            NavigationView {
                ZStack {
                    Color.bgPrimary.ignoresSafeArea()
                    VStack(spacing: 20) {
                        FMTextField(placeholder: "Room name", text: $newRoomName, icon: "house")
                            .padding(.horizontal, 24)
                        
                        Text("Choose icon").font(.appCaption()).foregroundColor(.textInactive)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 24)
                        
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                            ForEach(iconOptions, id: \.self) { icon in
                                Button(action: { newRoomIcon = icon }) {
                                    ZStack {
                                        Circle()
                                            .fill(newRoomIcon == icon ? Color.accentGreen : Color.bgCard)
                                            .frame(width: 52, height: 52)
                                        Image(systemName: icon)
                                            .foregroundColor(newRoomIcon == icon ? .bgPrimary : .textSecondary)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        Button("Add Room") {
                            if !newRoomName.isEmpty {
                                measurementStore.addRoom(name: newRoomName, icon: newRoomIcon)
                                newRoomName = ""
                                showAddRoom = false
                                HapticManager.notification(.success)
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(newRoomName.isEmpty)
                        .padding(.horizontal, 24)
                        
                        Spacer()
                    }
                    .padding(.top, 8)
                }
                .navigationTitle("Add Room")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") { showAddRoom = false }.foregroundColor(.textSecondary)
                    }
                }
            }
        }
    }
}
