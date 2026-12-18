//
//  BrewTextSizeTests.swift
//  BrewUIComponentsTests
//

@testable import BrewUIComponents
import CoreGraphics
import Testing

struct BrewTextSizeTests {
    @Test func `default text size uses 1.0 scale`() {
        #expect(BrewTextSize.default.step == BrewTextSize.defaultStep)
        #expect(BrewTextSize.default.scale == 1.0)
        #expect(BrewTextSize.default.isDefault)
    }

    @Test func `scale ramp is strictly increasing and contains 1.0`() {
        let scales = BrewTextSize.scales
        #expect(scales.count >= 3)
        #expect(scales[BrewTextSize.defaultStep] == 1.0)
        for index in 1 ..< scales.count {
            #expect(scales[index] > scales[index - 1])
        }
    }

    @Test func `bigger advances by one step until the upper limit`() {
        let next = BrewTextSize.default.bigger()
        #expect(next.step == BrewTextSize.defaultStep + 1)
        #expect(next.scale > BrewTextSize.default.scale)
    }

    @Test func `smaller retreats by one step until the lower limit`() {
        let previous = BrewTextSize.default.smaller()
        #expect(previous.step == BrewTextSize.defaultStep - 1)
        #expect(previous.scale < BrewTextSize.default.scale)
    }

    @Test func `bigger clamps at the maximum step`() {
        let maxStep = BrewTextSize.scales.count - 1
        let maxSize = BrewTextSize(step: maxStep)

        #expect(!maxSize.canGrow)
        #expect(maxSize.canShrink)
        #expect(maxSize.bigger().step == maxStep)
    }

    @Test func `smaller clamps at the minimum step`() {
        let minSize = BrewTextSize(step: 0)

        #expect(!minSize.canShrink)
        #expect(minSize.canGrow)
        #expect(minSize.smaller().step == 0)
    }

    @Test func `out of range steps clamp into valid bounds`() {
        let maxStep = BrewTextSize.scales.count - 1

        #expect(BrewTextSize(step: -10).step == 0)
        #expect(BrewTextSize(step: 999).step == maxStep)
    }

    @Test func `reset returns to the default step`() {
        let enlarged = BrewTextSize.default.bigger().bigger()

        #expect(!enlarged.isDefault)
        #expect(enlarged.reset() == .default)
        #expect(enlarged.reset().scale == 1.0)
    }

    @Test func `every font style has a positive base size`() {
        for style in BrewFontStyle.allCases {
            #expect(style.baseSize > 0)
        }
    }
}
