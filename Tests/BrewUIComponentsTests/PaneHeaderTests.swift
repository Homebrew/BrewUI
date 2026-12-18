import AppKit
import BrewUIComponents
import SwiftUI
import Testing

@MainActor
struct PaneHeaderTests {
    @Test(arguments: [210.0, 300.0, 360.0, 430.0])
    func `the header wraps its title then its actions before putting actions below`(width: CGFloat) throws {
        let title = FrameReference()
        let first = FrameReference()
        let second = FrameReference()
        let content = PaneHeader {
            Text(verbatim: "Available")
                .background(FrameProbe(reference: title))
        } actions: {
            Color.clear.frame(width: 159, height: 28).background(FrameProbe(reference: first))
            Color.clear.frame(width: 111, height: 28).background(FrameProbe(reference: second))
        }
        .padding(.horizontal, 20)
        .frame(width: width)
        let host = NSHostingView(rootView: content)
        host.setFrameSize(host.fittingSize)
        host.layoutSubtreeIfNeeded()
        let firstView = try #require(first.view)
        let secondView = try #require(second.view)
        let titleView = try #require(title.view)
        let firstFrame = firstView.convert(firstView.bounds, to: host)
        let secondFrame = secondView.convert(secondView.bounds, to: host)
        let titleFrame = titleView.convert(titleView.bounds, to: host)
        let lineHeight = NSHostingView(rootView: Text(verbatim: " ").font(.brewTitle2)).fittingSize.height
        let firstLineCentre = host.isFlipped ? titleFrame.minY + lineHeight / 2 : titleFrame.maxY - lineHeight / 2
        for frame in [firstFrame, secondFrame] {
            #expect(frame.minX >= 20 && frame.maxX <= width - 20)
        }
        if width <= 300 {
            #expect(firstFrame.maxX == secondFrame.maxX)
            #expect(abs(firstFrame.midY - secondFrame.midY) >= 28)
        } else {
            #expect(firstFrame.midY == secondFrame.midY)
            #expect(firstFrame.maxX < secondFrame.minX)
        }
        if width == 210 {
            #expect(host.isFlipped ? firstFrame.minY >= titleFrame.maxY : firstFrame.maxY <= titleFrame.minY)
        } else {
            #expect(firstFrame.minX >= titleFrame.maxX + 7)
            #expect(abs(firstFrame.midY - firstLineCentre) <= 1)
        }
        if width == 360 {
            #expect(titleFrame.height > lineHeight)
        }
    }

    @Test
    func `a long trailing description stays within the pane`() throws {
        let description = FrameReference()
        let content = PaneHeader(wrapsSummary: false) {
            Text(verbatim: "Trending")
        } actions: {
            Text(verbatim: "Most-installed packages in the last 30 days")
                .background(FrameProbe(reference: description))
        }
        .frame(width: 180)
        let host = NSHostingView(rootView: content)
        host.setFrameSize(host.fittingSize)
        host.layoutSubtreeIfNeeded()
        let view = try #require(description.view)
        let frame = view.convert(view.bounds, to: host)
        #expect(frame.minX >= 0 && frame.maxX <= host.bounds.width)
    }

    @Test(arguments: [false, true])
    func `only stacked buttons take the wider button's native width`(showsSecondAction: Bool) throws {
        var measuredWidths: [(first: CGFloat, second: CGFloat?)] = []
        for width in [430.0, 210.0] {
            let first = FrameReference()
            let second = FrameReference()
            let content = PaneHeader {
                Text(verbatim: "Available")
            } actions: {
                Button(action: {}, label: { Text(verbatim: "Upgrade All (20)") })
                    .buttonStyle(.borderedProminent)
                    .background(FrameProbe(reference: first))
                if showsSecondAction {
                    Button(action: {}, label: { Image(systemName: "arrow.clockwise") })
                        .background(FrameProbe(reference: second))
                }
            }
            .padding(.horizontal, 20)
            .frame(width: width)
            let host = NSHostingView(rootView: content)
            host.setFrameSize(host.fittingSize)
            host.layoutSubtreeIfNeeded()
            let firstView = try #require(first.view)
            measuredWidths.append((firstView.frame.width, second.view?.frame.width))
        }
        let wide = measuredWidths[0]
        let narrow = measuredWidths[1]
        #expect(narrow.first == wide.first)
        if showsSecondAction {
            #expect(try #require(wide.second) < wide.first)
            #expect(narrow.second == narrow.first)
        } else {
            #expect(narrow.second == nil)
        }
    }
}

@MainActor
private final class FrameReference {
    weak var view: NSView?
}

private struct FrameProbe: NSViewRepresentable {
    let reference: FrameReference

    func makeNSView(context _: Context) -> NSView {
        let view = NSView()
        reference.view = view
        return view
    }

    func updateNSView(_: NSView, context _: Context) {}
}
