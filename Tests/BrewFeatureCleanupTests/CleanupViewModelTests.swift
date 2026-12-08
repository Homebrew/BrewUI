//
//  CleanupViewModelTests.swift
//  BrewTests
//

import BrewCLI
import BrewCore
@testable import BrewFeatureCleanup
import BrewRepositoryInterfaces
import BrewServicesTestSupport
import Foundation
import Observation
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct CleanupViewModelTests {
    private static let brewURL = URL(fileURLWithPath: "/opt/homebrew/bin/brew")

    private static let report = CleanupReport(
        pruneAll: false,
        unneededFormulae: ["libyaml", "m4"],
        removals: [
            CleanupRemoval(path: "/cache/a.tar.gz", kind: .file, size: "12.7MB"),
            CleanupRemoval(path: "/opt/homebrew/bin/old-tool", kind: .brokenLink),
        ],
        reclaimableSpace: "12.7MB",
    )

    private static let emptyReport = CleanupReport(pruneAll: false, unneededFormulae: [], removals: [], reclaimableSpace: nil)

    private static let cacheOnlyReport = CleanupReport(
        pruneAll: false,
        unneededFormulae: [],
        removals: [CleanupRemoval(path: "/cache/a.tar.gz", kind: .file, size: "12.7MB")],
        reclaimableSpace: "12.7MB",
    )

    private static func viewModel(
        repository: any CleanupRepository,
        commandCenter: any BrewCommandCenter = StubBrewCommandCenter(),
    ) -> CleanupViewModel {
        CleanupViewModel(repository: repository, commandCenter: commandCenter, commandFactory: StubMutatingCommandFactory())
    }

    private static func recordingCenter(
        exitCode: Int32,
        stderr: String = "",
        arguments: [String] = ["cleanup"],
    ) -> RecordingSerialBrewCommandCenter {
        let context = BrewCommandExecutionContext(
            commandRunner: MockBrewCommandRunner(responses: [
                arguments: CommandOutput(standardOutput: "", standardError: stderr, terminationStatus: exitCode),
            ]),
            locator: BrewExecutableLocator(overrideURL: brewURL),
        )
        return RecordingSerialBrewCommandCenter(executionContext: context)
    }

    @Test func `a report with items is removable`() {
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.report))
        #expect(viewModel.presentation == .removable && viewModel.canCleanUp)
    }

    @Test func `an empty report is clean and cannot be cleaned up`() {
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.emptyReport))
        #expect(viewModel.presentation == .clean && !viewModel.canCleanUp)
    }

    @Test func `a failure is worded for the user`() {
        let viewModel = Self.viewModel(repository: StubCleanupRepository(error: BrewLookupError.executableNotFound))
        #expect(viewModel.presentation == .failed(
            "Could not find Homebrew. Install it or ensure brew is in the default location.",
        ))
    }

    @Test func `the headline quotes Homebrew's total`() {
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.report))
        #expect(viewModel.headline(for: Self.report) == "About 12.7MB can be freed")
    }

    @Test func `section titles pick singular or plural copy`() {
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.report))
        let single = CleanupReport(
            pruneAll: false,
            unneededFormulae: ["libyaml"],
            removals: [CleanupRemoval(path: "/cache/a.tar.gz", kind: .file)],
            reclaimableSpace: nil,
        )
        #expect([
            viewModel.unneededFormulaeTitle(for: Self.report),
            viewModel.removalsTitle(for: Self.report),
            viewModel.unneededFormulaeTitle(for: single),
            viewModel.removalsTitle(for: single),
        ] == [
            "2 unneeded dependencies",
            "2 old versions, downloads and logs",
            "1 unneeded dependency",
            "1 old version, download or log",
        ])
    }

    @Test func `sizeless rows say why the path is going`() {
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.report))
        #expect(viewModel.removalItems(for: Self.report).map(\.detail) == ["12.7MB", "Broken link"])
    }

    @Test func `the confirmation names the formulae it will uninstall`() {
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.report))
        #expect(viewModel.uninstallMessage == "This also uninstalls libyaml, m4.")
    }

    @Test func `the confirmation is absent when no formulae are uninstalled`() {
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.cacheOnlyReport))
        #expect(viewModel.uninstallMessage == nil)
    }

    @Test func `clean up is enabled for a cache-only preview`() {
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.cacheOnlyReport))
        #expect(viewModel.canCleanUp)
    }

    /// An unread line may be a removal the sheet cannot list, such as `Would prune 3 files from: …`.
    @Test func `a preview with only unread lines can still be cleaned up`() {
        let report = CleanupReport(
            pruneAll: false,
            unneededFormulae: [],
            removals: [],
            reclaimableSpace: "1MB",
            unreadLines: ["Would prune 3 files from: /cache/api"],
        )
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: report))
        #expect(viewModel.canCleanUp)
    }

    @Test func `prune all changes the command shown and re-previews with it`() async {
        let repository = StubCleanupRepository(report: Self.report)
        let viewModel = Self.viewModel(repository: repository)

        await viewModel.setPruneAll(true)

        #expect(viewModel.cleanupDisplayCommand == "brew cleanup --prune=all")
        #expect(repository.loadedOptions == [true])
    }

    @Test func `clean up waits for a refresh to finish`() {
        let repository = StubCleanupRepository(report: Self.report)
        repository.isRefreshing = true
        let viewModel = Self.viewModel(repository: repository)
        #expect(!viewModel.canCleanUp)
    }

    @Test func `clean up stays disabled after a failed refresh`() {
        let repository = StubCleanupRepository(report: Self.report)
        repository.refreshFailure = BrewLookupError.executableNotFound
        let viewModel = Self.viewModel(repository: repository)
        #expect(!viewModel.canCleanUp)
    }

    @Test func `clean up waits for a preview made with prune all`() async {
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.report))

        await viewModel.setPruneAll(true)

        #expect(!viewModel.canCleanUp)
    }

    @Test func `prune all runs brew cleanup with --prune=all when the preview matches`() async throws {
        let report = CleanupReport(
            pruneAll: true,
            unneededFormulae: Self.report.unneededFormulae,
            removals: Self.report.removals,
            reclaimableSpace: Self.report.reclaimableSpace,
        )
        let center = Self.recordingCenter(exitCode: 0, arguments: ["cleanup", "--prune=all"])
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: report), commandCenter: center)
        await viewModel.setPruneAll(true)

        try await #require(await viewModel.cleanUp()).value

        let entries = await center.recordedSubmitEntries
        #expect(entries.first?.id == .maintenance(token: "cleanup", displayCommand: "brew cleanup --prune=all"))
    }

    @Test func `an empty report offers only Done`() {
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.emptyReport))
        #expect(viewModel.showsDoneButton)
    }

    @Test func `cleaning up runs brew cleanup as a mutating maintenance operation`() async throws {
        let center = Self.recordingCenter(exitCode: 0)
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.report), commandCenter: center)

        try await #require(await viewModel.cleanUp()).value

        let entries = await center.recordedSubmitEntries
        #expect(entries.map(\.kind) == [.cleanup])
        #expect(entries.first?.id == .maintenance(token: "cleanup", displayCommand: "brew cleanup"))
    }

    @Test func `a cache-only preview runs brew cleanup`() async throws {
        let center = Self.recordingCenter(exitCode: 0)
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.cacheOnlyReport), commandCenter: center)

        try await #require(await viewModel.cleanUp()).value

        let entries = await center.recordedSubmitEntries
        #expect(entries.map(\.kind) == [.cleanup])
    }

    @Test func `an empty report never runs brew cleanup`() async {
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.emptyReport))
        #expect(await viewModel.cleanUp() == nil)
    }

    // MARK: - Other operations

    private static let upgradeAll = BrewOperationID.bulkUpgrade(.all)

    @Test func `clean up waits for an operation already running when the sheet opens`() async {
        let center = ControllableJobsCommandCenter()
        await center.emitPhase(id: Self.upgradeAll, phase: .running(.upgradeAll))
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.report), commandCenter: center)
        let observing = Task { await viewModel.observeOtherOperations() }
        defer { observing.cancel() }

        await Self.waitUntil { viewModel.isWaitingForOtherOperation }

        #expect(!viewModel.canCleanUp)
    }

    @Test func `clean up waits for an operation queued while the sheet is open`() async {
        let center = ControllableJobsCommandCenter()
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.report), commandCenter: center)
        let observing = Task { await viewModel.observeOtherOperations() }
        defer { observing.cancel() }
        await Self.waitForSubscriber(center)

        await center.emitPhase(id: Self.upgradeAll, phase: .running(.upgradeAll))
        await Self.waitUntil { viewModel.isWaitingForOtherOperation }

        #expect(!viewModel.canCleanUp)
    }

    @Test func `the preview is checked again once the other operation finishes`() async {
        let center = ControllableJobsCommandCenter()
        let repository = StubCleanupRepository(report: Self.report)
        let viewModel = Self.viewModel(repository: repository, commandCenter: center)
        let observing = Task { await viewModel.observeOtherOperations() }
        defer { observing.cancel() }
        await Self.waitForSubscriber(center)

        await center.emitPhase(id: Self.upgradeAll, phase: .running(.upgradeAll))
        await center.emitPhase(id: Self.upgradeAll, phase: .idle)
        await Self.waitUntil { !repository.reloadedOptions.isEmpty }

        #expect(repository.reloadedOptions == [false])
    }

    /// An operation can settle after the sheet subscribes but before its snapshot, so the sheet sees it
    /// finish without ever having seen it run. The preview may predate it, so it is checked again.
    @Test func `an operation that settles before the snapshot still re-previews`() async {
        let center = ControllableJobsCommandCenter()
        let repository = StubCleanupRepository(report: Self.report)
        let viewModel = Self.viewModel(repository: repository, commandCenter: center)
        let observing = Task { await viewModel.observeOtherOperations() }
        defer { observing.cancel() }
        await Self.waitForSubscriber(center)

        await center.emitPhase(id: Self.upgradeAll, phase: .idle)
        await Self.waitUntil { !repository.reloadedOptions.isEmpty }

        #expect(repository.reloadedOptions == [false])
    }

    /// The read-only `brew doctor` changes nothing the preview lists, so it never holds Clean Up back:
    /// once the upgrade alone settles the preview re-checks and Clean Up is available again.
    @Test func `a read-only operation does not hold clean up back`() async {
        let center = ControllableJobsCommandCenter()
        let repository = StubCleanupRepository(report: Self.report)
        let viewModel = Self.viewModel(repository: repository, commandCenter: center)
        let observing = Task { await viewModel.observeOtherOperations() }
        defer { observing.cancel() }
        await Self.waitForSubscriber(center)
        let doctor = BrewOperationID.maintenance(token: "doctor", displayCommand: "brew doctor")

        await center.emitPhase(id: doctor, phase: .running(.doctorRead))
        await center.emitPhase(id: Self.upgradeAll, phase: .running(.upgradeAll))
        await center.emitPhase(id: Self.upgradeAll, phase: .idle)
        await Self.waitUntil { !repository.reloadedOptions.isEmpty }

        #expect(viewModel.canCleanUp)
    }

    /// Against the real serial center: `brew doctor` holds the queue, so the upgrade submitted after it is
    /// only queued when the sheet opens. Clean Up waits for both, then re-previews and becomes available.
    @Test func `clean up waits for a queued upgrade on the real command center`() async throws {
        let runner = HeldBrewCommandRunner()
        let center = RecordingSerialBrewCommandCenter(executionContext: BrewCommandExecutionContext(
            commandRunner: runner,
            locator: BrewExecutableLocator(overrideURL: Self.brewURL),
        ))
        let doctor = Task { try await center.capture(BrewCommands.doctorRead(), id: .maintenance(token: "doctor", displayCommand: "brew doctor")) }
        await Self.waitUntil { await runner.startedCount == 1 }
        let upgrade = Task { try await center.perform(BrewCommands.bulkUpgrade(.all), id: Self.upgradeAll) }
        await Self.waitUntil { await center.runningPhases()[Self.upgradeAll] != nil }
        let repository = StubCleanupRepository(report: Self.report)
        let viewModel = Self.viewModel(repository: repository, commandCenter: center)
        let observing = Task { await viewModel.observeOtherOperations() }
        defer { observing.cancel() }
        await Self.waitUntil { viewModel.isWaitingForOtherOperation }
        try #require(!viewModel.canCleanUp)

        await runner.release()
        _ = try await (doctor.value, upgrade.value)
        await Self.waitUntil { !repository.reloadedOptions.isEmpty }

        #expect(viewModel.canCleanUp)
    }

    @Test func `a read-only operation finishing does not re-preview`() async {
        let center = ControllableJobsCommandCenter()
        let repository = StubCleanupRepository(report: Self.report)
        let viewModel = Self.viewModel(repository: repository, commandCenter: center)
        let observing = Task { await viewModel.observeOtherOperations() }
        defer { observing.cancel() }
        await Self.waitForSubscriber(center)
        let doctor = BrewOperationID.maintenance(token: "doctor", displayCommand: "brew doctor")

        await center.emitPhase(id: doctor, phase: .running(.doctorRead))
        await center.emitPhase(id: doctor, phase: .idle)
        // Waits for a second re-preview, which only the doctor finishing could add.
        await center.emitPhase(id: Self.upgradeAll, phase: .running(.upgradeAll))
        await center.emitPhase(id: Self.upgradeAll, phase: .idle)
        await Self.waitUntil { repository.reloadedOptions.count > 1 }

        #expect(repository.reloadedOptions == [false])
    }

    /// The report on screen predates the operation until the fresh preview lands, even between the old
    /// dry run finishing and the new one starting, when the repository is not refreshing.
    @Test func `clean up waits for the preview that follows an operation`() async {
        let center = ControllableJobsCommandCenter()
        let repository = HeldReloadCleanupRepository(report: Self.report)
        let viewModel = Self.viewModel(repository: repository, commandCenter: center)
        let observing = Task { await viewModel.observeOtherOperations() }
        defer { observing.cancel() }
        await Self.waitForSubscriber(center)

        await center.emitPhase(id: Self.upgradeAll, phase: .running(.upgradeAll))
        await center.emitPhase(id: Self.upgradeAll, phase: .idle)
        await Self.waitUntil { repository.reloadCount == 1 }

        #expect(!viewModel.canCleanUp)
        repository.releaseReloads()
    }

    @Test func `clean up returns once the preview that follows an operation lands`() async {
        let center = ControllableJobsCommandCenter()
        let repository = HeldReloadCleanupRepository(report: Self.report)
        let viewModel = Self.viewModel(repository: repository, commandCenter: center)
        let observing = Task { await viewModel.observeOtherOperations() }
        defer { observing.cancel() }
        await Self.waitForSubscriber(center)

        await center.emitPhase(id: Self.upgradeAll, phase: .running(.upgradeAll))
        await center.emitPhase(id: Self.upgradeAll, phase: .idle)
        await Self.waitUntil { repository.reloadCount == 1 }
        repository.releaseReloads()
        await Self.waitUntil { viewModel.canCleanUp }

        #expect(viewModel.canCleanUp)
    }

    /// An operation the observer has not consumed yet still holds the run back; the observer then shows why.
    @Test func `pressing clean up checks the command center first`() async {
        let center = ControllableJobsCommandCenter()
        await center.emitPhase(id: Self.upgradeAll, phase: .running(.upgradeAll))
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.report), commandCenter: center)

        #expect(await viewModel.cleanUp() == nil)
    }

    @Test func `cancelling while clean up checks the command center runs nothing`() async {
        let center = Self.recordingCenter(exitCode: 0)
        let viewModel = Self.viewModel(repository: StubCleanupRepository(report: Self.report), commandCenter: center)

        let pending = Task { await viewModel.cleanUp() }
        viewModel.cancel()
        await pending.value?.value

        #expect(await center.recordedSubmitEntries.isEmpty)
    }

    /// The option can change while the preview that follows an operation waits for a dry run in flight.
    @Test func `the preview that follows an operation uses the option selected when it runs`() async {
        let center = ControllableJobsCommandCenter()
        let repository = HeldReloadCleanupRepository(report: Self.report)
        let viewModel = Self.viewModel(repository: repository, commandCenter: center)
        let observing = Task { await viewModel.observeOtherOperations() }
        defer { observing.cancel() }
        await Self.waitForSubscriber(center)

        await center.emitPhase(id: Self.upgradeAll, phase: .running(.upgradeAll))
        await center.emitPhase(id: Self.upgradeAll, phase: .idle)
        await Self.waitUntil { repository.reloadCount == 1 }
        await viewModel.setPruneAll(true)
        repository.releaseReloads()
        await Self.waitUntil { repository.reloadCount == 2 }
        repository.releaseReloads()

        #expect(repository.reloadedOptions.last == true)
    }

    private static func waitUntil(_ condition: () async -> Bool) async {
        for _ in 0 ..< 1000 {
            if await condition() {
                return
            }
            await Task.yield()
        }
    }

    private static func waitForSubscriber(_ center: ControllableJobsCommandCenter) async {
        for _ in 0 ..< 200 {
            if await center.hasPhaseSubscriber() {
                return
            }
            await Task.yield()
        }
    }

    /// Yields until `condition` holds, with a bounded budget so a regression fails the caller's
    /// assertion rather than hanging the suite.
    private static func waitUntil(_ condition: () -> Bool) async {
        for _ in 0 ..< 200 {
            if condition() {
                return
            }
            await Task.yield()
        }
    }
}

/// Holds every `brew` run until the test releases it, so a command can be kept in flight.
private actor HeldBrewCommandRunner: BrewCommandRunning {
    private(set) var startedCount = 0
    private var isReleased = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func run(executableURL _: URL, arguments _: [String], options _: BrewRunOptions) async throws -> CommandOutput {
        startedCount += 1
        if !isReleased {
            await withCheckedContinuation { waiters.append($0) }
        }
        return CommandOutput(standardOutput: "", standardError: "", terminationStatus: 0)
    }

    func release() {
        isReleased = true
        waiters.forEach { $0.resume() }
        waiters.removeAll()
    }
}

/// Holds every `reload` until the test releases it, as a dry run that is still running would.
@Observable
@MainActor
private final class HeldReloadCleanupRepository: CleanupRepository {
    let state: LoadState<CleanupReport, any Error>
    let refreshFailure: (any Error)? = nil
    let isRefreshing = false
    private(set) var reloadedOptions: [Bool] = []
    var reloadCount: Int {
        reloadedOptions.count
    }

    @ObservationIgnored private var waiters: [CheckedContinuation<Void, Never>] = []

    init(report: CleanupReport) {
        state = .loaded(report)
    }

    func load(pruneAll _: Bool) async {}

    func reload(pruneAll: Bool) async {
        reloadedOptions.append(pruneAll)
        await withCheckedContinuation { waiters.append($0) }
    }

    func releaseReloads() {
        waiters.forEach { $0.resume() }
        waiters.removeAll()
    }
}
