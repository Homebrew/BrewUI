//
//  CleanupViewModel.swift
//  BrewFeatureCleanup
//

import BrewCore
import BrewRepositoryInterfaces
import BrewUIComponents
import Foundation
import Observation

/// Coarse view-facing projection of the preview, so the view binds to one decision per state
/// (`AGENTS.md` — passive views).
enum CleanupPresentation: Equatable {
    case loading
    case clean
    case removable
    case failed(String)
}

@Observable
@MainActor
final class CleanupViewModel {
    @ObservationIgnored private let repository: any CleanupRepository
    @ObservationIgnored private let commandCenter: any BrewCommandCenter
    @ObservationIgnored private let commandFactory: any BrewMutatingCommandFactory

    /// Adds `--prune=all` to both the preview and the run, so what runs is what was reviewed.
    private(set) var pruneAll = false

    /// Unfinished mutations in the command center. Commands run one at a time, so Clean Up pressed now
    /// would run after them, against files they changed since the preview.
    private var otherOperations: Set<BrewOperationID> = []

    /// Read-only operations seen running, so their finish is not mistaken for a mutation's.
    @ObservationIgnored private var readOnlyOperations: Set<BrewOperationID> = []

    /// Set from an operation settling until the preview started after it lands, since the report on
    /// screen until then may predate it.
    private var isAwaitingFreshPreview = false
    @ObservationIgnored private var freshPreviewGeneration = 0

    /// Set when the sheet closes, so a Clean Up press still checking the command center runs nothing.
    @ObservationIgnored private var isCancelled = false

    init(
        repository: any CleanupRepository,
        commandCenter: any BrewCommandCenter,
        commandFactory: any BrewMutatingCommandFactory,
    ) {
        self.repository = repository
        self.commandCenter = commandCenter
        self.commandFactory = commandFactory
    }

    // MARK: - Derived state

    var state: LoadState<CleanupReport, String> {
        switch repository.state {
        case .loading:
            .loading
        case let .loaded(report):
            .loaded(report)
        case let .failed(error):
            .failed(Self.message(for: error))
        }
    }

    var presentation: CleanupPresentation {
        switch state {
        case .loading:
            .loading
        case let .loaded(report):
            report.isEmpty ? .clean : .removable
        case let .failed(message):
            .failed(message)
        }
    }

    var isRefreshing: Bool {
        repository.isRefreshing
    }

    /// The prune toggle waits for the preview it would replace, so two dry runs never race.
    var isPruneAllToggleDisabled: Bool {
        presentation == .loading || isRefreshing
    }

    var refreshFailureMessage: String? {
        repository.refreshFailure.map(Self.message(for:))
    }

    /// The literal `brew cleanup` the button runs, shown so it can be copied to Terminal.
    var cleanupDisplayCommand: String {
        commandFactory.cleanupCommand(pruneAll: pruneAll).displayCommand
    }

    /// Clean Up waits for a fresh, non-empty preview made with the same option, so the run matches what
    /// the sheet shows (apart from unreferenced downloads, which the dry run never lists). A failed refresh leaves a stale report on screen, so it blocks too.
    /// So does another operation running or queued, which would change the files before Clean Up ran, and
    /// the wait for the preview that follows one.
    var canCleanUp: Bool {
        presentation == .removable
            && !isRefreshing
            && repository.refreshFailure == nil
            && state.value?.pruneAll == pruneAll
            && otherOperations.isEmpty
            && !isAwaitingFreshPreview
    }

    /// Explains a Clean Up held back by another operation, when there is something to clean up.
    var isWaitingForOtherOperation: Bool {
        presentation == .removable && !otherOperations.isEmpty
    }

    /// With nothing to remove the sheet offers only Done, rather than Cancel beside a dead Clean Up.
    var showsDoneButton: Bool {
        presentation == .clean
    }

    func headline(for report: CleanupReport) -> String {
        if let space = report.reclaimableSpace {
            return String(
                localized: "About \(space) can be freed",
                bundle: #bundle,
                comment: "Cleanup summary; %@ is Homebrew's disk-space total, e.g. 67.5MB",
            )
        }
        return String(localized: "Ready to clean up", bundle: #bundle, comment: "Cleanup summary when Homebrew printed no disk-space total")
    }

    func unneededFormulaeTitle(for report: CleanupReport) -> String {
        let count = report.unneededFormulae.count
        return count == 1
            ? String(localized: "1 unneeded dependency", bundle: #bundle, comment: "Cleanup section title, one formula")
            : String(localized: "\(count) unneeded dependencies", bundle: #bundle, comment: "Cleanup section title; %lld is the formula count")
    }

    func removalsTitle(for report: CleanupReport) -> String {
        let count = report.removals.count
        return count == 1
            ? String(localized: "1 old version, download or log", bundle: #bundle, comment: "Cleanup section title, one path")
            : String(localized: "\(count) old versions, downloads and logs", bundle: #bundle, comment: "Cleanup section title; %lld is the path count")
    }

    func removalItems(for report: CleanupReport) -> [CleanupRemovalItem] {
        report.removals.map(CleanupRemovalItem.init(removal:))
    }

    /// Names the formulae autoremove uninstalls, or `nil` when there are none.
    var uninstallMessage: String? {
        guard let report = state.value, !report.unneededFormulae.isEmpty else {
            return nil
        }
        let formulae = report.unneededFormulae.joined(separator: ", ")
        return String(
            localized: "This also uninstalls \(formulae).",
            bundle: #bundle,
            comment: "Cleanup confirmation message; %@ is a comma-separated list of formula names",
        )
    }

    // MARK: - Intents

    func load() async {
        await repository.load(pruneAll: pruneAll)
    }

    func setPruneAll(_ pruneAll: Bool) async {
        guard pruneAll != self.pruneAll else {
            return
        }
        self.pruneAll = pruneAll
        await load()
    }

    /// Tracks unfinished mutations for the life of the sheet, and previews again whenever one settles
    /// with none left, since it may have left new old versions and downloads behind. Subscribes before
    /// taking the snapshot, because the stream does not replay work already in flight. An operation can
    /// settle between the two, so a settle counts even when the snapshot never listed it, unless it was
    /// seen running as read-only.
    func observeOtherOperations() async {
        let stream = await commandCenter.allPhaseChanges()
        let running = await commandCenter.runningPhases()
        otherOperations.formUnion(running.filter(\.value.isUnfinishedMutation).keys)
        readOnlyOperations.formUnion(running.filter { $0.value.activeKind?.isMutating == false }.keys)
        for await (id, phase) in stream {
            if phase.isUnfinishedMutation {
                otherOperations.insert(id)
            } else {
                otherOperations.remove(id)
            }
            if phase.activeKind?.isMutating == false {
                readOnlyOperations.insert(id)
            } else if phase.isSettled, readOnlyOperations.remove(id) == nil, otherOperations.isEmpty {
                requestFreshPreview()
            }
        }
    }

    /// Runs apart from the observer, so phases that arrive meanwhile are still consumed and hold Clean Up
    /// back. Only the latest request clears the wait, since an earlier preview may predate a later settle.
    private func requestFreshPreview() {
        isAwaitingFreshPreview = true
        freshPreviewGeneration += 1
        let generation = freshPreviewGeneration
        Task { [weak self] in
            // Previews again if the option changed while it ran, so the report is for the option selected.
            while let self {
                let pruneAll = pruneAll
                // A dry run already in flight may predate the change, so this one never joins it.
                await repository.reload(pruneAll: pruneAll)
                guard generation == freshPreviewGeneration else {
                    return
                }
                if pruneAll == self.pruneAll {
                    isAwaitingFreshPreview = false
                    return
                }
            }
        }
    }

    /// Runs `brew cleanup` as a maintenance operation, so it streams in the console and reconciles the
    /// installed inventory like any other mutation. The sheet closes as soon as it starts, so the console
    /// reports the outcome, including Homebrew's stderr when it fails.
    ///
    /// Asks the command center first, since a mutation may be queued that the observer has not consumed
    /// yet. Returns `nil` without running when one is, so the sheet stays open while the observer catches
    /// up and shows why, or when the sheet closed while it asked.
    @discardableResult
    func cleanUp() async -> Task<Void, Never>? {
        guard canCleanUp else {
            return nil
        }
        let isOtherOperationUnfinished = await commandCenter.runningPhases().values.contains(where: \.isUnfinishedMutation)
        guard !isOtherOperationUnfinished, !isCancelled, canCleanUp else {
            return nil
        }
        let command = commandFactory.cleanupCommand(pruneAll: pruneAll)
        let operationID = BrewOperationID(maintenanceToken: "cleanup", displayCommand: command.displayCommand)
        let commandCenter = commandCenter
        return Task {
            try? await commandCenter.perform(command, id: operationID)
        }
    }

    /// The sheet is closing without cleaning up.
    func cancel() {
        isCancelled = true
    }

    private static func message(for error: any Error) -> String {
        BrewErrorCopy.message(
            for: error,
            fallback: String(
                localized: "Couldn't check what Homebrew can clean up.",
                bundle: #bundle,
                comment: "Clean Up sheet, generic dry-run failure",
            ),
        )
    }
}
