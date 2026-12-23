//
//  PackageDetailSubviews.swift
//  BrewUIComponents
//

import SwiftUI

/// Section heading used across package-detail surfaces.
public struct PackageDetailSectionHeading: View {
    let title: LocalizedStringResource

    public init(title: LocalizedStringResource) {
        self.title = title
    }

    public var body: some View {
        Text(title)
            .brewFont(.subheadline, weight: .semibold)
            .foregroundStyle(Color.brewTextPrimary)
    }
}

/// Hairline divider between package-detail sections.
public struct PackageDetailSectionDivider: View {
    public init() {}

    public var body: some View {
        Divider()
            .overlay(Color.brewBorderSeparator)
    }
}
