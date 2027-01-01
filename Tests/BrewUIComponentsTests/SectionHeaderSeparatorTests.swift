import AppKit
import BrewUIComponents
import SwiftUI
import Testing

@MainActor
struct SectionHeaderSeparatorTests {
    @Test func `only the pinned heading drops its inset separator`() throws {
        let expected = try separatorRows { index in
            Text("Group")
                .listRowSeparator(index == 0 ? .hidden : .automatic, edges: .bottom)
        }
        let actual = try separatorRows { _ in
            Text("Group")
                .brewSectionHeaderSeparator(listTop: Self.topInset)
        }

        try #require(!expected.isEmpty)
        #expect(actual == expected)
    }

    private static let topInset: CGFloat = 64

    private func separatorRows(@ViewBuilder header: @escaping (Int) -> some View) throws -> [Int] {
        let list = List {
            ForEach(0 ..< 2, id: \.self) { index in
                Section {
                    Text("Row")
                } header: {
                    header(index)
                }
            }
        }
        .listStyle(.inset)
        .padding(.top, Self.topInset)
        .frame(width: 320, height: 320)
        let host = NSHostingView(rootView: list)
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: host.fittingSize), styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        let image = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: image)
        return (0 ..< image.pixelsHigh).filter { y in
            image.colorAt(x: 0, y: y) != image.colorAt(x: image.pixelsWide / 2, y: y)
        }
    }
}
