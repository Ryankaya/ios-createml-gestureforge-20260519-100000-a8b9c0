import Foundation
import SwiftUI

struct GestureClass: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var colorHex: String
    var windows: [MotionWindow]
    var note: Int  // MIDI note number (60 = C4, 62 = D4, 64 = E4, ...)

    init(name: String, colorHex: String = "#667EEA", note: Int = 60) {
        self.id = UUID()
        self.name = name
        self.colorHex = colorHex
        self.windows = []
        self.note = note
    }

    var sampleCount: Int { windows.count }

    var color: Color {
        Color(hex: colorHex) ?? .accentColor
    }

    var frequencyHz: Double {
        // Convert MIDI note to Hz: f = 440 * 2^((n-69)/12)
        440.0 * pow(2.0, Double(note - 69) / 12.0)
    }

    static let palette: [String] = [
        "#FF6B6B", "#FFA07A", "#FFD700", "#90EE90",
        "#667EEA", "#764BA2", "#F093FB", "#4ECDC4"
    ]

    static let defaultNotes: [Int] = [60, 62, 64, 65, 67, 69, 71, 72]
    static let noteNames: [Int: String] = [
        60: "C4", 62: "D4", 64: "E4", 65: "F4",
        67: "G4", 69: "A4", 71: "B4", 72: "C5"
    ]
}

extension Color {
    init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let value = UInt64(s, radix: 16) else { return nil }
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
