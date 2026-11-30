import AppKit
import ShinyDockCore
import ShinyDockProviders
import SwiftUI

@main
struct ShinyDockApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // The menu-bar panel is the always-reliable surface: every provider shows here,
        // including virtual tiles and anything the Dock overlay can't draw right now.
        MenuBarExtra("ShinyDock", systemImage: "dock.rectangle") {
            PanelView(store: appDelegate.store, refresh: { id in appDelegate.refresh(id: id) })
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = SnapshotStore()
    private var scheduler: RefreshScheduler?
    private var overlay: DockOverlayController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)  // no Dock icon of our own

        let config: AppConfig
        do {
            config = try AppConfig.load()
        } catch {
            config = AppConfig.sample
            try? config.save()
        }
        let built = ProviderFactory.makeAll(config)
        // Config mistakes show up in the panel like any other provider error.
        for (id, message) in built.errors { store.recordError(providerID: id, message: message) }

        let scheduler = RefreshScheduler(providers: built.providers, store: store)
        self.scheduler = scheduler
        Task { await scheduler.start() }

        if !DockAccessibility.isTrusted { DockAccessibility.requestTrust() }
        let overlay = DockOverlayController(store: store)
        overlay.start()
        self.overlay = overlay
    }

    func applicationWillTerminate(_ notification: Notification) {
        overlay?.stop()
        if let scheduler { Task { await scheduler.stop() } }
    }

    func refresh(id: String) {
        guard let scheduler else { return }
        Task { await scheduler.refreshNow(id: id) }
    }
}
