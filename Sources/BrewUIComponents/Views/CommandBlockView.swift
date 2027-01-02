//
//  CommandBlockView.swift
//  BrewUIComponents
//

// NSPasteboard: SwiftUI has no API for a button to write to the clipboard.
// swiftlint:disable:next appkit_import
import AppKit
import SwiftUI

/// Terminal-style copyable card for one or more shell commands, with a copy button and an optional
/// footer summary. The single-command form mirrors the existing detail-pane usage; the sequence form
/// renders a numbered list with one "Copy all" affordance instead of N loose buttons.
public struct CommandBlockView: View {
    let commands: [String]
    let summaryText: LocalizedStringResource?
    let title: LocalizedStringResource?
    let collapsible: Bool

    public init(
        command: String,
        summaryText: LocalizedStringResource? = nil,
        title: LocalizedStringResource? = nil,
        collapsible: Bool = false,
    ) {
        commands = [command]
        self.summaryText = summaryText
        self.title = title
        self.collapsible = collapsible
        _isExpanded = State(initialValue: !collapsible)
    }

    public init(
        commands: [String],
        summaryText: LocalizedStringResource? = nil,
        title: LocalizedStringResource? = nil,
        collapsible: Bool = false,
    ) {
        self.commands = commands
        self.summaryText = summaryText
        self.title = title
        self.collapsible = collapsible
        _isExpanded = State(initialValue: !collapsible)
    }

    @State private var isExpanded: Bool

    public var body: some View {
        VStack(spacing: 0) {
            header
            if isExpanded {
                commandsBlock
                if let summaryText {
                    footer(summaryText)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: BrewRadius.md))
        .overlay(
            RoundedRectangle(cornerRadius: BrewRadius.md)
                .stroke(Color.brewBorderDefault, lineWidth: 1),
        )
    }

    private var header: some View {
        HStack {
            if collapsible {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isExpanded.toggle()
                    }
                } label: {
                    Label(title ?? headerTitle, systemImage: isExpanded ? "chevron.down" : "chevron.right")
                        .brewFont(.caption)
                        .foregroundStyle(Color.brewTextSecondary)
                }
                .buttonStyle(.plain)
            } else {
                Label(title ?? headerTitle, systemImage: "terminal")
                    .brewFont(.caption)
                    .foregroundStyle(Color.brewTextSecondary)
            }
            Spacer()
            BrewActionButton(
                copyTitle,
                systemImage: "doc.on.doc",
                confirmationTitle: LocalizedStringResource("Copied", bundle: #bundle, comment: "Command block: shown briefly after copying"),
            ) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(commands.joined(separator: "\n"), forType: .string)
            }
        }
        .padding(.horizontal, BrewSpacing.md)
        .padding(.vertical, BrewSpacing.sm)
        .background(Color.brewSurfaceRecessed)
    }

    private var headerTitle: LocalizedStringResource {
        commands.count > 1
            ? LocalizedStringResource("Terminal commands", bundle: #bundle, comment: "Command block header, several commands")
            : LocalizedStringResource("Terminal command", bundle: #bundle, comment: "Command block header, one command")
    }

    private var copyTitle: LocalizedStringResource {
        commands.count > 1
            ? LocalizedStringResource("Copy all", bundle: #bundle, comment: "Command block: copy every command")
            : LocalizedStringResource("Copy", bundle: #bundle, comment: "Command block: copy the command")
    }

    /// Deliberately not on ``Color/brewTerminal``: light-on-dark text under the system selection
    /// highlight measures 1.01:1, and SwiftUI offers no hook to restyle that highlight.
    @ViewBuilder
    private var commandsBlock: some View {
        if commands.count <= 1, let command = commands.first {
            Text(command)
                .brewFont(.code)
                .foregroundStyle(Color.brewTextPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(BrewSpacing.md)
                .background(Color.brewSurface)
                .textSelection(.enabled)
        } else {
            VStack(alignment: .leading, spacing: BrewSpacing.xs) {
                ForEach(Array(commands.enumerated()), id: \.offset) { index, command in
                    HStack(alignment: .firstTextBaseline, spacing: BrewSpacing.sm) {
                        Text(verbatim: "\(index + 1).")
                            .brewFont(.code)
                            .foregroundStyle(Color.brewTextSecondary)
                        Text(command)
                            .brewFont(.code)
                            .foregroundStyle(Color.brewTextPrimary)
                            .textSelection(.enabled)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(BrewSpacing.md)
            .background(Color.brewSurface)
        }
    }

    private func footer(_ text: LocalizedStringResource) -> some View {
        Text(text)
            .brewFont(.caption)
            .foregroundStyle(Color.brewTextSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, BrewSpacing.md)
            .padding(.vertical, BrewSpacing.sm)
            .background(Color.brewSurfaceRecessed)
    }
}

#if DEBUG

    #Preview("Single") {
        CommandBlockView(
            command: "brew upgrade --formula git",
            summaryText: previewCopy("Upgrades this package to the latest available version"),
        )
        .frame(width: 360)
        .padding()
    }

    #Preview("Sequence") {
        CommandBlockView(
            commands: [
                "rm -rf /usr/local/Library",
                "brew tap homebrew/core",
            ],
            summaryText: previewCopy("Re-establishes the Homebrew/core tap"),
        )
        .frame(width: 360)
        .padding()
    }
#endif
