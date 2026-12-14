import SwiftUI

struct ContentView: View {
    @State private var didStart = false

    private var docsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    var body: some View {
        Color.black
            .ignoresSafeArea()
            .onAppear {
                guard !didStart else { return }
                didStart = true
                prepareContainerSilently()
                startCS16Client()
            }
    }

    private func prepareContainerSilently() {
        let fm = FileManager.default
        for folder in ["xash", "xash/cstrike", "xash/valve", "cstrike", "valve"] {
            let url = docsURL.appendingPathComponent(folder)
            if !fm.fileExists(atPath: url.path) {
                try? fm.createDirectory(at: url, withIntermediateDirectories: true)
            }
        }
    }

    private func startCS16Client() {
        // Тук се извиква нативната входна точка на CS16Client / енджина,
        // след като нативните източници и мостът са добавени в project.yml.
    }
}
