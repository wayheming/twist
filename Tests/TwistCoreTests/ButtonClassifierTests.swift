import Testing
@testable import TwistCore

/// Проганяє послідовність (час, натиснуто) і збирає всі події.
private func run(_ steps: [(Double, Bool)], consumeAt: Double? = nil) -> [ButtonEvent] {
    var c = ButtonClassifier()
    var out: [ButtonEvent] = []
    for (t, pressed) in steps {
        out += c.update(pressed: pressed, now: t)
        if let ct = consumeAt, abs(ct - t) < 1e-9 { c.consume() }
    }
    return out
}

@Test func clickFiresOnlyAfterDoubleClickWindow() {
    #expect(run([(0, true), (0.1, false), (0.3, false)]) == [])
    #expect(run([(0, true), (0.1, false), (0.3, false), (0.5, false)]) == [.click])
}

@Test func doubleClickReplacesClick() {
    let steps: [(Double, Bool)] = [(0, true), (0.1, false), (0.2, true), (0.3, false), (1.0, false)]
    #expect(run(steps) == [.doubleClick])
}

@Test func holdFiresOnRelease() {
    #expect(run([(0, true), (0.6, true), (0.8, false), (2, false)]) == [.hold])
}

@Test func consumedPressFiresNothing() {
    #expect(run([(0, true), (0.05, true), (0.1, false), (1, false)], consumeAt: 0.05) == [])
    #expect(run([(0, true), (0.3, true), (0.9, false), (2, false)], consumeAt: 0.3) == [])
}

@Test func inBetweenDurationFiresNothing() {
    #expect(run([(0, true), (0.4, false), (2, false)]) == [])
}

@Test func tripleClickFiresImmediately() {
    let steps: [(Double, Bool)] = [(0, true), (0.1, false), (0.2, true), (0.3, false), (0.4, true), (0.5, false)]
    #expect(run(steps) == [.tripleClick])
    #expect(run(steps + [(2, false)]) == [.tripleClick])
}

@Test func longHoldAfterTwoSeconds() {
    #expect(run([(0, true), (1.9, true), (2.1, false), (3, false)]) == [.longHold])
    #expect(run([(0, true), (1.5, false), (3, false)]) == [.hold])
}
