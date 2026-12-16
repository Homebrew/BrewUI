//
//  InstalledListRowViewModelTests.swift
//  BrewTests
//

import BrewCLI
import BrewCore
import BrewCoreTestSupport
@testable import BrewFeatureInstalled
import BrewRepositories
import Foundation
import Testing

@MainActor
struct InstalledListRowViewModelTests {
    @Test func `installed version label prefers linked keg over first installed version`() {
        let package = InstalledBrewPackage.fixture(
            name: "git",
            installedVersions: ["1.9.0", "2.0.0"],
            linkedKeg: "2.0.0",
        )
        let viewModel = InstalledListRowViewModel(
            package: package,
            brewCommandCenter: NoopBrewCommandCenter.forTesting(),
        )
        #expect(viewModel.installedVersionLabel == "v2.0.0")
    }

    @Test func `installed version label falls back to first version when no linked keg`() {
        let package = InstalledBrewPackage.fixture(
            name: "git",
            installedVersions: ["1.9.0", "2.0.0"],
            linkedKeg: nil,
        )
        let viewModel = InstalledListRowViewModel(
            package: package,
            brewCommandCenter: NoopBrewCommandCenter.forTesting(),
        )
        #expect(viewModel.installedVersionLabel == "v1.9.0")
    }

    @Test func `name uses package display name`() {
        let package = InstalledBrewPackage.fixture(
            name: "visual-studio-code",
            displayName: "Visual Studio Code",
            kind: .cask,
        )
        let viewModel = InstalledListRowViewModel(
            package: package,
            brewCommandCenter: NoopBrewCommandCenter.forTesting(),
        )
        #expect(viewModel.name == "Visual Studio Code")
    }

    @Test func `pinned package says so to VoiceOver`() {
        let viewModel = InstalledListRowViewModel(
            package: .fixture(name: "cmake", latestVersion: "2.0.0", outdated: true, pinned: true),
            brewCommandCenter: NoopBrewCommandCenter.forTesting(),
        )
        #expect(viewModel.accessibilitySummary.contains("Pinned"))
    }

    @Test func `deprecated package is not described as up to date`() {
        var package = InstalledBrewPackage.fixture(name: "youtube-dl")
        package.deprecated = true
        let viewModel = InstalledListRowViewModel(
            package: package,
            brewCommandCenter: NoopBrewCommandCenter.forTesting(),
        )
        #expect(viewModel.isDeprecated)
        #expect(viewModel.accessibilitySummary.contains("Deprecated"))
        #expect(!viewModel.accessibilitySummary.contains("up to date"))
    }

    @Test func `deprecated outdated package reports both upgrade and deprecated`() {
        var package = InstalledBrewPackage.fixture(
            name: "mysql@8.0",
            latestVersion: "8.0.46",
            installedVersions: ["8.0.43_3"],
            outdated: true,
        )
        package.deprecated = true
        let viewModel = InstalledListRowViewModel(
            package: package,
            brewCommandCenter: NoopBrewCommandCenter.forTesting(),
        )
        #expect(viewModel.showsUpgradeAvailable)
        #expect(viewModel.isDeprecated)
        #expect(viewModel.accessibilitySummary.contains("Upgrade available"))
        #expect(viewModel.accessibilitySummary.contains("Deprecated"))
        #expect(!viewModel.accessibilitySummary.contains("up to date"))
    }

    @Test func `observeRowUpdates applies first phase from noop center`() async {
        let package = InstalledBrewPackage.fixture(name: "git", kind: .formula)
        let center = NoopBrewCommandCenter.forTesting()
        let viewModel = InstalledListRowViewModel(package: package, brewCommandCenter: center)
        #expect(!viewModel.showsUpgradeBusy)

        await viewModel.observeRowUpdates()

        #expect(!viewModel.showsUpgradeBusy)
    }

    @Test func `upgrade busy is held through the reconcile`() async {
        var package = InstalledBrewPackage.fixture(name: "git", kind: .formula)
        package.outdated = true
        let center = PhaseSequenceCommandCenter(phases: [.running(.upgradeFormula), .reconciling(.upgradeFormula)])
        let viewModel = InstalledListRowViewModel(package: package, brewCommandCenter: center)
        await viewModel.observeRowUpdates()
        #expect(viewModel.showsUpgradeBusy)
        #expect(viewModel.showsOperationBusy)
        #expect(viewModel.rowAccessibilityLabel.contains("Upgrading"))
    }

    @Test func `upgrade busy releases once the operation settles`() async {
        var package = InstalledBrewPackage.fixture(name: "git", kind: .formula)
        package.outdated = true
        let center = PhaseSequenceCommandCenter(
            phases: [.running(.upgradeFormula), .reconciling(.upgradeFormula), .idle],
        )
        let viewModel = InstalledListRowViewModel(package: package, brewCommandCenter: center)
        await viewModel.observeRowUpdates()
        #expect(!viewModel.showsOperationBusy)
    }

    @Test func `upgrade busy releases when the reconcile itself fails`() async {
        var package = InstalledBrewPackage.fixture(name: "git", kind: .formula)
        package.outdated = true
        let failure = OperationFailure(description: "refresh failed")
        let center = PhaseSequenceCommandCenter(
            phases: [.running(.upgradeFormula), .reconciling(.upgradeFormula), .failed(reason: failure)],
        )
        let viewModel = InstalledListRowViewModel(package: package, brewCommandCenter: center)
        await viewModel.observeRowUpdates()
        #expect(!viewModel.showsOperationBusy)
    }

    @Test func `covering bulk upgrade shows busy on the row`() async {
        var package = InstalledBrewPackage.fixture(name: "git", kind: .formula)
        package.outdated = true
        let center = PhaseSequenceCommandCenter(phases: [.running(.upgradeAll)], id: .bulkUpgrade(.all))
        let viewModel = InstalledListRowViewModel(package: package, brewCommandCenter: center)

        await viewModel.observeRowUpdates()

        #expect(viewModel.showsUpgradeBusy)
        #expect(viewModel.showsOperationBusy)
        #expect(viewModel.rowAccessibilityLabel.contains("Upgrading"))
    }

    @Test func `bulk formula upgrade does not show busy on an outdated cask row`() async {
        var package = InstalledBrewPackage.fixture(name: "figma", kind: .cask)
        package.outdated = true
        // `brew upgrade --formula` never touches a cask, so its row must stay idle.
        let center = PhaseSequenceCommandCenter(phases: [.running(.upgradeAll)], id: .bulkUpgrade(.formulae))
        let viewModel = InstalledListRowViewModel(package: package, brewCommandCenter: center)

        await viewModel.observeRowUpdates()

        #expect(!viewModel.showsUpgradeBusy)
        #expect(!viewModel.showsOperationBusy)
    }

    @Test func `uninstall busy is held through the reconcile`() async {
        let package = InstalledBrewPackage.fixture(name: "git", kind: .formula)
        let center = PhaseSequenceCommandCenter(
            phases: [.running(.uninstallFormula), .reconciling(.uninstallFormula)],
        )
        let viewModel = InstalledListRowViewModel(package: package, brewCommandCenter: center)
        await viewModel.observeRowUpdates()
        #expect(!viewModel.showsUpgradeBusy)
        #expect(viewModel.showsUninstallBusy)
        #expect(viewModel.showsOperationBusy)
        #expect(viewModel.rowAccessibilityLabel.contains("Uninstalling"))
    }

    @Test func `uninstall busy releases when the reconcile itself fails`() async {
        let package = InstalledBrewPackage.fixture(name: "git", kind: .formula)
        let failure = OperationFailure(description: "refresh failed")
        let center = PhaseSequenceCommandCenter(
            phases: [.running(.uninstallFormula), .reconciling(.uninstallFormula), .failed(reason: failure)],
        )
        let viewModel = InstalledListRowViewModel(package: package, brewCommandCenter: center)
        await viewModel.observeRowUpdates()
        #expect(!viewModel.showsUninstallBusy)
        #expect(!viewModel.showsOperationBusy)
    }

    @Test func `a refreshed snapshot mid-reconcile does not drop busy`() async {
        let package = InstalledBrewPackage.fixture(name: "git", kind: .formula)
        let center = PhaseSequenceCommandCenter(
            phases: [.running(.uninstallFormula), .reconciling(.uninstallFormula)],
        )
        let viewModel = InstalledListRowViewModel(package: package, brewCommandCenter: center)
        await viewModel.observeRowUpdates()
        #expect(viewModel.showsUninstallBusy)

        let refreshedPackage = InstalledBrewPackage.fixture(name: "git", kind: .formula, description: "Updated")
        viewModel.update(package: refreshedPackage)

        #expect(!viewModel.showsUpgradeBusy)
        #expect(viewModel.showsUninstallBusy)
        #expect(viewModel.showsOperationBusy)
        #expect(viewModel.rowAccessibilityLabel.contains("Uninstalling"))
    }

    @Test func `update package flips row version presentation when outdated changes`() {
        let current = InstalledBrewPackage.fixture(
            name: "git",
            kind: .formula,
            description: "VCS",
            latestVersion: "2.47.1",
            installedVersions: ["2.46.0"],
            outdated: false,
        )
        let viewModel = InstalledListRowViewModel(
            package: current,
            brewCommandCenter: NoopBrewCommandCenter.forTesting(),
        )

        #expect(!viewModel.showsUpgradeAvailable)
        if case let .installed(label) = viewModel.versionPresentation {
            #expect(!label.isEmpty)
        } else {
            Issue.record("expected installed versionPresentation before update")
        }

        let outdated = InstalledBrewPackage.fixture(
            name: "git",
            kind: .formula,
            description: "VCS",
            latestVersion: "2.47.1",
            installedVersions: ["2.46.0"],
            outdated: true,
        )
        viewModel.update(package: outdated)

        #expect(viewModel.showsUpgradeAvailable)
        if case .upgrade = viewModel.versionPresentation {
            ()
        } else {
            Issue.record("expected upgrade versionPresentation after update")
        }

        viewModel.update(package: outdated)
        #expect(viewModel.showsUpgradeAvailable)
    }
}

private actor PhaseSequenceCommandCenter: BrewCommandCenter {
    private let phases: [BrewOperationPhase]
    private let operationID: BrewOperationID

    init(phases: [BrewOperationPhase], id: BrewOperationID = .package(.formula(name: "git"))) {
        self.phases = phases
        operationID = id
    }

    func phase(for id: BrewOperationID) async -> BrewOperationPhase {
        id == operationID ? (phases.last ?? .idle) : .idle
    }

    func runningPhases() async -> [BrewOperationID: BrewOperationPhase] {
        [:]
    }

    @discardableResult
    func capture(_ command: BrewCommand, id: BrewOperationID) async throws -> CommandOutput {
        _ = id
        _ = command
        return CommandOutput(standardOutput: "", standardError: "", terminationStatus: 0)
    }

    func perform(_ command: BrewCommand, id: BrewOperationID) async throws {
        _ = try await capture(command, id: id)
    }

    func phaseChanges(for _: BrewOperationID) async -> AsyncStream<BrewOperationPhase> {
        AsyncStream { $0.finish() }
    }

    func allPhaseChanges() async -> AsyncStream<(BrewOperationID, BrewOperationPhase)> {
        AsyncStream<(BrewOperationID, BrewOperationPhase)>(bufferingPolicy: .unbounded) { continuation in
            for phase in phases {
                continuation.yield((operationID, phase))
            }
            continuation.finish()
        }
    }

    func allOutputChanges() async -> AsyncStream<(BrewOperationID, BrewCommandOutputLine)> {
        AsyncStream { $0.finish() }
    }
}
