import SwiftUI

struct ContentView: View {
    struct AddonPack: Identifiable {
        let id = UUID()
        let title: String
        let subtitle: String
        let fileName: String
        let modePreset: GameMode
        let content: String
    }

    enum GameMode: String, CaseIterable, Identifiable {
        case classic = "Classic"
        case zombiePlague = "Zombie Plague"
        case zombieEscape = "Zombie Escape"
        case deathmatch = "Deathmatch"

        var id: String { rawValue }

        var defaultMap: String {
            switch self {
            case .classic: return "de_dust2"
            case .zombiePlague: return "zm_assault"
            case .zombieEscape: return "ze_predator"
            case .deathmatch: return "de_inferno"
            }
        }

        var defaultRoundMinutes: Int {
            switch self {
            case .zombieEscape: return 4
            case .zombiePlague: return 5
            case .classic: return 4
            case .deathmatch: return 10
            }
        }

        var extraCommands: [String] {
            switch self {
            case .classic:
                return ["mp_friendlyfire 0", "mp_freezetime 3"]
            case .zombiePlague:
                return ["zp_delay 10", "zp_lighting \"b\"", "zp_zombie_hp 1500"]
            case .zombieEscape:
                return ["ze_escape_countdown 15", "sv_airaccelerate 100", "mp_freezetime 2"]
            case .deathmatch:
                return ["mp_freezetime 0", "mp_respawn_on_death 1"]
            }
        }
    }

    @State private var selectedTab = 0
    @State private var selectedMode: GameMode = .zombieEscape
    @State private var serverName = "CSMetaX / Nexora LAN"
    @State private var mapName = "ze_predator"
    @State private var maxPlayers = 16
    @State private var roundTimeMinutes = 4
    @State private var rconPassword = "csmetax_rcon"
    @State private var lanMode = true

    @State private var adminSteamId = "STEAM_0:1:123456"
    @State private var adminFlags = "abcdefghijklmnopqrstu"

    @State private var consoleInput = ""
    @State private var consoleLog: [String] = [
        "[CSMetaX] iOS Launcher initialized (sandboxed mode).",
        "[CSMetaX] Addons tab ready: generates config/preset packs in Documents."
    ]
    @State private var statusMessage = "Ready — select mode, map, addons or tap Launch"

    private let popularMaps = [
        "de_dust2",
        "de_inferno",
        "de_nuke",
        "zm_assault",
        "ze_predator",
        "ze_jurassic_park"
    ]

    private let addonPacks: [AddonPack] = [
        AddonPack(
            title: "Zombie Escape (4m Round)",
            subtitle: "4-min round, escape countdown & airaccelerate preset",
            fileName: "addon_ze_4min.cfg",
            modePreset: .zombieEscape,
            content: """
            // CSMetaX Addon Pack: Zombie Escape (4 min)
            mp_roundtime 4
            ze_escape_countdown 15
            sv_airaccelerate 100
            mp_freezetime 2
            """
        ),
        AddonPack(
            title: "Zombie Plague Config",
            subtitle: "Zombie HP, lighting & infection delay preset",
            fileName: "addon_zombie_plague.cfg",
            modePreset: .zombiePlague,
            content: """
            // CSMetaX Addon Pack: Zombie Plague
            mp_roundtime 5
            zp_delay 10
            zp_lighting "b"
            zp_zombie_hp 1500
            """
        ),
        AddonPack(
            title: "AMXX Admin Pack",
            subtitle: "Sample admin entries & access flags template",
            fileName: "addon_admins.ini",
            modePreset: .classic,
            content: """
            ; CSMetaX Admin Pack Template
            "STEAM_0:1:123456" "" "abcdefghijklmnopqrstu" "ce"
            """
        ),
        AddonPack(
            title: "LAN Server Starter",
            subtitle: "Local network settings (sv_lan 1) & basic rules",
            fileName: "addon_lan_starter.cfg",
            modePreset: .classic,
            content: """
            // CSMetaX LAN Server Starter
            sv_lan 1
            mp_roundtime 4
            mp_freezetime 3
            mp_friendlyfire 0
            """
        )
    ]

    var body: some View {
        ZStack {
            Color(red: 0.06, green: 0.07, blue: 0.10)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar

                TabView(selection: $selectedTab) {
                    launcherTab
                        .tag(0)

                    addonsTab
                        .tag(1)

                    configTab
                        .tag(2)

                    consoleTab
                        .tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                bottomBar
            }
        }
        .preferredColorScheme(.dark)
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("CSMETAX LAUNCHER")
                    .font(.system(.headline, design: .monospaced))
                    .fontWeight(.bold)
                    .foregroundColor(.orange)

                Text("CS 1.6 • iOS Addons, Configs & Xash3D")
                    .font(.caption2)
                    .foregroundColor(.gray)
            }

            Spacer()

            Text(selectedMode.rawValue.uppercased())
                .font(.system(.caption2, design: .monospaced))
                .fontWeight(.semibold)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.orange.opacity(0.18))
                .foregroundColor(.orange)
                .cornerRadius(6)
        }
        .padding(.horizontal)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Color(red: 0.10, green: 0.11, blue: 0.15))
    }

    private var launcherTab: some View {
        ScrollView {
            VStack(spacing: 14) {
                cardBox(title: "GAME MODE") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(GameMode.allCases) { mode in
                            Button {
                                selectedMode = mode
                                mapName = mode.defaultMap
                                roundTimeMinutes = mode.defaultRoundMinutes
                                statusMessage = "Switched preset to \(mode.rawValue)"
                                consoleLog.append("[Preset] Loaded \(mode.rawValue) (\(mode.defaultMap), \(mode.defaultRoundMinutes)m)")
                            } label: {
                                Text(mode.rawValue)
                                    .font(.system(.subheadline, design: .monospaced))
                                    .fontWeight(.semibold)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(selectedMode == mode ? Color.orange : Color(red: 0.16, green: 0.18, blue: 0.24))
                                    .foregroundColor(selectedMode == mode ? .black : .white)
                                    .cornerRadius(8)
                            }
                        }
                    }
                }

                cardBox(title: "MAP & LAUNCH PARAMS") {
                    VStack(alignment: .leading, spacing: 10) {
                        TextField("Map name (e.g. de_dust2, ze_predator)", text: $mapName)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(popularMaps, id: \.self) { map in
                                    Button(map) {
                                        mapName = map
                                    }
                                    .font(.system(.caption, design: .monospaced))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(mapName == map ? Color.orange.opacity(0.3) : Color(red: 0.16, green: 0.18, blue: 0.24))
                                    .foregroundColor(mapName == map ? .orange : .gray)
                                    .cornerRadius(6)
                                }
                            }
                        }

                        Stepper("Max Players: \(maxPlayers)", value: $maxPlayers, in: 2...32)
                            .font(.system(.subheadline, design: .monospaced))

                        Stepper("Round Time: \(roundTimeMinutes) min", value: $roundTimeMinutes, in: 1...15)
                            .font(.system(.subheadline, design: .monospaced))

                        Toggle("LAN Mode (sv_lan 1)", isOn: $lanMode)
                            .font(.system(.subheadline, design: .monospaced))
                            .tint(.orange)
                    }
                }

                cardBox(title: "LAUNCH COMMAND") {
                    Text(launchCommandLine)
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundColor(.green)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button {
                    launchAction()
                } label: {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("LAUNCH CS 1.6")
                            .fontWeight(.bold)
                    }
                    .font(.system(.headline, design: .monospaced))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.orange)
                    .foregroundColor(.black)
                    .cornerRadius(10)
                }

                Text(statusMessage)
                    .font(.caption)
                    .foregroundColor(.gray)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding()
        }
    }

    private var addonsTab: some View {
        ScrollView {
            VStack(spacing: 12) {
                cardBox(title: "ADDONS & PRESET DOWNLOADS (SAVES TO DOCUMENTS)") {
                    Text("Tap Download to apply preset and save the config file into the app's Documents folder.")
                        .font(.caption)
                        .foregroundColor(.gray)
                }

                ForEach(addonPacks) { pack in
                    cardBox(title: pack.title.uppercased()) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(pack.subtitle)
                                .font(.caption)
                                .foregroundColor(.gray)

                            Text("File: \(pack.fileName)")
                                .font(.system(.caption2, design: .monospaced))
                                .foregroundColor(.green)

                            Button {
                                downloadAddon(pack)
                            } label: {
                                HStack {
                                    Image(systemName: "arrow.down.circle.fill")
                                    Text("Download \(pack.fileName)")
                                        .fontWeight(.semibold)
                                }
                                .font(.system(.subheadline, design: .monospaced))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color.orange)
                                .foregroundColor(.black)
                                .cornerRadius(8)
                            }
                        }
                    }
                }

                Text(statusMessage)
                    .font(.caption)
                    .foregroundColor(.gray)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding()
        }
    }

    private var configTab: some View {
        ScrollView {
            VStack(spacing: 14) {
                cardBox(title: "SERVER & RCON") {
                    VStack(spacing: 10) {
                        TextField("Server Hostname", text: $serverName)
                            .textFieldStyle(.roundedBorder)

                        SecureField("RCON Password", text: $rconPassword)
                            .textFieldStyle(.roundedBorder)

                        Text(generatedServerCfg)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.white.opacity(0.9))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(Color.black.opacity(0.35))
                            .cornerRadius(8)

                        Button("Save server.cfg to Documents") {
                            saveText(generatedServerCfg, fileName: "server.cfg")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                    }
                }

                cardBox(title: "ADMIN ENTRY") {
                    VStack(spacing: 10) {
                        TextField("SteamID / Auth", text: $adminSteamId)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)

                        TextField("Flags (e.g. abcdefghijklmnopqrstu)", text: $adminFlags)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)

                        Text(generatedAdminLine)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.yellow)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Button("Save admin.cfg to Documents") {
                            saveText(generatedAdminLine, fileName: "admin.cfg")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                    }
                }
            }
            .padding()
        }
    }

    private var consoleTab: some View {
        VStack(spacing: 10) {
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(consoleLog.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(line.hasPrefix("[Error]") ? .red : .green)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
            }
            .background(Color.black.opacity(0.45))
            .cornerRadius(10)

            HStack {
                TextField("Command (e.g. mp_roundtime 4)", text: $consoleInput)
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
                .tint(.orange)
            }
        }
        .padding()
    }

    private var bottomBar: some View {
        HStack {
            tabButton(title: "Launcher", icon: "gamecontroller.fill", index: 0)
            tabButton(title: "Addons", icon: "square.stack.3d.down.right.fill", index: 1)
            tabButton(title: "Configs", icon: "doc.text.fill", index: 2)
            tabButton(title: "Console", icon: "terminal.fill", index: 3)
        }
        .padding(.vertical, 8)
        .background(Color(red: 0.10, green: 0.11, blue: 0.15))
    }

    private func tabButton(title: String, icon: String, index: Int) -> some View {
        Button {
            selectedTab = index
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                Text(title)
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .foregroundColor(selectedTab == index ? .orange : .gray)
        }
    }

    private func cardBox<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(.caption, design: .monospaced))
                .fontWeight(.bold)
                .foregroundColor(.orange)

            content()
        }
        .padding()
        .background(Color(red: 0.12, green: 0.13, blue: 0.18))
        .cornerRadius(10)
    }

    private var launchCommandLine: String {
        "-game cstrike +maxplayers \(maxPlayers) +map \(mapName.isEmpty ? "de_dust2" : mapName) +sv_lan \(lanMode ? 1 : 0)"
    }

    private var generatedServerCfg: String {
        let extras = selectedMode.extraCommands.joined(separator: "\n")
        return """
        // Generated by CSMetaX Launcher (\(selectedMode.rawValue))
        hostname "\(serverName)"
        map \(mapName.isEmpty ? "de_dust2" : mapName)
        maxplayers \(maxPlayers)
        mp_roundtime \(roundTimeMinutes)
        rcon_password "\(rconPassword)"
        sv_lan \(lanMode ? 1 : 0)
        \(extras)
        """
    }

    private var generatedAdminLine: String {
        "\"\(adminSteamId)\" \"\" \"\(adminFlags)\" \"ce\""
    }

    private func downloadAddon(_ pack: AddonPack) {
        selectedMode = pack.modePreset
        mapName = pack.modePreset.defaultMap
        roundTimeMinutes = pack.modePreset.defaultRoundMinutes
        saveText(pack.content, fileName: pack.fileName)
        consoleLog.append("[Addon] Downloaded & applied \(pack.title) -> \(pack.fileName)")
    }

    private func launchAction() {
        saveText(generatedServerCfg, fileName: "server.cfg")
        consoleLog.append("[Launch] \(launchCommandLine)")

        if let xashURL = URL(string: "xash3d://"), UIApplication.shared.canOpenURL(xashURL) {
            UIApplication.shared.open(xashURL)
            statusMessage = "Saved server.cfg and opening Xash3D..."
        } else {
            statusMessage = "Saved server.cfg to Documents (Xash3D URL scheme not registered)"
        }
    }

    private func saveText(_ content: String, fileName: String) {
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            statusMessage = "Could not access Documents folder"
            consoleLog.append("[Error] Could not access Documents folder")
            return
        }
        let targetURL = docs.appendingPathComponent(fileName)
        do {
            try content.write(to: targetURL, atomically: true, encoding: .utf8)
            statusMessage = "Saved \(fileName) to Documents"
            consoleLog.append("[Saved] \(fileName)")
        } catch {
            statusMessage = "Save failed: \(error.localizedDescription)"
            consoleLog.append("[Error] \(error.localizedDescription)")
        }
    }
}
    
