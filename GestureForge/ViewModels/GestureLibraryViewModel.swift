import Foundation
import Combine
import SwiftUI

@MainActor
final class GestureLibraryViewModel: ObservableObject {

    @Published var gestures: [GestureClass] = [] {
        didSet { save() }
    }
    @Published var errorMessage: String?

    private let storageKey = "com.ryankaya.gestureforge.gestures"

    init() {
        load()
        if gestures.isEmpty { seedDefaults() }
    }

    // MARK: - CRUD

    func addGesture(name: String) {
        let index = gestures.count
        let color = GestureClass.palette[index % GestureClass.palette.count]
        let note = GestureClass.defaultNotes[index % GestureClass.defaultNotes.count]
        var g = GestureClass(name: name, colorHex: color, note: note)
        gestures.append(g)
        GestureMLService.shared.reset()
    }

    func deleteGesture(at offsets: IndexSet) {
        gestures.remove(atOffsets: offsets)
        GestureMLService.shared.reset()
    }

    func renameGesture(id: UUID, newName: String) {
        guard let idx = gestures.firstIndex(where: { $0.id == id }) else { return }
        gestures[idx].name = newName
        GestureMLService.shared.reset()
    }

    func addWindow(_ window: MotionWindow, to gestureID: UUID) {
        guard let idx = gestures.firstIndex(where: { $0.id == gestureID }) else { return }
        gestures[idx].windows.append(window)
        GestureMLService.shared.reset()
    }

    func deleteWindows(for gestureID: UUID, at offsets: IndexSet) {
        guard let idx = gestures.firstIndex(where: { $0.id == gestureID }) else { return }
        gestures[idx].windows.remove(atOffsets: offsets)
        GestureMLService.shared.reset()
    }

    func clearAllWindows(for gestureID: UUID) {
        guard let idx = gestures.firstIndex(where: { $0.id == gestureID }) else { return }
        gestures[idx].windows.removeAll()
        GestureMLService.shared.reset()
    }

    var totalSamples: Int { gestures.reduce(0) { $0 + $1.sampleCount } }

    var canTrain: Bool {
        gestures.count >= 2 && gestures.allSatisfy { $0.sampleCount >= 3 }
    }

    // MARK: - Persistence

    private func save() {
        guard let data = try? JSONEncoder().encode(gestures) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([GestureClass].self, from: data) else { return }
        gestures = decoded
    }

    private func seedDefaults() {
        gestures = [
            GestureClass(name: "Wave", colorHex: "#FF6B6B", note: 60),
            GestureClass(name: "Shake", colorHex: "#667EEA", note: 64)
        ]
    }
}
