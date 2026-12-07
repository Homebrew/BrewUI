//
//  BrewUITestScenario.swift
//  BrewUITests
//

import Foundation

/// The world a launch runs against: the fake `brew` serves `<scenario>/brew`, the stubbed `URLSession`
/// `<scenario>/http`. Both seams are data, so an error case is a fixture rather than different code.
enum BrewUITestScenario: String, CaseIterable {
    /// Nothing installed, empty catalogue, healthy doctor.
    case empty
    /// Read-only service inventory, including a failed service without a running process.
    case servicesBasic
    /// Current-user service controls alongside root and other-user services that remain read-only.
    case servicesControls
    /// Starting a stopped service fails without changing the service inventory.
    case servicesControlFailure
    /// Two formulae and two casks installed; one formula is outdated.
    case installedBasic
    /// Enough formulae that `brew info` overruns a pipe buffer, which only a concurrent drain survives.
    case installedLarge
    /// `brew doctor` reports warnings and exits non-zero, which is data rather than failure.
    case doctorHasIssues
    /// `brew cleanup --dry-run` reports an unneeded formula and stale files.
    case cleanupHasItems
    /// `installedBasic`, plus a cleanup preview, with `brew uninstall wget` held until the
    /// `--prune=all` preview runs, so Clean Up can be seen waiting for it.
    case cleanupDuringUninstall
    /// Empty inventory with a populated catalogue, so Discover search has something to find.
    case discoverSearch
    /// The catalogue endpoint answers 500.
    case catalogueServerError
    /// `brew info --installed --json=v2` writes output that isn't JSON.
    case malformedInstalledInfo
    /// `brew install` writes to stderr and exits non-zero.
    case installFailure
    /// No `brew` executable can be resolved at all.
    case brewNotFound
    /// The app's own cask installed and outdated, so real detection reports it. Answers no `brew upgrade`.
    case selfUpgradeAvailable
    /// As above, plus the `brew upgrade --cask homebrew-app` the helper really runs.
    case selfUpgradeRunsBrew
    /// The same, with an upgrade that exits non-zero: the app comes back saying so rather than silently.
    case selfUpgradeBrewFails
}
