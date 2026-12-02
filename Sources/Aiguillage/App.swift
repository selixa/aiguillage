import SwiftUI
import ServiceManagement
import AiguillageCore

/// Localized string with format arguments (English keys, translations in *.lproj).
func L(_ key: String, _ args: CVarArg...) -> String {
    String(format: NSLocalizedString(key, comment: ""), arguments: args)
}

@MainActor
final class Model: ObservableObject {
    static let shared = Model()
    @Published var config = Store.load() { didSet { Store.save(config) } }
    @Published var profiles: [ChromeProfile] = []
    @Published var profileError: String?
    @Published var last = ""
    @Published var isDefaultBrowser = false
    /// Host of the last link that no rule handled.
    @Published var unmatchedHost: String?

    init() { refreshProfiles(); refreshDefaultBrowser() }

    var chromeAccessOK: Bool { profileError == nil }
    var needsSetup: Bool { !chromeAccessOK || !isDefaultBrowser }

    /// Installs the native host manifest if the app bundles AiguillageHost.
    func installBridge() {
        let host = Bundle.main.bundleURL.appendingPathComponent("Contents/MacOS/AiguillageHost").path
        if FileManager.default.isExecutableFile(atPath: host) { Chrome.installNativeHost(hostPath: host) }
    }

    func revealExtension() {
        let dir = Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/extension")
        NSWorkspace.shared.activateFileViewerSelecting([dir])
    }

    func refreshDefaultBrowser() {
        let app = NSWorkspace.shared.urlForApplication(toOpen: URL(string: "https://example.com")!)
        isDefaultBrowser = app.flatMap { Bundle(url: $0)?.bundleIdentifier } == Bundle.main.bundleIdentifier
    }

    /// macOS shows its own confirmation; we re-read the state afterwards.
    func makeDefaultBrowser() {
        let ws = NSWorkspace.shared
        for scheme in ["http", "https"] {
            ws.setDefaultApplication(at: Bundle.main.bundleURL, toOpenURLsWithScheme: scheme) { [weak self] _ in
                Task { @MainActor in self?.refreshDefaultBrowser() }
            }
        }
    }

    func refreshProfiles() {
        var err: String?
        let found = Chrome.profiles(error: &err)
        profileError = err
        if let found { Store.saveProfiles(found) }
        installBridge()
        // On failure, keep at least the profiles already used by the rules.
        var list = found ?? [ChromeProfile(dir: "Default", name: "Default", email: "")]
        for d in Set(config.rules.map(\.profile) + [config.defaultProfile]) where !list.contains(where: { $0.dir == d }) {
            list.append(ChromeProfile(dir: d, name: d, email: ""))
        }
        profiles = list
    }

    /// Asks the user for the Chrome folder: picking it counts as the macOS permission.
    func grantAccess() {
        let panel = NSOpenPanel()
        panel.directoryURL = Chrome.localState.deletingLastPathComponent()
        panel.canChooseDirectories = true; panel.canChooseFiles = false
        panel.message = L("Select the \"Chrome\" folder so the app can read your profiles")
        panel.prompt = L("Allow")
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK { refreshProfiles() }
    }

    func route(_ url: URL) {
        let profile = config.enabled
            ? Matcher.profile(for: url.absoluteString, rules: config.rules, default: config.defaultProfile)
            : config.defaultProfile
        last = "\(url.host ?? url.absoluteString) → \(profile)"
        let matched = config.enabled && config.rules.contains { Matcher.matches(prefix: $0.prefix, url: url.absoluteString) }
        unmatchedHost = matched ? nil : url.host
        if !Chrome.open(url, profile: profile) { last = L("Failed: Chrome not found") }
    }

    func name(_ dir: String) -> String { profiles.first { $0.dir == dir }?.label ?? L("%@ (not found)", dir) }
}

/// Window managed by hand: a SwiftUI `Window` scene reopens on every incoming link.
@MainActor
enum RulesWindow {
    static var window: NSWindow?
    static func show(_ model: Model) {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: RulesView().environmentObject(model)))
            w.title = L("Routing rules")
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func application(_ application: NSApplication, open urls: [URL]) {
        Task { @MainActor in urls.filter { $0.scheme?.hasPrefix("http") == true }.forEach(Model.shared.route) }
    }
}

@main
struct AiguillageApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject var model = Model.shared

    var body: some Scene {
        MenuBarExtra("Aiguillage", systemImage: "arrow.triangle.branch") {
            Toggle("Routing enabled", isOn: $model.config.enabled)
            Picker("Default profile", selection: $model.config.defaultProfile) {
                ForEach(model.profiles) { Text($0.label).tag($0.dir) }
            }
            Divider()
            Button("Rules…") { RulesWindow.show(model) }
            if !model.last.isEmpty { Text(L("Last: %@", model.last)) }
            if let host = model.unmatchedHost {
                Menu {
                    ForEach(model.profiles) { p in
                        Button(p.label) {
                            model.config.rules.append(Rule(prefix: host, profile: p.dir))
                            model.unmatchedHost = nil
                            model.last = "\(host) → \(p.dir)"
                        }
                    }
                } label: { Text(L("Add https://%@/ to…", host)) }
            }
            Button("Chrome extension…") { model.revealExtension() }
            Divider()
            Button("Quit") { NSApp.terminate(nil) }.keyboardShortcut("q")
        }
    }
}

struct RulesView: View {
    @EnvironmentObject var model: Model
    @State var testURL = ""
    @State var postponed = false
    @State var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("If the URL starts with… open in profile:").font(.headline)
            List {
                ForEach($model.config.rules) { $rule in
                    HStack {
                        TextField("e.g. alan.com/admin", text: $rule.prefix)
                        Picker("", selection: $rule.profile) {
                            ForEach(model.profiles) { Text($0.label).tag($0.dir) }
                            if !model.profiles.contains(where: { $0.dir == rule.profile }) {
                                Text(L("%@ (not found)", rule.profile)).tag(rule.profile)
                            }
                        }.labelsHidden().frame(width: 220)
                        Button { model.config.rules.removeAll { $0.id == rule.id } } label: { Image(systemName: "trash") }
                            .buttonStyle(.borderless)
                    }
                }
                .onMove { model.config.rules.move(fromOffsets: $0, toOffset: $1) }
            }
            .frame(minHeight: 180)
            HStack {
                Button("Add a rule") {
                    model.config.rules.append(Rule(prefix: "", profile: model.config.defaultProfile))
                }
                Button("Reload profiles") { model.refreshProfiles() }
                Spacer()
                Text("Drag to reorder: the first matching rule wins.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            HStack {
                TextField("Test a URL", text: $testURL)
                Text(testURL.isEmpty ? "" : "→ " + model.name(
                    Matcher.profile(for: testURL, rules: model.config.rules, default: model.config.defaultProfile)))
            }
            Toggle("Launch at login", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { on in
                    try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                }
        }
        .padding()
        .frame(width: 640)
        .sheet(isPresented: Binding(get: { model.needsSetup && !postponed }, set: { _ in })) {
            SetupView(postpone: { postponed = true }).environmentObject(model)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.refreshProfiles(); model.refreshDefaultBrowser()
        }
    }
}

struct SetupView: View {
    @EnvironmentObject var model: Model
    let postpone: () -> Void

    func step(_ ok: Bool, _ title: LocalizedStringKey, _ detail: LocalizedStringKey, _ action: LocalizedStringKey,
              _ run: @escaping () -> Void) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: ok ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(ok ? .green : .secondary).font(.title2)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.callout).foregroundStyle(.secondary)
                if !ok { Button(action, action: run) }
            }
            Spacer()
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Last steps").font(.title2.bold())
            step(model.chromeAccessOK, "Read Chrome profiles",
                 "macOS needs your permission to list your profiles.",
                 "Allow access to Chrome…") { model.grantAccess() }
            step(model.isDefaultBrowser, "Default browser",
                 "To receive links clicked in other apps.",
                 "Set as default browser") { model.makeDefaultBrowser() }
            HStack { Spacer(); Button("Later", action: postpone) }
        }
        .padding(24)
        .frame(width: 440)
    }
}
