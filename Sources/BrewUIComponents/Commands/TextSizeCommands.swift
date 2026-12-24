//
//  TextSizeCommands.swift
//  BrewUIComponents
//

import SwiftUI

/// View menu commands for scaling app text (`⌘+`, `⌘-`, `⌘0`).
///
/// The app owns the persisted step and passes it in, so the menu and the scaled content share one
/// source of truth.
public struct TextSizeCommands: Commands {
    @Binding private var textSizeStep: Int

    public init(step: Binding<Int>) {
        _textSizeStep = step
    }

    private var textSize: BrewTextSize {
        BrewTextSize(step: textSizeStep)
    }

    public var body: some Commands {
        CommandGroup(after: .toolbar) {
            Button(String(localized: "Make Text Bigger", bundle: #bundle, comment: "View menu: increase text size (⌘+)")) {
                textSizeStep = textSize.bigger().step
            }
            .keyboardShortcut("+", modifiers: .command)
            .disabled(!textSize.canGrow)

            Button(String(localized: "Make Text Smaller", bundle: #bundle, comment: "View menu: decrease text size (⌘-)")) {
                textSizeStep = textSize.smaller().step
            }
            .keyboardShortcut("-", modifiers: .command)
            .disabled(!textSize.canShrink)

            Button(String(localized: "Actual Size", bundle: #bundle, comment: "View menu: reset text size to default (⌘0)")) {
                textSizeStep = textSize.reset().step
            }
            .keyboardShortcut("0", modifiers: .command)
            .disabled(textSize.isDefault)
        }
    }
}
