import SwiftUI
import UIKit

struct ContentView: View {
    @AppStorage("selectedMode") private var selectedMode = "Zombie Escape"
    @AppStorage("mapName") private var mapName = "ze_predator"
    @AppStorage("maxPlayers") private var maxPlayers = 16
    @AppStorage("roundTime") private var roundTime = 4
    @AppStorage("lanMode") private var lanMode = true
    @AppStorage("yapbBotsEnabled") private var yapbBotsEnabled = true
    @AppStorage("pluginsEnabled") private var pluginsEnabled = true
    @AppStorage("addonsPackageURL") private var addonsPackageURL = "https://example.com/cs16-addons-yapb.zip"

    @State private var statusMessage = "Ready"
    @State private var consoleLogs: [String] = ["CS16Metax v2.0 initialized"]
    @State private var isDownloadingAddons = false
    @State private var shareItems: [Any] = []
    @State private var isShareSheetPresented = false

    private let modes = ["Classic", "Zombie Plague", "Zombie Escape", "Deathmatch"]
    private let quickMaps = ["de_dust2", "de_inferno", "de_nuke", "ze_predator"]
    private let candidateSchemes = ["xash3d://launch", "xash3d-fwgs://launch"]

    private var launchCommand: String {
        let lanFlag = lanMode ? "+sv_lan 1" : "+sv_lan 0"
        return "-game cstrike +maxplayers \(maxPlayers) +map \(mapName) \(lanFlag)"
    }

    var body: some View {
        TabView {
            launcherTab
                .tabItem {
                    Label("Launcher", systemImage: "gamecontroller.fill")
                }

            addonsTab
                .tabItem {
                    Label("Addons", systemImage: "shippingbox.fill")
                }

            configsTab
                .tabItem {
                    Label("Configs", systemImage: "doc.text.fill")
                }

            consoleTab
                .tabItem {
                    Label("Console", systemImage: "terminal.fill")
                }
        }
        .sheet(isPresented: $isShareSheetPresented) {
            ActivityShareSheet(items: shareItems)
        }
    }

    private var launcherTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("CSMETAX LAUNCHER v2.0")
                    .font(.title2.bold())

                Picker("Mode", selection: $selectedMode) {
                    ForEach(modes, id: \.self) { mode in
                        Text(mode).tag(mode)
                    }
                }
                .pickerStyle(.menu)

                TextField("Map name", text: $mapName)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none)

                HStack {
                    ForEach(quickMaps, id: \.self) { quickMap in
                        Button(quickMap) {
                            mapName = quickMap
                        }
                        .buttonStyle(.bordered)
                    }
                }

                Stepper("Max Players: \(maxPlayers)", value: $maxPlayers, in: 2...32)
                Stepper("Round Time: \(roundTime) min", value: $roundTime, in: 1...20)
                Toggle("LAN Mode (sv_lan 1)", isOn: $lanMode)
                Toggle("YaPB Bots", isOn: $yapbBotsEnabled)
                Toggle("AMX Mod X Plugins", isOn: $pluginsEnabled)

                Text(launchCommand)
                    .font(.system(.caption, design: .monospaced))
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(8)

                Button(action: launchCS16) {
                    Text("LAUNCH CS 1.6")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)

                Button("Share server.cfg to Files / Xash3D") {
                    presentConfigShareSheet()
                }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity)

                Text(statusMessage)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            .padding()
        }
    }

    private var addonsTab: some View {
        Form {
            Section("Addons & YaPB Package URL") {
                TextField("Package URL (.zip)", text: $addonsPackageURL)
                    .autocapitalization(.none)
                    .keyboardType(.URL)

                Button {
                    Task {
                        await downloadAddonsPackage()
                    }
                } label: {
                    if isDownloadingAddons {
                        ProgressView("Downloading...")
                    } else {
                        Text("Download Addons & YaPB")
                    }
                }
                .disabled(isDownloadingAddons)

                Button("Share Latest Downloaded Package") {
                    presentLatestPackageShareSheet()
                }
            }

            Section("Bots & Plugins State") {
                Toggle("YaPB Bots Enabled", isOn: $yapbBotsEnabled)
                Toggle("Plugins Enabled", isOn: $pluginsEnabled)

                Button("Apply Bots & Plugins Config") {
                    writeConfigsToDocuments()
                    appendLog("Applied YaPB=\(yapbBotsEnabled ? "ON" : "OFF"), Plugins=\(pluginsEnabled ? "ON" : "OFF")")
                }
            }
        }
    }

    private var configsTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Button("Save server.cfg & Addon Configs") {
                    writeConfigsToDocuments()
                }
                .buttonStyle(.borderedProminent)

                Button("Share server.cfg") {
                    presentConfigShareSheet()
                }
                .buttonStyle(.bordered)

                Text(buildServerConfigText())
                    .font(.system(.caption, design: .monospaced))
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(8)
            }
            .padding()
        }
    }

    private var consoleTab: some View {
        List(consoleLogs.indices, id: \.self) { index in
            Text(consoleLogs[index])
                .font(.system(.caption, design: .monospaced))
        }
    }

    private func buildServerConfigText() -> String {
        let roundSeconds = roundTime * 60
        let botFlag = yapbBotsEnabled ? "1" : "0"
        let pluginFlag = pluginsEnabled ? "1" : "0"
        return """
        hostname "CSMetax iOS Session"
        mp_roundtime \(roundSeconds)
        sv_lan \(lanMode ? 1 : 0)
        yapb_bot_enable \(botFlag)
        csmetax_plugins_enable \(pluginFlag)
        """
    }

    private func documentsDirectory() -> URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
    }

    private func writeConfigsToDocuments() {
        guard let docs = documentsDirectory() else { return }
        let addonsDir = docs.appendingPathComponent("addons_packages", isDirectory: true)
        let cfgURL = docs.appendingPathComponent("server.cfg")
        let stateURL = docs.appendingPathComponent("csmetax_state.txt")
        let stateText = "mode=\(selectedMode)\nmap=\(mapName)\nyapb=\(yapbBotsEnabled)\nplugins=\(pluginsEnabled)\n"

        do {
            try FileManager.default.createDirectory(at: addonsDir, withIntermediateDirectories: true)
            try buildServerConfigText().write(to: cfgURL, atomically: true, encoding: .utf8)
            try stateText.write(to: stateURL, atomically: true, encoding: .utf8)
            statusMessage = "Saved server.cfg to Documents"
            appendLog("Wrote server.cfg (\(launchCommand))")
        } catch {
            appendLog("Config write error: \(error.localizedDescription)")
        }
    }

    private func presentConfigShareSheet() {
        writeConfigsToDocuments()
        guard let docs = documentsDirectory() else { return }
        let cfgURL = docs.appendingPathComponent("server.cfg")
        if FileManager.default.fileExists(atPath: cfgURL.path) {
            shareItems = [cfgURL]
            isShareSheetPresented = true
        }
    }

    private func presentLatestPackageShareSheet() {
        guard let docs = documentsDirectory() else { return }
        let addonsDir = docs.appendingPathComponent("addons_packages", isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: addonsDir,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: .skipsHiddenFiles
        ),
        let latest = files.sorted(by: {
            let d1 = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            let d2 = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            return d1 > d2
        }).first else {
            appendLog("No downloaded package found in addons_packages")
            return
        }

        shareItems = [latest]
        isShareSheetPresented = true
    }

    private func downloadAddonsPackage() async {
        guard let url = URL(string: addonsPackageURL.trimmingCharacters(in: .whitespacesAndNewlines)),
              let docs = documentsDirectory() else {
            appendLog("Invalid addons package URL")
            return
        }

        isDownloadingAddons = true
        defer { isDownloadingAddons = false }

        do {
            let (tempFile, _) = try await URLSession.shared.download(from: url)
            let addonsDir = docs.appendingPathComponent("addons_packages", isDirectory: true)
            try FileManager.default.createDirectory(at: addonsDir, withIntermediateDirectories: true)
            let fileName = url.lastPathComponent.isEmpty ? "addons.zip" : url.lastPathComponent
            let destFile = addonsDir.appendingPathComponent(fileName)
            if FileManager.default.fileExists(atPath: destFile.path) {
                try FileManager.default.removeItem(at: destFile)
            }
            try FileManager.default.moveItem(at: tempFile, to: destFile)
            statusMessage = "Downloaded \(destFile.lastPathComponent)"
            appendLog("Downloaded package to \(destFile.path)")
        } catch {
            appendLog("Download failed: \(error.localizedDescription)")
        }
    }

    private func launchCS16() {
        writeConfigsToDocuments()
        for rawScheme in candidateSchemes {
            if let url = URL(string: rawScheme), UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
                return
            }
        }
        if let first = candidateSchemes.first, let url = URL(string: first) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
    }

    private func appendLog(_ line: String) {
        consoleLogs.append("[\(Date().formatted(date: .omitted, time: .standard))] \(line)")
    }
}

private struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
