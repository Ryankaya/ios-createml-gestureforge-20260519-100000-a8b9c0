import SwiftUI

struct GestureLibraryView: View {

    @EnvironmentObject private var library: GestureLibraryViewModel
    @State private var showAddSheet = false
    @State private var newName = ""
    @State private var showRenameID: UUID?
    @State private var renameText = ""

    var body: some View {
        NavigationStack {
            List {
                if library.gestures.isEmpty {
                    ContentUnavailableView(
                        "No Gestures Yet",
                        systemImage: "hand.raised",
                        description: Text("Tap + to add your first gesture class.")
                    )
                } else {
                    ForEach(library.gestures) { gesture in
                        GestureRowView(gesture: gesture)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    library.deleteGesture(at: IndexSet([library.gestures.firstIndex(where: { $0.id == gesture.id })!]))
                                } label: { Label("Delete", systemImage: "trash") }
                            }
                    }
                }
                Section {
                    HStack {
                        Label("Total samples", systemImage: "waveform")
                        Spacer()
                        Text("\(library.totalSamples)").foregroundStyle(.secondary)
                    }
                    HStack {
                        Label("Model status", systemImage: "brain.head.profile")
                        Spacer()
                        Text(GestureMLService.shared.isTrained ? "Trained" : "Not trained")
                            .foregroundStyle(GestureMLService.shared.isTrained ? .green : .orange)
                    }
                } header: { Text("Status") }
            }
            .navigationTitle("GestureForge")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddSheet = true } label: {
                        Image(systemName: "plus.circle.fill").imageScale(.large)
                    }
                    .disabled(library.gestures.count >= 8)
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddGestureSheet(isPresented: $showAddSheet) { name in
                    library.addGesture(name: name)
                }
            }
        }
    }
}

private struct GestureRowView: View {
    let gesture: GestureClass

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(gesture.color)
                .frame(width: 12, height: 12)

            VStack(alignment: .leading, spacing: 2) {
                Text(gesture.name).fontWeight(.medium)
                Text("\(gesture.sampleCount) sample\(gesture.sampleCount == 1 ? "" : "s")")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(GestureClass.noteNames[gesture.note] ?? "—")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                Image(systemName: gesture.sampleCount >= 3 ? "checkmark.circle.fill" : "exclamationmark.circle")
                    .foregroundStyle(gesture.sampleCount >= 3 ? .green : .orange)
                    .imageScale(.small)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct AddGestureSheet: View {
    @Binding var isPresented: Bool
    @State private var name = ""
    let onAdd: (String) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Gesture name") {
                    TextField("e.g. Wave, Shake, Tilt", text: $name)
                        .autocorrectionDisabled()
                }
                Section {
                    Text("Record at least 3 samples per gesture so the classifier can generalise well.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("New Gesture")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let trimmed = name.trimmingCharacters(in: .whitespaces)
                        guard !trimmed.isEmpty else { return }
                        onAdd(trimmed)
                        isPresented = false
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
