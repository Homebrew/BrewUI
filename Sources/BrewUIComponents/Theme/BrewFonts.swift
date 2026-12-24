import SwiftUI

// MARK: - Brew Design System — Typography (§3)

// Two-family split: SF Pro for prose, SF Mono for code/commands.
// Scales explicit point sizes from `EnvironmentValues.brewTextScale` so View menu text zoom
// (⌘+/⌘=, ⌘-, ⌘0) resizes every surface on macOS, where `.dynamicTypeSize(...)` is a no-op.

/// Discrete text-zoom step persisted across launches.
///
/// Steps index into ``scales`` and clamp at both ends so out-of-range stored values or repeated
/// zoom shortcuts stay within the supported ramp.
public struct BrewTextSize: Equatable, Hashable, Sendable {
    /// Ordered scale factors from smaller than default up to 2×.
    public static let scales: [CGFloat] = [0.85, 1.0, 1.15, 1.3, 1.5, 1.75, 2.0]

    /// Index into ``scales`` corresponding to 1.0× (Actual Size).
    public static let defaultStep = 1

    /// Default `UserDefaults` / `@AppStorage` key for the persisted step index.
    public static let storageKey = "textSizeStep"

    /// Actual Size (1.0×).
    public static let `default` = Self(step: defaultStep)

    /// Clamped index into ``scales``.
    public let step: Int

    public init(step: Int) {
        self.step = min(max(step, 0), Self.scales.count - 1)
    }

    public var scale: CGFloat {
        Self.scales[step]
    }

    public var canGrow: Bool {
        step < Self.scales.count - 1
    }

    public var canShrink: Bool {
        step > 0
    }

    public var isDefault: Bool {
        step == Self.defaultStep
    }

    public func bigger() -> Self {
        Self(step: step + 1)
    }

    public func smaller() -> Self {
        Self(step: step - 1)
    }

    public func reset() -> Self {
        .default
    }
}

/// Semantic typography tokens matching the BrewUI Design System (§3.2).
///
/// Apply these with ``SwiftUICore/View/brewFont(_:weight:)`` rather than `.font(...)` so every
/// text surface responds to app text zoom.
public enum BrewFontStyle: CaseIterable, Hashable, Sendable {
    // MARK: Display & Headings

    /// App name, empty state headings — 28pt SF Pro Display.
    case largeTitle

    /// Page/section title — 22pt SF Pro Display.
    case title1

    /// Panel header — 17pt SF Pro Display Semibold.
    case title2

    /// Sub-section header — 15pt SF Pro Display Semibold.
    case title3

    // MARK: Body & Labels

    /// Standard body text — 13pt SF Pro Text.
    case body

    /// List row titles — 13pt SF Pro Text Semibold.
    case bodyEmphasized

    /// Secondary info rows — 12pt SF Pro Text.
    case callout

    /// List row labels, form labels — 11pt SF Pro Text.
    case subheadline

    /// Metadata, timestamps, version strings — 11pt SF Pro Text.
    case caption

    /// Smallest caption — 10pt SF Pro Text.
    case caption2

    // MARK: Code / Command

    /// Terminal/command output — 12pt SF Mono.
    case code

    /// Inline code references — 11pt SF Mono.
    case codeSmall

    /// Command verb highlight (e.g. `brew install`) — 12pt SF Mono Semibold.
    case codeBold

    /// Unscaled point size at 1.0× (AGENTS.md §3.2).
    public var baseSize: CGFloat {
        switch self {
        case .largeTitle: 28
        case .title1: 22
        case .title2: 17
        case .title3: 15
        case .body, .bodyEmphasized: 13
        case .callout, .code, .codeBold: 12
        case .subheadline, .caption, .codeSmall: 11
        case .caption2: 10
        }
    }

    /// Default weight for this token when no override is supplied.
    public var defaultWeight: Font.Weight {
        switch self {
        case .title2, .title3, .bodyEmphasized, .codeBold:
            .semibold
        case .largeTitle, .title1, .body, .callout, .subheadline, .caption, .caption2, .code, .codeSmall:
            .regular
        }
    }

    /// Font design: monospaced for code tokens, system default for prose.
    public var design: Font.Design {
        switch self {
        case .code, .codeSmall, .codeBold:
            .monospaced
        case .largeTitle, .title1, .title2, .title3, .body, .bodyEmphasized, .callout, .subheadline, .caption, .caption2:
            .default
        }
    }

    /// Builds an explicit SwiftUI font scaled by `scale`.
    public func font(scale: CGFloat = 1.0, weight: Font.Weight? = nil) -> Font {
        .system(
            size: baseSize * scale,
            weight: weight ?? defaultWeight,
            design: design,
        )
    }
}

public extension EnvironmentValues {
    /// Multiplier applied by ``SwiftUICore/View/brewFont(_:weight:)`` and other scaled text surfaces.
    @Entry var brewTextScale: CGFloat = 1.0
}

// MARK: - View modifiers for common typographic styles

private struct BrewFontModifier: ViewModifier {
    let style: BrewFontStyle
    let weight: Font.Weight?

    @Environment(\.brewTextScale) private var textScale

    func body(content: Content) -> some View {
        content.font(style.font(scale: textScale, weight: weight))
    }
}

private struct BrewScaledFontModifier: ViewModifier {
    let baseSize: CGFloat
    let weight: Font.Weight
    let design: Font.Design

    @Environment(\.brewTextScale) private var textScale

    func body(content: Content) -> some View {
        content.font(.system(size: baseSize * textScale, weight: weight, design: design))
    }
}

private struct BrewCodeStyleModifier: ViewModifier {
    /// 18pt line height - 12pt font ≈ 6pt extra leading at 1.0×.
    private static let baseLineSpacing: CGFloat = 6

    @Environment(\.brewTextScale) private var textScale

    func body(content: Content) -> some View {
        content
            .brewFont(.code)
            .foregroundStyle(Color.brewCodeDefault)
            .lineSpacing(Self.baseLineSpacing * textScale)
    }
}

public extension View {
    /// Applies a BrewUI design-system font token scaled by ``EnvironmentValues/brewTextScale``.
    func brewFont(_ style: BrewFontStyle, weight: Font.Weight? = nil) -> some View {
        modifier(BrewFontModifier(style: style, weight: weight))
    }

    /// Applies an explicit system font whose point size scales with ``EnvironmentValues/brewTextScale``.
    /// Prefer ``brewFont(_:weight:)`` for text; use this for symbol sizes outside the type ramp.
    func brewScaledFont(
        size: CGFloat,
        weight: Font.Weight = .regular,
        design: Font.Design = .default,
    ) -> some View {
        modifier(BrewScaledFontModifier(baseSize: size, weight: weight, design: design))
    }

    /// Applies the standard code/terminal text style: scaled monospaced font, scaled line spacing and code default colour.
    func brewCodeStyle() -> some View {
        modifier(BrewCodeStyleModifier())
    }

    /// Applies the command verb style: scaled bold monospaced font and amber command colour.
    func brewCommandStyle() -> some View {
        brewFont(.codeBold)
            .foregroundStyle(Color.brewCodeCommand)
    }
}
