//
//  DoctorView.swift
//  BrewFeatureDoctor
//

// NSPasteboard: SwiftUI has no API for a button to write to the clipboard.
// swiftlint:disable:next appkit_import
import AppKit
import BrewAccessibilityID
import BrewCore
import BrewUIComponents
import SwiftUI

/// Middle column of the Doctor surface: a header plus the current diagnostics state — initial loading,
/// healthy, the issues list, or an error. A background re-check keeps the prior content on screen and shows
/// a small "checking" spinner in the header.
struct DoctorView: View {
    @Bindable var viewModel: DoctorViewModel
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .accessibilityElement(children: .contain)
        .axid(.doctorScreen)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: BrewSpacing.sm) {
            VStack(alignment: .leading, spacing: BrewSpacing.xs) {
                Text("Doctor", bundle: #bundle, comment: "Doctor tab heading")
                    .brewFont(.title2)
                    .foregroundStyle(Color.brewTextPrimary)
                Text(viewModel.subtitle)
                    .brewFont(.subheadline)
                    .foregroundStyle(Color.brewTextSecondary)
                if let lastCheckedAt = viewModel.lastCheckedAt {
                    LastUpdatedLabel(lead: LocalizedStringResource(
                        "Last checked",
                        bundle: #bundle,
                        comment: "Doctor header: lead-in before a relative time, e.g. “Last checked 5 minutes ago”",
                    ), date: lastCheckedAt)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            headerControls
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(BrewSpacing.lg)
        .accessibilityElement(children: .contain)
        .accessibilityHeading(.h1)
    }

    @ViewBuilder
    private var headerControls: some View {
        if viewModel.showsHeaderControls {
            HStack(spacing: BrewSpacing.sm) {
                if viewModel.isRefreshing {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityLabel(String(localized: "Re-checking", bundle: #bundle, comment: "VoiceOver: Doctor re-check spinner"))
                }
                if let output = viewModel.rawDoctorOutput {
                    Button(String(localized: "Copy output", bundle: #bundle, comment: "Doctor header: copy raw brew doctor output")) {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(output, forType: .string)
                    }
                    .controlSize(.small)
                    .accessibilityLabel(String(localized: "Copy brew doctor output", bundle: #bundle, comment: "VoiceOver: Doctor copy-output button"))
                }
                Button(String(localized: "Run Again", bundle: #bundle, comment: "Doctor header: re-run brew doctor")) {
                    Task { await viewModel.load(forceRefresh: true) }
                }
                .controlSize(.small)
                .disabled(viewModel.isRefreshing)
            }
            .fixedSize(horizontal: true, vertical: false)
        }
    }

    private var content: some View {
        AsyncContentView(
            state: viewModel.state,
            onRetry: { Task { await viewModel.load(forceRefresh: true) } },
            loaded: { report in
                if report.isHealthy {
                    healthyState
                } else {
                    issuesList(groups: DoctorIssueGroup.grouped(from: report))
                }
            },
        )
    }

    private var healthyState: some View {
        VStack(spacing: BrewSpacing.md) {
            Image(systemName: "checkmark.seal.fill")
                .brewScaledFont(size: 44)
                .foregroundStyle(Color.brewStatusSuccess)
            Text("Your system is ready to brew", bundle: #bundle, comment: "Doctor healthy state title")
                .brewFont(.title3)
                .foregroundStyle(Color.brewTextPrimary)
            Text("brew doctor found no problems.", bundle: #bundle, comment: "Doctor healthy state body")
                .brewFont(.callout)
                .foregroundStyle(Color.brewTextSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .padding(BrewSpacing.xl)
    }

    private func issuesList(groups: [DoctorIssueGroup]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            DoctorReassuranceNote()
            List {
                ForEach(groups) { group in
                    Section {
                        ForEach(group.items) { item in
                            DoctorIssueRowView(item: item)
                                .id(item.id)
                                .contentShape(Rectangle())
                                .listRowBackground(
                                    RoundedRectangle(
                                        cornerRadius: BrewRadius.lg,
                                        style: .continuous,
                                    )
                                    .fill(
                                        viewModel.selectedIssueID == item.id ? Color.brewBrandTint : Color.clear,
                                    )
                                    .padding(.horizontal, BrewSpacing.sm),
                                )
                                .onTapGesture {
                                    // Needed to suppress the default ugly blue macOS highlight state
                                    viewModel.setSelection(item.id)
                                }
                        }
                    } header: {
                        DoctorSeveritySectionHeader(severity: group.severity)
                    }
                }
            }
            .task(id: viewModel.shouldFocusList) {
                isFocused = viewModel.shouldFocusList
            }
            .focused($isFocused)
            .listStyle(.inset)
            .accessibilityLabel(String(localized: "Doctor issues", bundle: #bundle, comment: "VoiceOver: the Doctor issues list"))
            .onKeyPress(.upArrow) {
                viewModel.selectPrevious()
                return .handled
            }
            .onKeyPress(.downArrow) {
                viewModel.selectNext()
                return .handled
            }
        }
    }
}

private struct DoctorSeveritySectionHeader: View {
    let severity: DoctorSeverity

    var body: some View {
        Text(DoctorSeverityStyle.displayName(severity))
            .brewFont(.subheadline, weight: .semibold)
            .foregroundStyle(DoctorSeverityStyle.foreground(severity))
    }
}

private struct DoctorReassuranceNote: View {
    var body: some View {
        NoteCallout(verbatim: DoctorCopy.warningPreamble, tone: .info)
            .padding(.horizontal, BrewSpacing.lg)
            .padding(.bottom, BrewSpacing.sm)
    }
}

#if DEBUG
    import BrewRepositoryInterfaces

    #Preview("Doctor - issues") {
        DoctorView(viewModel: DoctorViewModel(
            doctorRepository: PreviewSupport.makeDoctorRepository(report: PreviewSupport.doctorReport),
            brewCommandCenter: PreviewSupport.commandCenter,
            commandFactory: PreviewSupport.mutatingCommandFactory,
        ))
        .frame(width: 420, height: 480)
    }

    #Preview("Doctor - healthy") {
        DoctorView(viewModel: DoctorViewModel(
            doctorRepository: PreviewSupport.makeDoctorRepository(report: PreviewSupport.healthyDoctorReport),
            brewCommandCenter: PreviewSupport.commandCenter,
            commandFactory: PreviewSupport.mutatingCommandFactory,
        ))
        .frame(width: 420, height: 480)
    }
#endif
