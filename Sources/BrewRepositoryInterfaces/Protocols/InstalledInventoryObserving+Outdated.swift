//
//  InstalledInventoryObserving+Outdated.swift
//  BrewRepositoryInterfaces
//

import BrewCore

@MainActor
public extension InstalledInventoryObserving {
    /// Excludes the app's own cask; `state` stays unfiltered so the self-upgrade detector can still find it.
    /// Reads `state` through the `Observable` existential so SwiftUI re-renders
    /// callers when the inventory reconciles after a mutating operation.
    var userManagedPackages: [InstalledBrewPackage] {
        (state.value ?? []).filter { !$0.isTheAppsOwnCask }
    }

    /// Includes pinned packages, which `brew upgrade` skips.
    var outdatedPackages: [InstalledBrewPackage] {
        userManagedPackages.filter(\.outdated)
    }

    /// Count for the sidebar badge / Upgrades subtitle: only what `brew upgrade` will act on.
    var outdatedCount: Int {
        outdatedPackages.count(where: \.isUpgradable)
    }

    var isTheAppsOwnCaskOutdated: Bool {
        (state.value ?? []).contains { $0.isTheAppsOwnCask && $0.outdated }
    }
}
