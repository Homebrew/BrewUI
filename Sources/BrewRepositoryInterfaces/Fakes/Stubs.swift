//
//  Stubs.swift
//  BrewRepositoryInterfaces
//

import BrewCore
import Foundation
import Observation

/// Loaded-state installed inventory backed by an in-memory package list.
@Observable
@MainActor
public final class StubInstalledPackagesRepository: InstalledPackagesRepository {
    public private(set) var state: LoadState<[InstalledBrewPackage], any Error>
    public private(set) var refreshFailure: (any Error)?
    private var lookup: [HomebrewPackageID: InstalledBrewPackage]

    public init(packages: [InstalledBrewPackage], refreshFailure: (any Error)? = nil) {
        state = .loaded(packages)
        self.refreshFailure = refreshFailure
        lookup = Dictionary(packages.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    public init(state: LoadState<[InstalledBrewPackage], any Error>) {
        self.state = state
        let packages = state.value ?? []
        lookup = Dictionary(packages.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    public func load(forceRefresh _: Bool) async {}
    public func isInstalled(_ id: HomebrewPackageID) -> Bool {
        lookup[id] != nil
    }

    public func info(for id: HomebrewPackageID) -> InstalledBrewPackage? {
        lookup[id]
    }

    public func installedPackageIDs() async -> Set<InstalledBrewPackage.ID> {
        Set(lookup.keys)
    }
}

/// Trending list backed by a fixed snapshot (or explicit state); `load` is a no-op.
@Observable
@MainActor
public final class StubDiscoverPackagesRepository: DiscoverPackagesRepository {
    public private(set) var state: LoadState<[DiscoveryBrewPackage], any Error>

    public init(snapshot: DiscoverTopPackagesSnapshot) {
        state = .loaded(snapshot.topFormulae + snapshot.topCasks)
    }

    public init(state: LoadState<[DiscoveryBrewPackage], any Error>) {
        self.state = state
    }

    public func load(forceRefresh _: Bool) async {}
}

@Observable
@MainActor
public final class StubConfigRepository: ConfigRepository {
    public private(set) var state: LoadState<BrewConfigSnapshot, any Error>
    public private(set) var invalidateCount: Int = 0

    public init(snapshot: BrewConfigSnapshot) {
        state = .loaded(snapshot)
    }

    public init(state: LoadState<BrewConfigSnapshot, any Error>) {
        self.state = state
    }

    public func load(forceRefresh _: Bool) async {}

    public func invalidate() {
        invalidateCount += 1
    }
}

public struct StubCatalogueRepository: CatalogueRepository {
    private let formulaCatalogue: [BrewPackage]
    private let caskCatalogue: [BrewPackage]

    public init(formulaCatalogue: [BrewPackage], caskCatalogue: [BrewPackage]) {
        self.formulaCatalogue = formulaCatalogue
        self.caskCatalogue = caskCatalogue
    }

    public func package(for reference: HomebrewPackageID) async throws -> BrewPackage? {
        let packages = reference.kind == .formula ? formulaCatalogue : caskCatalogue
        return packages.first { $0.id == reference }
    }

    public func searchPackages(matching query: String, limit: Int) async throws -> [BrewPackage] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty, limit > 0 else {
            return []
        }
        let matches = (formulaCatalogue + caskCatalogue).filter {
            $0.name.localizedCaseInsensitiveContains(trimmedQuery)
                || $0.displayName.localizedCaseInsensitiveContains(trimmedQuery)
        }
        return Array(matches.prefix(limit))
    }
}

struct StubDependentsRepository: InstalledDependentsRepository {
    private let dependentsByPackageID: [InstalledBrewPackage.ID: [InstalledBrewPackage]]

    init(dependentsByPackageID: [InstalledBrewPackage.ID: [InstalledBrewPackage]]) {
        self.dependentsByPackageID = dependentsByPackageID
    }

    func installedDependents(for packageID: InstalledBrewPackage.ID) async -> [InstalledBrewPackage] {
        dependentsByPackageID[packageID] ?? []
    }
}

/// Observable doctor repository preloaded with a fixed ``DoctorReport`` (or error) — for previews/tests.
/// `load(forceRefresh:)` is a no-op so the preset state stays put.
@Observable
@MainActor
public final class StubDoctorRepository: DoctorRepository {
    public private(set) var state: LoadState<DoctorReport, any Error>
    public private(set) var isRefreshing = false
    public private(set) var reportedAt: Date?

    public init(report: DoctorReport, reportedAt: Date? = nil) {
        state = .loaded(report)
        self.reportedAt = reportedAt
    }

    public init(error: any Error) {
        state = .failed(error)
    }

    public func load(forceRefresh _: Bool) async {}
}

/// Observable cleanup repository preloaded with a fixed ``CleanupReport`` (or error) — for previews/tests.
/// `load(pruneAll:)` and `reload(pruneAll:)` record the option they were asked for and otherwise leave the
/// preset state alone.
@Observable
@MainActor
public final class StubCleanupRepository: CleanupRepository {
    public private(set) var state: LoadState<CleanupReport, any Error>
    /// Settable so a test can leave a stale report on screen after a failed refresh.
    public var refreshFailure: (any Error)?
    /// Settable so a test can hold the report mid-refresh.
    public var isRefreshing = false
    public private(set) var loadedOptions: [Bool] = []
    public private(set) var reloadedOptions: [Bool] = []

    public init(report: CleanupReport) {
        state = .loaded(report)
    }

    public init(error: any Error) {
        state = .failed(error)
    }

    public func load(pruneAll: Bool) async {
        loadedOptions.append(pruneAll)
    }

    public func reload(pruneAll: Bool) async {
        reloadedOptions.append(pruneAll)
    }
}

/// No-op command center for previews/tests: immediate, with no phase bookkeeping. Uses only BrewCore.
public actor StubBrewCommandCenter: BrewCommandCenter {
    public init() {}

    public func phase(for _: BrewOperationID) async -> BrewOperationPhase {
        .idle
    }

    public func runningPhases() async -> [BrewOperationID: BrewOperationPhase] {
        [:]
    }

    public func phaseChanges(for _: BrewOperationID) async -> AsyncStream<BrewOperationPhase> {
        AsyncStream<BrewOperationPhase>(bufferingPolicy: .unbounded) { continuation in
            continuation.yield(.idle)
            continuation.finish()
        }
    }

    public func allPhaseChanges() async -> AsyncStream<(BrewOperationID, BrewOperationPhase)> {
        AsyncStream<(BrewOperationID, BrewOperationPhase)>(bufferingPolicy: .unbounded) { continuation in
            continuation.finish()
        }
    }

    public func allOutputChanges() async -> AsyncStream<(BrewOperationID, BrewCommandOutputLine)> {
        AsyncStream<(BrewOperationID, BrewCommandOutputLine)>(bufferingPolicy: .unbounded) { continuation in
            continuation.finish()
        }
    }

    @discardableResult
    public func capture(_ command: BrewCommand, id _: BrewOperationID) async throws -> CommandOutput {
        _ = command
        return CommandOutput(standardOutput: "", standardError: "", terminationStatus: 0)
    }

    public func perform(_ command: BrewCommand, id _: BrewOperationID) async throws {
        _ = command
    }
}

/// Factory vending real ``BrewCommand`` values, so view models can be exercised without `brew`.
public struct StubMutatingCommandFactory: BrewMutatingCommandFactory {
    public init() {}

    public func installCommand(kind: HomebrewPackageKind, name: String) -> BrewCommand {
        BrewCommands.install(name, kind: kind)
    }

    public func upgradeCommand(kind: HomebrewPackageKind, name: String) -> BrewCommand {
        BrewCommands.upgrade(name, kind: kind)
    }

    public func uninstallCommand(kind: HomebrewPackageKind, name: String) -> BrewCommand {
        BrewCommands.uninstall(name, kind: kind)
    }

    public func bulkUpgradeCommand(selection: BrewUpgradeSelection) -> BrewCommand {
        BrewCommands.bulkUpgrade(selection)
    }

    public func doctorFixCommand(arguments: [String]) -> BrewCommand {
        BrewCommands.doctorFix(arguments: arguments)
    }

    public func bundleDumpCommand(fileURL: URL) -> BrewCommand {
        BrewCommands.bundleDump(fileURL: fileURL)
    }

    public func bundleInstallCommand(fileURL: URL) -> BrewCommand {
        BrewCommands.bundleInstall(fileURL: fileURL)
    }

    public func cleanupCommand(pruneAll: Bool) -> BrewCommand {
        BrewCommands.cleanup(pruneAll: pruneAll)
    }
}
