//
//  ANSIConsoleText.swift
//  BrewFeatureConsole
//

// NSFont, NSColor and paragraph styles: the console draws attributed text in an NSTextView.
// swiftlint:disable:next appkit_import
import AppKit
import BrewCore
import BrewUIComponents
import SwiftUI

/// Renders output lines into the attributed text the console's text view displays.
///
/// Colours are named on the SwiftUI token palette and bridged with `NSColor(_:)`, which keeps the
/// asset's light/dark variants — the design system stays the source even though the drawing is AppKit's.
enum ANSIConsoleText {
    static let font = NSFont.monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
    static let boldFont = NSFont.monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .bold)

    private static let lineSpacing = BrewSpacing.xxs

    static func font(scale: CGFloat) -> NSFont {
        scale == 1.0 ? font : NSFont.monospacedSystemFont(ofSize: NSFont.systemFontSize * scale, weight: .regular)
    }

    static func boldFont(scale: CGFloat) -> NSFont {
        scale == 1.0 ? boldFont : NSFont.monospacedSystemFont(ofSize: NSFont.systemFontSize * scale, weight: .bold)
    }

    /// Newline-terminated to match ``ConsoleTranscript/text(of:)``, whose offsets address this text.
    static func attributed(
        for line: BrewCommandOutputLine,
        standardErrorIsNormalOutput: Bool = false,
        scale: CGFloat = 1.0,
    ) -> NSAttributedString {
        let result = NSMutableAttributedString()
        let fallback = defaultColor(
            for: line.stream,
            standardErrorIsNormalOutput: standardErrorIsNormalOutput,
        )
        for span in line.spans {
            result.append(NSAttributedString(
                string: span.text,
                attributes: attributes(
                    color: span.style.foreground.map(color(for:)) ?? fallback,
                    bold: span.style.bold,
                    scale: scale,
                ),
            ))
        }
        result.append(NSAttributedString(
            string: "\n",
            attributes: attributes(color: fallback, bold: false, scale: scale),
        ))
        return result
    }

    static func attributed(
        for lines: [BrewCommandOutputLine],
        standardErrorIsNormalOutput: Bool = false,
        scale: CGFloat = 1.0,
    ) -> NSAttributedString {
        let result = NSMutableAttributedString()
        for line in lines {
            result.append(attributed(
                for: line,
                standardErrorIsNormalOutput: standardErrorIsNormalOutput,
                scale: scale,
            ))
        }
        return result
    }

    static func defaultColor(
        for stream: BrewCommandOutputLine.Stream,
        standardErrorIsNormalOutput: Bool = false,
    ) -> Color {
        switch stream {
        case .stdout:
            .brewTextPrimary
        case .stderr:
            standardErrorIsNormalOutput ? .brewTextPrimary : .brewStatusError
        }
    }

    /// Bright variants reuse their base hue, since the display palette doesn't distinguish them.
    /// Magenta and cyan are tokens rather than SwiftUI's `.purple`/`.cyan`, which drop under 2:1 on
    /// the app surface the console draws on.
    static func color(for ansiColor: ANSIColor) -> Color {
        switch ansiColor {
        case .black, .brightBlack:
            .brewTextSecondary
        case .red, .brightRed:
            .brewStatusError
        case .green, .brightGreen:
            .brewStatusSuccess
        case .yellow, .brightYellow:
            .brewStatusWarning
        case .blue, .brightBlue:
            .brewStatusInfo
        case .magenta, .brightMagenta:
            .brewTextMagenta
        case .cyan, .brightCyan:
            .brewTextCyan
        case .white, .brightWhite:
            .brewTextPrimary
        }
    }

    private static func attributes(color: Color, bold: Bool, scale: CGFloat) -> [NSAttributedString.Key: Any] {
        [
            .font: bold ? boldFont(scale: scale) : font(scale: scale),
            .foregroundColor: NSColor(color),
            .paragraphStyle: paragraphStyle(scale: scale),
        ]
    }

    private static func paragraphStyle(scale: CGFloat) -> NSParagraphStyle {
        guard scale != 1.0 else {
            return defaultParagraphStyle
        }
        let style = NSMutableParagraphStyle()
        style.lineSpacing = lineSpacing * scale
        return style
    }

    private static let defaultParagraphStyle: NSParagraphStyle = {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = lineSpacing
        return style
    }()
}
