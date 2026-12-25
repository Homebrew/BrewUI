//
//  InstalledListRowView.swift
//  Brew
//

import BrewAppEnvironment
import BrewCore
import BrewRepositoryInterfaces
import BrewUIComponents
import SwiftUI

/// Owns ``InstalledListRowViewModel`` for one row and runs ``InstalledListRowViewModel/observeRowUpdates()`` while the row is on screen.
struct InstalledListRowRoot: View {
    let package: InstalledBrewPackage
    @Environment(\.brewCommandCenter) private var brewCommandCenter

    var body: some View {
        InstalledListRowView(
            package: package,
            brewCommandCenter: brewCommandCenter,
        )
        .id(package.id)
    }
}

struct InstalledListRowView: View {
    let package: InstalledBrewPackage
    @State private var viewModel: InstalledListRowViewModel

    init(package: InstalledBrewPackage, brewCommandCenter: BrewCommandCenter) {
        _viewModel = State(
            initialValue: InstalledListRowViewModel(
                package: package,
                brewCommandCenter: brewCommandCenter,
            ),
        )
        self.package = package
    }

    var body: some View {
        Group {
            rowContent(viewModel: viewModel)
        }
        .task(id: viewModel.operationSubject) {
            await viewModel.observeRowUpdates()
        }
        .onChange(of: package) { _, new in
            viewModel.update(package: new)
        }
    }

    private func rowContent(viewModel: InstalledListRowViewModel) -> some View {
        VStack(alignment: .leading, spacing: BrewSpacing.xs) {
            titleRow(viewModel: viewModel)
            if viewModel.hasDescription {
                Text(viewModel.descriptionText)
                    .brewFont(.callout)
                    .foregroundStyle(Color.brewTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            versionLine(viewModel: viewModel)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, BrewSpacing.sm)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(viewModel.rowAccessibilityLabel)
    }

    private func titleRow(viewModel: InstalledListRowViewModel) -> some View {
        HStack(spacing: BrewSpacing.sm) {
            Text(viewModel.name)
                .brewFont(.bodyEmphasized)
                .foregroundStyle(Color.brewTextPrimary)
                .lineLimit(1)

            if viewModel.showsOperationBusy {
                ProgressView()
                    .controlSize(.small)
                    .accessibilityHidden(true)
            }

            Text(viewModel.kind.chrome.badgeLabel)
                .brewFont(.caption2)
                .foregroundStyle(accentColor(viewModel.kind.chrome.accent))
                .padding(.horizontal, BrewSpacing.sm)
                .padding(.vertical, BrewSpacing.xs)
                .background {
                    Capsule()
                        .fill(Color.brewSurfaceElevated)
                        .overlay {
                            Capsule()
                                .strokeBorder(Color.brewBorderDefault, lineWidth: 1)
                        }
                        .brewHiddenWhenRedacted()
                }

            statusBadge(viewModel: viewModel)
                .accessibilityHidden(true)

            Spacer(minLength: 0)
        }
    }

    private func statusBadge(viewModel: InstalledListRowViewModel) -> some View {
        HStack(spacing: BrewSpacing.sm) {
            if viewModel.showsUpgradeAvailable {
                InstalledOutdatedBadge()
            }
            if viewModel.isPinned {
                Image(systemName: "pin.fill")
                    .font(.body)
                    .foregroundStyle(Color.brewTextSecondary)
                    .help(String(localized: "Pinned", bundle: #bundle, comment: "Installed pinned status badge accessibility label"))
            }
            if viewModel.isDeprecated {
                InstalledDeprecatedBadge()
            }
            if !viewModel.showsUpgradeAvailable, !viewModel.isDeprecated {
                Image(systemName: "checkmark.circle.fill")
                    .brewFont(.body)
                    .foregroundStyle(Color.brewStatusSuccess)
                    .help(String(localized: "Installed and up to date", bundle: #bundle, comment: "Installed list: tooltip on the up-to-date tick"))
            }
        }
    }

    @ViewBuilder
    private func versionLine(viewModel: InstalledListRowViewModel) -> some View {
        switch viewModel.versionPresentation {
        case let .installed(version):
            Text(version)
                .brewFont(.caption)
                .foregroundStyle(Color.brewTextTertiary)
        case let .upgrade(current, latest):
            HStack(alignment: .firstTextBaseline, spacing: BrewSpacing.xs) {
                Text(current)
                    .foregroundStyle(Color.brewTextTertiary)
                Text(verbatim: "→")
                    .foregroundStyle(Color.brewTextTertiary)
                Text(latest)
                    .foregroundStyle(Color.brewTextBrand)
            }
            .brewFont(.caption)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func accentColor(_ token: PackageKindAccentToken) -> Color {
        switch token {
        case .brandPrimary:
            Color.brewTextBrand
        case .statusInfo:
            Color.brewStatusInfo
        }
    }
}

#if DEBUG

    #Preview("Formula with upgrade") {
        InstalledListRowView(
            package: PreviewSupport.outdatedFormula,
            brewCommandCenter: PreviewSupport.commandCenter,
        )
        .padding()
        .frame(width: 400)
    }

    #Preview("Cask") {
        InstalledListRowView(
            package: PreviewSupport.currentCask,
            brewCommandCenter: PreviewSupport.commandCenter,
        )
        .padding()
        .frame(width: 400)
    }

    #Preview("Deprecated formula") {
        InstalledListRowView(
            package: PreviewSupport.deprecatedFormula,
            brewCommandCenter: PreviewSupport.commandCenter,
        )
        .padding()
        .frame(width: 400)
    }

    #Preview("Deprecated outdated formula") {
        InstalledListRowView(
            package: PreviewSupport.deprecatedOutdatedFormula,
            brewCommandCenter: PreviewSupport.commandCenter,
        )
        .padding()
        .frame(width: 400)
    }
#endif
