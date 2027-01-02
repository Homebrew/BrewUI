import SwiftSyntax

/// ViewModels and non-UI packages stay free of AppKit, so platform calls live only in views.
struct AppKitLayerRule: Rule {
    static let identifier = "appkit_layer"
    static let message =
        "AppKit belongs in the view layer. ViewModels and non-UI packages must not import AppKit or Cocoa or use " +
        "AppKit types, and ViewModels must not import SwiftUI, which makes AppKit visible on macOS. " +
        "Move the platform call into a view."

    func makeVisitor(context: RuleContext) -> SyntaxVisitor {
        AppKitLayerVisitor(context: context)
    }

    static let appKitModules: Set<String> = ["AppKit", "Cocoa"]

    /// `import SwiftUI` makes AppKit visible on macOS, and a syntax-only linter cannot resolve which
    /// module a name comes from, so these AppKit types are matched by name. Foundation's `NS` types,
    /// such as `NSAttributedString` and `NSRange`, are deliberately absent.
    static let appKitTypes: Set<String> = [
        "NSAlert", "NSAnimationContext", "NSApp", "NSApplication", "NSApplicationDelegate", "NSButton",
        "NSColor", "NSCursor", "NSDocument", "NSEvent", "NSFont", "NSHapticFeedbackManager", "NSHostingController",
        "NSHostingView", "NSImage", "NSLayoutManager", "NSMenu", "NSMenuItem", "NSOpenPanel", "NSPanGestureRecognizer",
        "NSPasteboard", "NSRunningApplication", "NSSavePanel", "NSScreen", "NSScrollView", "NSSearchField",
        "NSSecureTextField", "NSSharingService", "NSSound", "NSSplitView", "NSStatusBar", "NSStatusItem",
        "NSTextField", "NSTextView", "NSView", "NSViewController", "NSViewRepresentable", "NSWindow",
        "NSWorkspace",
    ]

    /// The modules `file` may not import, matched against any path suffix like `LocalizationLayerRule`.
    /// The helper executables sit outside `Sources`, so only ViewModels constrain them.
    static func forbiddenModules(in file: String) -> Set<String> {
        let components = file.split(separator: "/").map(String.init)
        if components.contains("ViewModels") {
            return appKitModules.union(["SwiftUI"])
        }
        if components.contains("Sources"), !LocalizationLayerRule.isUILayer(file) {
            return appKitModules
        }
        return []
    }
}

private final class AppKitLayerVisitor: SyntaxVisitor {
    private let context: RuleContext
    private let forbiddenModules: Set<String>

    init(context: RuleContext) {
        self.context = context
        forbiddenModules = AppKitLayerRule.forbiddenModules(in: context.file)
        super.init(viewMode: .sourceAccurate)
    }

    override func visit(_: SourceFileSyntax) -> SyntaxVisitorContinueKind {
        forbiddenModules.isEmpty ? .skipChildren : .visitChildren
    }

    override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
        if let module = node.path.first?.name.text, forbiddenModules.contains(module) {
            context.record(rule: AppKitLayerRule.self, at: node)
        }
        return .skipChildren
    }

    /// Covers expressions such as `NSWorkspace.shared` and `NSApp`.
    override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
        recordIfAppKit(node.baseName.text, at: node)
        return .visitChildren
    }

    /// Covers type annotations, conformances and generic arguments.
    override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
        recordIfAppKit(node.name.text, at: node)
        return .visitChildren
    }

    /// Covers qualified types such as `AppKit.NSWindow`.
    override func visit(_ node: MemberTypeSyntax) -> SyntaxVisitorContinueKind {
        recordIfAppKit(node.name.text, at: node)
        return .visitChildren
    }

    private func recordIfAppKit(_ name: String, at node: some SyntaxProtocol) {
        if AppKitLayerRule.appKitTypes.contains(name) {
            context.record(rule: AppKitLayerRule.self, at: node)
        }
    }
}
