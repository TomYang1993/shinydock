import Foundation
import ShinyDockCore
@testable import ShinyDockProviders
import XCTest

final class ShinyDockTests: XCTestCase {
    func testSampleConfigFileDecodes() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Config/config.sample.json")
        let config = try JSONDecoder().decode(AppConfig.self, from: Data(contentsOf: url))
        XCTAssertFalse(config.providers.contains { $0.kind == "demo" })
        XCTAssertEqual(config.styles?["com.anysphere.sand"]?.text, "black")
        XCTAssertTrue(config.providers.contains { $0.target == .virtual(id: "deepseek") })
        XCTAssertTrue(config.providers.contains { $0.target == .app(bundleID: "org.godotengine.godot") })
    }

    func testNewInstallsStartWithNothingOn() throws {
        XCTAssertTrue(AppConfig.sample.providers.allSatisfy { $0.enabled == false })
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Config/config.sample.json")
        let file = try JSONDecoder().decode(AppConfig.self, from: Data(contentsOf: url))
        XCTAssertTrue(file.providers.allSatisfy { $0.enabled == false })
    }

    func testEveryProviderKindInSampleIsKnown() throws {
        let built = ProviderFactory.makeAll(AppConfig(providers: AppConfig.sample.providers.map { entry -> ProviderConfig in
            var copy = entry
            copy.enabled = true
            return copy
        }))
        XCTAssertEqual(built.errors, [:])
        XCTAssertEqual(built.providers.count, AppConfig.sample.providers.count)
    }

    func testKnownAppsAreCategorized() {
        // Touching the dictionary also proves the literal has no duplicate keys (that traps).
        XCTAssertGreaterThan(AppCatalog.knownCategories.count, 150)
        XCTAssertEqual(AppCatalog.category(for: "com.spotify.client", name: "Spotify"), .designMedia)
        XCTAssertEqual(AppCatalog.category(for: "com.valvesoftware.steam", name: "Steam"), .games)
        XCTAssertEqual(AppCatalog.category(for: "x.unknown", name: "Ollama"), .aiTools)
    }

    func testVersionCompare() {
        XCTAssertTrue(VersionCompare.isNewer("4.4-stable", than: "4.3"))
        XCTAssertTrue(VersionCompare.isNewer("v4.3.1", than: "4.3.stable"))
        XCTAssertFalse(VersionCompare.isNewer("4.3-stable", than: "4.3.0"))
    }

    func testDeepSeekBalanceParse() throws {
        let json = #"{"is_available":true,"balance_infos":[{"currency":"CNY","total_balance":"23.40","granted_balance":"0.00","topped_up_balance":"23.40"}]}"#
        let balances = try DeepSeekBalanceProvider.parse(Data(json.utf8))
        XCTAssertEqual(balances.first?.currency, "CNY")
        XCTAssertEqual(balances.first?.amount ?? 0, 23.40, accuracy: 0.001)
    }

    func testCodexRateLimitParse() {
        let jsonl = """
        {"type":"session_meta","payload":{}}
        {"type":"event_msg","payload":{"type":"token_count","rate_limits":{"primary":{"used_percent":42.0,"window_minutes":300,"resets_in_seconds":600},"secondary":{"used_percent":10.0,"window_minutes":10080}}}}
        """
        let metrics = CodexUsageProvider.parseLatestRateLimits(jsonl: jsonl, now: Date(timeIntervalSince1970: 0))
        XCTAssertEqual(metrics, [
            .gauge(label: "5h", fraction: 0.42, resetsAt: Date(timeIntervalSince1970: 600)),
            .gauge(label: "Wk", fraction: 0.10, resetsAt: nil),
        ])
    }

    func testShellJSONParse() throws {
        let json = #"{"metrics":[{"type":"gauge","label":"CPU","fraction":0.3},{"type":"quantity","label":"Free","value":"12","unit":"GB"},{"type":"status","level":"warning","message":"Disk low"}]}"#
        let metrics = try ShellJSONProvider.parse(Data(json.utf8))
        XCTAssertEqual(metrics.count, 3)
        XCTAssertEqual(metrics[2], .status(.warning, message: "Disk low"))
    }

    func testRetiredSourcesAreRemoved() {
        var config = AppConfig(providers: [
            ProviderConfig(id: "pikpak-storage", kind: "rclone.about", target: .virtual(id: "pikpak")),
            ProviderConfig(id: "pikpak-storage", kind: "rclone.about", target: .app(bundleID: "com.pikcloud.pikpak.mac"),
                           enabled: true, options: ["remote": "pikpak:"]),
            ProviderConfig(id: "xcode-project", kind: "xcode.activeWorkspace", target: .app(bundleID: "com.apple.dt.Xcode")),
            ProviderConfig(id: "codex-usage", kind: "codex.usage", target: .app(bundleID: "c")),
        ])
        XCTAssertTrue(config.removeRetiredSources())
        XCTAssertEqual(config.providers.map(\.kind), ["pikpak.storage", "codex.usage"])
        XCTAssertEqual(config.providers[0].enabled, false)
        XCTAssertNil(config.providers[0].options)
        XCTAssertFalse(config.removeRetiredSources())
    }

    func testPikPakStatusParse() {
        let json = #"{"logged_in":true,"user_id":"u","storage":{"total":10000000000,"used":"2500000000","in_trash":0,"is_unlimited":false}}"#
        XCTAssertEqual(PikPakStorageProvider.parse(Data(json.utf8)),
                       .storage([.gauge(label: "Used", fraction: 0.25, resetsAt: nil),
                                 .quantity(label: "Free", value: 7.5, unit: "GB")]))
        // Display strings work too.
        let display = #"{"logged_in":true,"storage":{"total":"6 TB","used":"1.5 TB"}}"#
        XCTAssertEqual(PikPakStorageProvider.parse(Data(display.utf8)),
                       .storage([.gauge(label: "Used", fraction: 0.25, resetsAt: nil),
                                 .quantity(label: "Free", value: 4500, unit: "GB")]))
        XCTAssertEqual(PikPakStorageProvider.parse(Data(#"{"logged_in":false}"#.utf8)), .signedOut)
        XCTAssertNil(PikPakStorageProvider.parse(Data("not json".utf8)))
        let unlimited = #"{"logged_in":true,"storage":{"total":0,"used":3000000000,"is_unlimited":true}}"#
        XCTAssertEqual(PikPakStorageProvider.parse(Data(unlimited.utf8)),
                       .storage([.quantity(label: "Stored", value: 3, unit: "GB")]))
    }

    func testPikPakBytes() {
        XCTAssertEqual(PikPakStorageProvider.bytes(1234), 1234)
        XCTAssertEqual(PikPakStorageProvider.bytes("512MB"), 512_000_000)
        XCTAssertEqual(PikPakStorageProvider.bytes("1.2 GB"), 1_200_000_000)
        XCTAssertEqual(PikPakStorageProvider.bytes("2 TiB"), 2_000_000_000_000)
        XCTAssertNil(PikPakStorageProvider.bytes(true))
        XCTAssertNil(PikPakStorageProvider.bytes("lots"))
    }

    func testPikPakTerminalCommands() {
        XCTAssertEqual(PikPakCLI.install(brew: URL(fileURLWithPath: "/opt/homebrew/bin/brew")),
                       "'/opt/homebrew/bin/brew' install pikcloud/tap/pikpak-cli")
        XCTAssertTrue(PikPakCLI.install(brew: nil).hasPrefix("curl -fsSL https://download.mypikpak.com/cli/install.sh"))
        XCTAssertEqual(PikPakCLI.signIn(pikpak: URL(fileURLWithPath: "/Users/me/.local/bin/pikpak")),
                       "'/Users/me/.local/bin/pikpak' auth login")
    }

    func testGaugeDrivesStatus() {
        let snap = Snapshot(providerID: "x", target: .virtual(id: "x"),
                            metrics: [.gauge(label: "5h", fraction: 0.95, resetsAt: nil)], reliability: .local)
        XCTAssertEqual(snap.overallStatus, .critical)
    }
}

final class DockSettleTrackerTests: XCTestCase {
    private func item(_ name: String, x: CGFloat, width: CGFloat = 64, badge: String? = nil) -> DockItem {
        DockItem(title: name, url: URL(fileURLWithPath: "/Applications/\(name).app"),
                 frame: CGRect(x: x, y: 1000, width: width, height: width), badge: badge,
                 subrole: "AXApplicationDockItem")
    }

    func testSettlesAfterStableTicksAndHidesOnMoveAndMagnify() {
        var tracker = DockSettleTracker(ticksToSettle: 2)
        let rest = [item("A", x: 0), item("B", x: 70)]
        XCTAssertEqual(tracker.update(rest), .changing)  // first sight
        XCTAssertEqual(tracker.update(rest), .changing)  // 1 stable tick
        XCTAssertEqual(tracker.update(rest), .settled)   // 2 stable ticks

        // Icon dragged to a new slot.
        XCTAssertEqual(tracker.update([item("B", x: 0), item("A", x: 70)]), .changing)

        // Magnification: same items, different widths.
        var t2 = DockSettleTracker(ticksToSettle: 1)
        let magnified = [item("A", x: 0, width: 64), item("B", x: 70, width: 96)]
        t2.update(magnified); t2.update(magnified)
        XCTAssertEqual(t2.phase, .changing)

        // Icon removed.
        XCTAssertEqual(tracker.update([item("A", x: 0)]), .changing)
    }

    func testHoldKeepsChipsHiddenUntilStillAfterIt() {
        // An icon bouncing while its app launches: the frames never change, but we hold.
        var tracker = DockSettleTracker(ticksToSettle: 1)
        let rest = [item("A", x: 0), item("PikPak", x: 70)]
        tracker.update(rest)
        XCTAssertEqual(tracker.update(rest, hold: true), .changing)
        XCTAssertEqual(tracker.update(rest, hold: true), .changing)
        // Launch finished: one more still poll is needed before chips return.
        XCTAssertEqual(tracker.update(rest), .changing)
        XCTAssertEqual(tracker.update(rest), .settled)
    }

    func testBadgeChangeDoesNotHideChips() {
        var tracker = DockSettleTracker(ticksToSettle: 1)
        tracker.update([item("Notion", x: 0)])
        XCTAssertEqual(tracker.update([item("Notion", x: 0)]), .settled)
        XCTAssertEqual(tracker.update([item("Notion", x: 0, badge: "3")]), .settled)
    }
}

final class ClaudeStatuslineTests: XCTestCase {
    func testParsesWindowsAndZeroesExpiredOnes() throws {
        let json = #"{"updated_at":100,"rate_limits":{"five_hour":{"used_percentage":42,"resets_at":50},"seven_day":{"used_percentage":18,"resets_at":5000}}}"#
        let metrics = try ClaudeStatuslineProvider.parse(Data(json.utf8), now: Date(timeIntervalSince1970: 100))
        XCTAssertEqual(metrics, [
            .gauge(label: "5h", fraction: 0, resetsAt: nil),
            .gauge(label: "Wk", fraction: 0.18, resetsAt: Date(timeIntervalSince1970: 5000)),
        ])
    }
}

final class ClaudeCodeConnectorTests: XCTestCase {
    func testWrapsPreviousCommandAndKeepsOtherKeys() {
        let previous: [String: Any] = ["type": "command", "command": #"bash "/x/caveman's.sh""#, "padding": 1]
        let result = ClaudeCodeConnector.connectedStatusLine(
            previous: previous, bridgePath: "/Users/t/Library/Application Support/SmartDock/claude-statusline-bridge.sh")
        XCTAssertEqual(result["padding"] as? Int, 1)
        XCTAssertEqual(result["command"] as? String,
                       #"'/Users/t/Library/Application Support/SmartDock/claude-statusline-bridge.sh' 'bash "/x/caveman'\''s.sh"'"#)
        XCTAssertTrue(ClaudeCodeConnector.isBridge(result))
        XCTAssertFalse(ClaudeCodeConnector.isBridge(previous))
    }

    func testNoPreviousStatusLine() {
        let result = ClaudeCodeConnector.connectedStatusLine(previous: nil, bridgePath: "/b/claude-statusline-bridge.sh")
        XCTAssertEqual(result["command"] as? String, "'/b/claude-statusline-bridge.sh'")
        XCTAssertEqual(result["type"] as? String, "command")
    }
}

final class ClaudeCodeUnwrapTests: XCTestCase {
    func testUnwrapsOwnWrappingRoundTrip() {
        let old = #"bash "/x/caveman's.sh""#
        let wrapped = ClaudeCodeConnector.wrappedCommand(bridgePath: "/a b/claude-statusline-bridge.sh", previous: old)
        XCTAssertEqual(ClaudeCodeConnector.previousCommand(from: wrapped), old)
    }

    func testUnwrapsHandPastedCommand() {
        let pasted = #"/Users/t/projects/shinydock/scripts/claude-statusline-bridge.sh 'bash "/Users/t/.claude/caveman.sh"'"#
        XCTAssertEqual(ClaudeCodeConnector.previousCommand(from: pasted), #"bash "/Users/t/.claude/caveman.sh""#)
        XCTAssertNil(ClaudeCodeConnector.previousCommand(from: "/b/claude-statusline-bridge.sh"))
    }
}

final class UsageSourceTests: XCTestCase {
    func testClaudeUsageResponseParse() {
        let json = #"{"five_hour":{"utilization":42.0,"resets_at":"2026-12-01T05:00:00.000Z"},"seven_day":{"utilization":null,"resets_at":null}}"#
        let metrics = ClaudeUsageProvider.parse(Data(json.utf8))
        XCTAssertEqual(metrics.count, 1)  // null window = no such limit on this plan
        guard case .gauge(let label, _, _) = metrics.first else { return XCTFail("no gauge") }
        XCTAssertEqual(label, "5h")
    }

    func testClaudeLoginParseAndHex() {
        let json = #"{"claudeAiOauth":{"accessToken":"tok","expiresAt":1764560000000}}"#
        let login = ClaudeUsageProvider.parseLogin(Data(json.utf8))
        XCTAssertEqual(login?.token, "tok")
        XCTAssertEqual(login?.expiresAt, Date(timeIntervalSince1970: 1_764_560_000))
        let hex = Data(json.utf8).map { String(format: "%02x", $0) }.joined()
        XCTAssertEqual(ClaudeUsageProvider.hexDecode(hex), Data(json.utf8))
    }

    func testCodexAppServerResultParse() {
        let json = #"{"rateLimits":{"primary":{"usedPercent":25,"windowDurationMins":300,"resetsAt":1000},"secondary":{"usedPercent":60,"windowDurationMins":10080,"resetsAt":2000}}}"#
        XCTAssertEqual(CodexUsageProvider.parseUsageResponse(Data(json.utf8)), [
            .gauge(label: "5h", fraction: 0.25, resetsAt: Date(timeIntervalSince1970: 1000)),
            .gauge(label: "Wk", fraction: 0.60, resetsAt: Date(timeIntervalSince1970: 2000)),
        ])
    }

    func testCodexWhamParse() {
        let json = #"{"plan_type":"plus","rate_limit":{"primary_window":{"used_percent":10,"limit_window_seconds":18000,"reset_after_seconds":60},"secondary_window":null}}"#
        XCTAssertEqual(CodexUsageProvider.parseUsageResponse(Data(json.utf8), now: Date(timeIntervalSince1970: 0)), [
            .gauge(label: "5h", fraction: 0.10, resetsAt: Date(timeIntervalSince1970: 60)),
        ])
    }

    func testMigrationFoldsStatuslineIntoUsage() {
        var config = AppConfig(providers: [
            ProviderConfig(id: "claude-code", kind: "claude.statusline", target: .app(bundleID: "a")),
            ProviderConfig(id: "claude-usage", kind: "claude.usage", target: .app(bundleID: "b"), enabled: false),
            ProviderConfig(id: "codex-usage", kind: "codex.usage", target: .app(bundleID: "c"), enabled: false),
        ])
        XCTAssertTrue(config.migrateUsageSources())
        XCTAssertEqual(config.providers.map(\.id), ["claude-usage", "codex-usage", "grokbot-usage"])
        XCTAssertEqual(config.providers[0].target, .app(bundleID: "a"))
        XCTAssertTrue(config.providers.allSatisfy { $0.enabled == true })
        XCTAssertFalse(config.migrateUsageSources())
    }

    func testGrokBotCacheParse() throws {
        let json = #"{"schemaVersion":1,"value":{"kind":"x","expiresAtMs":0,"reading":{"readAtMs":1000000,"usage":{"percentUsed":25.0,"nextResetMs":5000000,"wouldRefuseSend":false}}}}"#
        let reading = try XCTUnwrap(GrokBotUsageProvider.parse(Data(json.utf8), now: Date(timeIntervalSince1970: 2000)))
        XCTAssertEqual(reading.metrics, [.gauge(label: "Wk", fraction: 0.25, resetsAt: Date(timeIntervalSince1970: 5000))])
        XCTAssertEqual(reading.readAt, Date(timeIntervalSince1970: 1000))
        let afterReset = try XCTUnwrap(GrokBotUsageProvider.parse(Data(json.utf8), now: Date(timeIntervalSince1970: 6000)))
        XCTAssertEqual(afterReset.metrics, [.gauge(label: "Wk", fraction: 0, resetsAt: nil)])
    }

    func testGrokBotFetchAcrossCacheFormats() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let provider = GrokBotUsageProvider(id: "grokbot-usage", target: .app(bundleID: "com.anysphere.sand"),
                                            directory: directory)
        let json = #"{"schemaVersion":1,"value":{"reading":{"readAtMs":1000000,"usage":{"percentUsed":25}}}}"#
        let key = #""sand.client.slice.account.grok%7Cu1.weekly-usage.cache""#
        let current = directory.appendingPathComponent("opaque.kblob")
        try Data((key + "\n" + json).utf8).write(to: current)
        let snapshot = try await provider.fetch()
        XCTAssertEqual(snapshot.metrics, [.gauge(label: "Wk", fraction: 0.25, resetsAt: nil)])
        XCTAssertEqual(snapshot.fetchedAt, Date(timeIntervalSince1970: 1000))

        // The old file can coexist during migration. Only the newest weekly cache counts.
        let legacy = directory.appendingPathComponent("ONQW4ZBOMNWGSZLOOQXHG3DJMNSS4YLDMNXXK3TUFZTXE33LEU3UG5JRFZ3WKZLLNR4S25LTMFTWKLTDMFRWQZI.blob")
        let other = directory.appendingPathComponent("other.kblob")
        let different = json.replacingOccurrences(of: "25", with: "80")
        try Data(different.utf8).write(to: legacy)
        try Data(("\"sand.client.other\"\n" + different).utf8).write(to: other)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1)], ofItemAtPath: legacy.path)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 2)], ofItemAtPath: current.path)
        let mixed = try await provider.fetch()
        XCTAssertEqual(mixed.metrics, snapshot.metrics)
        try FileManager.default.removeItem(at: current)
        let old = try await provider.fetch()
        XCTAssertEqual(old.metrics, [.gauge(label: "Wk", fraction: 0.8, resetsAt: nil)])
    }

    func testLimitLabelsReadInWords() {
        XCTAssertEqual(Metric.displayName("Wk"), "Weekly")
        XCTAssertEqual(Metric.displayName("5h"), "5-hour")
        XCTAssertTrue(Metric.isLimitWindow("5h"))
        XCTAssertTrue(Metric.isLimitWindow("Wk"))
        XCTAssertFalse(Metric.isLimitWindow("Used"))
    }

    func testAntigravityUsageParse() throws {
        let json = #"""
        {"status": "SUCCESS", "command": {"name": "usage", "data": {"groups": [
          {"name": "Gemini Models", "buckets": [
            {"name": "Weekly Limit Remaining", "window": "weekly", "remaining_fraction": 1, "reset_time": "2026-12-08T19:39:05Z"},
            {"name": "Five Hour Limit Remaining", "window": "5h", "remaining_fraction": 0.75, "reset_time": "2026-12-02T00:39:05Z"}]},
          {"name": "Claude and GPT models", "buckets": [
            {"window": "5h", "remaining_fraction": 0.4, "reset_time": "2026-12-02T01:00:00Z"}]}]}}}
        """#
        let now = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-01T20:00:00Z"))
        let metrics = try XCTUnwrap(AntigravityUsageProvider.parse(Data(json.utf8), now: now))
        XCTAssertEqual(metrics.count, 2)
        guard case .gauge(let label, let used, _) = metrics[0], case .gauge(let weekly, let weekUsed, _) = metrics[1] else {
            return XCTFail("expected gauges")
        }
        XCTAssertEqual(label, "5h")
        XCTAssertEqual(used, 0.6, accuracy: 0.0001)  // the group nearest its limit
        XCTAssertEqual(weekly, "Wk")
        XCTAssertEqual(weekUsed, 0, accuracy: 0.0001)
        XCTAssertNil(AntigravityUsageProvider.parse(Data("{}".utf8)))
    }

    func testDeepSeekHarnessUsageParse() throws {
        let json = #"{"date": "2026-12-01", "lastBalance": 91.801474, "todayUsage": 1.2, "history": {}}"#
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let today = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 12)))
        let reading = try XCTUnwrap(DeepSeekHarnessUsageProvider.reading(Data(json.utf8), now: today))
        XCTAssertEqual(reading.balance, 91.801474, accuracy: 0.0001)
        XCTAssertEqual(reading.spent, 1.2, accuracy: 0.0001)
        let nextDay = today.addingTimeInterval(86_400)
        let later = try XCTUnwrap(DeepSeekHarnessUsageProvider.reading(Data(json.utf8), now: nextDay))
        XCTAssertEqual(later.spent, 0)
        XCTAssertNil(DeepSeekHarnessUsageProvider.reading(Data("{}".utf8)))
    }

    func testDeepSeekDisplayModes() {
        let budget = DeepSeekDisplay.metrics(balance: 92.4, spent: 1.8, settings: .init(mode: .budget, budget: 100))
        guard case .gauge("Budget", let used, _) = budget[0] else { return XCTFail("expected budget gauge") }
        XCTAssertEqual(used, 0.076, accuracy: 0.0001)  // 92% left
        XCTAssertEqual(budget[1], .text(label: "Balance", value: "¥92.40"))
        XCTAssertEqual(budget[2], .quantity(label: "Today", value: 1.8, unit: "CNY"))
        // A balance above the budget is simply full.
        let rich = DeepSeekDisplay.metrics(balance: 23_400, spent: 0, settings: .init(budget: 100))
        guard case .gauge(_, let none, _) = rich[0] else { return XCTFail() }
        XCTAssertEqual(none, 0)

        let spend = DeepSeekDisplay.metrics(balance: 3, spent: 38, settings: .init(mode: .today, dailyLimit: 20))
        guard case .gauge("Daily", let spent, _) = spend[0] else { return XCTFail("expected daily gauge") }
        XCTAssertEqual(spent, 1)  // capped at the limit
        XCTAssertEqual(spend.last, .status(.warning, message: "Low balance"))

        let options = DeepSeekDisplay.Settings(options: ["show": "today", "dailyLimit": "35", "budget": "-4"])
        XCTAssertEqual(options, .init(mode: .today, budget: 100, dailyLimit: 35))
    }

    func testDeepSeekShortMoney() {
        XCTAssertEqual(DeepSeekDisplay.short(0), "0")
        XCTAssertEqual(DeepSeekDisplay.short(0.02), "0")
        XCTAssertEqual(DeepSeekDisplay.short(3), "3")
        XCTAssertEqual(DeepSeekDisplay.short(0.6), "0.6")
        XCTAssertEqual(DeepSeekDisplay.short(9.4), "9.4")
        XCTAssertEqual(DeepSeekDisplay.short(9.97), "10")
        XCTAssertEqual(DeepSeekDisplay.short(92.4), "92")
        XCTAssertEqual(DeepSeekDisplay.short(999.7), "1k")
        XCTAssertEqual(DeepSeekDisplay.short(1_250), "1.3k")
        XCTAssertEqual(DeepSeekDisplay.short(23_400), "23k")
        XCTAssertEqual(DeepSeekDisplay.short(1_200_000), "1.2m")
    }

    func testSpendMeterCountsDropsNotTopUps() {
        var meter = SpendMeter.next(nil, balance: 50, day: "2026-12-09")
        XCTAssertEqual(meter.spent, 0)
        meter = SpendMeter.next(meter, balance: 48.5, day: "2026-12-09")
        meter = SpendMeter.next(meter, balance: 148.5, day: "2026-12-09")  // top-up
        meter = SpendMeter.next(meter, balance: 147.5, day: "2026-12-09")
        XCTAssertEqual(meter.spent, 2.5, accuracy: 0.0001)
        meter = SpendMeter.next(meter, balance: 140, day: "2026-12-10")
        XCTAssertEqual(meter, SpendMeter(day: "2026-12-10", spent: 0, last: 140))
    }

    func testGrokBotBlobNameDecode() {
        // base32("sand.client.slice.account.grok%7Cu1.weekly-usage.cache")
        let url = URL(fileURLWithPath: "/tmp/ONQW4ZBOMNWGSZLOOQXHG3DJMNSS4YLDMNXXK3TUFZTXE33LEU3UG5JRFZ3WKZLLNR4S25LTMFTWKLTDMFRWQZI.blob")
        XCTAssertEqual(GrokBotUsageProvider.decodedName(url), "sand.client.slice.account.grok|u1.weekly-usage.cache")
    }
}

final class AppCatalogTests: XCTestCase {
    func testEveryAppBuildsAndIsCurated() throws {
        for app in AppCatalog.apps {
            let config = ProviderConfig(id: app.providerID, kind: app.kind, target: .app(bundleID: app.bundleID))
            XCTAssertNoThrow(try ProviderFactory.make(config), app.name)
            XCTAssertTrue(AppCatalog.isAppKind(app.kind))
            XCTAssertFalse(app.info.isEmpty, app.name)
        }
        XCTAssertFalse(AppCatalog.isAppKind("deepseek.balance"))
    }

    func testFilteredProviderHidesLabels() async throws {
        struct Stub: Provider {
            let id = "s", displayName = "s", target = TileTarget.virtual(id: "s"), refreshInterval: TimeInterval = 60
            let requiredPermissions: Set<Permission> = []
            func fetch() async throws -> Snapshot {
                Snapshot(providerID: id, target: target, metrics: [
                    .gauge(label: "5h", fraction: 0.5, resetsAt: nil), .gauge(label: "Wk", fraction: 0.2, resetsAt: nil),
                ], reliability: .local)
            }
        }
        let snapshot = try await FilteredProvider(base: Stub(), hidden: ["5h"]).fetch()
        XCTAssertEqual(snapshot.metrics, [.gauge(label: "Wk", fraction: 0.2, resetsAt: nil)])
    }
}

final class ProcessUsageTests: XCTestCase {
    func testMetricsFormatting() {
        XCTAssertEqual(ProcessUsageProvider.metrics(cpuPercent: 34.6, footprintBytes: 1_288_490_189), [
            .quantity(label: "CPU", value: 35, unit: "%"), .quantity(label: "Memory", value: 1.2, unit: "GB"),
        ])
        XCTAssertEqual(ProcessUsageProvider.metrics(cpuPercent: 0, footprintBytes: 300 * 1_048_576)[1],
                       .quantity(label: "Memory", value: 300, unit: "MB"))
    }

    func testCPUIgnoresHelpersThatExitAndIsShareOfWholeMac() {
        // A renderer (pid 3) exits between samples; a new one (pid 4) starts. Before the fix the
        // family total dropped and the subtraction wrapped around to trillions of percent.
        let first = ProcessUsageProvider.Sample(cpuByPID: [1: 1_000_000_000, 2: 500_000_000, 3: 90_000_000_000])
        let second = ProcessUsageProvider.Sample(cpuByPID: [1: 1_400_000_000, 2: 500_000_000, 4: 10_000_000])
        // 0.4 s of CPU over 0.5 s on 8 cores = 10% of the Mac.
        XCTAssertEqual(ProcessUsageProvider.cpuPercent(first: first, second: second,
                                                       wallNanoseconds: 500_000_000, cores: 8), 10, accuracy: 0.001)
        // Never above 100, never below 0.
        let busy = ProcessUsageProvider.Sample(cpuByPID: [1: 100_000_000_000])
        XCTAssertEqual(ProcessUsageProvider.cpuPercent(first: first, second: busy, wallNanoseconds: 500_000_000, cores: 8), 100)
        XCTAssertEqual(ProcessUsageProvider.cpuPercent(first: second, second: first, wallNanoseconds: 500_000_000, cores: 8), 0)
        XCTAssertEqual(ProcessUsageProvider.cpuPercent(first: first, second: second, wallNanoseconds: 0, cores: 8), 0)
    }

    func testSampleReadsAProcessTree() {
        // Every process under /usr or /System counts; at least something is running there.
        let sample = ProcessUsageProvider.sample(bundlePath: "/System")
        XCTAssertGreaterThan(sample.footprint, 0)
    }
}

final class CategoryTests: XCTestCase {
    func testAppsAreCategorizedByWhatTheyAre() {
        XCTAssertEqual(AppCatalog.category(for: "notion.id", name: "Notion"), .productivity)
        XCTAssertEqual(AppCatalog.category(for: "x.y.unknown", name: "Antigravity"), .aiTools)
        XCTAssertEqual(AppCatalog.category(for: "x.y.unknown2", name: "CapCut"), .designMedia)
        XCTAssertEqual(AppCatalog.category(for: "com.anthropic.claudefordesktop", name: "Claude"), .aiTools)
        XCTAssertEqual(AppCatalog.category(appStoreType: "public.app-category.action-games"), .games)
        XCTAssertEqual(AppCatalog.category(appStoreType: "public.app-category.social-networking"), .communication)
    }
}

@MainActor
final class SnapshotStoreTests: XCTestCase {
    func testLastValuesSurviveARestart() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("smartdock-test-\(UUID().uuidString)/last-values.json")
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let first = SnapshotStore(persistTo: url)
        first.record(Snapshot(providerID: "claude-usage", target: .app(bundleID: "a"),
                              metrics: [.gauge(label: "5h", fraction: 0.25, resetsAt: nil)], reliability: .unofficial))
        first.recordError(providerID: "claude-usage", message: "slow down")
        let second = SnapshotStore(persistTo: url)
        XCTAssertEqual(second.snapshots["claude-usage"]?.metrics, [.gauge(label: "5h", fraction: 0.25, resetsAt: nil)])
        XCTAssertNil(second.errors["claude-usage"])
    }

    func testClearForgetsAQuitAppsNumbersForGood() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("smartdock-test-\(UUID().uuidString)/last-values.json")
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let store = SnapshotStore(persistTo: url)
        store.record(Snapshot(providerID: "proc-pikpak", target: .app(bundleID: "pikpak"),
                              metrics: [.quantity(label: "CPU", value: 3, unit: "%")], reliability: .local))
        store.clear(providerID: "proc-pikpak")
        XCTAssertNil(store.snapshots["proc-pikpak"])
        XCTAssertNil(SnapshotStore(persistTo: url).snapshots["proc-pikpak"])  // not back after a restart
        XCTAssertEqual(ProviderError.notRunning.description, "Not running")
    }

    func testRateLimitMessageIsPlain() {
        XCTAssertEqual(String(describing: ProviderError.rateLimited("Try later")), "Try later")
    }
}
