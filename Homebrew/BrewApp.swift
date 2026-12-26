//
//  BrewApp.swift
//  Brew
//
//  Created by Graeme Arthur on 6/3/2026.
//

// NSWindow.allowsAutomaticWindowTabbing: SwiftUI has no setting to turn off window tabbing.
// swiftlint:disable:next appkit_import
import AppKit
import BrewAppEnvironment
import BrewCLI
import BrewCore
import BrewFeatureConsole
import BrewFeatureSelfUpgrade
import BrewNetworking
import BrewRepositories
import BrewRepositoryInterfaces
import BrewSelfUpgradeContract
import BrewUIComponents
import BrewUITestContract
import SwiftUI

@main
struct BrewApp: App {
    private static let documentationURL = URL(string: "https://docs.brew.sh/")!
    private static let reportIssueURL = URL(string: "https://github.com/Homebrew/BrewUI/issues/new?template=bug.yml")!

    @Environment(\.scenePhase) private var scenePhase

    @AppStorage private var textSizeStep: Int

    private let commandCenter: SerialBrewCommandCenter
    private let commandFactory = LiveBrewMutatingCommandFactory()
    private let installedInventoryCache: InstalledInventoryCache
    private let catalogueCache: CatalogueCache
    private let discoverAnalyticsCache: DiscoverAnalyticsCache
    private let installedPackagesRepository: BrewInstalledPackagesRepository
    private let installedPreferences: UserDefaultsInstalledPreferences
    private let commandJobsRepository: BrewCommandJobsRepository
    private let installedDependentsRepository: BrewInstalledDependentsRepository
    private let catalogueRepository: BrewCatalogueRepository
    private let discoverPackagesRepository: BrewDiscoverPackagesRepository
    private let doctorRepository: BrewDoctorRepository
    private let cleanupRepository: BrewCleanupRepository
    private let configRepository: BrewConfigRepository
    private let servicesRepository: BrewServicesRepository
    private let selfUpgradeCoordinator: SelfUpgradeCoordinator
    #if DEBUG
        private let selfUpgradeDebugControl = SelfUpgradeDebugControl()
    #endif

    init() {
        let inventoryCache = InstalledInventoryCache()
        // nil in every production launch, so both process-boundary seams below fall through to the
        // live wiring untouched.
        let uiTesting = BrewUITestingLaunchConfiguration.current()
        // Writes this run's fixture tree into the app's own temp directory, before anything reads it.
        let fixtures = Self.prepareUITestingProcess(uiTesting: uiTesting)
        let selfUpgradeKeyPrefix = Self.defaultsKeyPrefix(base: "selfUpgrade", fixtures: fixtures)
        // Before the caches are built: `makeCatalogueCache` sweeps every `UITesting.`-prefixed default.
        let launchOutcome = SelfUpgradeLaunchNotice(defaultsKeyPrefix: selfUpgradeKeyPrefix).consume()
        let catalogue = Self.makeCatalogueCache(fixtures: fixtures)
        let discoverAnalytics = Self.makeDiscoverAnalyticsCache(fixtures: fixtures)
        _textSizeStep = Self.makeTextSizeStorage(fixtures: fixtures)
        // One context for every brew invocation: command center, installed inventory and `brew config`.
        let executionContext = Self.executionContext(uiTesting: uiTesting, fixtures: fixtures)
        let installedPackages = BrewInstalledPackagesRepository(executionContext: executionContext, cache: inventoryCache)
        // The centre settles a mutating operation only once `installedPackages` has refetched.
        let center = SerialBrewCommandCenter(executionContext: executionContext, reconciler: installedPackages)
        let apiClient = Self.makeAPIClient(uiTesting: uiTesting)
        let catalogueRepo = BrewCatalogueRepository(apiClient: apiClient, cache: catalogue)

        installedInventoryCache = inventoryCache
        catalogueCache = catalogue
        discoverAnalyticsCache = discoverAnalytics
        commandCenter = center
        installedPackagesRepository = installedPackages
        installedPreferences = UserDefaultsInstalledPreferences(
            defaultsKeyPrefix: Self.defaultsKeyPrefix(base: "installed", fixtures: fixtures),
        )
        commandJobsRepository = BrewCommandJobsRepository(commandCenter: center)
        installedDependentsRepository = BrewInstalledDependentsRepository(cache: inventoryCache)
        catalogueRepository = catalogueRepo
        discoverPackagesRepository = BrewDiscoverPackagesRepository(
            apiClient: apiClient,
            catalogueRepository: catalogueRepo,
            cache: discoverAnalytics,
            defaultsKeyPrefix: Self.defaultsKeyPrefix(base: "DiscoverAnalytics", fixtures: fixtures),
        )
        doctorRepository = BrewDoctorRepository(commandCenter: center, executionContext: executionContext)
        cleanupRepository = BrewCleanupRepository(executionContext: executionContext)
        configRepository = BrewConfigRepository(executionContext: executionContext)
        servicesRepository = BrewServicesRepository(executionContext: executionContext, commandCenter: center)

        let selfUpgradeContext = SelfUpgradeLaunchContext(
            installedPackagesRepository: installedPackagesRepository,
            servicesRepository: servicesRepository,
            executionContext: executionContext,
            commandCenter: center,
            selfUpgradeKeyPrefix: selfUpgradeKeyPrefix,
            uiTesting: uiTesting,
            fixtures: fixtures,
            launchOutcome: launchOutcome,
        )
        #if DEBUG
            selfUpgradeCoordinator = Self.makeSelfUpgradeCoordinator(selfUpgradeContext, debugControl: selfUpgradeDebugControl)
        #else
            selfUpgradeCoordinator = Self.makeSelfUpgradeCoordinator(selfUpgradeContext)
        #endif

        NSWindow.allowsAutomaticWindowTabbing = false
    }

    /// Under `-uiTesting` the step lives under the run's prefixed key, isolated from the host user's setting.
    private static func makeTextSizeStorage(
        fixtures: BrewUITestingFixtureInstaller.Installation?,
    ) -> AppStorage<Int> {
        AppStorage(wrappedValue: BrewTextSize.defaultStep, defaultsKeyPrefix(base: BrewTextSize.storageKey, fixtures: fixtures))
    }

    var body: some Scene {
        let textScale = BrewTextSize(step: textSizeStep).scale
        WindowGroup {
            MainWindowView()
                .environment(\.brewTextScale, textScale)
                // The scaled default for text that sets no token. `.brewFont` here would sit outside the scale it reads.
                // swiftlint:disable:next raw_font
                .font(BrewFontStyle.body.font(scale: textScale))
                .background {
                    // US and similar keyboards place `+` on `⇧=`, so also handle unshifted `⌘=`. SwiftUI can keep
                    // a stale copy of this hidden button's action, so it reads the step when it runs and relies on
                    // `bigger()` clamping rather than a `disabled` state.
                    Button {
                        textSizeStep = BrewTextSize(step: textSizeStep).bigger().step
                    } label: {
                        EmptyView()
                    }
                    .keyboardShortcut("=", modifiers: .command)
                    .accessibilityHidden(true)
                    .frame(width: 0, height: 0)
                    .opacity(0)
                }
                .environment(\.brewCommandCenter, commandCenter)
                .environment(\.mutatingCommandFactory, commandFactory)
                .environment(\.installedPackagesRepository, installedPackagesRepository)
                .environment(\.installedPreferences, installedPreferences)
                .environment(\.commandJobsRepository, commandJobsRepository)
                .environment(\.installedDependentsRepository, installedDependentsRepository)
                .environment(\.catalogueRepository, catalogueRepository)
                .environment(\.discoverPackagesRepository, discoverPackagesRepository)
                .environment(\.doctorRepository, doctorRepository)
                .environment(\.cleanupRepository, cleanupRepository)
                .environment(\.configRepository, configRepository)
                .environment(\.servicesRepository, servicesRepository)
                .environment(\.selfUpgradeCoordinator, selfUpgradeCoordinator)
                .task {
                    async let catalogue: Void = catalogueCache.prepare()
                    async let analytics: Void = discoverAnalyticsCache.prepare()
                    _ = await (catalogue, analytics)
                    await discoverPackagesRepository.load()
                }
                .task {
                    await installedPackagesRepository.load()
                }
                .onChange(of: scenePhase) { oldPhase, newPhase in
                    // Mark the config + brew.env caches stale on return-to-foreground so the next visit
                    // to the Configuration tab triggers a silent revalidation (stale value stays on
                    // screen during the refetch). No work is done if the user never opens the tab.
                    guard oldPhase == .background, newPhase == .active else {
                        return
                    }
                    configRepository.invalidate()
                }
                .frame(
                    minWidth: BrewLayout.minWindowWidth,
                    minHeight: BrewLayout.minWindowHeight,
                )
        }
        .defaultSize(
            width: BrewLayout.defaultWindowWidth,
            height: BrewLayout.defaultWindowHeight,
        )
        .commands {
            SearchCommands()
            SidebarCommands()
            RefreshCommands()
            TextSizeCommands(step: $textSizeStep)
            ConsoleCommands()
            BrewfileCommands()
            ToolsCommands()

            // Replace the default "Homebrew Help" item (which points at a
            // non-existent help book) with a link to the online documentation.
            CommandGroup(replacing: .help) {
                Link(String(localized: "Homebrew Documentation", bundle: #bundle, comment: "Help menu"), destination: Self.documentationURL)
                Link(String(localized: "Report an Issue…", bundle: #bundle, comment: "Help menu: opens the GitHub issue form"), destination: Self.reportIssueURL)
            }
        }
        #if DEBUG
        .commands {
                DebugMenuCommands(selfUpgradeControl: selfUpgradeDebugControl)
            }
        #endif
    }
}

/// Bundled so the two `makeSelfUpgradeCoordinator` overloads don't each carry seven parameters.
private struct SelfUpgradeLaunchContext {
    let installedPackagesRepository: BrewInstalledPackagesRepository
    let servicesRepository: any ServicesRepository
    let executionContext: BrewCommandExecutionContext
    let commandCenter: any BrewCommandCenter
    let selfUpgradeKeyPrefix: String
    let uiTesting: BrewUITestingLaunchConfiguration?
    let fixtures: BrewUITestingFixtureInstaller.Installation?
    let launchOutcome: SelfUpgradeOutcome?
}

extension BrewApp {
    #if DEBUG
        /// A dev build is never the installed cask, so DEBUG wraps both detection and the handoff.
        private static func makeSelfUpgradeCoordinator(
            _ context: SelfUpgradeLaunchContext,
            debugControl: SelfUpgradeDebugControl,
        ) -> SelfUpgradeCoordinator {
            let statusProvider = DebugSelfUpgradeStatusProvider(
                base: BrewSelfUpgradeStatusProvider(
                    inventory: context.installedPackagesRepository,
                    versionReader: BundleAppVersionReader(),
                ),
                control: debugControl,
            )
            let handoff = DebugSelfUpgradeHandoff(
                base: makeHelperHandoff(context),
                isSimulatingUpgrade: { debugControl.simulateUpgradeAvailable },
            )
            return makeCoordinator(statusProvider: statusProvider, handoff: handoff, context)
        }
    #else
        private static func makeSelfUpgradeCoordinator(_ context: SelfUpgradeLaunchContext) -> SelfUpgradeCoordinator {
            let statusProvider = BrewSelfUpgradeStatusProvider(
                inventory: context.installedPackagesRepository,
                versionReader: BundleAppVersionReader(),
            )
            let handoff = makeHelperHandoff(context)
            return makeCoordinator(statusProvider: statusProvider, handoff: handoff, context)
        }
    #endif

    /// The same brew locator every other invocation uses.
    private static func makeHelperHandoff(_ context: SelfUpgradeLaunchContext) -> HelperSelfUpgradeHandoff {
        HelperSelfUpgradeHandoff(
            brewExecutableURL: { try context.executionContext.brewExecutableURL() },
            commandCenter: context.commandCenter,
            servicesRepository: context.servicesRepository,
            defaultsKeyPrefix: context.selfUpgradeKeyPrefix,
            relaunchArguments: relaunchArguments(uiTesting: context.uiTesting),
            relaunchEnvironment: relaunchEnvironment(uiTesting: context.uiTesting),
            upgradeEnvironment: upgradeEnvironment(fixtures: context.fixtures, uiTesting: context.uiTesting),
            logFileURL: selfUpgradeLogFileURL(fixtures: context.fixtures),
        )
    }

    private static func makeCoordinator(
        statusProvider: any SelfUpgradeStatusProviding,
        handoff: any SelfUpgradeHandoff,
        _ context: SelfUpgradeLaunchContext,
    ) -> SelfUpgradeCoordinator {
        let coordinator = SelfUpgradeCoordinator(
            statusProvider: statusProvider,
            preferences: UserDefaultsSelfUpgradePreferences(defaultsKeyPrefix: context.selfUpgradeKeyPrefix),
            handoff: handoff,
        )
        coordinator.registerLaunchOutcome(context.launchOutcome)
        return coordinator
    }
}
