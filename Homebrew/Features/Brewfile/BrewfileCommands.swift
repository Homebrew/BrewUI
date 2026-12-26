//
//  BrewfileCommands.swift
//  Homebrew
//

// NSSavePanel: SwiftUI's fileExporter needs a view, and Save Brewfile… runs from a menu command.
// swiftlint:disable:next appkit_import
import AppKit
import BrewAppEnvironment
import BrewCore
import SwiftUI
import UniformTypeIdentifiers

/// File menu commands for saving and restoring the installed environment.
struct BrewfileCommands: Commands {
    @FocusedValue(\.saveBrewfile) private var saveBrewfile
    @FocusedValue(\.installFromBrewfile) private var installFromBrewfile

    var body: some Commands {
        CommandGroup(after: .saveItem) {
            Button(String(localized: "Save Brewfile…", bundle: #bundle, comment: "File menu: save the installed packages as a Brewfile")) { saveBrewfile?() }
                .disabled(saveBrewfile == nil)
            Button(String(localized: "Install from Brewfile…", bundle: #bundle, comment: "File menu: choose a Brewfile to install from")) {
                installFromBrewfile?.wrappedValue = true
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

/// The file picker itself is the user's install action; cancelling never runs Homebrew.
struct BrewfileImportModifier: ViewModifier {
    @Environment(\.brewCommandCenter) private var commandCenter
    @Environment(\.mutatingCommandFactory) private var commandFactory
    @State private var showsImporter = false
    @State private var showsImportError = false
    @State private var importErrorMessage = ""

    func body(content: Content) -> some View {
        content
            .focusedSceneValue(\.installFromBrewfile, $showsImporter)
            .fileImporter(isPresented: $showsImporter, allowedContentTypes: [.item], onCompletion: importBrewfile)
            .fileDialogMessage(LocalizedStringResource(
                "Homebrew can run code from the selected file. Choose a Brewfile you trust.",
                bundle: #bundle,
                comment: "Warning shown inside the Brewfile picker before installing",
            ))
            .fileDialogConfirmationLabel(LocalizedStringResource(
                "Install",
                bundle: #bundle,
                comment: "Confirmation button in the Brewfile picker",
            ))
            .alert(
                Text("Could not select the Brewfile", bundle: #bundle, comment: "Title when the Brewfile picker cannot open the selected file"),
                isPresented: $showsImportError,
            ) {} message: {
                Text(verbatim: importErrorMessage)
            }
    }

    private func importBrewfile(_ result: Result<URL, any Error>) {
        switch result {
        case let .success(url):
            let command = commandFactory.bundleInstallCommand(fileURL: url)
            let id = BrewOperationID(maintenanceToken: "bundleInstall", displayCommand: command.displayCommand)
            Task {
                // Keep the selected URL accessible until brew finishes reading it.
                let hasAccess = url.startAccessingSecurityScopedResource()
                defer {
                    if hasAccess {
                        url.stopAccessingSecurityScopedResource()
                    }
                }
                // The console shows progress and the outcome, including partial failures.
                try? await commandCenter.perform(command, id: id)
            }
        case let .failure(error):
            importErrorMessage = error.localizedDescription
            showsImportError = true
        }
    }
}

extension FocusedValues {
    @Entry var saveBrewfile: SaveBrewfileAction?
    @Entry var installFromBrewfile: Binding<Bool>?
}
