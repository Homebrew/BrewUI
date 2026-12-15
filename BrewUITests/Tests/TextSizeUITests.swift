//
//  TextSizeUITests.swift
//  BrewUITests
//

import XCTest

/// View menu text zoom shortcuts. `BrewTextSizeTests` covers stepping and clamping; these check that the
/// shortcuts reach it and share one step.
final class TextSizeUITests: BrewUITestCase {
    /// ⌘= is handled by the window and ⌘- by the View menu, so both must act on the same step.
    @MainActor
    func testCommandMinusStepsDownFromASizeSetWithCommandEquals() {
        let app = launch(.empty).app
        app.typeKey("=", modifierFlags: .command)
        app.typeKey("=", modifierFlags: .command)

        app.typeKey("-", modifierFlags: .command)

        viewMenuItem(app, "Make Text Smaller").assertEnabled(true)
    }

    @MainActor
    func testCommandZeroRestoresActualSize() {
        let app = launch(.empty).app
        app.typeKey("+", modifierFlags: .command)
        app.typeKey("+", modifierFlags: .command)
        viewMenuItem(app, "Actual Size").assertEnabled(true)

        app.typeKey("0", modifierFlags: .command)

        viewMenuItem(app, "Actual Size").assertEnabled(false)
    }

    @MainActor
    private func viewMenuItem(_ app: XCUIApplication, _ item: String) -> BrewUIMenuItem {
        BrewUIMenuItem(app: app, menu: "View", item: item)
    }
}
