import SwiftUI

public struct PaneHeader<Summary: View, Actions: View>: View {
    private let summary: Summary
    private let actions: Actions
    private let wrapsSummary: Bool

    public init(wrapsSummary: Bool = true, @ViewBuilder summary: () -> Summary, @ViewBuilder actions: () -> Actions) {
        self.summary = summary()
        self.actions = actions()
        self.wrapsSummary = wrapsSummary
    }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            row { horizontalActions }
            if wrapsSummary {
                row { stackedActions }
            }
            VStack(alignment: .trailing, spacing: BrewSpacing.sm) {
                heading.frame(maxWidth: .infinity, alignment: .leading)
                if wrapsSummary {
                    ViewThatFits(in: .horizontal) {
                        horizontalActions
                        stackedActions
                    }
                } else {
                    actions
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: BrewLayout.headerActionHeight, alignment: .leading)
    }

    private var heading: some View {
        summary
            .font(.brewTitle2)
            .foregroundStyle(Color.brewTextPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func row(@ViewBuilder controls: () -> some View) -> some View {
        HStack(spacing: BrewSpacing.sm) {
            heading
                .frame(idealWidth: wrapsSummary ? BrewLayout.headerActionHeight : nil, maxWidth: .infinity, alignment: .leading)
                .alignmentGuide(VerticalAlignment.center) { size in
                    (size.height - size[.lastTextBaseline] + size[.firstTextBaseline]) / 2
                }
            controls()
                .alignmentGuide(VerticalAlignment.center) { min($0.height, BrewLayout.headerActionHeight) / 2 }
        }
    }

    private var horizontalActions: some View {
        HStack(spacing: BrewSpacing.sm) { actions }
            .fixedSize()
    }

    private var stackedActions: some View {
        VStack(alignment: .trailing, spacing: BrewSpacing.xs) { actions }
            .buttonSizing(.flexible)
            .fixedSize(horizontal: true, vertical: false)
    }
}
