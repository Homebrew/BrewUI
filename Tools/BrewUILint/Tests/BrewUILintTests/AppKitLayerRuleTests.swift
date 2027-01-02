@testable import BrewUILint
import Testing

@Suite("AppKitLayerRule")
struct AppKitLayerRuleTests {
    private static let appKitImports = [
        "import AppKit",
        "import Cocoa",
        // Linted source, not an import of this file.
        // swiftlint:disable:next preconcurrency_import
        "@preconcurrency import AppKit",
        "import class AppKit.NSPasteboard",
    ]

    @Test(arguments: [
        "Sources/BrewCore/Models/DoctorReport.swift",
        "Sources/BrewRepositories/BrewInstalledPackagesRepository.swift",
        "Sources/BrewCLI/BrewCommandService.swift",
        "Sources/BrewAppEnvironment/Environment.swift",
        "Sources/BrewFeatureDoctor/ViewModels/DoctorViewModel.swift",
        "/Users/ci/work/BrewUI/Sources/BrewNetworking/BrewAPIClient.swift",
    ])
    func `non-UI layers and ViewModels may not import AppKit`(file: String) {
        for source in Self.appKitImports {
            let violations = LintHarness.lintAppKitLayerRule(source, file: file)
            #expect(violations.map(\.ruleID) == [AppKitLayerRule.identifier], "\(source)")
        }
    }

    @Test
    func `a ViewModel may not import SwiftUI`() {
        let file = "Sources/BrewFeatureDoctor/ViewModels/DoctorViewModel.swift"
        #expect(LintHarness.lintAppKitLayerRule("import SwiftUI", file: file).count == 1)
    }

    @Test(arguments: [
        "Sources/BrewFeatureDoctor/Views/DoctorView.swift",
        "Sources/BrewUIComponents/Views/CommandBlockView.swift",
        "Homebrew/Features/MainWindow/Views/MainWindowView.swift",
        "HomebrewUpgradeHelper/UpgradeHelper.swift",
    ])
    func `views and the app may import AppKit`(file: String) {
        for source in Self.appKitImports + ["import SwiftUI"] {
            #expect(LintHarness.lintAppKitLayerRule(source, file: file).isEmpty, "\(source)")
        }
    }

    /// `import SwiftUI` makes AppKit visible, so the import alone does not keep AppKit out.
    @Test(arguments: [
        "let workspace = NSWorkspace.shared",
        "NSApp.activate()",
        "var window: NSWindow?",
        "struct Bridge: NSViewRepresentable {}",
        "let pasteboard: AppKit.NSPasteboard? = nil",
        "func colours() -> [NSColor] { [] }",
    ])
    func `non-UI layers may not use AppKit types through SwiftUI`(source: String) {
        let file = "Sources/BrewAppEnvironment/Environment.swift"
        let violations = LintHarness.lintAppKitLayerRule("import SwiftUI\n" + source, file: file)
        #expect(violations.map(\.ruleID) == [AppKitLayerRule.identifier])
    }

    @Test
    func `non-UI layers may use SwiftUI and Foundation types`() {
        let source = """
        import Foundation
        import SwiftUI
        let text = NSAttributedString(string: "x")
        let range = NSRange(location: 0, length: 1)
        let colour = Color.accentColor
        """
        #expect(LintHarness.lintAppKitLayerRule(source, file: "Sources/BrewAppEnvironment/Environment.swift").isEmpty)
    }

    @Test
    func `views may use AppKit types`() {
        let source = "let pasteboard = NSPasteboard.general"
        #expect(LintHarness.lintAppKitLayerRule(source, file: "Sources/BrewFeatureDoctor/Views/DoctorView.swift").isEmpty)
    }
}
