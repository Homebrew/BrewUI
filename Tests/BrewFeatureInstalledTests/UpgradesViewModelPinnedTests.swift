//
//  UpgradesViewModelPinnedTests.swift
//  BrewTests
//

import BrewCore
import BrewCoreTestSupport
@testable import BrewFeatureInstalled
import BrewRepositoryInterfaces
import Testing

/// `brew upgrade` leaves pinned packages alone, so the Upgrades tab hides them unless asked and never
/// names them in Upgrade All: `brew upgrade <pinned>` fails.
@MainActor
struct UpgradesViewModelPinnedTests {
    @Test func `pinned packages are hidden by default`() {
        let vm = Self.makeViewModel()

        #expect(vm.state.value?.packages.map(\.name) == ["git"])
    }

    @Test func `include pinned shows pinned packages`() {
        let vm = Self.makeViewModel()

        vm.includePinned = true

        #expect(vm.state.value?.packages.map(\.name) == ["cmake", "git"])
    }

    @Test func `upgrade all count leaves out shown pinned packages`() {
        let vm = Self.makeViewModel()

        vm.includePinned = true

        #expect(vm.outdatedCount == 1)
    }

    @Test func `total outdated count leaves out pinned packages`() {
        #expect(Self.makeViewModel().totalOutdatedCount == 1)
    }

    @Test func `pinned outdated count counts hidden pinned packages`() {
        #expect(Self.makeViewModel().pinnedOutdatedCount == 1)
    }

    @Test func `searched upgrade never names a pinned package`() {
        let vm = Self.makeViewModel(packages: [
            .fixture(name: "cmake", outdated: true, pinned: true),
            .fixture(name: "cmake-docs", outdated: true),
        ])
        vm.includePinned = true

        vm.searchQuery = "cmake"

        #expect(vm.upgradeSelection == .explicit(["cmake-docs"]))
    }

    /// Naming no packages would run a bare `brew upgrade` of everything.
    @Test func `search matching only pinned packages has nothing to upgrade`() {
        let vm = Self.makeViewModel()
        vm.includePinned = true

        vm.searchQuery = "cmake"

        #expect(vm.outdatedCount == 0)
    }

    /// "All N installed packages are up to date" would be false while a pinned package is outdated.
    @Test func `up to date detail mentions hidden pinned upgrades`() {
        let vm = Self.makeViewModel(packages: [.fixture(name: "cmake", outdated: true, pinned: true)])

        #expect(vm.upToDateDetail == "1 pinned package has an upgrade Homebrew will skip.")
    }

    @Test func `sidebar outdated count leaves out pinned packages`() {
        let repository = StubInstalledPackagesRepository(packages: Self.packages)

        #expect(repository.outdatedCount == 1)
    }

    /// Name-sorted, as the repository delivers them.
    private static let packages: [InstalledBrewPackage] = [
        .fixture(name: "cmake", outdated: true, pinned: true),
        .fixture(name: "git", outdated: true),
    ]

    private static func makeViewModel(packages: [InstalledBrewPackage] = packages) -> UpgradesViewModel {
        UpgradesViewModel(
            repository: StubInstalledPackagesRepository(packages: packages),
            brewCommandCenter: StubBrewCommandCenter(),
            commandFactory: StubMutatingCommandFactory(),
        )
    }
}
