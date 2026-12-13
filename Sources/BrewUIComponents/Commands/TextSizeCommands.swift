//
//  TextSizeCommands.swift
//  BrewUIComponents
//

import SwiftUI

/// View menu commands for scaling app text (`⌘+`, `⌘-`, `⌘0`).
///
/// The preference is app-wide (matching `ConsoleCommands`'s `autoExpandConsole`), so it reads and
/// writes the persisted step directly via `@AppStorage`. Pass the UI-testing prefixed key under
/// `-uiTesting` so test runs stay isolated from the host user's setting.
public struct TextSizeCommands: Commands {
    @AppStorage private var textSizeStep: Int

    public init(storageKey: String = BrewTextSize.storageKey) {
        _textSizeStep = AppStorage(wrappedValue: BrewTextSize.defaultStep, storageKey)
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
