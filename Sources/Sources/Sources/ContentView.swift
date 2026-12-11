import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    @State private var serverName = "Nexora LAN Server"
    @State private var mapName = "de_dust2"
    @State private var maxPlayers = 16
    @State private var roundTimeMinutes = 4
    @State private var rconPassword = "nexora_rcon"
    @State private var consoleInput = ""
    @State private var consoleLog: [String] = [
        "[Nexora] iOS sandboxing active: external .so modules disabled.",
        "[Nexora] Ready to edit server.cfg, admin.cfg and LAN commands."
    ]
    @State private var adminSteamId = "STEAM_0:1:123456"
    @State private var adminFlags = "abcdefghijklmnopqrstu"
    @State private var statusBanner = "Ready for Sideloadly / Xash3D LAN setup"

    var body: some View {
        NavigationView {
            TabView(selection: $selectedTab) {
                serverConfigView
                    .tabItem {
                        Label("Server", systemImage: "server.rack")
                    }
                    .tag(0)

                adminConfigView
                    .tabItem {
                        Label("Admin", systemImage: "shield.lefthalf.filled")
                    }
                    .tag(1)

                consoleView
                    .tabItem {
                        Label("Console", systemImage: "terminal")
                    }
                    .tag(2)
            }
            .navigationTitle("Nexora Launcher")
        }
    }

    private var serverConfigView: some View {
        Form {
            Section("LAN Server Settings") {
                TextField("Hostname", text: $serverName)
                TextField("Map", text: $mapName)
                Stepper("Max Players: \(maxPlayers)", value: $maxPlayers, in: 2...32)
                Stepper("Round Time: \(roundTimeMinutes) min", value: $roundTimeMinutes, in: 1...15)
                SecureField("RCON Password", text: $rconPassword)
            }

            Section("Generated server.cfg") {
                Text(generatedServerCfg)
                    .font(.system(.footnote, design: .monospaced))
                    .textSelection(.enabled)

                Button("Save server.cfg to Documents") {
                    saveText(generatedServerCfg, fileName: "server.cfg")
                }
            }

            Section("Status") {
                Text(statusBanner)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var adminConfigView: some View {
        Form {
            Section("Admin Entry (users.ini / admin.cfg)") {
                TextField("SteamID / Auth", text: $adminSteamId)
                TextField("Access Flags", text: $adminFlags)
            }

            Section("Generated Admin Line") {
                Text(generatedAdminLine)
                    .font(.system(.footnote, design: .monospaced))
                    .textSelection(.enabled)

                Button("Save admin.cfg to Documents") {
                    saveText(generatedAdminLine, fileName: "admin.cfg")
                }
            }
        }
    }

    private var consoleView: some View {
        VStack(spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(consoleLog.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(.footnote, design: .monospaced))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
            }
            .background(Color(.secondarySystemBackground))
            .cornerRadius(10)

            HStack {
                TextField("Enter command (e.g. mp_roundtime 4)", text: $consoleInput)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)

                Button("Send") {
                    let trimmed = consoleInput.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    consoleLog.append("> \(trimmed)")
                    consoleLog.append("[Queued] \(trimmed)")
                    consoleInput = ""
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
    }

    private var generatedServerCfg: String {
        """
        hostname "\(serverName)"
        map \(mapName)
        maxplayers \(maxPlayers)
        mp_roundtime \(roundTimeMinutes)
        rcon_password "\(rconPassword)"
        sv_lan 1
        """
    }

    private var generatedAdminLine: String {
        "\"\(adminSteamId)\" \"\" \"\(adminFlags)\" \"ce\""
    }

    private func saveText(_ content: String, fileName: String) {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            statusBanner = "Could not access Documents folder"
            return
        }
        let targetURL = docs.appendingPathComponent(fileName)
        do {
            try content.write(to: targetURL, atomically: true, encoding: .utf8)
            statusBanner = "Saved \(fileName) to app Documents"
            consoleLog.append("[Saved] \(fileName)")
        } catch {
            statusBanner = "Save failed: \(error.localizedDescription)"
            consoleLog.append("[Error] \(error.localizedDescription)")
        }
    }
}
