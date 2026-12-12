import SwiftUI

struct LauncherEntry: Identifiable {
    let id = UUID()
    let name: String
    let isDirectory: Bool
    let sizeBytes: Int64?
}

struct ContentView: View {
    @State private var entries: [LauncherEntry] = []
    @State private var showGamePicker = false
    @State private var selectedGame: String? = nil
    @State private var showLaunchSheet = false

    @State private var immersiveMode = true
    @State private var enableBots = true
    @State private var launchArgs = "-console -game cstrike"
    @State private var statusMessage = "Готов за стартиране"

    private var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Folders")) {
                    let folders = entries.filter { $0.isDirectory }
                    if folders.isEmpty {
                        Text("Постави cstrike и valve в контейнера във Файлове")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(folders) { folder in
                            HStack {
                                Image(systemName: "folder")
                                    .foregroundColor(.blue)
                                Text(folder.name)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }

                Section(header: Text("Files")) {
                    let files = entries.filter { !$0.isDirectory }
                    if files.isEmpty {
                        Text("Няма файлове в корена на Documents")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(files) { file in
                            HStack {
                                Image(systemName: "doc.text")
                                    .foregroundColor(.blue)
                                Text(file.name)
                                Spacer()
                                if let bytes = file.sizeBytes {
                                    Text("\(bytes) B")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }

                Section(footer: Text(statusMessage).font(.caption).foregroundColor(.secondary)) {
                    EmptyView()
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Documents")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Launch") {
                        showGamePicker = true
                    }
                    .font(.body.weight(.semibold))
                }
            }
            .onAppear {
                setupAddonStructureIfNeeded()
                refreshEntries()
            }
            .confirmationDialog("Select Game", isPresented: $showGamePicker, titleVisibility: .visible) {
                Button("cstrike") {
                    prepareLaunch(for: "cstrike")
                }
                Button("valve") {
                    prepareLaunch(for: "valve")
                }
                Button("Cancel", role: .cancel) {}
            }
            .sheet(isPresented: $showLaunchSheet) {
                VStack(spacing: 18) {
                    Text("Launch \(selectedGame ?? "cstrike")")
                        .font(.headline)
                        .padding(.top, 12)

                    Toggle("Immersive Mode", isOn: $immersiveMode)
                        .padding(.horizontal)

                    Toggle("Enable Bots", isOn: $enableBots)
                        .padding(.horizontal)

                    TextField("-console -game cstrike", text: $launchArgs)
                        .textFieldStyle(.roundedBorder)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .padding(.horizontal)

                    Spacer()

                    Divider()

                    HStack(spacing: 0) {
                        Button("Cancel") {
                            showLaunchSheet = false
                        }
                        .frame(maxWidth: .infinity, maxHeight: 48)

                        Divider()
                            .frame(height: 48)

                        Button("Launch") {
                            executeLaunch()
                        }
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity, maxHeight: 48)
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }

    private func prepareLaunch(for game: String) {
        selectedGame = game
        let botFlag = enableBots ? " +bot_quota 8" : " +bot_quota 0"
        launchArgs = "-console -game \(game)\(botFlag)"
        showLaunchSheet = true
    }

    private func executeLaunch() {
        let game = selectedGame ?? "cstrike"
        writeServerAndBotState(game: game, botsEnabled: enableBots)
        statusMessage = "Стартиран профил: \(game) | \(launchArgs)"
        showLaunchSheet = false
    }

    private func refreshEntries() {
        let fm = FileManager.default
        guard let items = try? fm.contentsOfDirectory(at: documentsURL, includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey], options: [.skipsHiddenFiles]) else {
            entries = []
            return
        }

        entries = items.compactMap { url in
            let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey])
            let isDir = values?.isDirectory ?? false
            let size = isDir ? nil : Int64(values?.fileSize ?? 0)
            return LauncherEntry(name: url.lastPathComponent, isDirectory: isDir, sizeBytes: size)
        }
        .sorted { a, b in
            if a.isDirectory != b.isDirectory {
                return a.isDirectory && !b.isDirectory
            }
            return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
        }
    }

    private func setupAddonStructureIfNeeded() {
        let fm = FileManager.default
        let cstrike = documentsURL.appendingPathComponent("cstrike")
        let valve = documentsURL.appendingPathComponent("valve")
        let downloads = documentsURL.appendingPathComponent("cstrike_downloads")

        let dirs = [
            cstrike,
            valve,
            downloads,
            cstrike.appendingPathComponent("addons"),
            cstrike.appendingPathComponent("addons/metamod"),
            cstrike.appendingPathComponent("addons/amxmodx"),
            cstrike.appendingPathComponent("addons/amxmodx/plugins"),
            cstrike.appendingPathComponent("addons/amxmodx/configs"),
            cstrike.appendingPathComponent("addons/yapb")
        ]

        for dir in dirs {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        let serverCfg = cstrike.appendingPathComponent("server.cfg")
        if !fm.fileExists(atPath: serverCfg.path) {
            let content = """
            // Zombie + FastDL + YaPB базов шаблон
            mp_roundtime 4
            sv_lan 1
            sv_allowdownload 1
            sv_allowupload 1
            sv_downloadurl "https://YOUR-FASTDL-LINK-HERE/cstrike/"

            // YaPB / ботове
            bot_quota 8
            bot_join_after_player 1
            """
            try? content.write(to: serverCfg, atomically: true, encoding: .utf8)
        }

        let pluginsIni = cstrike.appendingPathComponent("addons/amxmodx/configs/plugins.ini")
        if !fm.fileExists(atPath: pluginsIni.path) {
            let content = """
            ; Базови плъгини на AMX Mod X
            admin.amxx
            admincmd.amxx
            menufront.amxx
            cmdmenu.amxx
            mapsmenu.amxx
            pluginmenu.amxx

            ; Компилирани плъгини (.amxx в cstrike/addons/amxmodx/plugins/)
            ; zombie_plague40.amxx
            ; vip_system.amxx
            """
            try? content.write(to: pluginsIni, atomically: true, encoding: .utf8)
        }

        let usersIni = cstrike.appendingPathComponent("addons/amxmodx/configs/users.ini")
        if !fm.fileExists(atPath: usersIni.path) {
            let content = """
            ; Формат: "Име или SteamID" "Парола" "Флагове" "Тип"
            "AdminName" "changeme_admin_pass" "abcdefghijklmnopqrstu" "a"
            "VIPName"   "changeme_vip_pass"   "bit"                  "a"
            """
            try? content.write(to: usersIni, atomically: true, encoding: .utf8)
        }

        let metamodPlugins = cstrike.appendingPathComponent("addons/metamod/plugins.ini")
        if !fm.fileExists(atPath: metamodPlugins.path) {
            let content = """
            ; Metamod модули
            ; Сложи тук съвместимите модули за сървъра/мода
            """
            try? content.write(to: metamodPlugins, atomically: true, encoding: .utf8)
        }
    }

    private func writeServerAndBotState(game: String, botsEnabled: Bool) {
        guard game == "cstrike" else { return }
        let serverCfg = documentsURL.appendingPathComponent("cstrike/server.cfg")
        if var existing = try? String(contentsOf: serverCfg, encoding: .utf8) {
            let targetQuota = botsEnabled ? "bot_quota 8" : "bot_quota 0"
            if existing.contains("bot_quota ") {
                existing = existing.replacingOccurrences(
                    of: #"bot_quota\s+\d+"#,
                    with: targetQuota,
                    options: .regularExpression
                )
            } else {
                existing += "\n\(targetQuota)\n"
            }
            try? existing.write(to: serverCfg, atomically: true, encoding: .utf8)
        }
    }
}
