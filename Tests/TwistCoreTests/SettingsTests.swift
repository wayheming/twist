import Foundation
import Testing
@testable import TwistCore

private func tempURL() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent("twist-tests-\(UUID().uuidString)/settings.json")
}

@Test func defaultsMatchSpec() {
    let s = Settings()
    #expect(s.enabled)
    #expect(s.gyro.target == .volume && s.gyro.axis == .z && s.gyro.fullRange == 270 && s.gyro.deadzone == 15)
    #expect(s.accel.target == .brightness && s.accel.axis == .x && s.accel.fullRange == 60 && s.accel.deadzone == 3)
    #expect(s.gyro.activation == .whileButtonHeld)
    #expect(s.button[.click] == .toggleMute)
    #expect(s.button[.doubleClick] == .toggleMic)
    #expect(s.button[.hold] == .playPause)
}

@Test func roundTripsThroughJSON() throws {
    let store = SettingsStore(url: tempURL())
    var s = Settings()
    s.enabled = false
    s.gyro.invert = true
    s.button[.hold] = .shell("say hi")
    s.button[.click] = .open("https://example.com")
    try store.save(s)
    #expect(store.load() == s)
}

@Test func missingOrBrokenFileGivesDefaults() throws {
    let url = tempURL()
    #expect(SettingsStore(url: url).load() == Settings())
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data("{ broken".utf8).write(to: url)
    #expect(SettingsStore(url: url).load() == Settings())
}

@Test func poseBindingOverridesAnyAndFallsBack() {
    var b = ButtonBindings()
    b[.faceDown, .click] = .playPause
    #expect(b.resolve(.click, pose: .faceDown) == .playPause)
    #expect(b.resolve(.click, pose: .faceUp) == .toggleMute)    // успадковано з «будь-якої»
    #expect(b.resolve(.click, pose: nil) == .toggleMute)
    #expect(b.resolve(.tripleClick, pose: .faceUp) == Action.none)
    b[.faceDown, .click] = nil
    #expect(b[.faceDown, .click] == nil)
    #expect(b.resolve(.click, pose: .faceDown) == .toggleMute)
}

@Test func poseBindingsRoundTrip() throws {
    let store = SettingsStore(url: tempURL())
    var s = Settings()
    s.button[.left, .longHold] = .open("/Applications/Music.app")
    try store.save(s)
    #expect(store.load() == s)
}

@Test func analogSourceRoundTrips() throws {
    let store = SettingsStore(url: tempURL())
    var s = Settings()
    s.accel.source = .gyro
    try store.save(s)
    #expect(store.load().accel.source == .gyro)
    #expect(store.load().gyro.source == nil)
}
