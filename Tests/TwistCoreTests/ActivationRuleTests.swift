import Testing
@testable import TwistCore

private func cfg(_ activation: Activation, _ target: AnalogTarget = .volume) -> AnalogConfig {
    AnalogConfig(target: target, axis: .x, fullRange: 60, deadzone: 0, activation: activation)
}

@Test func alwaysPausesWhileOtherSourceUsesButton() {
    let always = cfg(.always, .brightness), held = cfg(.whileButtonHeld)
    #expect(ActivationRule.isActive(always, other: held, buttonDown: false, heldPastClick: false))
    #expect(!ActivationRule.isActive(always, other: held, buttonDown: true, heldPastClick: false))
    #expect(!ActivationRule.isActive(always, other: held, buttonDown: true, heldPastClick: true))
}

@Test func alwaysKeepsRunningWhenNoOtherButtonSource() {
    #expect(ActivationRule.isActive(cfg(.always), other: cfg(.always), buttonDown: true, heldPastClick: true))
    #expect(ActivationRule.isActive(cfg(.always), other: cfg(.whileButtonHeld, .none), buttonDown: true, heldPastClick: true))
}

@Test func buttonSourceNeedsHoldPastClick() {
    let held = cfg(.whileButtonHeld)
    #expect(!ActivationRule.isActive(held, other: cfg(.always), buttonDown: true, heldPastClick: false))
    #expect(ActivationRule.isActive(held, other: cfg(.always), buttonDown: true, heldPastClick: true))
    #expect(!ActivationRule.isActive(held, other: cfg(.always), buttonDown: false, heldPastClick: false))
}
