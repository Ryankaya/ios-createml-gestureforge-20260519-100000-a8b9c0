import SwiftUI

struct ContentView: View {

    @StateObject private var library = GestureLibraryViewModel()
    @StateObject private var recorder = RecordingViewModel()
    @StateObject private var trainer = TrainingViewModel()
    @StateObject private var player = PlayViewModel()

    var body: some View {
        TabView {
            GestureLibraryView()
                .tabItem { Label("Gestures", systemImage: "hand.raised.fill") }
                .environmentObject(library)

            RecordingView()
                .tabItem { Label("Record", systemImage: "record.circle") }
                .environmentObject(library)
                .environmentObject(recorder)

            TrainingView()
                .tabItem { Label("Train", systemImage: "brain.head.profile") }
                .environmentObject(library)
                .environmentObject(trainer)

            PlayView()
                .tabItem { Label("Perform", systemImage: "music.note") }
                .environmentObject(library)
                .environmentObject(player)
        }
        .accentColor(Color.accentColor)
    }
}
