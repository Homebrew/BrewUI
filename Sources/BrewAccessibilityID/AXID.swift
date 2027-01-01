//
//  AXID.swift
//  BrewAccessibilityID
//

import Foundation

/// Stable identifiers for UI-testable elements. The app attaches them with `.axid(_:)` and tests
/// construct the same case, so identity can only drift if this file changes — a compile error on
/// both sides rather than a missing element at runtime.
///
/// Row cases carry the package's Homebrew name/token (what `HomebrewPackageID.name` yields), so rows
/// are addressable without matching on label or index.
public enum AXID: Hashable, Sendable {
    // Navigation
    case sidebar
    case sidebarItem(SidebarDestination)

    // Installed / Upgrades
    case installedScreen
    case installedList
    case installedRow(token: String)
    case installedSearchField
    case installedHideDependenciesSwitch
    case upgradesScreen
    case upgradesList
    case upgradesRow(token: String)
    case upgradesRefreshButton

    // Self-upgrade
    case selfUpgradeBanner
    case selfUpgradeUpgradeButton
    case selfUpgradeLaterButton
    case selfUpgradeOutcomeAcknowledgeButton

    // Discover
    case discoverScreen
    case discoverSearchField
    case discoverList
    case discoverRow(token: String)

    // Config / Doctor
    case configScreen
    case doctorScreen
    case brewNotFoundState

    // Services
    case servicesScreen
    case servicesList
    case servicesEmptyState
    case servicesScopePicker
    case serviceDetail
    case servicesRefreshButton
    case serviceRow(name: String)
    case serviceDetailValue(ServiceDetailField)
    case serviceRuntimeButton
    case serviceRestartButton
    case serviceActionError
    case serviceActionRestriction
    case serviceRuntimeCommand
    case serviceRestartCommand

    // Cleanup
    case cleanupSheet
    case cleanupEmptyState
    case cleanupButton
    case cleanupCancelButton
    case cleanupDoneButton
    case cleanupPruneAllToggle
    case cleanupWaitingNote
    /// A formula name or a path, whichever the row shows.
    case cleanupRow(name: String)

    // Detail / Console
    case packageDetail
    case installButton
    case uninstallButton
    case upgradeButton
    case console
    case consoleStatus
    case consoleToggle
    case consoleOutput
    /// Carries the command the tab shows. Running a command again opens a second tab with the same identifier.
    case consoleTab(command: String)

    /// Shared failure chrome. Every loadable surface renders the same view, so scope a query to a
    /// screen root to say which one failed.
    case errorState
    case errorRetryButton

    /// Mirrors the app's `SidebarItem`, so the test target can name a destination without linking it.
    public enum SidebarDestination: String, CaseIterable, Sendable {
        case installed, upgrades, discover, services, doctor, configuration
    }

    /// A value in the service detail pane, so tests read one field rather than matching its text anywhere.
    public enum ServiceDetailField: String, Sendable {
        case user, pid, exitCode, errorGuidance, startsAtLogin, schedulable, file, logPath, errorLogPath
    }

    /// The string handed to `accessibilityIdentifier` and read back by `XCUIElement`.
    public var rawValue: String {
        switch self {
        case .sidebar: "sidebar"
        case let .sidebarItem(destination): "sidebar.item.\(destination.rawValue)"
        case .installedScreen: "installed.screen"
        case .installedList: "installed.list"
        case let .installedRow(token): "installed.row.\(token)"
        case .installedSearchField: "installed.search"
        case .installedHideDependenciesSwitch: "installed.hideDependencies"
        case .upgradesScreen: "upgrades.screen"
        case .upgradesList: "upgrades.list"
        case let .upgradesRow(token): "upgrades.row.\(token)"
        case .upgradesRefreshButton: "upgrades.refresh"
        case .selfUpgradeBanner: "selfupgrade.banner"
        case .selfUpgradeUpgradeButton: "selfupgrade.upgrade"
        case .selfUpgradeLaterButton: "selfupgrade.later"
        case .selfUpgradeOutcomeAcknowledgeButton: "selfupgrade.outcome.acknowledge"
        case .discoverScreen: "discover.screen"
        case .discoverSearchField: "discover.search"
        case .discoverList: "discover.list"
        case let .discoverRow(token): "discover.row.\(token)"
        case .configScreen: "config.screen"
        case .doctorScreen: "doctor.screen"
        case .servicesScreen: "services.screen"
        case .servicesList: "services.list"
        case .servicesEmptyState: "services.empty"
        case .servicesScopePicker: "services.scope"
        case .serviceDetail: "services.detail"
        case .servicesRefreshButton: "services.refresh"
        case let .serviceRow(name): "services.row.\(name)"
        case let .serviceDetailValue(field): "services.detail.\(field.rawValue)"
        case .serviceRuntimeButton: "services.runtime"
        case .serviceRestartButton: "services.restart"
        case .serviceActionError: "services.action.error"
        case .serviceActionRestriction: "services.action.restriction"
        case .serviceRuntimeCommand: "services.command.runtime"
        case .serviceRestartCommand: "services.command.restart"
        case .cleanupSheet: "cleanup.sheet"
        case .cleanupEmptyState: "cleanup.empty"
        case .cleanupButton: "cleanup.run"
        case .cleanupCancelButton: "cleanup.cancel"
        case .cleanupDoneButton: "cleanup.done"
        case .cleanupPruneAllToggle: "cleanup.pruneAll"
        case .cleanupWaitingNote: "cleanup.waiting"
        case let .cleanupRow(name): "cleanup.row.\(name)"
        case .brewNotFoundState: "brew.not.found"
        case .packageDetail: "package.detail"
        case .installButton: "detail.install"
        case .uninstallButton: "detail.uninstall"
        case .upgradeButton: "detail.upgrade"
        case .console: "console"
        case .consoleStatus: "console.status"
        case .consoleToggle: "console.toggle"
        case .consoleOutput: "console.output"
        case let .consoleTab(command): "console.tab.\(command)"
        case .errorState: "error.state"
        case .errorRetryButton: "error.retry"
        }
    }
}
