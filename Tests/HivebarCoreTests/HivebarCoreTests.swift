import XCTest
import ApplicationServices
@testable import HivebarCore

final class HivebarCoreTests: XCTestCase {
    func testDynamicDotsMigration() throws {
        var cfg = AppConfig.default
        XCTAssertEqual(cfg.iconKind, .dots)
        cfg.iconKind = .sfSymbol; cfg.iconText = "ellipsis.circle"
        cfg.migrateDotsDefault()
        XCTAssertEqual(cfg.iconKind, .dots)
        cfg.iconKind = .sfSymbol; cfg.iconText = "ellipsis.circle"
        cfg.migrateDotsDefault()
        XCTAssertEqual(cfg.iconKind, .sfSymbol)
        var custom = AppConfig.default
        custom.iconKind = .text; custom.iconText = "HB"
        custom.migrateDotsDefault()
        XCTAssertEqual(custom.iconText, "HB")
        XCTAssertEqual(custom.iconKind, .text)
    }

    func testInputMenuUsesSourceInsteadOfHost() {
        let item = MenuBarItemModel(pid: 1, bundleId: "com.apple.TextInputMenuAgent", appName: "TextInputMenuAgent", role: "AXMenuBarItem", title: "", identifier: "", position: nil, size: nil, element: AXUIElementCreateSystemWide())
        XCTAssertTrue(item.isInputMenu)
        XCTAssertEqual(item.name, L10n.text("Input Source", "输入法"))
        XCTAssertEqual(item.stableKey, "com.apple.TextInputMenuAgent||0")
        let rime = InputSourcePresentation(id: "im.rime.inputmethod.Squirrel.Hans", localizedName: "Squirrel - Simplified", iconURL: nil)
        XCTAssertEqual(rime.name, L10n.text("Squirrel", "鼠须管"))
        let abc = InputSourcePresentation(id: "com.apple.keylayout.ABC", localizedName: "ABC", iconURL: nil)
        XCTAssertEqual(abc.badge, "A")
        XCTAssertEqual(abc.name, "ABC")
        XCTAssertEqual(InputSourcePresentation(id: "", localizedName: nil, iconURL: nil).name, L10n.text("Input Source", "输入法"))
    }

    func testMoveRoutesAroundNotch() throws {
        let source = CGRect(x: 754, y: 0, width: 32, height: 37)
        let mirror = StatusWindow(pid: 42, frame: CGRect(x: 1257, y: -1440, width: 32, height: 24), visible: true)
        let builtIn = ItemMover.Row(left: 848, right: 1512, top: 0)
        let external = ItemMover.Row(left: -543, right: 2017, top: -1440)
        func route(_ row: ItemMover.Row, _ windows: [StatusWindow]) -> CGPoint? {
            ItemMover.route(frame: source, pid: 42, endX: 645, referenceRight: 1512, row: row, windows: windows)?.1
        }
        XCTAssertNil(route(builtIn, [mirror]))
        XCTAssertNil(route(external, []))
        XCTAssertEqual(route(external, [mirror]), CGPoint(x: 1150, y: -1428))
        XCTAssertNil(route(external, [mirror, mirror]))
    }

    func testAllZonePairsAndEveryInsertionSlot() {
        for source in MenuBarSection.allCases {
            for target in MenuBarSection.allCases {
                let row = source == target ? ["a", "move", "b", "c"] : ["a", "b", "c"]
                for slot in 0...row.count {
                    var expected = row.enumerated().filter { $0.element != "move" && $0.offset < slot }.map(\.element)
                    expected.append("move")
                    expected += row.enumerated().filter { $0.element != "move" && $0.offset >= slot }.map(\.element)
                    let insertion = Insertion.at(slot: slot, in: row, moving: "move")
                    if row == expected { XCTAssertNil(insertion) }
                    else { XCTAssertEqual(insertion?.verified("move", in: expected), true) }
                }
            }
        }
    }

    func testDropSlots() throws {
        let row = ["calendar", "planet", "chat", "wifi"]
        let right = try XCTUnwrap(Insertion.at(slot: 3, in: row, moving: "calendar"))
        XCTAssertTrue(right.verified("calendar", in: ["planet", "chat", "calendar", "wifi"]))
        XCTAssertFalse(right.verified("calendar", in: row))
        let left = try XCTUnwrap(Insertion.at(slot: 0, in: row, moving: "chat"))
        XCTAssertTrue(left.verified("chat", in: ["chat", "calendar", "planet", "wifi"]))
        let end = try XCTUnwrap(Insertion.at(slot: 4, in: row, moving: "new"))
        XCTAssertTrue(end.verified("new", in: row + ["new"]))
        XCTAssertNil(Insertion.at(slot: 2, in: row, moving: "planet"))
        XCTAssertNil(Insertion.at(slot: 0, in: [], moving: "new"))
    }

    func testWindowOrderOverridesStaleAXAndIgnoresDisplayCopies() {
        func item(_ pid: pid_t, _ x: CGFloat) -> MenuBarItemModel {
            MenuBarItemModel(pid: pid, bundleId: "test.\(pid)", appName: "App", role: "AXMenuBarItem", title: "", identifier: "", position: CGPoint(x: x, y: 6), size: CGSize(width: 36, height: 24), element: AXUIElementCreateSystemWide())
        }
        let row = CGRect(x: 1048, y: 0, width: 32, height: 37)
        let windows = [
            StatusWindow(pid: 1, frame: CGRect(x: 1746, y: -1440, width: 151, height: 24), visible: true),
            StatusWindow(pid: 1, frame: CGRect(x: 1243, y: 0, width: 151, height: 37), visible: true),
            StatusWindow(pid: 2, frame: CGRect(x: 1073, y: 0, width: 42, height: 24), visible: false),
            StatusWindow(pid: 2, frame: CGRect(x: -4012, y: 0, width: 42, height: 37), visible: false)
        ]
        let result = StatusWindow.resolve([item(1, 1026), item(2, 1073), item(3, 1080)], windows: windows, row: row)
        XCTAssertEqual(result.map(\.pid), [2, 3, 1])
        XCTAssertEqual(result.first?.frame?.minX, -4012)
        XCTAssertEqual(result.last?.frame?.minX, 1243)
    }

    func testControlCenterExtrasHaveDistinctIcons() {
        let extras = ["clock", "wifi", "battery", "controlcenter", "now-playing"].map { key in
            MenuBarItemModel(pid: 1, bundleId: "com.apple.controlcenter", appName: L10n.text("Control Center", "控制中心"), role: "AXMenuBarItem", title: "", identifier: "com.apple.menuextra." + key, position: nil, size: nil, element: AXUIElementCreateSystemWide())
        }
        XCTAssertEqual(Set(extras.map(\.name)).count, 5)
        XCTAssertEqual(Set(extras.compactMap { $0.systemExtra?.symbol }).count, 5)
    }

    func testBlankStrip() {
        let bar = CGRect(x: 848, y: 945, width: 664, height: 37)
        let control = CGRect(x: 1052, y: 945, width: 39, height: 37)
        let occupied = [CGRect(x: 960, y: 945, width: 32, height: 37)]
        func hit(_ x: CGFloat, _ y: CGFloat = 960) -> Bool {
            MenuBarInteraction.isBlank(CGPoint(x: x, y: y), bar: bar, control: control, occupied: occupied)
        }
        XCTAssertTrue(hit(920)); XCTAssertTrue(hit(1040))
        XCTAssertFalse(hit(800)); XCTAssertFalse(hit(1060)); XCTAssertFalse(hit(1110))
        XCTAssertFalse(hit(970)); XCTAssertFalse(hit(920, 940))
    }

    func testLeaveOrDeadline() {
        var click = RevealLifetime(start: 10, seconds: 5, inside: true)
        XCTAssertFalse(click.shouldClose(now: 14.99, inside: true))
        XCTAssertTrue(click.shouldClose(now: 15, inside: true))
        var leave = RevealLifetime(start: 10, seconds: 5, inside: true)
        XCTAssertFalse(leave.shouldClose(now: 10.1, inside: false))
        XCTAssertFalse(leave.shouldClose(now: 12.09, inside: false))
        XCTAssertTrue(leave.shouldClose(now: 12.1, inside: false))
        var shortcut = RevealLifetime(start: 10, seconds: 0, inside: false)
        XCTAssertFalse(shortcut.shouldClose(now: 11, inside: false))
        XCTAssertFalse(shortcut.shouldClose(now: 30, inside: true))
        XCTAssertFalse(shortcut.shouldClose(now: 31, inside: false))
        XCTAssertTrue(shortcut.shouldClose(now: 33, inside: false))
    }

    func testReturnCancelsPendingHideWithoutResettingDeadline() {
        var reveal = RevealLifetime(start: 0, seconds: 5, inside: true)
        XCTAssertFalse(reveal.shouldClose(now: 1, inside: false))
        XCTAssertFalse(reveal.shouldClose(now: 2.9, inside: true))
        XCTAssertFalse(reveal.shouldClose(now: 3.5, inside: false))
        XCTAssertFalse(reveal.shouldClose(now: 4.99, inside: false))
        XCTAssertTrue(reveal.shouldClose(now: 5, inside: false))
    }

    func testThreeStates() {
        let config = AppConfig.default
        let hidden = Visibility.collapsed.lengths(config)
        let open = Visibility.expanded.lengths(config)
        let all = Visibility.all.lengths(config)
        XCTAssertEqual(hidden.regular, config.inflatedLength)
        XCTAssertEqual(hidden.permanent, config.inflatedLength)
        XCTAssertEqual(open.regular, 0)
        XCTAssertEqual(open.permanent, config.inflatedLength)
        XCTAssertEqual(all.regular, 0)
        XCTAssertEqual(all.permanent, 0)
        XCTAssertEqual(Visibility.collapsed.toggled, .expanded)
        XCTAssertEqual(Visibility.all.toggled, .collapsed)
        XCTAssertEqual(Visibility.expanded.toggled, .collapsed)
    }

    func testGeometryAcrossAllStates() throws {
        for state in Visibility.allCases {
            let sizes = state.lengths(.default)
            let regular = CGRect(x: 980 - sizes.regular, y: 0, width: sizes.regular, height: 24)
            let permanent = CGRect(x: regular.minX - 90 - sizes.permanent, y: 0, width: sizes.permanent, height: 24)
            let bounds = try XCTUnwrap(SectionBoundaries(regular: regular, permanent: permanent))
            XCTAssertEqual(bounds.section(at: permanent.minX - 20), .alwaysHidden)
            XCTAssertEqual(bounds.section(at: regular.minX - 30), .hidden)
            XCTAssertEqual(bounds.section(at: regular.maxX + 10), .shown)
            XCTAssertNil(bounds.section(at: regular.midX))
            XCTAssertNil(SectionBoundaries(regular: permanent, permanent: regular))
        }
    }

    func testPositionMigration() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let control = "NSStatusItem Preferred Position dev.ethan.hivebar.control"
        let divider = "NSStatusItem Preferred Position dev.ethan.hivebar.hiddenDivider"
        defaults.set(385, forKey: control)
        defaults.set(431, forKey: divider)
        DividerController.configurePositions(in: defaults, offset: 431)
        XCTAssertEqual(defaults.integer(forKey: control), 430)
        XCTAssertEqual(defaults.integer(forKey: divider), 431)
        defaults.set(320, forKey: control)
        DividerController.configurePositions(in: defaults, offset: 431)
        XCTAssertEqual(defaults.integer(forKey: control), 320)
    }

    func testConfigRoundTripAndLegacy() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = ConfigStore(directory: dir)
        let legacy = #"{"sectionAssignments":{},"inflatedLength":5000,"collapsedLength":2,"iconKind":"emoji","iconText":"🐝","autoRehideSeconds":0}"#
        try Data(legacy.utf8).write(to: store.fileURLForUser)
        var decoded = try JSONDecoder().decode(AppConfig.self, from: Data(legacy.utf8))
        decoded.migrateRehideDefaults()
        XCTAssertEqual(decoded.autoRehideSeconds, 5)
        decoded.autoRehideSeconds = 0
        decoded.migrateRehideDefaults()
        XCTAssertEqual(decoded.autoRehideSeconds, 0)
        var custom = AppConfig.default
        custom.autoRehideSeconds = 15
        custom.migrateRehideDefaults()
        XCTAssertEqual(custom.autoRehideSeconds, 15)
        store.update {
            $0.sectionAssignments["test"] = .hidden
            $0.hoverToReveal = true; $0.usePanel = true; $0.expanded = false
            $0.shortcut = .init(key: 4, modifiers: 6144, label: "⌃⌥H")
        }
        XCTAssertEqual(ConfigStore(directory: dir).config, store.config)
    }
}
