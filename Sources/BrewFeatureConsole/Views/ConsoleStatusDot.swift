//
//  ConsoleStatusDot.swift
//  Brew
//

import BrewUIComponents
import SwiftUI

/// Status indicator for the console strip, laid out as 8pt. Shape carries the state as well as colour, for people who
/// cannot tell the colours apart. Color follows design-system §4.3/§4.4:
/// running uses the BrewUI-owned brand amber; terminal states use semantic green/red; idle is secondary.
struct ConsoleStatusDot: View {
    let state: ConsoleStatusPresentation.DotState

    var body: some View {
        Image(systemName: state.systemImage)
            // Fixed so the glyph overhangs its 8pt frame by only 1pt at any text zoom.
            // swiftlint:disable:next raw_font
            .font(.system(size: 10))
            .foregroundStyle(fill)
            .frame(width: 8, height: 8)
            .accessibilityHidden(true)
    }

    private var fill: Color {
        switch state {
        case .running:
            .brewTextBrand
        case .succeeded:
            .brewStatusSuccess
        case .failed:
            .brewStatusError
        case .idle:
            .brewTextTertiary
        }
    }
}
