import Foundation
import Testing
@testable import TwistCore

private func gyro(z: Double) -> ImuFrame { ImuFrame(gyro: SIMD3(0, 0, z), accel: SIMD3(0, 0, 1), button: true) }
private func tiltX(_ deg: Double) -> ImuFrame {
    let r = deg * .pi / 180
    return ImuFrame(gyro: .zero, accel: SIMD3(sin(r), 0, cos(r)), button: true)
}
private let gyroCfg = AnalogConfig(target: .volume, axis: .z, fullRange: 270, deadzone: 15, smoothing: 0)  // математика мапінгу без фільтра
private let accelCfg = AnalogConfig(target: .brightness, axis: .x, fullRange: 60, deadzone: 0, smoothing: 0)

@Test func inactiveOrNoTargetGivesNil() {
    var m = AnalogMapper(source: .gyro)
    #expect(m.update(frame: gyro(z: 90), dt: 1, active: false, config: gyroCfg, current: { 0.5 }) == nil)
    var none = gyroCfg; none.target = .none
    #expect(m.update(frame: gyro(z: 90), dt: 1, active: true, config: none, current: { 0.5 }) == nil)
}

@Test func gyroIntegratesRate() throws {
    var m = AnalogMapper(source: .gyro)
    let r = m.update(frame: gyro(z: 90), dt: 1, active: true, config: gyroCfg, current: { 0.5 })
    let v = try #require(r)
    #expect(abs(v - (0.5 + 90.0 / 270)) < 1e-9)
}

@Test func gyroDeadzoneInvertAndClamp() throws {
    var m = AnalogMapper(source: .gyro)
    #expect(m.update(frame: gyro(z: 10), dt: 1, active: true, config: gyroCfg, current: { 0.5 }) == nil)
    var inv = gyroCfg; inv.invert = true
    var m2 = AnalogMapper(source: .gyro)
    let r = m2.update(frame: gyro(z: 90), dt: 1, active: true, config: inv, current: { 0.5 })
    let v = try #require(r)
    #expect(abs(v - (0.5 - 90.0 / 270)) < 1e-9)
    var m3 = AnalogMapper(source: .gyro)
    #expect(m3.update(frame: gyro(z: 2000), dt: 1, active: true, config: gyroCfg, current: { 0.5 }) == 1)
}

@Test func accelMapsTiltFromBaseline() throws {
    var m = AnalogMapper(source: .accel)
    #expect(m.update(frame: tiltX(0), dt: 0.02, active: true, config: accelCfg, current: { 0.2 }) == nil)
    let r = m.update(frame: tiltX(30), dt: 0.02, active: true, config: accelCfg, current: { 0.2 })
    let v = try #require(r)
    #expect(abs(v - 0.7) < 1e-6)
}

@Test func reengageRereadsCurrent() throws {
    var m = AnalogMapper(source: .gyro)
    _ = m.update(frame: gyro(z: 90), dt: 1, active: true, config: gyroCfg, current: { 0.5 })
    _ = m.update(frame: gyro(z: 0), dt: 1, active: false, config: gyroCfg, current: { 0.5 })
    let r = m.update(frame: gyro(z: 27), dt: 1, active: true, config: gyroCfg, current: { 0.0 })
    let v = try #require(r)
    #expect(abs(v - 0.1) < 1e-9)
}

@Test func configSourceOverridesSlotDefault() throws {
    // слот «accel», але в налаштуваннях обрано обертання — працює як gyro (інтеграція швидкості)
    var cfg = gyroCfg
    cfg.source = .gyro
    var m = AnalogMapper(source: .accel)
    let r = m.update(frame: gyro(z: 90), dt: 1, active: true, config: cfg, current: { 0.5 })
    let v = try #require(r)
    #expect(abs(v - (0.5 + 90.0 / 270)) < 1e-9)
}

@Test func missingSourceFallsBackToSlot() {
    var m = AnalogMapper(source: .accel)
    #expect(accelCfg.source == nil)
    // перший кадр нахилу лише фіксує базу (поведінка accel), а не інтегрує
    #expect(m.update(frame: tiltX(10), dt: 1, active: true, config: accelCfg, current: { 0.5 }) == nil)
}

@Test func resetMakesNextUpdateRereadCurrent() throws {
    var m = AnalogMapper(source: .gyro)
    _ = m.update(frame: gyro(z: 90), dt: 1, active: true, config: gyroCfg, current: { 0.6 })   // екран A: 60%
    m.reset()                                                                                  // мишка перейшла на екран B
    let r = m.update(frame: gyro(z: 27), dt: 1, active: true, config: gyroCfg, current: { 0.3 })
    let v = try #require(r)
    #expect(abs(v - 0.4) < 1e-9)   // від 30% екрана B, а не від 60%+ екрана A
}
