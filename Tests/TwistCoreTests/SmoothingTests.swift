import Foundation
import Testing
@testable import TwistCore

private let dt = 1.0 / 52

@Test func filterConvergesToConstant() {
    var f = OneEuroFilter(smoothing: 0.5)
    var y = 0.0
    for _ in 0..<200 { y = f.filter(10, dt: dt) }
    #expect(abs(y - 10) < 1e-6)
}

@Test func filterRemovesJitter() {
    var f = OneEuroFilter(smoothing: 0.5)
    var out: [Double] = []
    for i in 0..<300 { out.append(f.filter(30 + (i.isMultiple(of: 2) ? 1.5 : -1.5), dt: dt)) }
    let tail = out.suffix(100)
    let spread = tail.max()! - tail.min()!
    #expect(spread < 0.6)  // сирий розкид 3°, після фільтра — у рази менше
}

@Test func filterFollowsFastMoveWithoutBigLag() {
    var f = OneEuroFilter(smoothing: 0.5)
    for _ in 0..<50 { _ = f.filter(0, dt: dt) }
    var y = 0.0
    for i in 1...26 { y = f.filter(Double(i) * 2, dt: dt) }  // 52 °/с протягом 0.5 с → 52°
    #expect(y > 40)
}

@Test func zeroSmoothingPassesThrough() {
    var f = OneEuroFilter(smoothing: 0)
    _ = f.filter(0, dt: dt)
    #expect(f.filter(5, dt: dt) == 5)
}

@Test func mapperSmoothsJitteryTilt() {
    func run(smoothing: Double) -> Double {
        var cfg = AnalogConfig(target: .volume, axis: .x, fullRange: 60, deadzone: 0)
        cfg.smoothing = smoothing
        var m = AnalogMapper(source: .accel)
        var values: [Double] = []
        for i in 0..<300 {
            let deg = 20 + (i.isMultiple(of: 2) ? 2.0 : -2.0)
            let r = deg * .pi / 180
            let frame = ImuFrame(gyro: .zero, accel: SIMD3(sin(r), 0, cos(r)), button: true)
            if let v = m.update(frame: frame, dt: dt, active: true, config: cfg, current: { 0.5 }) { values.append(v) }
        }
        let tail = values.suffix(100)
        return tail.max()! - tail.min()!
    }
    #expect(run(smoothing: 0.6) < run(smoothing: 0) / 4)
}

@Test func legacyConfigWithoutSmoothingDecodes() throws {
    let json = #"{"target":"volume","axis":0,"fullRange":60,"deadzone":3,"invert":false,"activation":"always"}"#
    let cfg = try JSONDecoder().decode(AnalogConfig.self, from: Data(json.utf8))
    #expect(cfg.smoothing == AnalogConfig.defaultSmoothing)
    #expect(cfg.activation == .always)
}
