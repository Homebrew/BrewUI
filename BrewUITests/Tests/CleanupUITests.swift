//
//  CleanupUITests.swift
//  BrewUITests
//

import XCTest

/// Tools › Clean Up… lists what `brew cleanup --dry-run` reports, before anything is removed.
final class CleanupUITests: BrewUITestCase {
    @MainActor
    func testListsWhatADryRunWouldRemoveAndCancels() {
        let installed = launch(.cleanupHasItems)

        installed
            .openCleanup()
            .assertListsItem("libyaml")
            .assertListsItem("/fixtures/Caches/Homebrew/wget--1.24.5.arm64_sequoia.bottle.tar.gz")
            .cancel()
            .assertIsClosed()
    }

    /// Commands run one at a time, so Clean Up pressed now would run after the uninstall, against files
    /// the preview never listed. The fixture holds the uninstall until the `--prune=all` preview runs.
    @MainActor
    func testWaitsForAnotherOperationBeforeCleaningUp() {
        launch(.cleanupDuringUninstall)
            .openDetail(for: "wget")
            .uninstall()
            .openCleanup()
            .assertListsItem("/fixtures/Caches/Homebrew/wget--1.24.5.arm64_sequoia.bottle.tar.gz")
            .assertWaitsForOtherOperation()
            .removeAllCachedDownloads()
            .assertCanCleanUp()
    }

    @MainActor
    func testShowsCleanStateWhenThereIsNothingToRemove() {
        let installed = launch(.empty)

        installed
            .openCleanup()
            .assertIsClean()
            .done()
            .assertIsClosed()
    }
}
