import AppKit
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// Live state of the PikPak setup: is Homebrew there, is rclone there, does rclone have a
/// PikPak remote, and does PikPak answer. Re-checked every few seconds while the page is open,
/// so each step ticks itself off as the person finishes it in Terminal.
@MainActor
final class RcloneSetupModel: ObservableObject {
    @Published private(set) var brew: URL?
    @Published private(set) var rclone: URL?
    @Published private(set) var remotes: [Rclone.Remote] = []
    @Published private(set) var checked = false
    /// Last `rclone about` for `checkedSpec`: metrics, or why it failed.
    @Published private(set) var storage: [Metric]?
    @Published private(set) var storageError: String?
    @Published private(set) var checkingStorage = false
    private var checkedSpec: String?

    var pikpakRemotes: [Rclone.Remote] { remotes.filter { $0.type == "pikpak" } }

    /// The remote in use: the chosen one while it still exists, else the first PikPak remote.
    func remote(chosen: String?) -> Rclone.Remote? {
        pikpakRemotes.first { $0.spec == chosen } ?? pikpakRemotes.first
    }

    func isReady(chosen: String?) -> Bool {
        rclone != nil && remote(chosen: chosen) != nil && storage != nil && checkedSpec == remote(chosen: chosen)?.spec
    }

    /// Re-checks everything cheap; asks PikPak (`rclone about`) only when the remote changed
    /// or when `force` is set, so a wrong password isn't retried over and over.
    func refresh(chosen: String?, force: Bool = false) async {
        brew = Rclone.homebrew
        rclone = Rclone.executable
        guard let rclone else {
            remotes = []; storage = nil; storageError = nil; checkedSpec = nil; checked = true
            return
        }
        remotes = (try? await Rclone.remotes(rclone)) ?? []
        checked = true
        guard let spec = remote(chosen: chosen)?.spec else {
            storage = nil; storageError = nil; checkedSpec = nil
            return
        }
        guard force || spec != checkedSpec, !checkingStorage else { return }
        checkingStorage = true
        checkedSpec = spec
        do {
            storage = try await RcloneAboutProvider.about(rclone: rclone, spec: spec)
            storageError = nil
        } catch {
            storage = nil
            storageError = String(describing: error)
        }
        checkingStorage = false
    }
}

/// The guided setup inside PikPak's storage card: four steps, each with a live ✓, and a
/// button that opens Terminal with the command ready to run. Collapses to one line when done.
struct PikPakSetup: View {
    let app: SupportedApp
    @ObservedObject var delegate: AppDelegate
    @ObservedObject var model: RcloneSetupModel
    @State private var showSteps = false

    private var chosen: String? { delegate.entry(for: app)?.option("remote") }
    private var remote: Rclone.Remote? { model.remote(chosen: chosen) }
    private var ready: Bool { model.isReady(chosen: chosen) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if ready {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    Text("Ready with rclone · \(freeText ?? "storage read")").font(.caption)
                    Spacer()
                    Button(showSteps ? "Hide steps" : "Setup steps") { showSteps.toggle() }
                        .buttonStyle(.link).font(.caption)
                }
            } else {
                intro
            }
            if !ready || showSteps { steps }
            if model.pikpakRemotes.count > 1 {
                Picker("PikPak account", selection: Binding(
                    get: { remote?.spec ?? "" },
                    set: { delegate.setOption(app, key: "remote", value: $0) })) {
                    ForEach(model.pikpakRemotes) { Text($0.name).tag($0.spec) }
                }
                .font(.caption)
            }
        }
        .task(id: chosen) {
            // Live re-check while the page is open: quick until it's ready, then rarely.
            while !Task.isCancelled {
                await model.refresh(chosen: chosen)
                try? await Task.sleep(for: .seconds(model.isReady(chosen: chosen) ? 30 : 3))
            }
        }
        // Back from Terminal: if PikPak said no before, ask once more (not on a timer, so a
        // wrong password isn't retried over and over).
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await model.refresh(chosen: chosen, force: model.storageError != nil) }
        }
    }

    private var intro: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle").foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("Set up with your own rclone").font(.caption.weight(.semibold))
                    UnofficialPill()
                }
                Text("PikPak has no public storage API, so SmartDock asks rclone, a free open-source tool. "
                     + "It only reads how much space you use.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var freeText: String? {
        for metric in model.storage ?? [] {
            if case .quantity("Free", let gb, _) = metric {
                let bytes = Int64(gb * 1_000_000_000)
                return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file) + " free"
            }
        }
        return nil
    }

    // MARK: Steps

    @ViewBuilder private var steps: some View {
        let hasBrew = model.brew != nil || model.rclone != nil
        let hasRclone = model.rclone != nil
        let signedIn = remote != nil
        VStack(alignment: .leading, spacing: 8) {
            StepRow(number: 1, state: !model.checked ? .later : hasBrew ? .done : .now,
                    title: "Get Homebrew",
                    detail: model.brew == nil && hasRclone ? "Not needed: rclone is already installed."
                        : hasBrew ? "Installed." : "The free installer most Mac developers use. Terminal asks for your Mac password.") {
                TerminalButtons(name: "Install Homebrew", script: Rclone.homebrewInstall, copy: Rclone.homebrewInstall)
                Link("brew.sh", destination: URL(string: "https://brew.sh")!).font(.caption)
            }
            StepRow(number: 2, state: hasRclone ? .done : hasBrew ? .now : .later,
                    title: "Install rclone",
                    detail: hasRclone ? "Installed." : "One command, about a minute.") {
                let command = Rclone.rcloneInstall(brew: model.brew)
                TerminalButtons(name: "Install rclone", script: command, copy: command)
            }
            StepRow(number: 3, state: signedIn ? .done : hasRclone ? .now : .later,
                    title: "Sign in to PikPak in rclone",
                    detail: signedIn ? "Using rclone's “\(remote!.name)”."
                        : "Terminal asks for your PikPak email and password. They stay in rclone; SmartDock never sees them.\n"
                            // rclone signs in with a password only, not "Continue with Google/Apple".
                            + "Use Google or Apple to sign in? Set a PikPak password first: on PikPak's sign-in screen, "
                            + "tap “Forgot password” and use the same email.") {
                if let rclone = model.rclone {
                    TerminalButtons(name: "Sign in to PikPak",
                                    script: Rclone.signInScript(rclone: rclone, name: Rclone.freeName(taken: model.remotes)),
                                    copy: "rclone config")
                }
            }
            StepRow(number: 4, state: ready ? .done : model.storageError != nil ? .failed : signedIn ? .now : .later,
                    title: "Check PikPak's storage",
                    detail: ready ? "PikPak answered\(freeText.map { ": \($0)" } ?? ".")"
                        : model.checkingStorage ? "Asking PikPak…"
                        : model.storageError.map { "\($0)." } ?? "Happens on its own after step 3.") {
                if model.storageError != nil, let rclone = model.rclone, let remote {
                    Button("Check again") { Task { await model.refresh(chosen: chosen, force: true) } }
                    TerminalButtons(name: "Sign in again",
                                    script: Rclone.signInScript(rclone: rclone, name: remote.name, again: true),
                                    copy: nil)
                }
            }
        }
        .controlSize(.small)
    }
}

/// One numbered step: a circle that turns into a green ✓, a title, one line, and its buttons
/// (shown only while it's the step to do).
private struct StepRow<Actions: View>: View {
    enum Phase { case done, now, later, failed }
    let number: Int
    let state: Phase
    let title: String
    let detail: String
    @ViewBuilder let actions: Actions

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            badge.frame(width: 20, height: 20)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.callout.weight(state == .now || state == .failed ? .semibold : .regular))
                    .foregroundStyle(state == .later ? .secondary : .primary)
                Text(detail).font(.caption).foregroundStyle(state == .failed ? .orange : .secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if state == .now || state == .failed {
                    HStack(spacing: 8) { actions }.padding(.top, 2)
                }
            }
        }
    }

    @ViewBuilder private var badge: some View {
        switch state {
        case .done:
            Image(systemName: "checkmark.circle.fill").font(.system(size: 18)).foregroundStyle(.green)
        case .failed:
            Image(systemName: "exclamationmark.circle.fill").font(.system(size: 18)).foregroundStyle(.orange)
        case .now:
            Circle().fill(Color.accentColor)
                .overlay(Text("\(number)").font(.caption.weight(.bold)).foregroundStyle(.white))
        case .later:
            Circle().strokeBorder(Color.secondary.opacity(0.5), lineWidth: 1.5)
                .overlay(Text("\(number)").font(.caption).foregroundStyle(.secondary))
        }
    }
}

/// "Open in Terminal" (the command ready to run) and a copy button for doing it by hand.
private struct TerminalButtons: View {
    let name: String
    let script: String
    let copy: String?
    @State private var copied = false

    var body: some View {
        Button {
            TerminalLauncher.open(name: name, script: script)
        } label: {
            Label("Open in Terminal", systemImage: "terminal")
        }
        .buttonStyle(.borderedProminent)
        if let copy {
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(copy, forType: .string)
                copied = true
            } label: {
                Label(copied ? "Copied" : "Copy command", systemImage: copied ? "checkmark" : "doc.on.doc")
            }
            .help(copy)
        }
    }
}

struct UnofficialPill: View {
    var body: some View {
        Text("Unofficial")
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 5).padding(.vertical, 1)
            .background(Capsule().fill(Color.orange.opacity(0.15)))
            .foregroundStyle(.orange)
            .help("Uses an undocumented source that can change or stop working without notice.")
    }
}

/// Opens Terminal running a short script, the person watching. The script is written to a
/// .command file in SmartDock's own folder and opened with Terminal, so no permission to
/// control Terminal is needed.
enum TerminalLauncher {
    static func open(name: String, script: String) {
        let fm = FileManager.default
        let folder = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SmartDock/Terminal", isDirectory: true)
        let file = folder.appendingPathComponent(name.replacingOccurrences(of: " ", with: "-") + ".command")
        do {
            try fm.createDirectory(at: folder, withIntermediateDirectories: true)
            try ("#!/bin/zsh\n" + script + "\n").write(to: file, atomically: true, encoding: .utf8)
            try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: file.path)
        } catch {
            NSLog("SmartDock: couldn't write the Terminal step: \(error)")
            return
        }
        guard let terminal = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal") else { return }
        NSWorkspace.shared.open([file], withApplicationAt: terminal, configuration: NSWorkspace.OpenConfiguration())
    }
}
