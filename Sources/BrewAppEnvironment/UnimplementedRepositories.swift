//
//  UnimplementedRepositories.swift
//  BrewAppEnvironment
//

import BrewCore
import BrewRepositoryInterfaces
import Foundation
import Observation

private nonisolated func unimplemented(_ function: StaticString = #function) -> Never {
    fatalError("\(function): unimplemented — inject a repository at the composition root.")
}

@Observable
@MainActor
final class UnimplementedInstalledPackagesRepository: InstalledPackagesRepository {
    var state: LoadState<[InstalledBrewPackage], any Error> {
        unimplemented()
    }

    var refreshFailure: (any Error)? {
        unimplemented()
    }

    func load(forceRefresh _: Bool) async {
        unimplemented()
    }

    func isInstalled(_: HomebrewPackageID) -> Bool {
        unimplemented()
    }

    func info(for _: HomebrewPackageID) -> InstalledBrewPackage? {
        unimplemented()
    }

    func installedPackageIDs() async -> Set<InstalledBrewPackage.ID> {
        unimplemented()
    }
}

@Observable
@MainActor
final class UnimplementedDiscoverPackagesRepository: DiscoverPackagesRepository {
    var state: LoadState<[DiscoveryBrewPackage], any Error> {
        unimplemented()
    }

    func load(forceRefresh _: Bool) async {
        unimplemented()
    }
}

struct UnimplementedCatalogueRepository: CatalogueRepository {
    func package(for _: HomebrewPackageID) async throws -> BrewPackage? {
        unimplemented()
    }

    func searchPackages(matching _: String, limit _: Int) async throws -> [BrewPackage] {
        unimplemented()
    }
}

struct UnimplementedDependentsRepository: InstalledDependentsRepository {
    func installedDependents(for _: InstalledBrewPackage.ID) async -> [InstalledBrewPackage] {
        unimplemented()
    }
}

@Observable
@MainActor
final class UnimplementedDoctorRepository: DoctorRepository {
    var state: LoadState<DoctorReport, any Error> {
        unimplemented()
    }

    var reportedAt: Date? {
        unimplemented()
    }

    var isRefreshing: Bool {
        unimplemented()
    }

    func load(forceRefresh _: Bool) async {
        unimplemented()
    }
}

@Observable
@MainActor
final class UnimplementedCleanupRepository: CleanupRepository {
    var state: LoadState<CleanupReport, any Error> {
        unimplemented()
    }

    var refreshFailure: (any Error)? {
        unimplemented()
    }

    var isRefreshing: Bool {
        unimplemented()
    }

    func load(pruneAll _: Bool) async {
        unimplemented()
    }

    func reload(pruneAll _: Bool) async {
        unimplemented()
    }
}

@Observable
@MainActor
final class UnimplementedConfigRepository: ConfigRepository {
    var state: LoadState<BrewConfigSnapshot, any Error> {
        unimplemented()
    }

    func load(forceRefresh _: Bool) async {
        unimplemented()
    }

    func invalidate() {
        unimplemented()
    }
}

@Observable
@MainActor
final class UnimplementedServicesRepository: ServicesRepository {
    var operation: BrewServiceOperation? {
        unimplemented()
    }

    var state: LoadState<[BrewService], any Error> {
        unimplemented()
    }

    var refreshFailure: (any Error)? {
        unimplemented()
    }

    var isRefreshing: Bool {
        unimplemented()
    }

    func load(forceRefresh _: Bool) async {
        unimplemented()
    }

    func perform(_: BrewServiceAction, serviceID _: String) async {
        unimplemented()
    }
}

struct UnimplementedMutatingCommandFactory: BrewMutatingCommandFactory {
    func installCommand(kind _: HomebrewPackageKind, name _: String) -> BrewCommand {
        unimplemented()
    }

    func upgradeCommand(kind _: HomebrewPackageKind, name _: String) -> BrewCommand {
        unimplemented()
    }

    func uninstallCommand(kind _: HomebrewPackageKind, name _: String) -> BrewCommand {
        unimplemented()
    }

    func bulkUpgradeCommand(selection _: BrewUpgradeSelection) -> BrewCommand {
        unimplemented()
    }

    func doctorFixCommand(arguments _: [String]) -> BrewCommand {
        unimplemented()
    }

    func bundleDumpCommand(fileURL _: URL) -> BrewCommand {
        unimplemented()
    }

    func bundleInstallCommand(fileURL _: URL) -> BrewCommand {
        unimplemented()
    }

    func cleanupCommand(pruneAll _: Bool) -> BrewCommand {
        unimplemented()
    }
}

@Observable
@MainActor
final class UnimplementedCommandJobsObserving: CommandJobsObserving {
    var jobs: [CommandJobID: CommandJob] {
        unimplemented()
    }

    var orderedIDs: [CommandJobID] {
        unimplemented()
    }

    func remove(id _: CommandJobID) {
        unimplemented()
    }

    func clearCompleted() {
        unimplemented()
    }
}

actor UnimplementedBrewCommandCenter: BrewCommandCenter {
    func phase(for _: BrewOperationID) async -> BrewOperationPhase {
        unimplemented()
    }

    func runningPhases() async -> [BrewOperationID: BrewOperationPhase] {
        unimplemented()
    }

    func phaseChanges(for _: BrewOperationID) async -> AsyncStream<BrewOperationPhase> {
        unimplemented()
    }

    func allPhaseChanges() async -> AsyncStream<(BrewOperationID, BrewOperationPhase)> {
        unimplemented()
    }

    func allOutputChanges() async -> AsyncStream<(BrewOperationID, BrewCommandOutputLine)> {
        unimplemented()
    }

    func capture(_: BrewCommand, id _: BrewOperationID) async throws -> CommandOutput {
        unimplemented()
    }

    func perform(_: BrewCommand, id _: BrewOperationID) async throws {
        unimplemented()
    }
}
