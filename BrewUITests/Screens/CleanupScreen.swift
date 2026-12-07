//
//  CleanupScreen.swift
//  BrewUITests
//

import BrewAccessibilityID
import XCTest

/// The Clean Up sheet, opened from Tools › Clean Up…, which previews `brew cleanup` with a dry run
/// before offering to run it.
@MainActor
struct CleanupScreen: Screen {
    let app: XCUIApplication

    var root: BrewUIElement {
        BrewUIElement(app, .cleanupSheet)
    }

    /// Command timeout: rows exist only once `brew cleanup --dry-run` has run and been parsed.
    @discardableResult
    func assertListsItem(
        _ name: String,
        timeout: TimeInterval = BrewUITestTimeout.command,
        file: StaticString = #filePath,
        line: UInt = #line,
    ) -> Self {
        BrewUIElement(app, .cleanupRow(name: name), in: root.element).waitToExist(timeout: timeout, file: file, line: line)
        return self
    }

    /// `CleanupReport.placeholder` is not empty, so this exists only once the dry run has found nothing.
    @discardableResult
    func assertIsClean(
        timeout: TimeInterval = BrewUITestTimeout.command,
        file: StaticString = #filePath,
        line: UInt = #line,
    ) -> Self {
        BrewUIElement(app, .cleanupEmptyState, in: root.element).waitToExist(timeout: timeout, file: file, line: line)
        return self
    }

    /// Another command is running or queued, so Clean Up is held back and the sheet says why.
    @discardableResult
    func assertWaitsForOtherOperation(file: StaticString = #filePath, line: UInt = #line) -> Self {
        BrewUIElement(app, .cleanupWaitingNote, in: root.element).waitToExist(file: file, line: line)
        BrewUIButton(app, .cleanupButton, in: root.element).assertIsDisabled(file: file, line: line)
        return self
    }

    /// Command timeout: the other operation finishes and reconciles, then the preview runs again.
    @discardableResult
    func assertCanCleanUp(
        timeout: TimeInterval = BrewUITestTimeout.command,
        file: StaticString = #filePath,
        line: UInt = #line,
    ) -> Self {
        BrewUIButton(app, .cleanupButton, in: root.element).waitToBeEnabled(timeout: timeout, file: file, line: line)
        BrewUIElement(app, .cleanupWaitingNote, in: root.element).assertDoesNotExist(file: file, line: line)
        return self
    }

    /// Ticks *Remove all cached downloads*, which previews again with `--prune=all`.
    @discardableResult
    func removeAllCachedDownloads(file: StaticString = #filePath, line: UInt = #line) -> Self {
        BrewUIButton(app, .cleanupPruneAllToggle, in: root.element).tap(file: file, line: line)
        return self
    }

    @discardableResult
    func cancel(file: StaticString = #filePath, line: UInt = #line) -> Self {
        BrewUIButton(app, .cleanupCancelButton, in: root.element).tap(file: file, line: line)
        return self
    }

    @discardableResult
    func done(file: StaticString = #filePath, line: UInt = #line) -> Self {
        BrewUIButton(app, .cleanupDoneButton, in: root.element).tap(file: file, line: line)
        return self
    }

    @discardableResult
    func assertIsClosed(file: StaticString = #filePath, line: UInt = #line) -> Self {
        root.assertDoesNotExist(file: file, line: line)
        return self
    }
}

extension Screen {
    /// Tools › Clean Up…, which every main-window screen offers.
    @discardableResult
    func openCleanup(file: StaticString = #filePath, line: UInt = #line) -> CleanupScreen {
        BrewUIMenuItem(app: app, menu: "Tools", item: "Clean Up…").choose(file: file, line: line)
        return CleanupScreen(app: app).waitUntilLoaded(file: file, line: line)
    }
}
