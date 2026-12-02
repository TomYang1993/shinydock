import AppKit
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

/// Live state of the PikPak setup: is the PikPak CLI installed, is it signed in, and does
/// PikPak answer. Re-checked every few seconds while the page is open, so each step ticks
/// itself off as the person finishes it in Terminal or the browser.
@MainActor
final class PikPakSetupModel: ObservableObject {
    @Published private(set) var brew: URL?
    @Published private(set) var pikpak: URL?
    @Published private(set) var signedIn = false
    @Published private(set) var checked = false
    /// Last status check: metrics, or why it failed.
    @Published private(set) var storage: [Metric]?
    @Published private(set) var storageError: String?
    @Published private(set) var checkingStorage = false
    private var askedOnce = false

    var isReady: Bool { pikpak != nil && storage != nil }

    /// Re-checks the cheap things (files on disk); asks PikPak only once the CLI is signed in,
    /// and after that only when `force` is set, so it isn't asked over and over.
    func refresh(force: Bool = false) async {
        brew = PikPakCLI.homebrew
        pikpak = PikPakCLI.executable
        signedIn = pikpak != nil && PikPakCLI.hasSavedSignIn
        checked = true
        guard let pikpak, signedIn else {
            storage = nil; storageError = nil; askedOnce = false
            return
        }
        guard force || !askedOnce, !checkingStorage else { return }
        askedOnce = true
        checkingStorage = true
        do {
            storage = try await PikPakStorageProvider.check(pikpak)
            storageError = nil
        } catch {
            storage = nil
            storageError = String(describing: error)
        }
        checkingStorage = false
    }
}

/// The guided setup inside PikPak's storage card: three steps, each with a live ✓, and a
/// button that opens Terminal with the command ready to run. Collapses to one line when done.
struct PikPakSetup: View {
    @ObservedObject var model: PikPakSetupModel
    @State private var showSteps = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if model.isReady {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    Text("Ready with the PikPak CLI · \(freeText ?? "storage read")").font(.caption)
                    Spacer()
                    Button(showSteps ? "Hide steps" : "Setup steps") { showSteps.toggle() }
                        .buttonStyle(.link).font(.caption)
                }
            } else {
                intro
            }
            if !model.isReady || showSteps { steps }
        }
        .task {
            // Live re-check while the page is open: quick until it's ready, then rarely.
            while !Task.isCancelled {
                await model.refresh()
                try? await Task.sleep(for: .seconds(model.isReady ? 60 : 3))
            }
        }
        // Back from Terminal or the browser: if PikPak didn't answer before, ask once more.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await model.refresh(force: model.storageError != nil) }
        }
    }

    private var intro: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle").foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 3) {
                Text("Set up with PikPak's official command-line tool").font(.caption.weight(.semibold))
                Text("You sign in with it in your browser (Google works too). SmartDock only asks it how much space you use.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var freeText: String? {
        for metric in model.storage ?? [] {
            if case .quantity(let label, let gb, _) = metric, label == "Free" || label == "Stored" {
                let size = ByteCountFormatter.string(fromByteCount: Int64(gb * 1_000_000_000), countStyle: .file)
                return label == "Free" ? "\(size) free" : "\(size) stored"
            }
        }
        return nil
    }

    // MARK: Steps

    @ViewBuilder private var steps: some View {
        let installed = model.pikpak != nil
        VStack(alignment: .leading, spacing: 8) {
            StepRow(number: 1, state: !model.checked ? .later : installed ? .done : .now,
                    title: "Install the PikPak CLI",
                    detail: installed ? "Installed." : model.brew != nil ? "One Homebrew command, under a minute."
                        : "PikPak's own installer, under a minute.") {
                let command = PikPakCLI.install(brew: model.brew)
                TerminalButtons(name: "Install PikPak CLI", script: command, copy: command)
                Link("About the PikPak CLI", destination: URL(string: "https://github.com/pikcloud/skills")!).font(.caption)
            }
            StepRow(number: 2, state: model.signedIn ? .done : installed ? .now : .later,
                    title: "Sign in to PikPak",
                    detail: model.signedIn ? "Signed in."
                        : "Opens your browser to sign in, with Google, Apple or email. SmartDock never sees your login.") {
                let command = PikPakCLI.signIn(pikpak: model.pikpak)
                TerminalButtons(name: "Sign in to PikPak", script: command, copy: command)
            }
            StepRow(number: 3, state: model.isReady ? .done : model.storageError != nil ? .failed : model.signedIn ? .now : .later,
                    title: "Check PikPak's storage",
                    detail: model.isReady ? "PikPak answered\(freeText.map { ": \($0)" } ?? ".")"
                        : model.checkingStorage ? "Asking PikPak…"
                        : model.storageError.map { "\($0)." } ?? "Happens on its own after step 2.") {
                if model.storageError != nil {
                    Button("Check again") { Task { await model.refresh(force: true) } }
                    let command = PikPakCLI.signIn(pikpak: model.pikpak) + " --force"
                    TerminalButtons(name: "Sign in again", script: command, copy: nil)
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
