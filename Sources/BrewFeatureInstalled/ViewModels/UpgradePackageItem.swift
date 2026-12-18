//
//  UpgradePackageItem.swift
//  Brew
//

import BrewCore
import BrewUIComponents
import Foundation

/// Presentation mapping for upgrade actions shown in Installed package detail.
struct UpgradePackageItem {
    private let package: InstalledBrewPackage

    init(package: InstalledBrewPackage) {
        self.package = package
    }

    var showsUpgradeChrome: Bool {
        package.isUpgradable
    }

    /// Copyable Terminal command for upgrading this package (`ARCHITECTURE.md` — transparency).
    var displayCommand: String {
        switch package.kind {
        case .formula:
            "brew upgrade --formula \(package.upgradeName)"
        case .cask:
            "brew upgrade --cask \(package.upgradeName)"
        }
    }

    /// Primary upgrade button label when the package is outdated.
    var primaryButtonTitle: String? {
        guard showsUpgradeChrome else {
            return nil
        }
        guard let label = InstalledBrewVersionFormatting.upgradeDisplayLabel(from: package.latestVersion) else {
            return nil
        }
        return String(
            localized: "Upgrade to \(label)",
            bundle: #bundle,
            comment: "Installed detail upgrade button; interpolated label shows target tap version.",
        )
    }
}
