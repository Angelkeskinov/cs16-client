import SwiftUI

struct ContentView: View {
    @State private var statusMessage: String = "Проверка за valve и cstrike..."
    @State private var readyToLoad: Bool = false

    private var containerURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 16) {
                Text("CS16Client")
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)

                Text(statusMessage)
                    .font(.footnote)
                    .foregroundColor(readyToLoad ? .green : .gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                Button("Подготви контейнера (valve / cstrike)") {
                    setupContainer()
                }
                .font(.footnote)
                .foregroundColor(.cyan)
            }
        }
        .onAppear {
            setupContainer()
        }
    }

    private func setupContainer() {
        let fm = FileManager.default
        let folders = ["valve", "cstrike", "xash", "xash/valve", "xash/cstrike"]

        for folder in folders {
            let url = containerURL.appendingPathComponent(folder)
            if !fm.fileExists(atPath: url.path) {
                try? fm.createDirectory(at: url, withIntermediateDirectories: true)
            }
        }

        let valveHasFiles = hasContent(in: containerURL.appendingPathComponent("valve"))
            || hasContent(in: containerURL.appendingPathComponent("xash/valve"))
        let cstrikeHasFiles = hasContent(in: containerURL.appendingPathComponent("cstrike"))
            || hasContent(in: containerURL.appendingPathComponent("xash/cstrike"))

        if valveHasFiles && cstrikeHasFiles {
            readyToLoad = true
            statusMessage = "valve и cstrike са вътре — зареждане..."
        } else {
            readyToLoad = false
            statusMessage = "Сложи съдържанието на valve и cstrike в контейнера през Файлове."
        }
    }

    private func hasContent(in url: URL) -> Bool {
        let contents = (try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? []
        return !contents.filter { !$0.hasPrefix(".") }.isEmpty
    }
}
