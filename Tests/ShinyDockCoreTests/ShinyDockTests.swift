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
        XCTAssertEqual(config.providers.first?.target, .virtual(id: "deepseek"))
        XCTAssertTrue(config.providers.contains { $0.target == .app(bundleID: "org.godotengine.godot") })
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
            .gauge(label: "Week", fraction: 0.10, resetsAt: nil),
        ])
    }

    func testShellJSONParse() throws {
        let json = #"{"metrics":[{"type":"gauge","label":"CPU","fraction":0.3},{"type":"quantity","label":"Free","value":"12","unit":"GB"},{"type":"status","level":"warning","message":"Disk low"}]}"#
        let metrics = try ShellJSONProvider.parse(Data(json.utf8))
        XCTAssertEqual(metrics.count, 3)
        XCTAssertEqual(metrics[2], .status(.warning, message: "Disk low"))
    }

    func testRcloneAboutParse() throws {
        let json = #"{"total":10000000000,"used":2500000000,"free":7500000000}"#
        let metrics = try RcloneAboutProvider.parse(Data(json.utf8))
        XCTAssertEqual(metrics.first, .gauge(label: "Used", fraction: 0.25, resetsAt: nil))
    }

    func testGaugeDrivesStatus() {
        let snap = Snapshot(providerID: "x", target: .virtual(id: "x"),
                            metrics: [.gauge(label: "5h", fraction: 0.95, resetsAt: nil)], reliability: .local)
        XCTAssertEqual(snap.overallStatus, .critical)
    }
}
