import SwiftUI

public extension View {
    func brewSectionHeaderSeparator(listTop: CGFloat) -> some View {
        modifier(SectionHeaderSeparator(listTop: listTop))
    }
}

private struct SectionHeaderSeparator: ViewModifier {
    let listTop: CGFloat
    @State private var isPinned = false

    func body(content: Content) -> some View {
        content
            .frame(maxHeight: .infinity)
            .onGeometryChange(for: Bool.self) { proxy in
                let frame = proxy.frame(in: .global)
                return frame.midY <= listTop + frame.height
            } action: { pinned in
                isPinned = pinned
            }
            .listRowSeparator(isPinned ? .hidden : .automatic, edges: .bottom)
    }
}
