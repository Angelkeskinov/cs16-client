import SwiftUI

struct ContentView: View {
    @State private var statusText: String = "Сложи xash/cstrike и xash/valve във Файлове"
    @State private var isReady: Bool = false

    private var docsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    private var xashURL: URL {
        docsURL.appendingPathComponent("xash")
    }

    var body: some View {
        VStack(spacing: 20) {
            Text("CS16Client")
                .font(.largeTitle.bold())

            Text(statusText)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundColor(isReady ? .green : .secondary)
                .padding(.horizontal)

            Button(action: prepareAndEnterGame) {
                Text("CS16Client")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
            .padding(.horizontal)

            Button("Създай папките xash / cstrike / valve") {
                createXashContainer()
            }
            .font(.footnote)
        }
        .onAppear {
            checkContainer()
        }
    }

    private func createXashContainer() {
        let fm = FileManager.default
        for path in ["xash", "xash/cstrike", "xash/valve", "cstrike", "valve"] {
            try? fm.createDirectory(at: docsURL.appendingPathComponent(path), withIntermediateDirectories: true)
        }
        checkContainer()
    }

    private func checkContainer() {
        let fm = FileManager.default
        let cstrikeExists = fm.fileExists(atPath: xashURL.appendingPathComponent("cstrike").path) || fm.fileExists(atPath: docsURL.appendingPathComponent("cstrike").path)
        let valveExists = fm.fileExists(atPath: xashURL.appendingPathComponent("valve").path) || fm.fileExists(atPath: docsURL.appendingPathComponent("valve").path)
        isReady = cstrikeExists && valveExists
        statusText = isReady ? "Контейнерът е готов — натисни CS16Client" : "Липсват cstrike / valve — създай ги или ги копирай във Файлове"
    }

    private func prepareAndEnterGame() {
        createXashContainer()
        statusText = "Зарежда cstrike..."
    }
}
