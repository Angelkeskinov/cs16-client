import SwiftUI

struct ContentView: View {
    @State private var items: [String] = []
    @State private var selectedMode: String = "cstrike"
    @State private var showGameChoice = false
    @State private var showLaunchDialog = false
    @State private var enableBots = true
    @State private var launchCommand = "-console -game cstrike"

    private var docsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Game Mode")) {
                    Button("Select: cstrike") {
                        selectedMode = "cstrike"
                        prepareFiles()
                    }
                    Button("Select: valve") {
                        selectedMode = "valve"
                        prepareFiles()
                    }
                }

                Section(header: Text("Documents (\(selectedMode.uppercased()))")) {
                    ForEach(items, id: \.self) { name in
                        Text(name)
                    }
                }
            }
            .navigationTitle("Documents")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Launch") {
                        showGameChoice = true
                    }
                }
            }
            .onAppear {
                prepareFiles()
            }
            .confirmationDialog("Select Game", isPresented: $showGameChoice) {
                Button("cstrike") {
                    openLaunchFor("cstrike")
                }
                Button("valve") {
                    openLaunchFor("valve")
                }
                Button("Cancel", role: .cancel) {}
            }
            .sheet(isPresented: $showLaunchDialog) {
                VStack(spacing: 16) {
                    Text("Launch \(selectedMode)")
                        .font(.headline)
                        .padding(.top, 16)

                    Toggle("Enable Bots", isOn: $enableBots)
                        .padding(.horizontal)

                    TextField("-console -game cstrike", text: $launchCommand)
                        .textFieldStyle(.roundedBorder)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .padding(.horizontal)

                    Spacer()

                    HStack {
                        Button("Cancel") {
                            showLaunchDialog = false
                        }
                        .frame(maxWidth: .infinity)

                        Button("Launch") {
                            saveBotSetting()
                            showLaunchDialog = false
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding()
                }
            }
        }
    }

    private func openLaunchFor(_ mode: String) {
        selectedMode = mode
        launchCommand = "-console -game \(mode)"
        showLaunchDialog = true
    }

    private func saveBotSetting() {
        let serverCfg = docsURL.appendingPathComponent("cstrike/server.cfg")
        if var text = try? String(contentsOf: serverCfg, encoding: .utf8) {
            let line = enableBots ? "bot_quota 8" : "bot_quota 0"
            if let range = text.range(of: "bot_quota 8") {
                text.replaceSubrange(range, with: line)
            } else if let range = text.range(of: "bot_quota 0") {
                text.replaceSubrange(range, with: line)
            }
            try? text.write(to: serverCfg, atomically: true, encoding: .utf8)
        }
    }

    private func prepareFiles() {
        let fm = FileManager.default
        let cstrike = docsURL.appendingPathComponent("cstrike")
        let valve = docsURL.appendingPathComponent("valve")
        let downloads = docsURL.appendingPathComponent("cstrike_downloads")
        let pluginsDir = cstrike.appendingPathComponent("addons/amxmodx/plugins")
        let configsDir = cstrike.appendingPathComponent("addons/amxmodx/configs")
        let metamodDir = cstrike.appendingPathComponent("addons/metamod")
        let yapbDir = cstrike.appendingPathComponent("addons/yapb")

        for dir in [cstrike, valve, downloads, pluginsDir, configsDir, metamodDir, yapbDir] {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        let serverCfg = cstrike.appendingPathComponent("server.cfg")
        if !fm.fileExists(atPath: serverCfg.path) {
            let txt = "mp_roundtime 4\nsv_lan 1\nsv_allowdownload 1\nsv_allowupload 1\nsv_downloadurl \"https://YOUR-FASTDL-LINK-HERE/cstrike/\"\nbot_quota 8\n"
            try? txt.write(to: serverCfg, atomically: true, encoding: .utf8)
        }

        let pluginsIni = configsDir.appendingPathComponent("plugins.ini")
        if !fm.fileExists(atPath: pluginsIni.path) {
            let txt = "admin.amxx\nadmincmd.amxx\n; zombie_plague40.amxx\n; vip_system.amxx\n"
            try? txt.write(to: pluginsIni, atomically: true, encoding: .utf8)
        }

        let usersIni = configsDir.appendingPathComponent("users.ini")
        if !fm.fileExists(atPath: usersIni.path) {
            let txt = "\"AdminName\" \"changeme_admin_pass\" \"abcdefghijklmnopqrstu\" \"a\"\n\"VIPName\" \"changeme_vip_pass\" \"bit\" \"a\"\n"
            try? txt.write(to: usersIni, atomically: true, encoding: .utf8)
        }

        let names = (try? fm.contentsOfDirectory(atPath: docsURL.path)) ?? []
        items = names.sorted()
    }
}
