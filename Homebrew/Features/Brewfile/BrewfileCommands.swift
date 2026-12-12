//
//  BrewfileCommands.swift
//  Homebrew
//

import AppKit
import BrewCore
import SwiftUI

/// File menu commands for saving and restoring the installed environment.
struct BrewfileCommands: Commands {
    @FocusedValue(\.saveBrewfile) private var saveBrewfile
    @FocusedValue(\.installFromBrewfile) private var installFromBrewfile

    var body: some Commands {
        CommandGroup(after: .saveItem) {
            Button(String(localized: "Save Brewfile…", bundle: #bundle, comment: "File menu: save the installed packages as a Brewfile")) { saveBrewfile?() }
                .disabled(saveBrewfile == nil)
            Button(String(localized: "Install from Brewfile…", bundle: #bundle, comment: "File menu: choose a Brewfile to install from")) {
                installFromBrewfile?()
            }
            .disabled(installFromBrewfile == nil)
        }
    }
}

/// Asks where to save, then lets `brew bundle dump` write the file so Homebrew owns its contents.
struct SaveBrewfileAction {
    let commandCenter: any BrewCommandCenter
    let commandFactory: any BrewMutatingCommandFactory

    @MainActor
    func callAsFunction() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Brewfile"
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }
        let command = commandFactory.bundleDumpCommand(fileURL: url)
        let id = BrewOperationID(maintenanceToken: "bundleDump", displayCommand: command.displayCommand)
        Task {
            // The console shows the run's outcome, including brew's stderr when it fails.
            try? await commandCenter.perform(command, id: id)
        }
    }
}

/// Lets Homebrew evaluate the selected file only after explicit confirmation.
struct InstallFromBrewfileAction {
    let commandCenter: any BrewCommandCenter
    let commandFactory: any BrewMutatingCommandFactory

    @MainActor
    func callAsFunction() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = String(localized: "Install from this Brewfile?", bundle: #bundle, comment: "Brewfile install confirmation title")
        alert.informativeText = String(
            localized: "Homebrew can run code from this file. Continue only if you trust its source.\n\nFile: \(url.path)",
            bundle: #bundle,
            comment: "Brewfile install warning; the placeholder is the full path of the selected file",
        )
        alert.addButton(withTitle: String(localized: "Cancel", bundle: #bundle, comment: "Cancel the current action"))
        let install = alert.addButton(withTitle: String(localized: "Install", bundle: #bundle, comment: "Brewfile install confirmation button"))
        install.keyEquivalent = ""
        guard alert.runModal() == .alertSecondButtonReturn else {
            return
        }

        let command = commandFactory.bundleInstallCommand(fileURL: url)
        let id = BrewOperationID(maintenanceToken: "bundleInstall", displayCommand: command.displayCommand)
        Task {
            // The console shows progress and the outcome, including partial failures.
            try? await commandCenter.perform(command, id: id)
        }
    }
}

extension FocusedValues {
    @Entry var saveBrewfile: SaveBrewfileAction?
    @Entry var installFromBrewfile: InstallFromBrewfileAction?
}
